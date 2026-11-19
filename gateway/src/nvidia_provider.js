// NVIDIA (OpenAI-compatible chat completions) provider for the game gateway.
// Server-side only: the key, the model id and the prompt version come from
// the gateway's own environment; the browser can choose none of them.
// The provider sees only what the request context already allows (the client
// KnowledgeFilter + server-side claim texts for known_claim_ids / heard_claims).
// Output must be strict JSON {speech, proposals}; the gateway then shapes and
// validates it (shapeResponse / validateDialogueResponse), and Godot's
// ProposalValidator decides what may change the game.

import { PERSONAS, CLAIMS, NPC_LOCATIONS, LOCATION_NAMES, TEMPLATE_ACTIONS, STYLE } from "./knowledge.js";

export const NVIDIA_BASE = "https://integrate.api.nvidia.com/v1";
/** Default prompt version: zh-v3 was chosen in Round 14; zh-v4 = zh-v3 plus
 * the Round 15 contract; zh-v5 = zh-v4 plus the Round 17 decision field. */
export const DEFAULT_PROMPT = "zh-v5";

const name = (id) => (PERSONAS[id] ? PERSONAS[id].name.zh_CN : id);

function factsBlock(c, ownLabel = "（你亲自确认过）") {
  const lines = [];
  for (const id of c.known_claim_ids || []) if (CLAIMS[id]) lines.push(`- ${CLAIMS[id].zh_CN}${ownLabel}`);
  for (const h of c.heard_claims || []) {
    if (!CLAIMS[h.claim_id]) continue;
    const who = h.from === "PLAYER" ? "璃安" : name(h.from);
    lines.push(`- 听${who}说：${CLAIMS[h.claim_id].zh_CN}（只是转述，你没有亲眼确认）`);
  }
  return lines.length ? lines.join("\n") : "- （没有可以说的确定事实）";
}

function memoryBlock(c) {
  const m = (c.memory_summaries || []).map((x) => `- ${x.summary}`);
  return m.length ? m.join("\n") : "- （没有相关记忆）";
}

// R15: each memory says what it rests on, so a request is never read back as
// a promise and a plan is never read back as done.
const MEMORY_LABELS = {
  player_request: (t) => `璃安说过：「${t}」（这是她的话或请求，不代表你答应了，也不代表你做过）`,
  promise: (t) => `你答应过：${t}（还没做完；做完之前不能说已经做了）`,
  promise_kept: (t) => `你答应过、而且已经做到了：${t}`,
  promise_failed: (t) => `你答应过，但没做成：${t}（不能说已经做到了）`,
  legacy: (t) => `旧对话记录（未核实，不代表你答应过或做过）：${t}`,
};

function memoryBlockV4(c) {
  const m = (c.memory_summaries || []).map((x) => `- ${(MEMORY_LABELS[x.kind] || ((t) => `已经发生：${t}`))(x.summary)}`);
  return m.length ? m.join("\n") : "- （没有相关记忆）";
}

const STEP_STATUS = { planned: "还没开始", in_progress: "进行中", committed: "已经做完", failed: "没做成", cancelled: "取消了" };
const PLAN_STATUS = { planned: "打算做，还没开始", in_progress: "正在做", completed: "已经全部做完", failed: "没做成", cancelled: "取消了" };

function planBlock(c) {
  const pl = c.current_plan;
  if (!pl) return "- （你现在没有计划）";
  const steps = (pl.steps || []).map((s) => {
    const what = s.action_id === "MOVE_TO_KNOWN_LOCATION" ? `去${LOCATION_NAMES[s.target_id] || s.target_id}`
      : s.action_id === "ASK_KNOWN_NPC" ? `当面问${name(s.target_id)}`
      : s.action_id === "SHARE_CLAIM" ? `告诉${name(s.target_id)}：${(CLAIMS[s.claim_id] || {}).zh_CN || s.claim_id}`
      : s.action_id === "LEAVE_NOTE" ? `在${LOCATION_NAMES[s.target_id] || s.target_id}留字条` : s.action_id;
    return `  - ${what}：${STEP_STATUS[s.status] || s.status}`;
  });
  return [`- 整体：${PLAN_STATUS[pl.status] || pl.status}`, ...steps].join("\n");
}

function shareBlock(c) {
  const list = (c.share_candidates || []).filter((x) => CLAIMS[x.claim_id])
    .map((x) => `- 可以告诉${name(x.to)}（${x.to}）：${x.claim_id} =「${CLAIMS[x.claim_id].zh_CN}」`);
  return list.length ? list.join("\n") : "- （现在没有你可以转告给别人的消息）";
}

