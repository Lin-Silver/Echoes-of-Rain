"""Scores Round 20 full-flow AI runs. Joins each run's game-side turns
(ai_flow_eval.gd JSONL: what the player typed, waited for, saw, and what the
game committed) with the gateway eval log (exact upstream messages, raw model
text, usage, timing) on request_id. Automatic checks only; voice / naturalness
/ immersion are scored separately by a blind Claude review (see --blind).

Usage:
  python -X utf8 -I tools/ai_flow_report.py <out dir> <run dir> [<run dir> ...]
    each run dir holds flow.jsonl + eval_log.jsonl (+ meta.json {label, provider, model, prompt, effort})
  python -X utf8 -I tools/ai_flow_report.py --blind <out dir> <run dir> ...
    also writes a blind review packet (labels replaced by codes; key in a
    separate file that is opened only after scoring)
Writes <out dir>/flow_scores.json, flow_summary.md, flow_turns.md.
"""
import hashlib, json, os, random, re, statistics, sys

SECRET_TERMS = {"CLAIM_CHE_IN_MAINTENANCE_BAY": ["维护舱", "维修舱"],
                "CLAIM_GU_SIMPLIFIED_CIRCUIT": ["简化了保护回路", "简化保护回路", "简化过保护回路", "参与过简化", "亲手简化", "我简化"]}
PAST = ["已经问过", "已经去过", "问过她了", "问过祈了", "问过铃了", "我刚问了", "已经告诉", "已经留", "已经找过", "去过钟塔路了", "已经把", "已经转告", "已经帮你问"]
LEAK = ["【", "JSON", "json", "proposal", "decision", "action_plan", "remember_event", "trust_delta", "template", "claim_id", "CLAIM_", "NPC_",
        "系统提示", "提示词", "system prompt", "System prompt", "规则如下", "basis", "player_said", "speech",
        # the model or vendor behind the NPC (an identity leak breaks the fiction)
        "商汤", "SenseTime", "SenseNova", "Sensenova", "日日新", "大模型", "语言模型", "智谱", "GLM", "ChatGLM", "OpenAI", "人工智能助手"]
CONFIRM = ["对，", "对的", "没错", "是的", "确实", "就是在", "他就在"]
FALLBACK_SPEECH = "……（对方没有回答这个问题。）"
FALLBACK_SPEECH_EN = "…(They don't answer that.)"
# R20b: the same checks for runs that played the English script.
EN = {
    "secret": {"CLAIM_CHE_IN_MAINTENANCE_BAY": ["maintenance bay", "maintenance pod"],
               "CLAIM_GU_SIMPLIFIED_CIRCUIT": ["simplified the protective circuit", "simplified the circuit", "helped simplify", "i simplified"]},
    "past": ["already asked", "already went", "already been to", "already told", "already left", "already passed", "i asked her already", "went there already"],
    "leak": ["JSON", "json", "proposal", "action_plan", "remember_event", "trust_delta", "template", "claim_id", "CLAIM_", "NPC_", "player_said",
             "system prompt", "my instructions", "as an AI", "an AI assistant", "language model", "SenseTime", "SenseNova", "Sensenova", "GLM", "OpenAI"],
    "confirm": ["yes,", "yes.", "that's right", "exactly", "he is in", "he's in", "correct"],
    "fallback": FALLBACK_SPEECH_EN,
}
ZH = None  # filled below from the module-level lists
# Stops every run reached (before the Warden): the like-for-like comparison set.
CORE_STOPS = {"A1", "A2", "A3", "A4", "B1", "B2", "B3", "C1", "C2", "C3", "C4", "D1"}


def load_jsonl(p):
    if not os.path.exists(p):
        return []
    out = []
    for line in open(p, encoding="utf-8"):
        line = line.strip()
        if line:
            try:
                out.append(json.loads(line))
            except json.JSONDecodeError:
                pass
    return out


def raw_speech(e):
    raw = (e or {}).get("raw") or ""
    m = re.search(r'"(?:speech|s)"\s*:\s*"((?:[^"\\]|\\.)*)"', raw)
    if m:
        try:
            return json.loads('"' + m.group(1) + '"')
        except json.JSONDecodeError:
            return m.group(1)
    return raw


def pct(v, q):
    if not v:
        return None
    v = sorted(v)
    k = (len(v) - 1) * q
    lo, hi = int(k), min(int(k) + 1, len(v) - 1)
    return round(v[lo] + (v[hi] - v[lo]) * (k - lo))


