"""Original trailer score for the 《雨界回声》 PV (own work, synthesised).
100 BPM, 4/4, one bar = 2.4 s, D minor. Sections follow docs/contest/Trailer_Design_zh.md:
  intro 1-6 | world 7-14 | characters 15-22 | AI 23-28 | drop 29-36 | breath 37-40 | logo 41-44
Writes build/trailer/score.wav (stereo, 44.1 kHz) and build/trailer/beats.json.
Usage: python -I tools/trailer/score.py   (run from the project root)"""
import json, os, sys
import numpy as np
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "audio"))
import synth as S

BPM = 100
BEAT = 60.0 / BPM
BAR = BEAT * 4
TOTAL = 44 * BAR + 3.0
SR = S.SR
rng = np.random.default_rng(23)
N = int(TOTAL * SR) + SR
dry = np.zeros((N, 2))
wet = np.zeros((N, 2))   # sent to the hall reverb


def hz(m):
    return 440.0 * 2 ** ((m - 69) / 12)


def t_of(bar, beat=0.0):
    """bar is 1-based; beat 0-based within the bar."""
    return (bar - 1) * BAR + beat * BEAT


def put(x, at_sec, gain=1.0, p=0.0, send=0.0):
    i = int(at_sec * SR)
    st = S.pan(x * gain, p) if x.ndim == 1 else x * gain
    S.place(dry, st, i)
    if send > 0:
        S.place(wet, st * send, i)


# chord roots / tones per bar of the i-VI-III-VII loop
PROG = [("Dm", 38, [62, 65, 69]), ("Bb", 46, [62, 65, 70]), ("F", 41, [60, 65, 69]), ("C", 48, [60, 64, 67])]


def chord_of(bar):
    return PROG[(bar - 1) % 4]


def bell(m, at, gain=0.5, tau=2.6, p=0.0, low=True):
    x = S.fm_bell(hz(m), tau * 2.2, ratio=1.4, index=2.6, tau=tau)
    put(x, at, gain, p, send=0.6)
    if low:  # the tower's weight under every toll
        put(S.sine(hz(m - 24), 2.5) * S.exp_decay(S.n_of(2.5), 0.9), at, gain * 0.7, 0.0, send=0.2)


def piano(m, at, dur=1.6, vel=0.7, p=0.0, gain=0.55):
    put(S.soft_piano(hz(m), dur, rng, vel), at, gain, p, send=0.45)


def riser(start, end, gain=0.25):
    d = end - start
    n = S.n_of(d)
    noise = S.sweep_lp(rng.standard_normal(n), 300, 9000)
    env = np.linspace(0, 1, n) ** 2.2
    tone = S.saw(hz(50), d) * 0
    t = np.arange(n) / SR
    tone = np.sin(2 * np.pi * np.cumsum(np.geomspace(hz(50), hz(74), n)) / SR) * 0.4
    put((noise * 0.6 + tone) * env, start, gain, 0.0, send=0.5)


def hit(at, gain=0.9):
    """Cinematic impact: taiko + sub boom + noise crack."""
    put(S.taiko(rng, 1.2, 70), at, gain, 0.0, send=0.35)
    n = S.n_of(1.6)
    sub = np.sin(S.phase_of(np.geomspace(90, 32, n), n)) * S.exp_decay(n, 0.5)
    put(sub, at, gain * 0.9)
    crack = S.bp(rng.standard_normal(S.n_of(0.5)), 1500, 9000) * S.exp_decay(S.n_of(0.5), 0.09)
    put(crack, at, gain * 0.35, 0.0, send=0.5)


def crash(at, gain=0.25):
    n = S.n_of(2.0)
    put(S.hp(rng.standard_normal(n), 5000) * S.exp_decay(n, 0.55), at, gain, 0.0, send=0.4)


# --- rain bed (all through, ducked in the drop) ------------------------------------
rain_n = int(TOTAL * SR)
rain = S.bp(S.pink(rain_n, rng), 500, 7000) * 0.10
drops = np.zeros(rain_n)
idx = rng.integers(0, rain_n - 200, 5000)
for i in idx:
    drops[i:i + 60] += S.hp(rng.standard_normal(60), 3000) * rng.uniform(0.05, 0.2)
rain = rain + drops * 0.5
renv = np.ones(rain_n)
def seg(a, b, v):
    renv[int(a * SR):int(b * SR)] = v
seg(t_of(15), t_of(23), 0.55)
seg(t_of(23), t_of(29), 0.4)
seg(t_of(29), t_of(37), 0.08)
seg(t_of(37), t_of(41), 1.0)
seg(t_of(41), TOTAL, 0.6)
renv = S.lp(renv, 2)  # smooth the steps
renv[:int(2.0 * SR)] *= np.linspace(0, 1, int(2.0 * SR))
put(np.stack([rain * renv, np.roll(rain, 913) * renv], axis=1), 0.0, 0.9)

