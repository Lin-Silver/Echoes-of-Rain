"""Lists the NVIDIA API model catalog (GET /v1/models; not an inference call).
Reads NVIDIA_API_KEY from the environment; never prints or stores it.
Usage: python -I tools/nvidia_catalog.py <out.json>"""
import json, os, sys, time, urllib.request, urllib.error

key = os.environ.get("NVIDIA_API_KEY")
out = sys.argv[1]
if not key:
    print("NVIDIA_API_KEY missing"); sys.exit(2)
req = urllib.request.Request("https://integrate.api.nvidia.com/v1/models", headers={"Authorization": "Bearer " + key, "Accept": "application/json"})
t0 = time.time()
try:
    with urllib.request.urlopen(req, timeout=30) as r:
        status, data = r.status, json.loads(r.read().decode("utf-8"))
except urllib.error.HTTPError as e:
    print("catalog HTTP", e.code); sys.exit(1)
ids = sorted(m.get("id", "") for m in data.get("data", []))
json.dump({"fetched": time.strftime("%Y-%m-%dT%H:%M:%S"), "status": status, "ms": int((time.time() - t0) * 1000), "count": len(ids), "ids": ids},
          open(out, "w", encoding="utf-8"), indent=1)
print("catalog status", status, "models", len(ids))
for k in ("minimax", "deepseek", "glm", "z-ai", "qwen", "kimi", "moonshot"):
    print(k + ":", [i for i in ids if k in i.lower()])