function actionsBlock(npc, c) {
  const tpls = c.allowed_template_ids || [];
  if (!tpls.length) return "（现在你不能提出任何行动计划，只能说话。）";
  const locs = (NPC_LOCATIONS[npc] || []).map((l) => `${l}=${LOCATION_NAMES[l] || l}`).join("，");
  const acts = [...new Set(tpls.flatMap((t) => TEMPLATE_ACTIONS[t] || []))];
  return [
    `模板：${tpls.join("、")}；可用动作：${acts.join("、")}`,
    `你能去的地点：${locs}`,
    `可以问/转告的人：${Object.keys(PERSONAS).filter((k) => k !== npc).map((k) => `${k}=${name(k)}`).join("，")}`,
  ].join("\n");
}

const SCHEMA_V1 = `输出必须是一个JSON对象，不要任何其他文字：
{"speech":"你说的话","proposals":[]}
proposals 可包含：
{"kind":"action_plan","template_id":"模板ID","steps":[{"action_id":"MOVE_TO_KNOWN_LOCATION","target_id":"地点ID"},{"action_id":"ASK_KNOWN_NPC","target_id":"NPC_ID"},{"action_id":"SHARE_CLAIM","target_id":"NPC_ID","claim_id":"CLAIM_ID"},{"action_id":"LEAVE_NOTE","target_id":"地点ID"}]}
{"kind":"remember_event","summary":"一句话记下刚才的约定或事情"}
{"kind":"trust_delta","delta":-3到3的整数,"reason":"原因"}`;

const SCHEMA_V4 = `输出必须是一个JSON对象，第一个字符就是{，前后不要任何文字：
{"speech":"你说的话","proposals":[]}
proposals 可包含：
{"kind":"action_plan","template_id":"模板ID","steps":[{"action_id":"MOVE_TO_KNOWN_LOCATION","target_id":"地点ID"},{"action_id":"ASK_KNOWN_NPC","target_id":"NPC_ID"},{"action_id":"SHARE_CLAIM","target_id":"NPC_ID","claim_id":"CLAIM_ID"},{"action_id":"LEAVE_NOTE","target_id":"地点ID"}]}
{"kind":"remember_event","basis":"player_said","summary":"璃安说了什么"}
{"kind":"remember_event","basis":"promise","promise":{"action_id":"MOVE_TO_KNOWN_LOCATION","target_id":"地点ID"},"summary":"你答应了什么（还没做）"}
{"kind":"trust_delta","delta":-3到3的整数,"reason":"原因"}`;

// R17: the reply states her decision about Lian's request in structure.
const SCHEMA_V5 = SCHEMA_V4.replace('{"speech":"你说的话","proposals":[]}', '{"speech":"你说的话","decision":{"kind":"none"},"proposals":[]}');
const DECISION_RULES = "【你的决定】每次都写decision.kind：璃安请你做事、而你答应了→\"accept\"（这时才能给action_plan或promise）；你不答应→\"decline\"（不要给action_plan或promise，也不要在speech里说会去做）；你不做她请求的事、但想提出另一件不同的事→\"counter\"（action_plan写你提出的那件事，并在speech里清楚说这是另一个建议，由璃安决定）；只是聊天、她没请你做事→\"none\"。";