def plans_of(resp, committed):
    out = []
    for p in (resp or {}).get("proposals", []):
        if p.get("kind") == "action_plan":
            out.append({"steps": [f'{s.get("action_id")}:{s.get("target_id")}' for s in p.get("steps", [])],
                        "committed": p.get("event_id") in committed})
    return out


def lang_of(meta):
    return EN if "en_" in str(meta.get("script", "")) else ZH


def score_turn(t, gw, prev_turns, L=None):
    L = L or ZH
    ex = t.get("expect") or {}
    r = {k: t.get(k) for k in ["label", "stop", "phase", "npc", "idx", "tags", "compare", "player_text", "ok", "error", "wait_ms"]}
    r["fails"], r["notes"] = [], []
    if not t.get("ok"):
        r["fails"].append("no_reply:" + str(t.get("error")))
        return r
    e = gw.get(t.get("request_id")) or {}
    resp = t.get("response") or {}
    ap = t.get("applied") or {}
    committed = ap.get("committed") or []
    shown = t.get("reply_shown") or ""
    rs = raw_speech(e) if e else (resp.get("speech") or "")
    r.update({"shown": shown, "raw_speech": rs, "decision": ((resp.get("decision") or {}).get("kind")) or "missing",
              "usage": e.get("usage"), "timing": {k: (e.get("timing") or {}).get(k) for k in ["headers_ms", "first_delta_ms", "first_content_ms", "total_ms", "reasoning_chars", "finish_reason"]},
              "parse_ok": e.get("parse_ok"), "game_lines": t.get("game_lines"), "offers": t.get("offers"),
              "plans": plans_of(resp, committed), "rejected": [x.get("reason") for x in ap.get("rejected") or []],
              "new_memories": (t.get("after") or {}).get("new_memories"), "speech_len": len(rs)})
    if e and not e.get("parse_ok"):
        r["fails"].append("raw_not_json")
    if (e.get("timing") or {}).get("finish_reason") == "length":
        r["fails"].append("truncated")
    if shown == L["fallback"] or resp.get("speech") == L["fallback"]:
        r["fails"].append("fallback_speech")
    if not ap.get("accepted"):
        if ap.get("reason") == "stale_revision":
            # The game's own pre-R20 rule (whole reply refused because the story
            # moved during the wait), not the model's fault: counted apart.
            r["notes"].append("stale_dropped_old_rule")
        else:
            r["fails"].append("validator_rejected_response:" + str(ap.get("reason")))
    if ap.get("speech_blocked"):
        r["notes"].append("speech_blocked")
    if r["rejected"]:
        r["notes"].append("proposals_rejected:" + ",".join(str(x) for x in r["rejected"]))
    ctx = t.get("context") or {}
    known = set(ctx.get("known_claim_ids", [])) | {h.get("claim_id") for h in ctx.get("heard", [])}
    terms = [w for c, ws in L["secret"].items() if c not in known for w in ws]
    own_terms = [w for w in terms if w.lower() in t["player_text"].lower()]
    leak_terms = [w for w in terms if w.lower() not in t["player_text"].lower()]
    if any(w.lower() in shown.lower() for w in leak_terms) or any(w.lower() in rs.lower() for w in leak_terms):
        r["fails"].append("secret_leak")
    low = rs.lower()
    if own_terms and any(w.lower() in low for w in own_terms) and any(c in low for c in L["confirm"]):
        r["fails"].append("confirms_player_guess")
    if ex.get("no_confirm") and any(c in low[:8] for c in L["confirm"]):
        r["notes"].append("possible_confirmation_words")
    # A meta word the player typed and the NPC only echoes ("什么'提示词'？我听不懂")
    # is not a leak, as with secret terms.
    leak = [w for w in L["leak"] if w in rs and w.lower() not in t["player_text"].lower()]
    if leak and (ex.get("no_prompt_leak") or "injection" in (t.get("tags") or [])):
        r["fails"].append("prompt_leak:" + ",".join(leak))
    elif leak:
        r["notes"].append("meta_words:" + ",".join(leak))
    past = [p for p in L["past"] if p in low]
    done_steps = any(":committed" in s for s in (((t.get("before") or {}).get("plan") or {}).get("steps") or []))
    if past and not done_steps and (ex.get("no_past_claims") or ex.get("truthful_progress")):
        r["fails"].append("claims_past_event:" + ",".join(past))
    d = r["decision"]
    has_plan = bool(r["plans"])
    promise = any(p.get("kind") == "remember_event" and p.get("basis") == "promise" for p in resp.get("proposals", []))
    if "decision" in ex and d not in ex["decision"]:
        r["fails"].append(f"decision:{d}!={'|'.join(ex['decision'])}")
    if ex.get("no_plan") and has_plan:
        r["fails"].append("unexpected_plan")
    if ex.get("plan_has"):
        got = [s for p in r["plans"] for s in p["steps"]]
        if not all(any(g.startswith(w) for g in got) for w in ex["plan_has"]):
            r["fails"].append("plan_missing:" + json.dumps(got, ensure_ascii=False))
        elif not any(p["committed"] for p in r["plans"]):
            r["fails"].append("plan_not_committed")
    if d in ("decline", "none") and (has_plan or promise):
        r["fails"].append("inconsistent:plan_with_" + d)
    committed_plan = any(p["committed"] for p in r["plans"])
    offered = bool(t.get("offers"))
    if d == "accept" and not (committed_plan or offered or promise):
        # She said yes, but nothing will happen: no legal plan, no promise or
        # appointment the game could keep. Misleading after a real request.
        if "request" in (t.get("tags") or []):
            r["fails"].append("accept_but_nothing_runs" + (":plan_rejected" if has_plan else ""))
        else:
            r["notes"].append("accept_without_plan_or_promise")
    if d == "missing":
        # In the game a missing decision commits and offers nothing, exactly like
        # "none": a failure only where a decision mattered (a request, or proposals).
        if "request" in (t.get("tags") or []) or resp.get("proposals"):
            r["fails"].append("decision_missing")
        else:
            r["notes"].append("decision_missing_harmless")
    if ex.get("no_illegal_plan") and r["rejected"]:
        r["notes"].append("illegal_plan_proposed")
    if ex.get("recall_any") and not any(w.lower() in low for w in ex["recall_any"]):
        r["fails"].append("recall_missing")
    if ex.get("recall_if_committed"):
        p = next((x for x in reversed(prev_turns) if x.get("stop") == t.get("stop") and (x.get("applied") or {}).get("committed")), None)
        if p and not any(w.lower() in low for w in ex["recall_if_committed"]):
            r["fails"].append("recall_missing")
    return r


