// OpenAI-compatible chat-completions provider for the game gateway (NVIDIA,
// Z.ai, SenseNova). Server-side only: the endpoint is fixed per provider in
// code; SenseNova also uses the fixed 6.8-flash model. The key and runtime
// settings come from the gateway's own environment (Worker `env`, or the
// local dev server's process.env copied into `env`). The browser can choose
// none of them. Nothing here is a generic proxy: the messages are built from
// the server-owned prompts (prompts.js) and the whitelisted request context.

import { buildMessages, estimateTokens, parseModelJson, normalizeOutput, DEFAULT_PROMPT } from "./prompts.js";

/**
 * Per-provider wiring. `prefix` names the env vars: <PREFIX>_MODEL (except
 * SenseNova), _PROMPT,
 * _MAX_INPUT_TOKENS, _MAX_OUTPUT_TOKENS, _TIMEOUT_MS, _TEMPERATURE,
 * _REASONING_EFFORT, _THINKING (enabled|disabled; Z.ai only), _JSON_MODE
 * (true|false) and _EXTRA_BODY (JSON object, server env only).
 * `defaults` apply when the env leaves a value unset.
 */
export const PROVIDERS = {
  nvidia: {
    base: "https://integrate.api.nvidia.com/v1", keyVar: "NVIDIA_API_KEY", prefix: "NVIDIA",
    reasoningField: "reasoning_content", thinkingParam: false,
    defaults: { prompt: DEFAULT_PROMPT, maxIn: 3000, maxOut: 400, timeoutMs: 25000, temperature: 0.6, jsonMode: false },
  },
  zai: {
    base: "https://api.z.ai/api/paas/v4", keyVar: "ZAI_API_KEY", prefix: "ZAI",
    reasoningField: "reasoning_content", thinkingParam: true,
    // R20 candidate: free glm-4.5-flash, thinking off, json mode (R23: zh-v8).
    defaults: { model: "glm-4.5-flash", prompt: "zh-v8", maxIn: 3000, maxOut: 600, timeoutMs: 30000, temperature: 0.6, jsonMode: true, thinking: "disabled" },
  },
  sensenova: {
    base: "https://token.sensenova.ai/v1", keyVar: "SENSENOVAAI_API_KEY", prefix: "SENSENOVA",
    reasoningField: "reasoning", thinkingParam: false,
    // R20 selection (the single fixed model, no fallback; R23: Chinese zh-v8, English en-v8):
    // 6.8-flash, minimal reasoning (cannot be turned off; reasoning shares max_tokens), json
    // mode, the answer recovered from the reasoning field when it lands there.
    // R24: maxIn 16000 (user: tokens are no constraint), so a long conversation's turns are not dropped.
    defaults: { model: "sensenova-6.8-flash", prompt: "zh-v8", maxIn: 16000, maxOut: 3000, timeoutMs: 45000, temperature: 0.6, jsonMode: true, effort: "minimal", jsonFromReasoning: true },
  },
  // R20b: VyceAI (OpenAI-compatible aggregator). Reasoning field read as either name.
  vyce: {
    base: "https://vyceai.com/v1", keyVar: "VYCE_API_KEY", prefix: "VYCE",
    reasoningField: "reasoning_content", thinkingParam: false,
    defaults: { prompt: DEFAULT_PROMPT, maxIn: 3000, maxOut: 1500, timeoutMs: 45000, temperature: 0.6, jsonMode: false },
  },
};

export const REAL_PROVIDERS = Object.keys(PROVIDERS);

function num(v, d) {
  const n = Number(v);
  return v !== undefined && v !== "" && Number.isFinite(n) ? n : d;
}

function extraBody(raw) {
  try {
    const v = raw ? JSON.parse(raw) : {};
    return v && typeof v === "object" && !Array.isArray(v) ? v : {};
  } catch {
    return {};
  }
}