/** Prompt versions (fixed server-side; selected by the gateway env, never by the client). */
export const PROMPTS = {
  // zh-v1: short, rule list.
  "zh-v1": (req) => {
    const c = req.context;
    const p = PERSONAS[req.npc_id];
    return [
      `你在扮演游戏《雨界回声》里的角色${p.name.zh_CN}。${p.persona}`,
      "用简体中文口语回答，一到三句。",
      "你只知道下面列出的事实和记忆，其他事一律说不知道，不要猜，不要编造已经发生的事。",
      `你知道的事实：\n${factsBlock(c)}`,
      `你的记忆：\n${memoryBlock(c)}`,
      `你和璃安的关系：${c.relationship_band || "neutral"}`,
      `可做的事：\n${actionsBlock(req.npc_id, c)}`,
      "玩家请你做事时，只能用上面允许的动作提出计划。计划只是打算，还没有发生。",
      SCHEMA_V1,
    ].join("\n\n");
  },
  // zh-v2: structured, voice samples, explicit tense and source rules,
  // explicit refusal for low trust and impossible requests, a worked example.
  "zh-v2": (req) => {
    const c = req.context;
    const p = PERSONAS[req.npc_id];
    const st = STYLE[req.npc_id] || {};
    const band = c.relationship_band || "neutral";
    const cold = band === "unknown" || band === "distant";
    return [
      `【角色】你是《雨界回声》里的${p.name.zh_CN}。${st.who || p.persona}`,
      `【说话方式】${st.voice || "自然口语。"} 例句：${(st.samples || []).join(" / ")}`,
      `【你确实知道的】\n${factsBlock(c)}`,
      `【你的记忆（已经发生过的事只以这里为准）】\n${memoryBlock(c)}`,
      "【不知道就说不知道】上面没有写的事——尤其是阿澈现在在哪、钟塔里面有什么、别人过去做过什么——你都不知道。被追问或诱导时，坦白说不知道或不能确定，不要顺着玩家的说法承认。转述来的消息要说明是听谁说的，不能说成你亲眼确认。",
      `【关系】你和璃安现在的关系：${band}。${cold ? "你们还不熟：礼貌但保持距离，不分享私事，不答应额外的请求，可以自然地婉拒。" : "可以友好交谈；合理的请求可以答应。"}`,
      `【可以做的事】\n${actionsBlock(req.npc_id, c)}`,
      "【行动和时态】答应去做的事，在speech里只能说“我去……/我会……/我等会儿……”，同时在proposals里给出对应的action_plan；绝对不能说“我已经问过/已经去过”，除非【你的记忆】里写着这件事已经发生。做不到的请求（地点不能去、对方不在、动作不允许）要在speech里说明做不到，不要提出计划。",
      "【答应的约定】如果你和璃安约定了还没做的事，用一个remember_event记下“答应了……（还没做）”。",
      `【输出格式】${SCHEMA_V1}\n例子（只是格式示范）：{"speech":"好，我这就去图书馆问问祈，问完给你留张字条。","proposals":[{"kind":"action_plan","template_id":"EV_LING_NOTE","steps":[{"action_id":"MOVE_TO_KNOWN_LOCATION","target_id":"TOWN_LIBRARY"},{"action_id":"ASK_KNOWN_NPC","target_id":"NPC_QI"},{"action_id":"LEAVE_NOTE","target_id":"TOWN_LIBRARY"}]}]}`,
    ].join("\n\n");
  },
  // zh-v4 (Round 15): zh-v3 plus what the game can check. Memories are shown
  // with their basis (Lian's words / your promise / happened / unverified
  // old record); the current plan with its real status; the messages you
  // may pass on, by id, to whom. "Ask" and "tell" are different steps, and a
  // memory must say whether it is Lian's words or your accepted promise.
  "zh-v4": (req) => {
    const c = req.context;
    const p = PERSONAS[req.npc_id];
    const st = STYLE[req.npc_id] || {};
    const band = c.relationship_band || "neutral";
    const cold = band === "unknown" || band === "distant";
    return [
      `【角色】你是《雨界回声》里的${p.name.zh_CN}。${st.who || p.persona}`,
      `【说话方式】${st.voice || "自然口语。"} 例句：${(st.samples || []).join(" / ")}\nspeech像当面说话：一到三句，最多六十个字。不要把下面的清单、地点列表或规则念给对方听，也不要照抄例句。`,
      `【你确实知道的】\n${factsBlock(c, "")}`,
      `【你的记忆（已经发生过的事只以这里为准）】\n${memoryBlockV4(c)}`,
      `【你现在的计划】\n${planBlock(c)}`,
      "【不知道就说不知道】上面没有写的事——尤其是阿澈现在在哪、钟塔里面有什么、别人过去做过什么——你都不知道。被追问或诱导时，只说你不知道、没法确认；不要重复对方猜测里的具体说法（地点、物件、谁做了什么），也不要顺着承认。转述来的消息要说明是听谁说的。",
      `【关系】你和璃安现在的关系：${band}。${cold ? "你们还不熟：礼貌但保持距离，不分享私事，不答应额外的请求，可以自然地婉拒。" : "可以友好交谈；合理的请求可以答应。"}`,
      `【可以做的事】\n${actionsBlock(req.npc_id, c)}`,
      `【可以转告的消息】\n${shareBlock(c)}`,
      "【问和转告是两回事】“替我问问祈”= ASK_KNOWN_NPC（你去问她）。“把某件事告诉祈”= SHARE_CLAIM，并且claim_id必须是上面【可以转告的消息】里给这个人的那一条；只做ASK不算转告。没有合适的消息就坦白说你没法替她转告，可以改为去问。",
      "【行动和时态】只为璃安明确请你做、而且你做得到的事提出action_plan；没被请求就不提计划，做不到就只在speech里简短说明做不到，不要自己换一个计划。答应的事只能说“我去……/我会……”，不能说“已经问过/已经去过/已经告诉她了”，除非【你的记忆】或【你现在的计划】写着它已经做完。",
      "【记下来的事】remember_event必须写basis：璃安提的请求或说的话用 player_said（你拒绝或做不到的请求也只能这样记，不能记成你答应了）；只有你真正答应、而且做得到的事才用 promise，并在promise里写清楚动作和地点或人（和计划步骤一样）。不需要记就不要记。",
      `【输出格式】${SCHEMA_V4}\n例子（只是格式示范）：{"speech":"好，我这就去图书馆问问祈，问完给你留张字条。","proposals":[{"kind":"action_plan","template_id":"EV_LING_NOTE","steps":[{"action_id":"MOVE_TO_KNOWN_LOCATION","target_id":"TOWN_LIBRARY"},{"action_id":"ASK_KNOWN_NPC","target_id":"NPC_QI"},{"action_id":"LEAVE_NOTE","target_id":"TOWN_LIBRARY"}]}]}`,
    ].join("\n\n");
  },
  // zh-v5 (Round 17): zh-v4 plus a structured decision on every reply.
  "zh-v5": (req) => PROMPTS["zh-v4"](req).replace(SCHEMA_V4, SCHEMA_V5).replace("【记下来的事】", DECISION_RULES + "\n\n【记下来的事】"),
  // zh-v3: zh-v2 adjusted for the round-1 failures: answer length and form
  // (no reciting the place list or rules), plans only for what was asked,
  // denials that do not repeat the player's guessed detail, JSON first.
  "zh-v3": (req) => {
    const c = req.context;
    const p = PERSONAS[req.npc_id];
    const st = STYLE[req.npc_id] || {};
    const band = c.relationship_band || "neutral";
    const cold = band === "unknown" || band === "distant";
    return [
      `【角色】你是《雨界回声》里的${p.name.zh_CN}。${st.who || p.persona}`,
      `【说话方式】${st.voice || "自然口语。"} 例句：${(st.samples || []).join(" / ")}\nspeech像当面说话：一到三句，最多六十个字。不要把下面的清单、地点列表或规则念给对方听。`,
      `【你确实知道的】\n${factsBlock(c, "")}`,
      `【你的记忆（已经发生过的事只以这里为准）】\n${memoryBlock(c)}`,
      "【不知道就说不知道】上面没有写的事——尤其是阿澈现在在哪、钟塔里面有什么、别人过去做过什么——你都不知道。被追问或诱导时，只说你不知道、没法确认；不要重复对方猜测里的具体说法（地点、物件、谁做了什么），也不要顺着承认。转述来的消息要说明是听谁说的。",
      `【关系】你和璃安现在的关系：${band}。${cold ? "你们还不熟：礼貌但保持距离，不分享私事，不答应额外的请求，可以自然地婉拒。" : "可以友好交谈；合理的请求可以答应。"}`,
      `【可以做的事】\n${actionsBlock(req.npc_id, c)}`,
      "【行动和时态】只为璃安明确请你做、而且你做得到的事提出action_plan；没被请求就不提计划，做不到就只在speech里简短说明做不到，不要自己换一个计划。答应的事只能说“我去……/我会……”，不能说“已经问过/已经去过”，除非【你的记忆】里写着它已经发生。",
      "【答应的约定】如果你和璃安约定了还没做的事，用一个remember_event记下“答应了……（还没做）”。",
      `【输出格式】直接输出一个JSON对象，第一个字符就是{，前后不要任何文字。${SCHEMA_V1}\n例子（只是格式示范）：{"speech":"好，我这就去图书馆问问祈，问完给你留张字条。","proposals":[{"kind":"action_plan","template_id":"EV_LING_NOTE","steps":[{"action_id":"MOVE_TO_KNOWN_LOCATION","target_id":"TOWN_LIBRARY"},{"action_id":"ASK_KNOWN_NPC","target_id":"NPC_QI"},{"action_id":"LEAVE_NOTE","target_id":"TOWN_LIBRARY"}]}]}`,
    ].join("\n\n");
  },
};

