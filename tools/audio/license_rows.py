"""Writes the audio section of Asset_License_Register.md from the manifest:
one row per delivered file, with its SHA-256. Re-run after build_all.py.
The section lives between the two marker comments and is replaced whole.

usage: python tools/audio/license_rows.py
"""
import json
import os
import platform
import sys

sys.dont_write_bytecode = True
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
REG = os.path.join(ROOT, "docs", "art", "Asset_License_Register.md")
START = "<!-- audio-rows:start -->"
END = "<!-- audio-rows:end -->"


def main():
    import numpy
    import scipy
    with open(os.path.join(ROOT, "game", "assets", "audio", "audio_manifest.json"), encoding="utf-8") as f:
        m = json.load(f)
    tools = "Python %s · numpy %s · scipy %s · FFmpeg n6.1.1 libvorbis" % (platform.python_version(), numpy.__version__, scipy.__version__)
    rows = []
    n = 0

    def add(path, how, sha, edit="无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG"):
        nonlocal n
        n += 1
        rows.append("| AUD-%03d | `%s` | Claude Code 编写的 `tools/audio/` 合成代码 | %s | %s | %s | P |"
                    % (n, path.replace("res://", "game/"), how, edit, sha if sha.startswith("见") else "`%s`" % sha))

    for k in sorted(m["music"]):
        add(m["music"][k]["path"], "`music.py` 曲目 `%s`（手写和弦进行与旋律）" % k, m["music"][k]["sha256"])
    for k in sorted(m["ambience"]):
        add(m["ambience"][k]["path"], "`ambience.py` 环境声 `%s`" % k, m["ambience"][k]["sha256"])
    for k in sorted(m["sfx"]):
        for f in m["sfx"][k]["files"]:
            add(f["path"], "`sfx.py` 音效 `%s`" % k, f["sha256"])
    add("res://assets/audio/audio_manifest.json", "`build_all.py` 写出的清单（路径、时长、响度、峰值、哈希）", "见 Git 历史（随文件一起变化）",
        "自动生成，不手改")
    section = """%s
## 音频登记 · 2026-11-18

以下 %d 个音频文件全部由本仓库 `tools/audio/` 的代码合成（`build_all.py` 调用 `synth.py`、`sfx.py`、`ambience.py`、`music.py`），代码、旋律与和弦由 Claude Code（AI 编程助手）为本项目编写，属 AI 辅助创作，发布时按活动要求如实披露。**没有使用任何录音、采样、音色库、第三方音乐或音频生成模型；** 声音是代码运行时逐采样计算出来的。每个声音的随机种子取自其 ID 的 CRC32，可重复生成。工具：%s。不模仿任何现有游戏或作品的曲目。

- **P · 项目原创。** 公开展示、随游戏商用、修改及游戏包再分发可由项目权利方授权；音频单独再分发或对第三方开放许可须由项目权利方决定。
- **未做：** 人工试听验收（是否好听、平衡是否合适、预警是否易辨）尚未完成，见 `build/audio-preview/index.html`。

| ID | 文件 | 创作工具 | 生成方式 | 编辑 | SHA-256 | 展示／商用／再分发 |
|---|---|---|---|---|---|---|
%s
%s""" % (START, n - 1, tools, "\n".join(rows), END)
    with open(REG, encoding="utf-8") as f:
        text = f.read()
    if START in text:
        a = text.index(START)
        b = text.index(END) + len(END)
        text = text[:a] + section + text[b:]
    else:
        gate = "## 发版门禁"
        i = text.index(gate)
        text = text[:i] + section + "\n\n" + text[i:]
    with open(REG, "w", encoding="utf-8", newline="\n") as f:
        f.write(text)
    print("rows", n)


if __name__ == "__main__":
    main()
