"""Writes build/audio-preview/index.html: every track and sound in the manifest
with a player, its trigger in the game, length, loudness and peak, for a human
listening pass. Opens straight from disk (file://); nothing is uploaded.

usage: python tools/audio/audition.py
"""
import html
import json
import os

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
OUT = os.path.join(ROOT, "build", "audio-preview")

WHEN = {
    "title": "title screen", "dream": "prologue dream", "town": "Rainsleep Town", "forest": "forest",
    "mine": "mine", "archive": "archive", "tower": "tower outside and inside", "boss_1": "Warden phase 1",
    "boss_2": "Warden phase 2", "boss_3": "Warden phase 3", "victory": "Warden defeated (once)",
    "epilogue": "after the resolution", "emotion": "the resolution (once, then epilogue)",
    "forest_combat": "forest, while enemies fight nearby (layered)", "mine_combat": "mine, while fighting (layered)",
    "tower_combat": "tower, while fighting (layered)",
}


def main():
    with open(os.path.join(ROOT, "game", "assets", "audio", "audio_manifest.json"), encoding="utf-8") as f:
        m = json.load(f)
    os.makedirs(OUT, exist_ok=True)

    def src(res):
        return os.path.relpath(os.path.join(ROOT, "game", res[len("res://"):]), OUT).replace("\\", "/")

    rows = []

    def row(group, name, f, note=""):
        rows.append("<tr><td>%s</td><td><code>%s</code></td><td>%s</td><td><audio controls preload=none src=\"%s\"></audio></td>"
                    "<td>%.1f s</td><td>%s</td><td>%s</td></tr>" % (
                        group, html.escape(name), html.escape(note), src(f["path"]), f["seconds"],
                        "" if f["lufs"] is None else "%.1f LUFS" % f["lufs"], "%.1f dBTP" % f["true_peak_dbtp"]))

    for k in sorted(m["music"]):
        row("music", k, m["music"][k], WHEN.get(k, ""))
    for k in sorted(m["ambience"]):
        row("ambience", k, m["ambience"][k], "loop")
    for k in sorted(m["sfx"]):
        for i, f in enumerate(m["sfx"][k]["files"]):
            row("sfx/" + m["sfx"][k]["bus"].lower(), k + ("" if len(m["sfx"][k]["files"]) == 1 else " #%d" % (i + 1)), f)
    page = """<!doctype html><meta charset=utf-8><title>Echoes of Rain audio audition</title>
<style>body{font:14px system-ui;margin:16px;background:#111;color:#ddd}table{border-collapse:collapse}
td{padding:3px 8px;border-bottom:1px solid #333}code{color:#9cf}audio{height:28px}</style>
<h1>Echoes of Rain: procedural audio audition</h1>
<p>%d files, %.1f MB. All synthesised by tools/audio (no samples). Listen with headphones and note anything
too loud, harsh, dull or unclear; the warnings (enemy <code>*_warn</code>, <code>boss_warn_*</code>), <code>parry</code>
and <code>save_fail</code> must be unmistakable.</p>
<table><tr><th>group</th><th>id</th><th>when</th><th>listen</th><th>length</th><th>loudness</th><th>peak</th></tr>
%s</table>""" % (len(rows), m["_about"]["total_bytes"] / 1048576.0, "\n".join(rows))
    with open(os.path.join(OUT, "index.html"), "w", encoding="utf-8") as f:
        f.write(page)
    print(os.path.join(OUT, "index.html"), len(rows))


if __name__ == "__main__":
    main()