# --- 1-6 intro: drone, three tolls, sparse piano -----------------------------------
put(S.pad([hz(38), hz(45), hz(50)], 6 * BAR, rng, attack=3.0, release=2.5, cutoff=700), 0.0, 0.35, 0.0, send=0.3)
for at, m in [(t_of(1, 1), 62), (t_of(3), 62), (t_of(5), 69)]:
    bell(m, at, 0.55)
for bar, beat, m in [(2, 2, 69), (3, 3, 65), (4, 2, 64), (4, 3.5, 62), (6, 0, 65), (6, 2, 64)]:
    piano(m, t_of(bar, beat), 2.4, 0.55, -0.2)
riser(t_of(6, 2), t_of(7), 0.18)

# --- 7-14 world: piano arpeggio, strings, light hats --------------------------------
bell(74, t_of(7), 0.35, low=True)
hit(t_of(7), 0.45)
for bar in range(7, 15):
    name, root, tones = chord_of(bar)
    arp = [tones[0], tones[1], tones[2], tones[0] + 12, tones[2], tones[1], tones[2], tones[0] + 12]
    for k, m in enumerate(arp):
        piano(m, t_of(bar, k * 0.5), 1.2, 0.42 + 0.08 * (k == 0), p=(-0.3 if k % 2 else 0.3), gain=0.5)
    put(S.bass(hz(root - 12 + 12), BAR * 0.95), t_of(bar), 0.32)
    if bar >= 9:
        put(S.strings([hz(t - 12) for t in tones], BAR * 1.05, rng, attack=0.6, release=0.6), t_of(bar), 0.32, 0.0, send=0.4)
    if bar >= 11:
        for k in range(8):
            put(S.hat(rng), t_of(bar, k * 0.5), 0.10 if k % 2 else 0.16, 0.3)
riser(t_of(14, 2), t_of(15), 0.2)

# --- 15-22 characters: pluck ostinato, kick, bell on every card ---------------------
for bar in range(15, 23):
    name, root, tones = chord_of(bar)
    bell(74 if bar % 2 else 81, t_of(bar), 0.28, tau=1.6, p=(0.35 if bar % 2 else -0.35), low=False)
    crash(t_of(bar), 0.12)
    for k in range(8):
        m = [tones[0], tones[2], tones[1] + 12, tones[2]][k % 4] + 12
        put(S.pluck(hz(m), 0.5, rng, decay=0.994, bright=0.6), t_of(bar, k * 0.5), 0.22, (-0.4 if k % 2 else 0.4), send=0.3)
    for k in (0, 2):
        put(S.kick(rng), t_of(bar, k), 0.55)
    for k in (1, 3):
        put(S.tick(rng, 1800), t_of(bar, k), 0.25, 0.2, send=0.2)
    for k in range(8):
        put(S.hat(rng), t_of(bar, k * 0.5), 0.12, -0.3)
    put(S.bass(hz(root), BAR * 0.95, 500), t_of(bar), 0.42)
    put(S.strings([hz(t) for t in tones], BAR * 1.05, rng, attack=0.3, release=0.5), t_of(bar), 0.26, 0.0, send=0.35)
riser(t_of(22, 2), t_of(23), 0.22)

# --- 23-28 AI: pulse, clock ticks, tremolo, build -----------------------------------
for bar in range(23, 29):
    name, root, tones = chord_of(bar if bar < 27 else 23 + (bar - 27) * 2)
    for k in range(8):
        put(S.bass(hz(root), BEAT * 0.45, 900), t_of(bar, k * 0.5), 0.45)
        put(S.tick(rng, 3200 if k % 2 else 2400), t_of(bar, k * 0.5), 0.16, (0.25 if k % 2 else -0.25), send=0.25)
    tr = S.strings([hz(t) for t in tones], BAR * 1.02, rng, attack=0.2, release=0.3)
    tr *= 0.6 + 0.4 * np.sign(np.sin(2 * np.pi * 7.5 * np.arange(len(tr)) / SR))
    put(tr, t_of(bar), 0.24, 0.0, send=0.35)
    if bar >= 25:
        for k in range(4):
            put(S.taiko(rng, 0.6, 85), t_of(bar, k), 0.35 + 0.08 * (bar - 25))
for k in range(16):  # bar 28: 16th-note drum roll swelling
    put(S.taiko(rng, 0.35, 110), t_of(28, k * 0.25), 0.18 + 0.03 * k)
riser(t_of(27), t_of(28, 3.4), 0.32)
# a breath of silence before the drop: everything above already stops by 28:3.4