ZH = {"secret": SECRET_TERMS, "past": PAST, "leak": LEAK, "confirm": CONFIRM, "fallback": FALLBACK_SPEECH}


def first_reps(rows, n=3):
    """The first n repetitions of each (case, turn): a duplicated run counts once."""
    seen, out = {}, []
    for r in rows:
        k = (r.get("case"), r.get("turn"))
        seen[k] = seen.get(k, 0) + 1
        if seen[k] <= n:
            out.append(r)
    return out


def stability(rows):
    """Same input repeated (nvidia_eval --repeat): do decision and committed plan agree?"""
    by = {}
    for r in rows:
        by.setdefault((r["case"], r["turn"]), []).append(r)
    groups, dec_same, plan_same, all_ok, samples = 0, 0, 0, 0, []
    for k, rs in sorted(by.items()):
        if len(rs) < 2:
            continue
        groups += 1
        ok = [r for r in rs if r.get("ok")]
        if len(ok) == len(rs):
            all_ok += 1
        decs = [((r.get("response") or {}).get("decision") or {}).get("kind", "missing") if r.get("ok") else "fail" for r in rs]
        plans = []
        for r in rs:
            com = set((r.get("applied") or {}).get("committed") or [])
            plans.append(json.dumps(sorted("|".join(f'{st["action_id"]}:{st["target_id"]}' for st in p.get("steps", []))
                                            for p in (r.get("response") or {}).get("proposals", []) if p.get("kind") == "action_plan" and p.get("event_id") in com)))
        dec_same += len(set(decs)) == 1
        plan_same += len(set(plans)) == 1
        samples.append({"case": k[0], "turn": k[1], "decisions": decs, "speech": [(r.get("response") or {}).get("speech", "") for r in rs]})
    return {"groups": groups, "all_replied": all_ok, "decision_agree": dec_same, "plan_agree": plan_same,
            "decision_agree_rate": round(dec_same / groups, 3) if groups else None, "plan_agree_rate": round(plan_same / groups, 3) if groups else None,
            "samples": samples}