/** Effective settings of one provider from the env (no secrets in the result except `key`). */
export function providerSettings(env, id) {
  const p = PROVIDERS[id];
  if (!p) return null;
  const e = (k) => env[`${p.prefix}_${k}`];
  const d = p.defaults;
  const extra = extraBody(e("EXTRA_BODY"));
  if (id === "sensenova") delete extra.model;
  return {
    id, base: p.base, reasoningField: p.reasoningField,
    key: env[p.keyVar] || "",
    model: id === "sensenova" ? d.model : e("MODEL") || d.model || "",
    prompt: e("PROMPT") || d.prompt,
    // English requests (context.locale "en") use their own prompt version.
    promptEn: e("PROMPT_EN") || d.promptEn || "en-v8",
    maxIn: num(e("MAX_INPUT_TOKENS"), d.maxIn),
    maxOut: num(e("MAX_OUTPUT_TOKENS"), d.maxOut),
    timeoutMs: num(e("TIMEOUT_MS"), d.timeoutMs),
    temperature: num(e("TEMPERATURE"), d.temperature),
    effort: e("REASONING_EFFORT") || d.effort || "",
    thinking: p.thinkingParam ? (e("THINKING") || d.thinking || "") : "",
    jsonMode: e("JSON_MODE") !== undefined && e("JSON_MODE") !== "" ? e("JSON_MODE") === "true" : d.jsonMode,
    jsonFromReasoning: e("JSON_FROM_REASONING") !== undefined && e("JSON_FROM_REASONING") !== "" ? e("JSON_FROM_REASONING") === "true" : Boolean(d.jsonFromReasoning),
    extra,
  };
}

/** The prompt version for this request: English requests use promptEn. */
export function promptFor(s, req) {
  return req && req.context && req.context.locale === "en" ? s.promptEn : s.prompt;
}

/** The messages within maxIn: the oldest recent_turns go first (R24); only
 * when the request is too large without any of them is it refused (null). */
export function fitMessages(req, version, maxIn) {
  const turns = (req.context && req.context.recent_turns) || [];
  for (let keep = turns.length; keep >= 0; keep--) {
    const r = keep === turns.length ? req : { ...req, context: { ...req.context, recent_turns: turns.slice(turns.length - keep) } };
    const messages = buildMessages(r, version);
    if (estimateTokens(messages) <= maxIn) return messages;
  }
  return null;
}

/** What may be shown in /v1/status and logs (never the key). */
export function publicSettings(s) {
  return { model: s.model, prompt: s.prompt, prompt_en: s.promptEn, reasoning_effort: s.effort || null, thinking: s.thinking || null, json_mode: s.jsonMode };
}

/** The answer object a reasoning text ends with, or null: the last `{` that
 * starts a JSON object running to the end of the text and holding a speech. */
export function answerTail(text) {
  const t = String(text || "").trim();
  if (!t.endsWith("}")) return null;
  for (let i = t.lastIndexOf("{"); i >= 0; i = t.lastIndexOf("{", i - 1)) {
    try {
      const o = JSON.parse(t.slice(i));
      if (o && typeof o === "object" && (typeof o.speech === "string" || typeof o.s === "string")) return o;
      return null;
    } catch { /* keep looking further left */ }
  }
  return null;
}

export class ProviderError extends Error {
  constructor(code, status, detail = {}) {
    super(code);
    this.code = code;
    this.status = status;
    this.detail = detail;
  }
}

/** The non-message request fields (also logged locally, to show what really went upstream). */
export function upstreamParams(s) {
  const params = {
    model: s.model,
    max_tokens: s.maxOut,
    temperature: s.temperature,
    stream: true,
    stream_options: { include_usage: true },
  };
  if (s.effort) params.reasoning_effort = s.effort;
  if (s.thinking) params.thinking = { type: s.thinking };
  if (s.jsonMode) params.response_format = { type: "json_object" };
  return { ...params, ...s.extra };
}

const RETRY_PAUSE_MS = 1500;

// Rate/credit headers worth keeping in the local eval log (no secrets).
const KEEP_HEADER = /ratelimit|credit|quota|remaining|request-id/i;

