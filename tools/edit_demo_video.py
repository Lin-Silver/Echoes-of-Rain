"""Cuts the demo video from Movie Maker footage with ffmpeg.
Reads an edit list (JSON) of cards and clips, renders each piece at
1920x1080 / 30 fps / H.264 + AAC 48 kHz, joins them and normalises loudness.
Usage: python -I tools/edit_demo_video.py <edit.json> <out.mp4>
Edit list: {"raw_dir": "...", "font": "C:/Windows/Fonts/msyh.ttc",
  "items": [
    {"type": "card", "dur": 5, "bg": ["arrival", 3.0], "music": ["path.ogg", 0], "lines": [["雨界回声", 110, "#f3e7c9"], ...]},
    {"type": "clip", "src": "arrival", "in": 2.0, "out": 9.5, "caption": "...", "sub": "...", "gain": 1.0, "speed": 1.0}
  ]}"""
import json, os, subprocess, sys, tempfile

edit_path, out_path = sys.argv[1], sys.argv[2]
E = json.load(open(edit_path, encoding="utf-8"))
RAW = E["raw_dir"]
FONT = E.get("font", "C:/Windows/Fonts/msyh.ttc")
FONT_ESC = FONT.replace(":", "\\:")
work = os.path.join(os.path.dirname(os.path.abspath(out_path)), "pieces")
os.makedirs(work, exist_ok=True)
FPS = 30
VENC = ["-c:v", "libx264", "-preset", "slow", "-crf", "17", "-pix_fmt", "yuv420p", "-r", str(FPS)]
AENC = ["-c:a", "aac", "-b:a", "192k", "-ar", "48000", "-ac", "2"]


def run(args):
    r = subprocess.run(["ffmpeg", "-v", "error", "-y"] + args, capture_output=True, text=True)
    if r.returncode != 0:
        print(r.stderr[-3000:])
        raise SystemExit("ffmpeg failed")


def textfile(s):
    f = tempfile.NamedTemporaryFile("w", encoding="utf-8", suffix=".txt", delete=False, dir=work)
    f.write(s)
    f.close()
    return f.name.replace("\\", "/").replace(":", "\\:")


def dt(text, size, color, x, y, box=False, alpha_expr=None):
    s = f"drawtext=fontfile='{FONT_ESC}':textfile='{textfile(text)}':fontsize={size}:fontcolor={color}:x={x}:y={y}"
    s += ":shadowcolor=black@0.85:shadowx=2:shadowy=2"
    if box:
        s += ":box=1:boxcolor=0x0b0f16@0.72:boxborderw=22"
    if alpha_expr:
        s += f":alpha='{alpha_expr}'"
    return s


def raw(name):
    return os.path.join(RAW, name + ".avi")


def card(i, it):
    d = float(it["dur"])
    src, t = it["bg"]
    vf = ["crop=1920:860:0:110", f"scale=1920:1080", "boxblur=14:2", f"eq=brightness={it.get('dim', -0.2)}:saturation=0.8", "setsar=1"]
    lines = it["lines"]
    total = sum(int(l[1]) * 1.45 for l in lines)
    y = (1080 - total) / 2
    for n, (text, size, color) in enumerate(lines):
        a = f"if(lt(t,{0.5 + n * 0.35}),0,min(1,(t-{0.5 + n * 0.35})/0.6))"
        vf.append(dt(text, size, color, "(w-text_w)/2", int(y), alpha_expr=a))
        y += int(size) * 1.45
    vf.append(f"fade=in:0:d=0.6,fade=out:st={d - 0.7}:d=0.7")
    music, mstart = it.get("music", [None, 0])
    still = os.path.join(work, f"still_{i}.png")
    run(["-ss", str(t), "-i", raw(src), "-frames:v", "1", still])
    inputs = ["-loop", "1", "-t", str(d), "-i", still]
    if music:
        inputs += ["-ss", str(mstart), "-t", str(d), "-i", music]
        af = f"aresample=48000,afade=in:0:d=0.8,afade=out:st={d - 1.0}:d=1.0,volume={it.get('gain', 0.8)}"
    else:
        inputs += ["-f", "lavfi", "-t", str(d), "-i", "anullsrc=r=48000:cl=stereo"]
        af = "anull"
    o = os.path.join(work, f"p{i:02d}.mp4")
    run(inputs + ["-filter_complex", f"[0:v]{','.join(vf)}[v];[1:a]{af}[a]", "-map", "[v]", "-map", "[a]", "-t", str(d)] + VENC + AENC + [o])
    return o


def clip(i, it):
    a, b = float(it["in"]), float(it["out"])
    sp = float(it.get("speed", 1.0))
    d = (b - a) / sp
    vf = ["scale=1920:1080", "setsar=1"]
    if sp != 1.0:
        vf.insert(0, f"setpts=PTS/{sp}")
    if it.get("caption"):
        vf.append(dt(it["caption"], 40, "#f3e7c9", "(w-text_w)/2", 150, box=True,
                     alpha_expr=f"if(lt(t,0.4),t/0.4,if(gt(t,{d - 0.5}),max(0,({d}-t)/0.5),1))"))
    if it.get("sub"):
        vf.append(dt(it["sub"], 28, "#e0b05a", "(w-text_w)/2", 228, box=True,
                     alpha_expr=f"if(lt(t,0.6),max(0,(t-0.2)/0.4),if(gt(t,{d - 0.5}),max(0,({d}-t)/0.5),1))"))
    fi, fo = float(it.get("fade_in", 0.35)), float(it.get("fade_out", 0.35))
    vf.append(f"fade=in:0:d={fi},fade=out:st={d - fo}:d={fo}")
    af = []
    if sp != 1.0:
        af.append(f"atempo={sp}")
    af += [f"afade=in:0:d={fi}", f"afade=out:st={d - fo}:d={fo}", f"volume={it.get('gain', 1.0)}", "aresample=48000"]
    o = os.path.join(work, f"p{i:02d}.mp4")
    run(["-ss", str(a), "-to", str(b), "-i", raw(it["src"]), "-filter_complex",
         f"[0:v]{','.join(vf)}[v];[0:a]{','.join(af)}[a]", "-map", "[v]", "-map", "[a]"] + VENC + AENC + [o])
    return o


pieces = []
for i, it in enumerate(E["items"]):
    p = card(i, it) if it["type"] == "card" else clip(i, it)
    print("piece", i, it["type"], it.get("src", ""), os.path.basename(p), flush=True)
    pieces.append(p)
lst = os.path.join(work, "list.txt")
with open(lst, "w", encoding="utf-8") as f:
    for p in pieces:
        f.write("file '%s'\n" % p.replace("\\", "/"))
joined = os.path.join(work, "joined.mp4")
run(["-f", "concat", "-safe", "0", "-i", lst, "-c", "copy", joined])
run(["-i", joined, "-c:v", "copy", "-af", "loudnorm=I=-16:TP=-1.5:LRA=11", "-ar", "48000"] + AENC + ["-movflags", "+faststart", out_path])
print("done", out_path)