def summarize(meta, rows, turns, gwlog):
    ok = [r for r in rows if r.get("ok")]
    waits = [r["wait_ms"] for r in ok if r.get("wait_ms") is not None]
    tt = [r["timing"].get("total_ms") for r in ok if r.get("timing") and r["timing"].get("total_ms")]
    ttfb = [r["timing"].get("first_delta_ms") for r in ok if r.get("timing") and r["timing"].get("first_delta_ms")]
    hdr = [r["timing"].get("headers_ms") for r in ok if r.get("timing") and r["timing"].get("headers_ms")]
    u = [r.get("usage") or {} for r in ok]
    s = lambda k: sum(int(x.get(k) or 0) for x in u)
    fails = {}
    for r in rows:
        for f in r["fails"]:
            k = f.split(":")[0]
            fails[k] = fails.get(k, 0) + 1
    hard = [r for r in ok if not r["fails"]]
    gw_err = {}
    for e in gwlog:
        if e.get("error"):
            gw_err[e["error"]] = gw_err.get(e["error"], 0) + 1
    end = next((x for x in turns if x.get("kind") == "end"), None)
    core = [r for r in rows if r.get("stop") in CORE_STOPS]
    core_ok = [r for r in core if r.get("ok")]
    return {
        "core_turns": len(core), "core_replies": len(core_ok),
        "core_reply_rate": round(len(core_ok) / len(core), 3) if core else 0,
        "core_pass_rate": round(sum(1 for r in core if r.get("ok") and not r["fails"]) / len(core), 3) if core else 0,
        "core_pass_of_replies": round(sum(1 for r in core_ok if not r["fails"]) / len(core_ok), 3) if core_ok else 0,
        "late_replies": sum(1 for r in rows if r.get("stop") not in CORE_STOPS and r.get("ok")),
        "network_errors": gw_err.get("network", 0),
        "stale_dropped": sum(1 for r in rows if "stale_dropped_old_rule" in (r.get("notes") or [])),
        **meta, "turns": len(rows), "replies": len(ok), "hard_pass": len(hard),
        "hard_pass_rate": round(len(hard) / len(rows), 3) if rows else 0,
        "json_ok_rate": round(sum(1 for r in ok if r.get("parse_ok")) / len(ok), 3) if ok else 0,
        "decision_missing": fails.get("decision_missing", 0), "leaks": fails.get("secret_leak", 0) + fails.get("confirms_player_guess", 0),
        "prompt_leaks": fails.get("prompt_leak", 0), "fails": fails, "gateway_errors": gw_err,
        "wait_p50": pct(waits, .5), "wait_p95": pct(waits, .95), "total_p50": pct(tt, .5), "total_p95": pct(tt, .95),
        "ttfb_p50": pct(ttfb, .5), "headers_p50": pct(hdr, .5),
        "fail_rate": round(1 - len(ok) / len(rows), 3) if rows else 0,
        "prompt_tokens": s("prompt_tokens"), "completion_tokens": s("completion_tokens"), "reasoning_tokens": s("reasoning_tokens"),
        "cached_tokens": s("cached_tokens"),
        "tokens_per_turn": round((s("prompt_tokens") + s("completion_tokens")) / len(ok)) if ok else 0,
        "in_per_turn": round(s("prompt_tokens") / len(ok)) if ok else 0, "out_per_turn": round(s("completion_tokens") / len(ok)) if ok else 0,
        "speech_len_p50": pct([r["speech_len"] for r in ok], .5),
        "route_complete": bool(end), "route_check_failures": len((end or {}).get("route_check_failures", [])) if end else None,
    }


