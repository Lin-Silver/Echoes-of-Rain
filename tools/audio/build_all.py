"""Renders every procedural sound for 《雨界回声》 and writes the manifest.

usage: python tools/audio/build_all.py [--only id,id] [--group sfx|ambience|music]

Work files (WAV) go to build/audio-work/ (ignored); deliverables (OGG) go to
game/assets/audio/{music,ambience,sfx}/ with game/assets/audio/audio_manifest.json.
Deterministic: each sound is seeded from the CRC32 of its id.
Loudness: music about -16 LUFS integrated, ambience about -24 LUFS, every
file at most -1 dBTP; checked after encoding and recorded in the manifest.
"""
import argparse
import sys
sys.dont_write_bytecode = True  # no __pycache__ in the repository
import hashlib
import json
import os
import sys
import zlib
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import synth  # noqa: E402
from synth import SR, write_wav, encode_ogg, measure_lufs, n_of  # noqa: E402

ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
WORK = os.path.join(ROOT, "build", "audio-work")
OUT = os.path.join(ROOT, "game", "assets", "audio")
MANIFEST = os.path.join(OUT, "audio_manifest.json")
FFMPEG_DEFAULT = "/d/Environment/ffmpeg-msvc/bin/ffmpeg"
if "FFMPEG" not in os.environ and os.path.exists(FFMPEG_DEFAULT.replace("/d/", "D:/")):
    synth.FFMPEG = FFMPEG_DEFAULT.replace("/d/", "D:/")

Q = {"music": 1, "ambience": 0, "sfx": 3}
TARGET = {"music": -16.0, "ambience": -24.0}
CEILING = 10 ** (-2.0 / 20)   # sample ceiling before encoding; the codec may add a little


def seed_of(sid):
    return np.random.default_rng(zlib.crc32(sid.encode("utf-8")))


def limit(x, ceiling=CEILING, knee=0.8):
    """Soft limiter: untouched below knee*ceiling, tanh-shaped above, never past ceiling."""
    th = knee * ceiling
    a = np.abs(x)
    over = a > th
    y = x.copy()
    y[over] = np.sign(x[over]) * (th + (ceiling - th) * np.tanh((a[over] - th) / (ceiling - th)))
    return y


def sha(path):
    h = hashlib.sha256()
    with open(path, "rb") as f:
        h.update(f.read())
    return h.hexdigest()


def res_path(path):
    return "res://" + os.path.relpath(path, os.path.join(ROOT, "game")).replace("\\", "/")


def loud_gain(x, target, name):
    tmp = os.path.join(WORK, "_measure_" + name + ".wav")
    write_wav(tmp, np.clip(x / (np.max(np.abs(x)) + 1e-9) * 0.5, -1, 1))
    i, _ = measure_lufs(tmp)
    os.remove(tmp)
    scale = 0.5 / (np.max(np.abs(x)) + 1e-9)
    return scale * 10 ** ((target - i) / 20)


def finish(group, name, x, quality):
    wav = os.path.join(WORK, group, name + ".wav")
    ogg = os.path.join(OUT, group, name + ".ogg")
    write_wav(wav, x)
    encode_ogg(wav, ogg, quality=quality)
    i, tp = measure_lufs(ogg)
    return {"path": res_path(ogg), "seconds": round(len(x) / SR, 3), "lufs": i, "true_peak_dbtp": tp,
            "bytes": os.path.getsize(ogg), "sha256": sha(ogg)}


def build_sfx(only):
    import sfx
    out = {}
    for sid, (fn, variants, peak, bus) in sfx.SFX.items():
        if only and sid not in only:
            continue
        rng = seed_of(sid)
        files = []
        for v in range(variants):
            x = np.asarray(fn(rng, v), dtype=float)
            x = synth.fade(x, 0.001, 0.01)
            x = x / (np.max(np.abs(x)) + 1e-12) * 10 ** (min(peak, -2.0) / 20)
            name = sid if variants == 1 else "%s_%d" % (sid, v + 1)
            files.append(finish("sfx", name, x, Q["sfx"]))
        out[sid] = {"bus": bus, "files": files}
        print("sfx", sid, len(files))
    return out


def build_ambience(only):
    import ambience
    out = {}
    for aid in ambience.AMB:
        if only and aid not in only:
            continue
        rng = seed_of(aid)
        x = ambience.render(aid, rng)
        x = limit(x * loud_gain(x, TARGET["ambience"], aid))
        out[aid] = finish("ambience", aid, x, Q["ambience"])
        out[aid]["loop"] = True
        print("ambience", aid, out[aid]["lufs"])
    return out


def build_music(only):
    import music
    out = {}
    gains = {}
    order = sorted(music.MUSIC, key=lambda k: music.MUSIC[k]["layer_of"] is not None)
    for tid in order:
        meta = music.MUSIC[tid]
        base = meta["layer_of"]
        if only and tid not in only and (base is None or base not in only):
            continue
        rng = seed_of(tid)
        x = meta["fn"](rng)
        if base is None:
            g = loud_gain(x, TARGET["music"], tid)
            gains[tid] = g
        else:
            # The combat layer keeps the balance against its exploration track,
            # a little under it, so the sum stays near the music target.
            if base not in gains:
                raise SystemExit("build %s together with %s" % (tid, base))
            g = gains[base] * 0.85
        x = limit(x * g)
        out[tid] = finish("music", tid, x, Q["music"])
        out[tid]["loop"] = meta["loop"]
        if base:
            out[tid]["layer_of"] = base
            out[base]["combat_layer"] = tid
        print("music", tid, out[tid]["seconds"], out[tid]["lufs"], out[tid]["bytes"])
    return out


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--only", default="")
    ap.add_argument("--group", default="")
    a = ap.parse_args()
    only = set(filter(None, a.only.split(",")))
    manifest = {}
    if os.path.exists(MANIFEST):
        with open(MANIFEST, encoding="utf-8") as f:
            manifest = json.load(f)
    manifest.setdefault("music", {})
    manifest.setdefault("ambience", {})
    manifest.setdefault("sfx", {})
    if a.group in ("", "sfx"):
        manifest["sfx"].update(build_sfx(only))
    if a.group in ("", "ambience"):
        manifest["ambience"].update(build_ambience(only))
    if a.group in ("", "music"):
        manifest["music"].update(build_music(only))
    manifest["_about"] = {
        "version": 1,
        "author": "Echoes of Rain project (procedural, own work)",
        "generator": "tools/audio/build_all.py (synth.py, sfx.py, ambience.py, music.py)",
        "samples_used": "none: every sound is synthesised from oscillators and noise in code",
        "encoder": "ffmpeg libvorbis",
        "targets": {"music_lufs": TARGET["music"], "ambience_lufs": TARGET["ambience"], "true_peak_max_dbtp": -1.0},
    }
    total = sum(f["bytes"] for g in ("music", "ambience") for f in manifest[g].values()) + \
        sum(f["bytes"] for s in manifest["sfx"].values() for f in s["files"])
    manifest["_about"]["total_bytes"] = total
    with open(MANIFEST, "w", encoding="utf-8", newline="\n") as f:
        json.dump(manifest, f, ensure_ascii=False, indent=1, sort_keys=True)
        f.write("\n")
    print("TOTAL", total)


if __name__ == "__main__":
    main()
