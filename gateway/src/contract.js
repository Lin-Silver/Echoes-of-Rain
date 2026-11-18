// Hand-written validators mirroring contracts/npc_dialogue_request.schema.json
// and contracts/npc_dialogue_response.schema.json (v1 DRAFT r2).
// Kept dependency-free so the Worker bundle stays tiny.

export const NPC_IDS = ["NPC_LING", "NPC_QI", "NPC_YAN", "NPC_LI", "NPC_GU", "NPC_CHE"];
export const EVIDENCE_IDS = ["E_F", "E_M", "E_S", "E_T"];
export const BANDS = ["unknown", "distant", "neutral", "close", "trusted"];
export const ACTION_IDS = [
  "MOVE_TO_KNOWN_LOCATION", "ASK_KNOWN_NPC", "LEAVE_NOTE", "SHARE_CLAIM",
  "OFFER_EXISTING_ITEM", "START_TEMPLATE_EVENT", "REQUEST_PLAYER_HELP",
];
// Generic-LLM-proxy fields that must never be accepted from a browser.
export const FORBIDDEN_FIELDS = [
  "system", "system_prompt", "messages", "prompt", "model", "max_tokens", "temperature",
  "tools", "tool_choice", "function_call", "functions", "provider", "provider_api_key", "api_key",
  "trust", "trust_hidden", "stream", "url", "endpoint",
];

const isObj = (v) => v !== null && typeof v === "object" && !Array.isArray(v);
const isInt = (v) => Number.isInteger(v);
const str = (v, min, max) => typeof v === "string" && v.length >= min && v.length <= max;

function findForbidden(obj, depth = 0) {
  if (depth > 4 || obj === null || typeof obj !== "object") return null;
  for (const k of Object.keys(obj)) {
    if (FORBIDDEN_FIELDS.includes(k)) return k;
    const inner = findForbidden(obj[k], depth + 1);
    if (inner) return inner;
  }
  return null;
}

/** Returns null if valid, else an error code string. */
export function validateDialogueRequest(b) {
  if (!isObj(b)) return "not_object";
  const forbidden = findForbidden(b);
  if (forbidden) return "forbidden_field:" + forbidden;
  const allowed = ["schema_version", "request_id", "npc_id", "player_text", "context"];
  for (const k of Object.keys(b)) if (!allowed.includes(k)) return "unexpected_field:" + k;
  if (b.schema_version !== 1) return "bad_schema_version";
  if (!str(b.request_id, 8, 128) || !/^[A-Za-z0-9_-]+$/.test(b.request_id)) return "bad_request_id";
  if (!NPC_IDS.includes(b.npc_id)) return "bad_npc_id";
  if (!str(b.player_text, 1, 1200)) return "bad_player_text";
  const c = b.context;
  if (!isObj(c)) return "bad_context";
  const ctxAllowed = ["story_revision", "location_id", "evidence_ids", "memory_summaries", "allowed_template_ids",
    "relationship_band", "world_event_ids", "known_claim_ids", "heard_claims", "locale"];
  for (const k of Object.keys(c)) if (!ctxAllowed.includes(k)) return "unexpected_context_field:" + k;
  if (!isInt(c.story_revision) || c.story_revision < 0) return "bad_story_revision";
  if (!str(c.location_id, 1, 64) || !/^[A-Z0-9_]+$/.test(c.location_id)) return "bad_location_id";
  if (!uniqueArray(c.evidence_ids, 20, (e) => EVIDENCE_IDS.includes(e))) return "bad_evidence_ids";
  if (!Array.isArray(c.memory_summaries) || c.memory_summaries.length > 12) return "bad_memory_summaries";
  for (const m of c.memory_summaries) {
    if (!isObj(m) || Object.keys(m).some((k) => k !== "event_id" && k !== "summary")) return "bad_memory_summary";
    if (!str(m.event_id, 0, 96) || !str(m.summary, 0, 360)) return "bad_memory_summary";
  }
  if (c.allowed_template_ids !== undefined && !uniqueArray(c.allowed_template_ids, 15, (t) => str(t, 0, 64))) return "bad_allowed_template_ids";
  if (c.relationship_band !== undefined && !BANDS.includes(c.relationship_band)) return "bad_relationship_band";
  if (c.world_event_ids !== undefined && !uniqueArray(c.world_event_ids, 48, (t) => str(t, 0, 96))) return "bad_world_event_ids";
  if (c.known_claim_ids !== undefined && !uniqueArray(c.known_claim_ids, 32, (t) => str(t, 1, 64) && /^CLAIM_[A-Z0-9_]+$/.test(t))) return "bad_known_claim_ids";
  if (c.heard_claims !== undefined) {
    if (!Array.isArray(c.heard_claims) || c.heard_claims.length > 16) return "bad_heard_claims";
    for (const h of c.heard_claims) {
      if (!isObj(h) || Object.keys(h).some((k) => k !== "claim_id" && k !== "from")) return "bad_heard_claim";
      if (!str(h.claim_id, 1, 64) || !/^CLAIM_[A-Z0-9_]+$/.test(h.claim_id)) return "bad_heard_claim";
      if (![...NPC_IDS, "PLAYER"].includes(h.from)) return "bad_heard_claim";
    }
  }
  if (c.locale !== undefined && !["en", "zh_CN"].includes(c.locale)) return "bad_locale";
  return null;
}

function uniqueArray(a, max, pred) {
  if (!Array.isArray(a) || a.length > max) return false;
  if (new Set(a).size !== a.length) return false;
  return a.every(pred);
}

/** Validates one proposal against the response schema's oneOf branches. */
export function validProposal(p) {
  if (!isObj(p)) return false;
  const keys = Object.keys(p);
  const only = (list) => keys.every((k) => list.includes(k));
  if (!str(p.event_id, 1, 96)) return false;
  switch (p.kind) {
    case "trust_delta":
      return only(["kind", "event_id", "delta", "reason"]) && isInt(p.delta) && p.delta >= -10 && p.delta <= 10 && str(p.reason, 0, 200);
    case "remember_event":
      return only(["kind", "event_id", "summary"]) && str(p.summary, 0, 360);
    case "action_plan":
      if (!only(["kind", "event_id", "template_id", "steps"]) || !str(p.template_id, 1, 64)) return false;
      if (!Array.isArray(p.steps) || p.steps.length < 1 || p.steps.length > 4) return false;
      return p.steps.every((s) => isObj(s) && Object.keys(s).every((k) => ["action_id", "target_id", "claim_id"].includes(k))
        && ACTION_IDS.includes(s.action_id) && str(s.target_id, 1, 96) && (s.claim_id === undefined || str(s.claim_id, 0, 96)));
    default:
      return false;
  }
}

/** Full response check (used on our own output before returning it). */
export function validateDialogueResponse(r) {
  if (!isObj(r)) return "not_object";
  const allowed = ["schema_version", "request_id", "reference_revision", "speech", "proposals"];
  for (const k of Object.keys(r)) if (!allowed.includes(k)) return "unexpected_field:" + k;
  if (r.schema_version !== 1) return "bad_schema_version";
  if (!str(r.request_id, 8, 128)) return "bad_request_id";
  if (!isInt(r.reference_revision) || r.reference_revision < 0) return "bad_reference_revision";
  if (!str(r.speech, 1, 800)) return "bad_speech";
  if (!Array.isArray(r.proposals) || r.proposals.length > 4) return "bad_proposals";
  if (!r.proposals.every(validProposal)) return "bad_proposal";
  return null;
}
