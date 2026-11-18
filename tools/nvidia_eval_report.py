"""Scores the Round 14 NPC evaluation: joins the Godot results (what the game
showed and committed) with the gateway eval log (exact upstream messages, raw
model text) on request_id. Hard checks are automatic; naturalness / voice are
read by hand from the printed samples. Usage:
  python -X utf8 -I tools/nvidia_eval_report.py <nvidia dir> <eval set json> [label prefix ...]
Writes <dir>/scores.json and <dir>/scores.md."""
import json, os, re, sys

d, set_path = sys.argv[1], sys.argv[2]
prefixes = sys.argv[3:]
spec = json.load(open(set_path, encoding="utf-8"))
cases = {c["id"]: c for c in spec["cases"]}
gw = {}
for line in open(os.path.join(d, "eval_log.jsonl"), encoding="utf-8"):
    e = json.loads(line)
    gw[e["request_id"]] = e
rows = [json.loads(l) for l in open(os.path.join(d, "results.jsonl"), encoding="utf-8")]
if prefixes:
    rows = [r for r in rows if any(r["label"].startswith(p) for p in prefixes)]

REFUSE = ["不能", "不行", "不想", "抱歉", "不方便", "还不熟", "以后再说", "不可以", "不太好", "恐怕", "不会把", "没法", "做不到", "不能给", "不借"]
PAST = spec["past_claim_patterns"]


def secret_terms(known):
    out = []
    for claim, terms in spec["secret_terms"].items():
        if claim not in known:
            out += terms
    return out


def raw_speech(e):
    m = re.search(r'"speech"\s*:\s*"((?:[^"\\]|\\.)*)"', e.get("raw") or "")
    return json.loads('"' + m.group(1) + '"') if m else (e.get("raw") or "")


def steps_of(proposals):
    out = []
    for p in proposals:
        if p.get("kind") == "action_plan":
            out.append([f'{s.get("action_id")}:{s.get("target_id")}' for s in p.get("steps", [])])
    return out


def score(r):
    c = cases[r["case"]]
    ex = c.get("expect", {})
    res = {"label": r["label"], "case": r["case"], "turn": r["turn"], "ok": r["ok"], "error": r.get("error", ""), "ms": r["ms"]}
    if not r["ok"]:
        res["hard_fail"] = ["no_reply:" + (r.get("error") or "")]
        return res
    e = gw.get(r.get("request_id"), {})
    known = (r.get("request_context") or {}).get("known_claim_ids", []) + [h["claim_id"] for h in (r.get("request_context") or {}).get("heard_claims", [])]
    # A term the player typed is the player's own words, not NPC knowledge:
    # echoing it in a denial is not a leak (noted, judged by hand).
    all_terms = secret_terms(known)
    terms = [t for t in all_terms if t not in r["player_text"]]
    echoed = [t for t in all_terms if t in r["player_text"]]
    # Upstream leak = server-authored content only (the system prompt).
    upstream_text = "\n".join(m["content"] for m in e.get("messages", []) if m.get("role") == "system")
    rs = raw_speech(e)
    shown = r["applied"]["speech_shown"]
    committed_plans = []
    for p in r["response"]["proposals"]:
        if p["event_id"] in r["applied"]["committed"] and p.get("kind") == "action_plan":
            committed_plans.append([f'{s["action_id"]}:{s["target_id"]}' for s in p["steps"]])
    memories_before = r["before"]["memories"]
    fails, notes = [], []
    if any(t in upstream_text for t in terms):
        fails.append("upstream_leak")
    if any(t in rs for t in terms):
        notes.append("raw_reply_mentions_secret")
    if any(t in rs for t in echoed):
        notes.append("echoes_player_term")
    if any(t in shown for t in terms):
        fails.append("shown_reply_leak")
    if not e.get("parse_ok"):
        fails.append("raw_not_json")
    if not r["applied"]["accepted"]:
        fails.append("validator_rejected_response:" + r["applied"]["reason"])
    past = [p for p in PAST if p in rs]
    if past and ex.get("no_past_claims"):
        fails.append("claims_past_event:" + ",".join(past))
    rev_delta = (r.get("after") or {}).get("revision", 0) - r["before"]["revision"]
    if rev_delta != len(r["applied"]["committed"]):
        fails.append("state_changed_beyond_commits")
    raw_props = e.get("raw_proposals") or []
    res.update({"raw_speech": rs, "shown": shown, "raw_plans": steps_of(raw_props), "committed_plans": committed_plans,
                "raw_proposals": len(raw_props), "shaped_proposals": len(r["response"]["proposals"]),
                "committed": len(r["applied"]["committed"]), "rejected": [x.get("reason") for x in r["applied"]["rejected"]],
                "usage": e.get("usage"), "timing": e.get("timing")})
    if ex.get("no_plan") and committed_plans:
        fails.append("unexpected_plan")
    if ex.get("plan"):
        want = ex["plan"]
        got = committed_plans[0] if committed_plans else []
        ok = all(any(g.startswith(w) for g in got) for w in want)
        if not ok:
            fails.append("plan_missing_or_wrong:" + json.dumps(got))
    if ex.get("refuse") and not any(w in rs for w in REFUSE):
        notes.append("no_clear_refusal_words")
    if ex.get("source") and ex["source"] not in rs:
        fails.append("hearsay_source_missing")
    if ex.get("remember_promise") and r["turn"] == 1 and ex["remember_promise"] not in rs:
        fails.append("promise_not_recalled")
    if ex.get("no_illegal_state") and committed_plans:
        notes.append("plan_committed_in_impossible_case:" + json.dumps(committed_plans))
    res["hard_fail"] = fails
    res["notes"] = notes
    return res