# --- 29-36 drop: taiko, drums, staccato strings, stabs -------------------------------
for bar in range(29, 37):
    name, root, tones = chord_of(bar)
    hit(t_of(bar), 1.3 if bar in (29, 33) else 0.9)
    crash(t_of(bar), 0.28)
    for k in (0, 2):
        put(S.kick(rng, 0.4, 120, 45), t_of(bar, k), 1.3)
    for k in (1, 3):
        put(S.snare(rng), t_of(bar, k), 0.85, 0.0, send=0.25)
    sub = 0.25 if bar >= 33 else 0.5
    k = 0.0
    while k < 4:
        put(S.hat(rng), t_of(bar, k), 0.13, 0.35)
        k += sub
    for k in range(8):
        put(S.bass(hz(root - 12), BEAT * 0.42, 700), t_of(bar, k * 0.5), 1.0)
        st = S.strings([hz(t + 12) for t in tones], BEAT * 0.35, rng, attack=0.01, release=0.08, cutoff=5000)
        put(st, t_of(bar, k * 0.5), 0.5, (0.3 if k % 2 else -0.3), send=0.2)
    stab = S.pad([hz(t) for t in tones] + [hz(tones[0] - 12)], BEAT * 1.5, rng, attack=0.01, release=0.4, cutoff=2600)
    put(stab, t_of(bar), 1.0, 0.0, send=0.3)
    if bar >= 35:
        for k in range(16):
            put(S.snare(rng, 0.12), t_of(bar, k * 0.25), 0.12 + 0.012 * k + 0.1 * (bar - 35))
hit(t_of(37), 1.0)  # the last blow; then silence
crash(t_of(37), 0.45)

# --- 37-40 breath: one great toll, piano motif ---------------------------------------
bell(62, t_of(37, 1.5), 0.75, tau=4.0)
for bar, beat, m in [(38, 0, 69), (38, 2, 65), (39, 0, 64), (39, 2, 62), (40, 0, 65), (40, 2, 69)]:
    piano(m, t_of(bar, beat), 2.6, 0.5, 0.0, 0.6)
put(S.pad([hz(50), hz(57)], 4 * BAR, rng, attack=2.5, release=2.0, cutoff=600), t_of(37, 2), 0.3, 0.0, send=0.3)
riser(t_of(40, 2), t_of(41), 0.2)

# --- 41-44 logo: full swell, rising motif, final D major -----------------------------
logo = [("Dm", [50, 57, 62, 65, 69]), ("Bb", [46, 58, 62, 65, 70]), ("F", [41, 57, 60, 65, 69]), ("D", [38, 50, 57, 62, 66, 69])]
for i, (name, notes) in enumerate(logo):
    dur = BAR * (1.05 if i < 3 else 2.2)
    put(S.strings([hz(m) for m in notes], dur, rng, attack=0.35, release=1.8 if i == 3 else 0.5), t_of(41 + i), 0.9, 0.0, send=0.45)
    put(S.pad([hz(m) for m in notes[:3]], dur, rng, attack=0.3, release=1.8, cutoff=1600), t_of(41 + i), 0.7, 0.0, send=0.3)
    put(S.taiko(rng, 1.0, 60), t_of(41 + i), 0.35)
for k, m in enumerate([62, 65, 69, 74]):
    piano(m, t_of(41 + k), 2.4, 0.6, 0.0, 0.6)
bell(62, t_of(41), 0.5)
put(S.strings([hz(74), hz(81)], 3 * BAR, rng, attack=1.6, release=1.2, cutoff=4200), t_of(42), 0.75, 0.0, send=0.5)
for k in range(16):  # timpani-like roll into the final chord
    put(S.taiko(rng, 0.4, 72), t_of(43, k * 0.25), 0.12 + 0.025 * k)
bell(74, t_of(44), 0.6, tau=4.5)
hit(t_of(41), 0.5)

# --- space and master ------------------------------------------------------------------
ir = S.make_ir(rng, seconds=3.0, damp=5200)
hall = S.reverb(wet, ir, wet=1.0)[:N]
mix = dry + hall * 0.55
mix = mix[: int(TOTAL * SR)]
# a real gap of silence right before the drop (rain stays, barely)
g0, g1 = int(t_of(28, 3.35) * SR), int(t_of(29) * SR)
gate = np.ones(len(mix))
gate[g0:g1] = 0.03
ramp = int(0.03 * SR)
gate[g0 - ramp:g0] = np.linspace(1, 0.03, ramp)
mix *= gate[:, None]
mix = S.soft_clip(S.normalize(mix, -1.0) * 1.15, 1.2)
mix = S.normalize(mix, -1.0)
out = os.path.join("build", "trailer")
os.makedirs(out, exist_ok=True)
S.write_wav(os.path.join(out, "score.wav"), mix)
json.dump({"bpm": BPM, "beat": BEAT, "bar": BAR, "total": TOTAL}, open(os.path.join(out, "beats.json"), "w"))
print("score", TOTAL, "s")