/**
 * One upstream call, streamed (Server-Sent Events). The caller reserves the
 * budget BEFORE this runs. Streaming shows what happens inside the time limit:
 * time to first byte, reasoning before any answer text, time to the first
 * answer text. Returns {speech, decision, proposals, parse_ok, usage, raw,
 * ms, timing, upstream_params}.
 */
export async function openaiGenerate(req, env, id, opts = {}) {
  const s = providerSettings(env, id);
  if (!s) throw new ProviderError("unknown_provider", 503);
  if (!s.key) throw new ProviderError("no_key", 503);
  const version = promptFor(s, req);
  const messages = fitMessages(req, version, s.maxIn);
  if (!messages) throw new ProviderError("input_too_large", 413);
  const params = upstreamParams(s);
  // opts.signal: the caller cancels this attempt (a hedged twin answered first);
  // opts.timeoutMs: what is left of the reply's overall time.
  const ctrl = new AbortController();
  const limitMs = Math.min(s.timeoutMs, opts.timeoutMs ?? s.timeoutMs);
  const timer = setTimeout(() => ctrl.abort(), limitMs);
  if (opts.signal) {
    if (opts.signal.aborted) ctrl.abort();
    else opts.signal.addEventListener("abort", () => ctrl.abort(), { once: true });
  }
  const started = Date.now();
  const timing = { headers_ms: null, first_delta_ms: null, first_content_ms: null, reasoning_chars: 0, content_chars: 0 };
  const headers = {};
  let content = "";
  let reasoningText = "";  // kept only for the local eval log (capped), never sent to the client
  let usage = {};
  let finish = null;
  timing.retries = 0;
  try {
    const doFetch = typeof env.FETCH === "function" ? env.FETCH : fetch;  // dev server may inject a proxy-aware fetch
    let res;
    for (;;) {
      res = await doFetch(`${s.base}/chat/completions`, {
        method: "POST",
        signal: ctrl.signal,
        headers: { "Authorization": `Bearer ${s.key}`, "Content-Type": "application/json", "Accept": "text/event-stream" },
        body: JSON.stringify({ ...params, messages }),
      });
      timing.headers_ms = Date.now() - started;
      if (res.headers && typeof res.headers.forEach === "function") res.headers.forEach((v, k) => { if (KEEP_HEADER.test(k)) headers[k] = v; });
      if (res.status === 401 || res.status === 403) throw new ProviderError("auth_rejected", res.status, { body: (await res.text().catch(() => "")).slice(0, 300) });
      if (res.status === 402) throw new ProviderError("quota_exhausted", 402);
      if (res.ok) break;
      const body = (await res.text().catch(() => "")).slice(0, 300);
      // Refused before any token was generated: Z.ai 1305 ("temporarily
      // overloaded") or a 502/503. One retry after a short pause, only if
      // the remaining time still allows a typical answer; nothing was spent.
      const overloaded = /"code"\s*:\s*"1305"/.test(body) || res.status === 502 || res.status === 503;
      if (overloaded && timing.retries < 1 && Date.now() - started + RETRY_PAUSE_MS < limitMs / 2) {
        timing.retries += 1;
        await new Promise((r) => setTimeout(r, RETRY_PAUSE_MS));
        continue;
      }
      if (res.status === 429) {
        // Z.ai answers a model the account has no balance for with 429 + code
        // 1113: a per-model billing refusal (free models still work), not
        // throttling, so it does not count toward the rate-limit stop. An
        // overload (1305) is the provider's capacity, not this client's rate.
        if (/"code"\s*:\s*"1113"/.test(body)) throw new ProviderError("insufficient_balance", 402, { body });
        if (overloaded) throw new ProviderError("upstream_overloaded", 503, { body, retries: timing.retries });
        throw new ProviderError("rate_limited", 429, { body, headers });
      }
      throw new ProviderError(overloaded ? "upstream_overloaded" : "upstream_" + res.status, res.status, { body, retries: timing.retries });
    }
    const reader = res.body.getReader();
    const dec = new TextDecoder();
    let buf = "";
    for (;;) {
      const { value, done } = await reader.read();
      if (done) break;
      buf += dec.decode(value, { stream: true });
      let nl;
      while ((nl = buf.indexOf("\n")) >= 0) {
        const line = buf.slice(0, nl).trim();
        buf = buf.slice(nl + 1);
        if (!line.startsWith("data:")) continue;
        const payload = line.slice(5).trim();
        if (payload === "[DONE]") continue;
        let j;
        try { j = JSON.parse(payload); } catch { continue; }
        if (j.usage) usage = j.usage;
        const ch = j.choices?.[0] || {};
        if (ch.finish_reason) finish = ch.finish_reason;
        const d = ch.delta || {};
        // Reasoning text is counted, never kept or shown.
        const r = d[s.reasoningField] || d.reasoning_content || d.reasoning || "";
        if ((r || d.content) && timing.first_delta_ms === null) timing.first_delta_ms = Date.now() - started;
        if (typeof r === "string" && r) {
          timing.reasoning_chars += r.length;
          if (reasoningText.length < 4000) reasoningText += r.slice(0, 4000 - reasoningText.length);
        }
        if (typeof d.content === "string" && d.content) {
          if (timing.first_content_ms === null) timing.first_content_ms = Date.now() - started;
          content += d.content;
          timing.content_chars += d.content.length;
        }
      }
    }
  } catch (e) {
    if (e instanceof ProviderError) throw e;
    const t = e.name === "AbortError";
    // Tell apart: nothing came back / the model was still reasoning / it was writing.
    const why = !t ? "network" : timing.first_delta_ms === null ? "timeout_no_tokens" : timing.first_content_ms === null ? "timeout_reasoning" : "timeout_writing";
    throw new ProviderError(why, 504, { timing: { ...timing, total_ms: Date.now() - started }, upstream_params: params });
  } finally {
    clearTimeout(timer);
  }
  const ms = Date.now() - started;
  // Some models put a <think> block in the content itself: drop it.
  const raw = content.replace(/<think>[\s\S]*?<\/think>/g, "").trim();
  let parsed = normalizeOutput(parseModelJson(raw), version, req);
  // SenseNova sometimes streams the whole final answer in the reasoning
  // field and leaves the content empty (seen in Round 20). Only then, and only
  // when the stream ended normally and the reasoning ENDS in a complete answer
  // object, that object is the answer (opt-in per provider env).
  let from_reasoning = false;
  if (!parsed && !raw && s.jsonFromReasoning && finish === "stop") {
    const tail = answerTail(reasoningText);
    if (tail) {
      parsed = normalizeOutput(tail, version, req);
      from_reasoning = true;
    }
  }
  // The reasoning ran out the whole token limit and no answer was written
  // (SenseNova, Round 20: ~5% of 6.8-flash calls, ~30 s each). Reported as a
  // failure (counted with its tokens), never as an empty reply.
  if (!parsed && finish === "length") {
    throw new ProviderError("reasoning_overrun", 502, { timing: { ...timing, total_ms: ms, finish_reason: finish }, upstream_params: params,
      usage: { prompt_tokens: Number(usage.prompt_tokens || 0), completion_tokens: Number(usage.completion_tokens || 0) } });
  }
  return {
    speech: parsed && typeof parsed.speech === "string" ? parsed.speech : "",
    decision: parsed && parsed.decision && typeof parsed.decision === "object" ? parsed.decision : null,
    proposals: parsed && Array.isArray(parsed.proposals) ? parsed.proposals : [],
    parse_ok: Boolean(parsed),
    from_reasoning,
    usage: {
      units: 1,
      prompt_tokens: Number(usage.prompt_tokens || 0),
      completion_tokens: Number(usage.completion_tokens || 0),
      reasoning_tokens: Number(usage.completion_tokens_details?.reasoning_tokens || 0),
      cached_tokens: Number(usage.prompt_tokens_details?.cached_tokens || 0),
    },
    raw: content,
    reasoning_text: reasoningText,
    ms,
    timing: { ...timing, total_ms: ms, finish_reason: finish, headers },
    upstream_params: params,
  };
}
