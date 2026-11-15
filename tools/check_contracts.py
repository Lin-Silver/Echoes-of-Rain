"""Validate real artifacts against contracts/*.schema.json (Draft 2020-12).

Checks: schemas themselves, fixtures, a real save exported by the Godot test
suite, and (optionally) a live response from the local mock gateway.

Usage: python -I tools/check_contracts.py [--save PATH] [--gateway http://127.0.0.1:8787]
"""
import argparse
import json
import sys
import urllib.request
from pathlib import Path

import jsonschema

ROOT = Path(__file__).resolve().parent.parent


def load(p):
    return json.loads(Path(p).read_text(encoding="utf-8"))


def check(name, schema, inst):
    v = jsonschema.Draft202012Validator(schema)
    errs = list(v.iter_errors(inst))
    print(("PASS " if not errs else "FAIL ") + name)
    for e in errs[:10]:
        print("   -", list(e.path), e.message[:160])
    return not errs


def post(url, body, token=None):
    req = urllib.request.Request(url, data=json.dumps(body).encode(), method="POST",
                                 headers={"Content-Type": "application/json", **({"Authorization": "Bearer " + token} if token else {})})
    with urllib.request.urlopen(req, timeout=10) as r:
        return json.loads(r.read())


def main():
    sys.stdout.reconfigure(encoding="utf-8")
    ap = argparse.ArgumentParser()
    ap.add_argument("--save")
    ap.add_argument("--gateway")
    a = ap.parse_args()
    schemas = {n: load(ROOT / "contracts" / f"{n}.schema.json") for n in ("local_save", "npc_dialogue_request", "npc_dialogue_response")}
    ok = True
    for n, s in schemas.items():
        jsonschema.Draft202012Validator.check_schema(s)
        print("PASS schema well-formed:", n)
    fx = load(ROOT / "fixtures" / "ai_npc_cases.json")
    ok &= check("fixture dialogue_request", schemas["npc_dialogue_request"], fx["dialogue_request"])
    ok &= check("fixture model_response_proposal", schemas["npc_dialogue_response"], fx["model_response_proposal"])
    if a.save:
        ok &= check("real Godot save " + Path(a.save).name, schemas["local_save"], load(a.save))
    if a.gateway:
        token = post(a.gateway + "/v1/session", {"nonce": "contract-check"})["token"]
        req = dict(fx["dialogue_request"])
        req["context"] = dict(req["context"], known_claim_ids=["CLAIM_CHE_SAID_OLD_TOWER"], locale="zh_CN")
        req["player_text"] = "可以和祈一起去图书馆查记录吗？我会帮你。"
        ok &= check("live gateway request", schemas["npc_dialogue_request"], req)
        res = post(a.gateway + "/v1/npc/dialogue", req, token)
        ok &= check("live gateway response", schemas["npc_dialogue_response"], res)
        print("   speech:", res.get("speech"))
    print("ALL CONTRACT CHECKS PASSED" if ok else "CONTRACT CHECKS FAILED")
    sys.exit(0 if ok else 1)


if __name__ == "__main__":
    main()