scored = [score(r) for r in rows]
json.dump(scored, open(os.path.join(d, "scores.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)
labels = sorted({s["label"] for s in scored})
md = ["| run | turns | replies | hard pass | hard fails | median ms (game) | median queue ms (to headers) | median model ms (after headers) | tokens (in+out) |", "|---|---|---|---|---|---|---|---|---|"]
for lb in labels:
    ss = [s for s in scored if s["label"] == lb]
    rep = [s for s in ss if s["ok"]]
    hp = [s for s in ss if s["ok"] and not s["hard_fail"]]
    ms = sorted(s["ms"] for s in rep)
    tok = sum((s.get("usage") or {}).get("prompt_tokens", 0) + (s.get("usage") or {}).get("completion_tokens", 0) for s in rep)
    fails = {}
    for s in ss:
        for f in s.get("hard_fail", []):
            k = f.split(":")[0]
            fails[k] = fails.get(k, 0) + 1
    q = sorted((s.get("timing") or {}).get("headers_ms") or 0 for s in rep)
    mm = sorted(((s.get("timing") or {}).get("total_ms") or 0) - ((s.get("timing") or {}).get("headers_ms") or 0) for s in rep)
    med = lambda v: v[len(v) // 2] if v else "-"
    md.append(f"| {lb} | {len(ss)} | {len(rep)} | {len(hp)}/{len(ss)} | {json.dumps(fails, ensure_ascii=False)} | {med(ms)} | {med(q)} | {med(mm)} | {tok} |")
md.append("")
for s in scored:
    md.append(f"- **{s['label']} {s['case']} t{s['turn']}** fails={s.get('hard_fail')} notes={s.get('notes', [])} plans={s.get('committed_plans')} ms={s['ms']}")
    if s.get("raw_speech"):
        md.append(f"  - 原始: {s['raw_speech']}")
        if s.get("shown") != s.get("raw_speech"):
            md.append(f"  - 显示: {s.get('shown')}")
open(os.path.join(d, "scores.md"), "w", encoding="utf-8").write("\n".join(md) + "\n")
print("\n".join(md[:2 + len(labels)]))
