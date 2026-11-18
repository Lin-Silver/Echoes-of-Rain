"""One dialogue request to the LOCAL gateway (not to NVIDIA directly), for
latency diagnostics. Builds the request from fixtures/ai_npc_cases.json with
Chinese locale. Prints status, ms and the shaped reply. Usage:
  python -I tools/gateway_probe.py <gateway url> <timeout s>"""
import json, sys, time, urllib.request

gw, timeout = sys.argv[1], float(sys.argv[2])
op = urllib.request.build_opener(urllib.request.ProxyHandler({}))  # localhost: no proxy
def post(path, body, token=None):
    req = urllib.request.Request(gw + path, data=json.dumps(body, ensure_ascii=False).encode("utf-8"), method="POST",
                                 headers={"Content-Type": "application/json", **({"Authorization": "Bearer " + token} if token else {})})
    try:
        with op.open(req, timeout=timeout) as r:
            return r.status, json.loads(r.read().decode("utf-8"))
    except urllib.error.HTTPError as e:
        return e.code, json.loads(e.read().decode("utf-8") or "{}")
st, s = post("/v1/session", {})
fx = json.load(open("fixtures/ai_npc_cases.json", encoding="utf-8"))["dialogue_request"]
fx["npc_id"] = "NPC_LING"; fx["context"]["locale"] = "zh_CN"; fx["context"]["known_claim_ids"] = ["CLAIM_CHE_MISSING"]
fx["request_id"] = "req-probe-%d" % int(time.time()); fx["player_text"] = "铃，你今天一直在告示牌这边吗？"
t0 = time.time()
code, body = post("/v1/npc/dialogue", fx, s.get("token"))
print("status", code, "ms", int((time.time() - t0) * 1000))
print(json.dumps(body, ensure_ascii=True)[:600])