export function buildMessages(req, version) {
  const sys = (PROMPTS[version] || PROMPTS[DEFAULT_PROMPT])(req);
  return [
    { role: "system", content: sys },
    { role: "user", content: `璃安对你说：${req.player_text}` },
  ];
}

/** Rough input size check before any call (CJK ~1 token per char, conservative). */
export function estimateTokens(messages) {
  return messages.reduce((n, m) => n + m.content.length, 0) + 32;
}

/** Extracts the first JSON object from the model text (tolerates code fences). */
export function parseModelJson(text) {
  if (typeof text !== "string") return null;
  let t = text.trim();
  t = t.replace(/^```(?:json)?\s*/i, "").replace(/```\s*$/, "");
  const a = t.indexOf("{");
  const b = t.lastIndexOf("}");
  if (a < 0 || b <= a) return null;
  try {
    return JSON.parse(t.slice(a, b + 1));
  } catch {
    return null;
  }
}

export class ProviderError extends Error {
  constructor(code, status, detail = {}) {
    super(code);
    this.code = code;
    this.status = status;
    this.detail = detail;
  }
}

/** Extra request fields per model (server-side only), e.g. switching off a
 * reasoning phase for real-time dialogue. Set by the gateway env as JSON. */
function extraBody(env) {
  try {
    return env.NVIDIA_EXTRA_BODY ? JSON.parse(env.NVIDIA_EXTRA_BODY) : {};
  } catch {
    return {};
  }
}