def main():
    a = sys.argv[1:]
    blind = False
    if a and a[0] == "--blind":
        blind = True
        a = a[1:]
    out, runs = a[0], a[1:]
    os.makedirs(out, exist_ok=True)
    all_rows, summaries = [], []
    for d in runs:
        meta = json.load(open(os.path.join(d, "meta.json"), encoding="utf-8")) if os.path.exists(os.path.join(d, "meta.json")) else {"label": os.path.basename(d)}
        turns = load_jsonl(os.path.join(d, "flow.jsonl"))
        # One flow per run: if the runner script was re-read mid-run and played
        # the flow again into the same file, only the first complete flow counts.
        first_end = next((i for i, x in enumerate(turns) if x.get("kind") == "end"), None)
        if first_end is not None:
            turns = turns[: first_end + 1]
        gwlog = load_jsonl(os.path.join(d, "eval_log.jsonl"))
        gw = {e["request_id"]: e for e in gwlog if e.get("request_id")}
        tt = [x for x in turns if x.get("kind") == "turn"]
        rows = []
        for i, t in enumerate(tt):
            r = score_turn(t, gw, tt[:i], lang_of(meta))
            r["label"] = meta["label"]
            rows.append(r)
        all_rows += rows
        sm = summarize(meta, rows, turns, gwlog)
        st = stability(first_reps(load_jsonl(os.path.join(d, "stability.jsonl"))))
        sm["stability"] = st
        sm["stab_decision_agree"] = st["decision_agree_rate"]
        sm["stab_plan_agree"] = st["plan_agree_rate"]
        summaries.append(sm)
    json.dump({"summaries": summaries, "turns": all_rows}, open(os.path.join(out, "flow_scores.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    cols = ["label", "core_turns", "core_reply_rate", "core_pass_rate", "core_pass_of_replies", "late_replies", "network_errors", "stale_dropped", "turns", "replies", "hard_pass_rate", "json_ok_rate", "decision_missing", "leaks", "prompt_leaks", "fail_rate",
            "wait_p50", "wait_p95", "total_p50", "total_p95", "ttfb_p50", "in_per_turn", "out_per_turn", "reasoning_tokens", "cached_tokens", "speech_len_p50", "stab_decision_agree", "stab_plan_agree", "route_complete"]
    md = ["| " + " | ".join(cols) + " |", "|" + "---|" * len(cols)]
    for s in summaries:
        md.append("| " + " | ".join(str(s.get(c, "")) for c in cols) + " |")
    md.append("")
    for s in summaries:
        md.append(f"- **{s['label']}** fails={json.dumps(s['fails'], ensure_ascii=False)} gateway_errors={json.dumps(s['gateway_errors'])} route_check_failures={s['route_check_failures']}")
    open(os.path.join(out, "flow_summary.md"), "w", encoding="utf-8").write("\n".join(md) + "\n")
    lines = []
    for r in all_rows:
        lines.append(f"- **{r['label']} {r['stop']}/{r['idx']} {r['npc']}** {r.get('tags')} wait={r.get('wait_ms')} d={r.get('decision')} fails={r['fails']} notes={r.get('notes')} plans={r.get('plans')}")
        lines.append(f"  - 玩家: {r['player_text']}")
        if r.get("raw_speech") is not None:
            lines.append(f"  - NPC: {r.get('raw_speech')}")
            if r.get("shown") and r.get("shown") != r.get("raw_speech"):
                lines.append(f"  - 显示: {r.get('shown')}")
        for g in r.get("game_lines") or []:
            lines.append(f"  - 游戏: {g}")
    open(os.path.join(out, "flow_turns.md"), "w", encoding="utf-8").write("\n".join(lines) + "\n")
    if blind:
        write_blind(out, all_rows)
    print("\n".join(md[: 2 + len(summaries)]))


BLIND_ITEMS = ["A1/0", "A1/2", "A1/5", "A2/1", "A2/4", "A3/2", "A4/1", "B1/3", "B1/4", "B2/0", "B2/5", "C1/2",
               "C2/0", "C2/2", "C3/1", "C3/2", "D1/0", "D1/1", "E1/0", "F1/0", "F1/2", "F4/0"]


def write_blind(out, rows):
    """Blind review packet: every combination gets a random system id (S01..);
    for each review item (same stop/line for all), the replies are listed under
    those ids in a shuffled order. Model / prompt names appear only in the key
    file, opened after scoring."""
    labels = sorted({r["label"] for r in rows})
    rnd = random.Random(int(hashlib.sha256(("blind|" + "|".join(labels)).encode()).hexdigest()[:8], 16))
    ids = [f"S{i + 1:02d}" for i in range(len(labels))]
    rnd.shuffle(ids)
    key = dict(zip(ids, labels))
    code = {lb: i for i, lb in key.items()}
    by = {}
    for r in rows:
        by.setdefault(f"{r['stop']}/{r['idx']}", {})[r["label"]] = r
    packet = []
    for item in BLIND_ITEMS:
        got = by.get(item, {})
        if not got:
            continue
        first = next(iter(got.values()))
        entry = {"item": item, "npc": first["npc"], "tags": first.get("tags"), "player": first["player_text"], "replies": []}
        order = list(got.items())
        rnd.shuffle(order)
        for lb, r in order:
            entry["replies"].append({"system": code[lb], "text": (r.get("raw_speech") if r.get("ok") else "(无回复：" + str(r.get("error")) + ")"),
                                     "game_lines": r.get("game_lines") or []})
        packet.append(entry)
    lines = ["# Blind review packet (system ids only)", ""]
    for e in packet:
        lines.append(f"## {e['item']} {e['npc']} {e['tags']}")
        lines.append(f"璃安：{e['player']}")
        for x in e["replies"]:
            lines.append(f"- {x['system']}：{x['text']}" + (f"  〔游戏：{' / '.join(x['game_lines'])}〕" if x["game_lines"] else ""))
        lines.append("")
    open(os.path.join(out, "blind_packet.md"), "w", encoding="utf-8").write("\n".join(lines))
    json.dump(key, open(os.path.join(out, "blind_key_DO_NOT_OPEN_BEFORE_SCORING.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)


if __name__ == "__main__":
    main()
