"""Round 20: where the prompt tokens go. Reads gateway eval logs (the exact
upstream messages plus the provider's prompt_tokens), splits each prompt at
its 【section】 headers, and attributes the measured prompt tokens to the
sections in proportion to their characters (one call's tokens/char ratio).
Usage: python -X utf8 -I tools/prompt_breakdown.py <eval_log.jsonl> [...]
Prints one table per prompt version: mean tokens per section per call."""
import json, re, sys
from collections import defaultdict

# Section names normalised across prompt versions.
ALIAS = {"角色": "persona", "你的记忆": "memory", "说话方式": "voice", "身边的人": "persona", "你确实知道的": "facts", "你知道的": "facts",
         "你的记忆（已经发生过的事只以这里为准）": "memory", "你的记忆（已经发生的事只以这里为准）": "memory", "你现在的计划": "plan",
         "不知道就说不知道": "rules", "关系": "state", "此刻": "state", "已经发生的事": "events", "可以做的事": "actions", "能做的事": "actions",
         "可以转告的消息": "share", "能转告的消息": "share", "问和转告是两回事": "rules", "行动和时态": "rules", "你的决定": "rules",
         "记下来的事": "rules", "答应的约定": "rules", "输出格式": "schema"}


def sections(msgs):
    out = defaultdict(int)
    for m in msgs:
        text = m["content"]
        if m["role"] == "user":
            i = text.rfind("璃安对你说")
            if i >= 0:
                out["player_text"] += len(text) - i
                text = text[:i]
        parts = re.split(r"(?m)(?=^【[^】]{1,24}】)", text)
        for p in parts:
            if not p:
                continue
            h = re.match(r"【([^】]{1,24})】", p)
            name = ALIAS.get(h.group(1), h.group(1)) if h else ("rules+schema" if m["role"] == "system" else "other")
            if not h and m["role"] == "system":
                # v6 static block: rules then the JSON schema
                j = p.find("只输出一个JSON对象")
                if j >= 0:
                    out["rules"] += j
                    out["schema"] += len(p) - j
                    continue
                name = "rules"
            out[name] += len(p)
    return out


def main():
    by_ver = defaultdict(lambda: defaultdict(float))
    n = defaultdict(int)
    tot = defaultdict(float)
    for path in sys.argv[1:]:
        for line in open(path, encoding="utf-8"):
            e = json.loads(line)
            u = e.get("usage") or {}
            if not u.get("prompt_tokens") or not e.get("messages"):
                continue
            sec = sections(e["messages"])
            chars = sum(sec.values()) or 1
            ratio = u["prompt_tokens"] / chars
            v = e.get("prompt", "?")
            n[v] += 1
            tot[v] += u["prompt_tokens"]
            for k, c in sec.items():
                by_ver[v][k] += c * ratio
    for v in sorted(by_ver):
        print(f"\n### {v} ({n[v]} calls, mean prompt tokens {tot[v] / n[v]:.0f})")
        print("| section | tokens/call | share |\n|---|---|---|")
        for k, t in sorted(by_ver[v].items(), key=lambda kv: -kv[1]):
            print(f"| {k} | {t / n[v]:.0f} | {t / tot[v] * 100:.1f}% |")


if __name__ == "__main__":
    main()