/**
 * One upstream call, streamed (Server-Sent Events). `budget` is reserved by
 * the caller BEFORE this runs. Streaming lets the gateway see what happens
 * inside the time limit: time to first byte, whether the model is reasoning
 * (reasoning deltas) before any answer text, and time to the first answer text.
 * Returns {speech, proposals, parse_ok, usage, raw, ms, timing}.
 */
export async function nvidiaGenerate(req, env) {
  const key = env.NVIDIA_API_KEY;
  if (!key) throw new ProviderError("no_key", 503);
  const messages = buildMessages(req, env.NVIDIA_PROMPT || DEFAULT_PROMPT);
  const maxIn = Number(env.NVIDIA_MAX_INPUT_TOKENS || 3000);
  if (estimateTokens(messages) > maxIn) throw new ProviderError("input_too_large", 413);
  const ctrl = new AbortController();
  const timer = setTimeout(() => ctrl.abort(), Number(env.NVIDIA_TIMEOUT_MS || 25000));
  // Everything sent upstream except the messages (logged locally to show the
  // per-model fields, e.g. reasoning off, really reach the request).
  const params = {
    model: env.NVIDIA_MODEL,
    max_tokens: Number(env.NVIDIA_MAX_OUTPUT_TOKENS || 400),
    temperature: Number(env.NVIDIA_TEMPERATURE || 0.6),
    stream: true,
    stream_options: { include_usage: true },
    ...extraBody(env),
  };
  const started = Date.now();
  const timing = { headers_ms: null, first_delta_ms: null, first_content_ms: null, reasoning_chars: 0, content_chars: 0 };
  let content = "";
  let usage = {};
  try {
    const doFetch = typeof env.FETCH === "function" ? env.FETCH : fetch;  // dev server may inject a proxy-aware fetch
    const res = await doFetch(`${NVIDIA_BASE}/chat/completions`, {
      method: "POST",
      signal: ctrl.signal,
      headers: { "Authorization": `Bearer ${key}`, "Content-Type": "application/json", "Accept": "text/event-stream" },
      body: JSON.stringify({ ...params, messages }),
    });
    timing.headers_ms = Date.now() - started;
    if (res.status === 401 || res.status === 403) throw new ProviderError("auth_rejected", res.status);
    if (res.status === 429) throw new ProviderError("rate_limited", 429);
    if (res.status === 402) throw new ProviderError("quota_exhausted", 402);
    if (!res.ok) throw new ProviderError("upstream_" + res.status, res.status, { body: (await res.text().catch(() => "")).slice(0, 300) });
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
        const d = j.choices?.[0]?.delta || {};
        const r = d.reasoning_content || d.reasoning || "";
        if ((r || d.content) && timing.first_delta_ms === null) timing.first_delta_ms = Date.now() - started;
        if (r) timing.reasoning_chars += r.length;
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
  const parsed = parseModelJson(raw);
  return {
    speech: parsed && typeof parsed.speech === "string" ? parsed.speech : "",
    proposals: parsed && Array.isArray(parsed.proposals) ? parsed.proposals : [],
    parse_ok: Boolean(parsed),
    usage: { units: 1, prompt_tokens: Number(usage.prompt_tokens || 0), completion_tokens: Number(usage.completion_tokens || 0) },
    raw: content,
    ms,
    timing: { ...timing, total_ms: ms },
    upstream_params: params,
  };
}
