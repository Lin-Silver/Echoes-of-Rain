"""Sound effects for 《雨界回声》, all synthesised (own work, see synth.py).

Each entry: id -> (function(rng, variant) -> mono float array, variants, peak_db).
peak_db bakes the relative balance into the files (footsteps quiet, the parry
and the save-failure warning loud and clear); no file peaks above -2 dBFS
before encoding so the encoded files stay under -1 dBTP.
"""
import numpy as np
from synth import (SR, n_of, sine, tri, square, white, pink, lp, hp, bp, exp_decay, adsr, fade,
                   fm_bell, pluck, midi_hz, phase_of, sweep_lp, soft_clip, make_ir, reverb, kick)

SFX = {}


def sfx(sid, variants=1, peak=-6.0, bus="SFX"):
    def deco(fn):
        SFX[sid] = (fn, variants, peak, bus)
        return fn
    return deco


# --- building blocks ------------------------------------------------------------

def noise(rng, dur):
    return rng.standard_normal(n_of(dur))


def whoosh(rng, dur, f0, f1, q=0.6, tau=None, shape="hump"):
    """Band-passed noise whose centre glides f0 -> f1: swings, dodges, wind."""
    n = n_of(dur)
    x = rng.standard_normal(n)
    out = np.zeros(n)
    steps = 24
    edges = np.linspace(0, n, steps + 1).astype(int)
    for i in range(steps):
        f = f0 * (f1 / f0) ** (i / (steps - 1))
        seg = bp(x[max(0, edges[i] - 1024):edges[i + 1]], f * (1 - q / 2), f * (1 + q / 2))
        out[edges[i]:edges[i + 1]] = seg[-(edges[i + 1] - edges[i]):]
    t = np.linspace(0, 1, n)
    env = np.sin(np.pi * t) ** 1.5 if shape == "hump" else np.exp(-t * 5)
    return out * env


def thud(rng, f=90, dur=0.25, tau=0.07, noise_amt=0.4, cutoff=900):
    n = n_of(dur)
    t = np.arange(n) / SR
    fr = f * (1 + 0.8 * np.exp(-t / 0.02))
    body = np.sin(phase_of(fr, n)) * exp_decay(n, tau)
    nz = lp(rng.standard_normal(n), cutoff) * exp_decay(n, tau * 0.5) * noise_amt
    return body + nz


def clang(rng, f=520, dur=0.6, tau=0.25, ratios=(1.0, 2.76, 5.40, 8.93), bright=1.0):
    n = n_of(dur)
    out = np.zeros(n)
    for k, r in enumerate(ratios):
        out += np.sin(phase_of(f * r * (1 + rng.uniform(-0.004, 0.004)), n)) * exp_decay(n, tau / (1 + k * 0.6)) / (1 + k * 0.5)
    hit = hp(rng.standard_normal(n_of(0.01)), 2000) * 0.6 * bright
    out[:len(hit)] += hit
    return out


def crackle(rng, dur, density=120, lo=1500, hi=7000, tau=0.004):
    n = n_of(dur)
    out = np.zeros(n)
    count = int(density * dur)
    for _ in range(count):
        at = rng.integers(0, max(1, n - 400))
        k = n_of(rng.uniform(0.002, 0.008))
        out[at:at + k] += rng.standard_normal(k) * exp_decay(k, tau) * rng.uniform(0.3, 1.0)
    return bp(out, lo, hi)


def chime(rng, notes, dur=0.8, gap=0.0, tau=0.5, ratio=3.5, index=1.2):
    n = n_of(dur + gap * len(notes))
    out = np.zeros(n)
    for i, m in enumerate(notes):
        b = fm_bell(float(midi_hz(m)), dur, ratio=ratio, index=index, tau=tau)
        at = n_of(gap * i)
        out[at:at + len(b)] += b[:n - at]
    return out


def zap(rng, dur, f0=900, f1=200, buzz=60):
    n = n_of(dur)
    t = np.arange(n) / SR
    f = f0 * (f1 / f0) ** (t / dur)
    car = square(f, dur, harmonics=10)
    am = 0.6 + 0.4 * np.sign(np.sin(2 * np.pi * buzz * t))
    nz = hp(rng.standard_normal(n), 3000) * 0.4
    return (car * 0.5 + nz) * am * exp_decay(n, dur * 0.4)


def rumble(rng, dur, cutoff=140, tau=None):
    n = n_of(dur)
    x = lp(rng.standard_normal(n), cutoff, 4) * 4
    env = adsr(n, 0.05, 0.1, 0.8, dur * 0.5) if tau is None else exp_decay(n, tau)
    return x * env


def tone(f, dur, a=0.002, r=0.05, kind="sine"):
    n = n_of(dur)
    w = {"sine": sine, "tri": tri}[kind](f, dur)
    return w * adsr(n, a, 0.01, 1.0, r)


def seq(*parts):
    """Concatenate with overlap: parts are (offset_seconds, array)."""
    end = max(n_of(o) + len(x) for o, x in parts)
    out = np.zeros(end)
    for o, x in parts:
        out[n_of(o):n_of(o) + len(x)] += x
    return out


def glide(f0, f1, dur, kind="sine"):
    n = n_of(dur)
    f = np.geomspace(f0, f1, n)
    ph = phase_of(f, n)
    return np.sin(ph) if kind == "sine" else (2 / np.pi) * np.arcsin(np.sin(ph))


ROOM = None


def roomy(x, wet=0.18, seconds=0.6, rng=None):
    global ROOM
    if ROOM is None:
        ROOM = make_ir(np.random.default_rng(7), seconds=seconds, damp=5000)
    y = reverb(x, ROOM, wet)
    return y.mean(axis=1)


# --- footsteps -------------------------------------------------------------------

@sfx("step_stone", 4, -16)
def _(rng, v):
    n = n_of(0.12)
    click = bp(noise(rng, 0.12), 1200 + 300 * v, 5000) * exp_decay(n, 0.012)
    heel = thud(rng, 140 + 10 * v, 0.12, 0.02, 0.6, 1500) * 0.5
    wet = bp(noise(rng, 0.12), 2500, 8000) * exp_decay(n, 0.03) * 0.25
    return click + heel + wet


@sfx("step_dirt", 4, -17)
def _(rng, v):
    n = n_of(0.18)
    squelch = lp(noise(rng, 0.18), 700 + 80 * v) * exp_decay(n, 0.045) * 1.4
    suck = bp(noise(rng, 0.18), 300, 1200) * adsr(n, 0.03, 0.05, 0.3, 0.08) * 0.5
    return squelch + suck + thud(rng, 90, 0.18, 0.03, 0.2, 600) * 0.4


@sfx("step_rock", 4, -16)
def _(rng, v):
    gravel = crackle(rng, 0.16, density=260, lo=1200, hi=6000) * 2.0
    n = len(gravel)
    return gravel * adsr(n, 0.002, 0.04, 0.5, 0.1) + thud(rng, 120, 0.16, 0.02, 0.4, 1200) * 0.5


@sfx("step_metal", 4, -17)
def _(rng, v):
    ring = clang(rng, 900 + 70 * v, 0.22, 0.05, ratios=(1.0, 2.41, 3.93), bright=0.5) * 0.5
    return ring + thud(rng, 160, 0.22, 0.02, 0.5, 2000) * 0.6


# --- player body ---------------------------------------------------------------------

@sfx("jump", 2, -12)
def _(rng, v):
    return seq((0, whoosh(rng, 0.2, 400, 1600 + 200 * v, 0.8)), (0, thud(rng, 120, 0.1, 0.02, 0.5, 1200) * 0.5))


@sfx("land", 2, -11)
def _(rng, v):
    return thud(rng, 70 + 8 * v, 0.25, 0.05, 0.8, 900) + bp(noise(rng, 0.25), 800, 4000) * exp_decay(n_of(0.25), 0.03) * 0.3


@sfx("dodge", 2, -10)
def _(rng, v):
    return whoosh(rng, 0.28, 2400, 500 + 50 * v, 0.9) * 1.2 + whoosh(rng, 0.28, 900, 300, 0.5) * 0.5


@sfx("hurt", 2, -5)
def _(rng, v):
    body = thud(rng, 110 + 10 * v, 0.3, 0.06, 0.9, 1400)
    sting = glide(700, 380, 0.22, "tri") * exp_decay(n_of(0.22), 0.08) * 0.35
    return seq((0, body), (0.0, sting))


@sfx("death", 1, -4)
def _(rng, v):
    body = thud(rng, 60, 1.2, 0.3, 1.0, 600)
    fall = glide(440, 110, 1.6, "tri") * adsr(n_of(1.6), 0.02, 0.2, 0.5, 1.2) * 0.4
    return roomy(seq((0, body), (0.05, lp(fall, 1500))), 0.3)


@sfx("swing_1", 2, -9)
def _(rng, v):
    return whoosh(rng, 0.18, 900, 3500 + 300 * v, 0.7)


@sfx("swing_2", 2, -9)
def _(rng, v):
    return whoosh(rng, 0.18, 3200 + 200 * v, 800, 0.7)


@sfx("swing_3", 2, -7)
def _(rng, v):
    return whoosh(rng, 0.3, 600, 2800, 0.9) * 1.2 + thud(rng, 80, 0.3, 0.05, 0.2) * 0.3


# --- impacts ------------------------------------------------------------------------

@sfx("hit_flesh", 3, -6)
def _(rng, v):
    return thud(rng, 95 + 12 * v, 0.2, 0.05, 1.0, 1800) + bp(noise(rng, 0.2), 1500, 5000) * exp_decay(n_of(0.2), 0.015) * 0.5


@sfx("hit_wood", 3, -6)
def _(rng, v):
    knock = clang(rng, 300 + 25 * v, 0.25, 0.05, ratios=(1.0, 2.2, 3.7), bright=0.3)
    return knock * 0.6 + thud(rng, 120, 0.25, 0.04, 0.6, 2200)


@sfx("hit_stone", 3, -6)
def _(rng, v):
    return thud(rng, 130, 0.3, 0.04, 0.5, 2500) + crackle(rng, 0.3, 180, 1500, 6000) * exp_decay(n_of(0.3), 0.08) * 2.0


@sfx("hit_metal", 3, -6)
def _(rng, v):
    return clang(rng, 700 + 60 * v, 0.45, 0.15) * 0.7 + thud(rng, 150, 0.45, 0.03, 0.6, 3000) * 0.6


@sfx("hit_crystal", 3, -7)
def _(rng, v):
    return seq((0, chime(rng, [88 + v, 95 + v], 0.4, 0.0, 0.12, ratio=2.9, index=2.0) * 0.6), (0, crackle(rng, 0.2, 200, 3000, 9000)))


@sfx("hit_spirit", 3, -7)
def _(rng, v):
    n = n_of(0.45)
    shimmer = (sine(1320 + 80 * v, 0.45) + sine(1985 + 60 * v, 0.45)) * exp_decay(n, 0.15) * 0.3
    return shimmer + whoosh(rng, 0.45, 3000, 600, 0.8, shape="decay") * 0.8 + thud(rng, 100, 0.45, 0.04, 0.3) * 0.4


@sfx("block", 2, -5)
def _(rng, v):
    return clang(rng, 420 + 40 * v, 0.35, 0.08, ratios=(1.0, 2.3, 4.1), bright=0.8) * 0.8 + thud(rng, 100, 0.35, 0.04, 0.9, 1800)


@sfx("parry", 1, -2)
def _(rng, v):
    # Must be unmistakable: a bright two-partial "ting", a quick upward chime
    # and a short reverse swell, distinct from the dull block.
    ring = clang(rng, 1568, 1.0, 0.45, ratios=(1.0, 2.0, 3.01, 4.2), bright=1.2)
    up = chime(rng, [91, 98], 0.6, 0.05, 0.25, ratio=2.0, index=0.8) * 0.5
    return roomy(seq((0, ring), (0.0, up), (0, thud(rng, 140, 0.2, 0.03, 0.6, 3000) * 0.6)), 0.22)


@sfx("guard_up", 1, -14)
def _(rng, v):
    return seq((0, clang(rng, 1100, 0.15, 0.03, ratios=(1.0, 2.6), bright=0.4) * 0.4), (0, whoosh(rng, 0.12, 1500, 900, 0.6) * 0.6))


@sfx("enemy_stagger", 1, -8)
def _(rng, v):
    n = n_of(0.7)
    wob = sine(880 * (1 + 0.06 * np.sin(2 * np.pi * 7 * np.arange(n) / SR)), 0.7) * exp_decay(n, 0.3) * 0.5
    return seq((0, wob), (0, chime(rng, [84, 79], 0.5, 0.12, 0.2) * 0.4))


# --- warrior skills ---------------------------------------------------------------------

@sfx("w_dash", 1, -6)
def _(rng, v):
    return seq((0, whoosh(rng, 0.3, 500, 3000, 1.0) * 1.3), (0.0, thud(rng, 80, 0.2, 0.04, 0.6)))


@sfx("w_heavy", 1, -4)
def _(rng, v):
    wind = whoosh(rng, 0.35, 300, 1500, 0.8)
    boom = thud(rng, 55, 0.6, 0.18, 1.0, 700)
    return seq((0, wind), (0.25, boom), (0.25, crackle(rng, 0.3, 150, 800, 4000)))


@sfx("w_spin", 1, -6)
def _(rng, v):
    n = n_of(0.6)
    w = whoosh(rng, 0.6, 700, 2400, 1.0, shape="hump")
    return w * (0.6 + 0.4 * np.sin(2 * np.pi * 9 * np.arange(n) / SR))


@sfx("w_multi", 1, -6)
def _(rng, v):
    return seq((0, whoosh(rng, 0.14, 900, 3600, 0.7)), (0.14, whoosh(rng, 0.14, 3400, 900, 0.7)),
               (0.3, whoosh(rng, 0.22, 600, 3000, 0.9) * 1.3))


@sfx("w_counter", 1, -4)
def _(rng, v):
    return seq((0, chime(rng, [96], 0.3, 0, 0.1, 2.0, 0.6) * 0.5), (0.04, whoosh(rng, 0.25, 800, 4000, 1.0) * 1.3),
               (0.2, thud(rng, 70, 0.3, 0.08)))


@sfx("w_ult", 1, -3)
def _(rng, v):
    n = n_of(1.6)
    rise = glide(110, 440, 1.6, "tri") * adsr(n, 0.4, 0.2, 0.8, 0.5) * 0.3
    spin = whoosh(rng, 1.6, 500, 2200, 1.0) * (0.6 + 0.4 * np.sin(2 * np.pi * 11 * np.arange(n) / SR))
    return roomy(seq((0, lp(rise, 2000)), (0, spin), (1.3, thud(rng, 50, 0.8, 0.25, 1.0, 600))), 0.25)


@sfx("skill_refused", 1, -14, "UI")
def _(rng, v):
    return seq((0, tone(330, 0.08, r=0.03, kind="tri")), (0.09, tone(247, 0.12, r=0.06, kind="tri")))


# --- mage --------------------------------------------------------------------------------

@sfx("cast_charge", 1, -14)
def _(rng, v):
    # 1.0 s seamless loop while charging (period-aligned partials, 4 Hz shimmer).
    n = n_of(1.0)
    t = np.arange(n) / SR
    x = (np.sin(2 * np.pi * 220 * t) + 0.5 * np.sin(2 * np.pi * 330 * t) + 0.3 * np.sin(2 * np.pi * 660 * t)) \
        * (0.7 + 0.3 * np.sin(2 * np.pi * 4 * t))
    return x


@sfx("cast_bolt", 2, -10)
def _(rng, v):
    return seq((0, whoosh(rng, 0.2, 1500, 4000 + 300 * v, 0.7)), (0, chime(rng, [93 + v], 0.25, 0, 0.06, 2.0, 0.8) * 0.5))


@sfx("cast_charged", 1, -6)
def _(rng, v):
    return seq((0, whoosh(rng, 0.35, 800, 5000, 0.9) * 1.2), (0, chime(rng, [86, 93], 0.4, 0.03, 0.12, 2.0, 1.0) * 0.6),
               (0, thud(rng, 120, 0.25, 0.05, 0.4, 3000) * 0.5))


@sfx("charge_full", 1, -8)
def _(rng, v):
    return chime(rng, [86, 93], 0.6, 0.07, 0.25, 2.0, 0.8)


@sfx("fire_cast", 2, -7)
def _(rng, v):
    whomp = whoosh(rng, 0.3, 300, 1200, 1.2) * 1.4
    return seq((0, whomp), (0.02, crackle(rng, 0.35, 220, 1200, 6000) * 1.5 * exp_decay(n_of(0.35), 0.15)))


@sfx("fire_hit", 2, -5)
def _(rng, v):
    boom = thud(rng, 70, 0.5, 0.12, 1.2, 1200)
    return seq((0, boom), (0, crackle(rng, 0.5, 300, 1000, 6000) * 1.8 * exp_decay(n_of(0.5), 0.18)))


@sfx("frost_cast", 2, -8)
def _(rng, v):
    notes = [88, 92, 95, 100] if v == 0 else [87, 91, 94, 99]
    return seq((0, chime(rng, notes, 0.35, 0.04, 0.12, 3.1, 1.5) * 0.6), (0, whoosh(rng, 0.4, 2000, 6000, 0.6) * 0.5))


@sfx("frost_hit", 2, -6)
def _(rng, v):
    crack = crackle(rng, 0.12, 900, 2500, 10000) * 2.0
    return seq((0, crack), (0, chime(rng, [96 + v, 101], 0.5, 0.01, 0.15, 2.7, 2.0) * 0.6),
               (0, thud(rng, 160, 0.2, 0.03, 0.3, 4000) * 0.5))


@sfx("lightning_cast", 2, -7)
def _(rng, v):
    return zap(rng, 0.3, 1800 + 200 * v, 400, 80)


@sfx("lightning_hit", 2, -4)
def _(rng, v):
    n = n_of(0.6)
    snap = hp(noise(rng, 0.6), 1500) * exp_decay(n, 0.02) * 1.5
    return seq((0, snap), (0, zap(rng, 0.25, 2500, 600, 120) * 0.8), (0.02, thud(rng, 60, 0.6, 0.2, 0.8, 500)))


@sfx("m_area", 1, -5)
def _(rng, v):
    return seq((0, whoosh(rng, 0.4, 200, 900, 1.4) * 1.5), (0.3, thud(rng, 60, 0.7, 0.2, 1.2, 900)),
               (0.3, crackle(rng, 0.6, 250, 800, 5000) * 1.5 * exp_decay(n_of(0.6), 0.25)))


@sfx("m_ring", 1, -6)
def _(rng, v):
    return seq((0, whoosh(rng, 0.5, 1200, 5000, 0.8)), (0, chime(rng, [84, 91, 96], 0.6, 0.03, 0.2, 3.0, 1.5) * 0.5))


@sfx("m_chain", 1, -6)
def _(rng, v):
    return seq((0, zap(rng, 0.15, 2200, 1200, 90)), (0.12, zap(rng, 0.15, 2000, 1000, 90)), (0.24, zap(rng, 0.2, 1800, 600, 90)))


@sfx("m_ult", 1, -3)
def _(rng, v):
    parts = []
    for i, m in enumerate([100, 96, 93, 91, 88, 84, 81, 79]):
        parts.append((0.1 * i, chime(rng, [m], 0.8, 0, 0.3, 2.8, 1.3) * 0.5))
    parts.append((0.6, thud(rng, 50, 1.2, 0.4, 1.0, 500)))
    parts.append((0.9, thud(rng, 55, 0.8, 0.2, 0.8, 700) * 0.7))
    return roomy(seq(*parts), 0.3)


@sfx("reaction_melt", 1, -5)
def _(rng, v):
    n = n_of(0.8)
    hiss = hp(noise(rng, 0.8), 2500) * adsr(n, 0.01, 0.15, 0.5, 0.5) * 0.9
    return hiss + crackle(rng, 0.8, 120, 1500, 5000) * exp_decay(n, 0.3) + glide(900, 300, 0.8) * exp_decay(n, 0.2) * 0.2


@sfx("reaction_overload", 1, -3)
def _(rng, v):
    return seq((0, zap(rng, 0.2, 2600, 900, 140) * 0.7), (0.05, thud(rng, 45, 0.9, 0.3, 1.5, 900)),
               (0.05, crackle(rng, 0.6, 300, 900, 6000) * 1.5 * exp_decay(n_of(0.6), 0.2)))


@sfx("reaction_shatter", 1, -4)
def _(rng, v):
    shards = crackle(rng, 0.5, 600, 3000, 12000) * 2.5 * exp_decay(n_of(0.5), 0.15)
    return seq((0, shards), (0, chime(rng, [98, 103, 105, 110], 0.6, 0.015, 0.2, 2.6, 2.2) * 0.5),
               (0, thud(rng, 120, 0.3, 0.04, 0.6, 3000) * 0.6))


# --- enemies: every warning has its own shape -------------------------------------------------

@sfx("wolf_warn", 1, -6)
def _(rng, v):
    n = n_of(0.45)
    t = np.arange(n) / SR
    growl = lp(noise(rng, 0.45), 500) * (0.5 + 0.5 * np.sin(2 * np.pi * 28 * t)) * adsr(n, 0.08, 0.1, 0.9, 0.1) * 2.5
    tonal = saw_like(95, 0.45) * adsr(n, 0.08, 0.1, 0.8, 0.1) * 0.3
    return growl + lp(tonal, 700)


def saw_like(f, dur):
    n = n_of(dur)
    ph = phase_of(f * (1 + 0.03 * np.sin(2 * np.pi * 6 * np.arange(n) / SR)), n) / (2 * np.pi)
    return 2 * (ph - np.floor(ph + 0.5))


@sfx("wolf_attack", 1, -7)
def _(rng, v):
    return seq((0, whoosh(rng, 0.3, 600, 2500, 0.9)), (0.2, bp(noise(rng, 0.1), 1500, 5000) * exp_decay(n_of(0.1), 0.02)))


@sfx("wolf_death", 1, -8)
def _(rng, v):
    yelp = glide(700, 260, 0.4, "tri") * adsr(n_of(0.4), 0.01, 0.1, 0.6, 0.25) * 0.5
    return seq((0, lp(yelp, 1800)), (0.3, thud(rng, 80, 0.3, 0.06, 0.6)))


@sfx("shell_warn", 1, -6)
def _(rng, v):
    n = n_of(0.8)
    grind = bp(noise(rng, 0.8), 150, 900) * np.linspace(0.2, 1.0, n) * 2.5
    return grind + glide(70, 140, 0.8) * np.linspace(0.1, 0.6, n) * 0.5


@sfx("shell_attack", 1, -7)
def _(rng, v):
    n = n_of(0.9)
    roll = lp(noise(rng, 0.9), 400) * (0.6 + 0.4 * np.sin(2 * np.pi * 12 * np.arange(n) / SR)) * adsr(n, 0.05, 0.1, 0.9, 0.3) * 3
    return roll + crackle(rng, 0.9, 80, 600, 3000)


@sfx("shell_death", 1, -7)
def _(rng, v):
    return seq((0, crackle(rng, 0.3, 400, 800, 5000) * 2), (0.05, thud(rng, 90, 0.4, 0.1)))


@sfx("vine_warn", 1, -6)
def _(rng, v):
    # Creaking ratchet that speeds up: rhythmic wood clicks.
    out = np.zeros(n_of(1.0))
    t = 0.0
    gap = 0.12
    while t < 0.95:
        c = clang(rng, 380 + rng.uniform(-30, 30), 0.06, 0.012, ratios=(1.0, 2.3), bright=0.2)
        out[n_of(t):n_of(t) + len(c)] += c[:len(out) - n_of(t)]
        t += gap
        gap = max(0.03, gap * 0.82)
    return out + bp(noise(rng, 1.0), 2000, 6000) * np.linspace(0, 0.3, len(out))


@sfx("vine_attack", 1, -5)
def _(rng, v):
    return seq((0, crackle(rng, 0.35, 500, 900, 5000) * 2), (0, whoosh(rng, 0.3, 400, 2000, 1.0)), (0, thud(rng, 110, 0.3, 0.05)))


@sfx("vine_death", 1, -8)
def _(rng, v):
    return whoosh(rng, 0.6, 2500, 400, 1.0) * 0.8 + crackle(rng, 0.6, 90, 1000, 4000) * exp_decay(n_of(0.6), 0.3)


@sfx("echo_warn", 1, -6)
def _(rng, v):
    # Reverse swell: a ghostly shimmer that grows into the strike.
    x = chime(rng, [81, 88, 93], 0.7, 0.0, 0.3, 2.2, 1.0)
    x = roomy(x, 0.5)[:n_of(0.7)]
    return x[::-1] * 1.2


@sfx("echo_attack", 1, -7)
def _(rng, v):
    return whoosh(rng, 0.35, 1800, 500, 1.2) + sine(330, 0.35) * exp_decay(n_of(0.35), 0.12) * 0.3


@sfx("echo_death", 1, -8)
def _(rng, v):
    return roomy(chime(rng, [93, 88, 84, 81], 0.6, 0.1, 0.25, 2.2, 1.0), 0.45)


@sfx("construct_warn", 1, -6)
def _(rng, v):
    n = n_of(0.7)
    whine = glide(300, 1200, 0.7, "tri") * adsr(n, 0.05, 0.1, 0.9, 0.05) * 0.4
    click = clang(rng, 1500, 0.08, 0.01, ratios=(1.0, 2.0), bright=0.5)
    return seq((0, lp(whine, 3000)), (0.0, click), (0.62, click))


@sfx("construct_attack", 1, -4)
def _(rng, v):
    return seq((0, bp(noise(rng, 0.08), 500, 3000) * 1.5), (0.03, clang(rng, 210, 0.5, 0.15, ratios=(1.0, 2.7, 4.3)) * 0.6),
               (0.03, thud(rng, 60, 0.5, 0.12, 1.0)))


@sfx("construct_death", 1, -6)
def _(rng, v):
    down = glide(900, 90, 1.0, "tri") * adsr(n_of(1.0), 0.01, 0.1, 0.8, 0.5) * 0.35
    parts = [(0.4 + 0.12 * i, clang(rng, rng.uniform(400, 900), 0.25, 0.06) * 0.3) for i in range(4)]
    return seq((0, lp(down, 2500)), *parts)


@sfx("sentinel_warn", 1, -6)
def _(rng, v):
    n = n_of(0.8)
    t = np.arange(n) / SR
    hum = (np.sin(2 * np.pi * 1046 * t) + np.sin(2 * np.pi * 1053 * t)) * np.linspace(0.05, 0.8, n) * 0.4
    return hum + crackle(rng, 0.8, 60, 4000, 10000) * np.linspace(0, 1, n)


@sfx("sentinel_attack", 1, -6)
def _(rng, v):
    return seq((0, zap(rng, 0.2, 3000, 1500, 0) * 0.6), (0, chime(rng, [100, 95], 0.3, 0.03, 0.1, 2.9, 2.0) * 0.6))


@sfx("sentinel_death", 1, -5)
def _(rng, v):
    return seq((0, SFX["reaction_shatter"][0](rng, 0) * 0.9), (0, thud(rng, 90, 0.5, 0.1, 0.5)))


@sfx("rootbinder_warn_sweep", 1, -5)
def _(rng, v):
    # Low groan swelling to one big creak: "jump or step clear".
    n = n_of(1.0)
    groan = lp(saw_like(55, 1.0), 300) * np.linspace(0.2, 1.0, n) * 0.8
    creak = bp(noise(rng, 1.0), 300, 1200) * (0.5 + 0.5 * np.sin(2 * np.pi * 18 * np.arange(n) / SR)) * np.linspace(0, 1, n)
    return groan + creak * 1.5


@sfx("rootbinder_warn_grasp", 1, -5)
def _(rng, v):
    # Three rising, tight creaks with ground rustle: "dodge through or stand behind".
    parts = []
    for i in range(3):
        c = bp(noise(rng, 0.18), 600 + 300 * i, 2200 + 400 * i) * adsr(n_of(0.18), 0.04, 0.05, 0.7, 0.06) * 1.6
        parts.append((0.28 * i, c))
    x = seq(*parts)
    return x + crackle(rng, len(x) / SR, 70, 300, 2000)[:len(x)]


@sfx("rootbinder_attack", 1, -3)
def _(rng, v):
    return seq((0, thud(rng, 45, 0.8, 0.25, 1.4, 600)), (0, crackle(rng, 0.6, 200, 400, 3000) * 2 * exp_decay(n_of(0.6), 0.2)))


@sfx("rootbinder_death", 1, -4)
def _(rng, v):
    n = n_of(1.8)
    groan = lp(saw_like(70, 1.8), 400) * adsr(n, 0.1, 0.4, 0.6, 1.0) * 0.6
    return roomy(seq((0, groan), (1.2, thud(rng, 40, 0.6, 0.2, 1.4, 500)), (1.2, crackle(rng, 0.6, 250, 500, 4000) * 2)), 0.25)


@sfx("guard_warn", 1, -5)
def _(rng, v):
    n = n_of(0.9)
    horn = lp(saw_like(73, 0.9) + saw_like(110, 0.9) * 0.6, 800) * adsr(n, 0.15, 0.1, 0.9, 0.2) * 0.6
    return seq((0, clang(rng, 260, 0.4, 0.12) * 0.7), (0.1, horn))


@sfx("guard_attack", 1, -3)
def _(rng, v):
    return seq((0, whoosh(rng, 0.25, 300, 1200, 1.0)), (0.2, clang(rng, 180, 0.6, 0.2) * 0.6), (0.2, thud(rng, 50, 0.6, 0.18, 1.3, 700)))


@sfx("guard_death", 1, -4)
def _(rng, v):
    return seq((0, clang(rng, 240, 0.8, 0.3) * 0.6), (0.3, clang(rng, 330, 0.6, 0.2) * 0.4), (0.5, thud(rng, 50, 0.6, 0.2, 1.2)))


@sfx("dummy_hit", 2, -10)
def _(rng, v):
    return thud(rng, 150 + 20 * v, 0.2, 0.04, 0.8, 1500) + bp(noise(rng, 0.2), 2000, 6000) * exp_decay(n_of(0.2), 0.02) * 0.4


@sfx("rock_break", 1, -5)
def _(rng, v):
    return seq((0, thud(rng, 80, 0.5, 0.1, 1.0, 1500)), (0, crackle(rng, 0.8, 250, 700, 5000) * 2.5 * exp_decay(n_of(0.8), 0.3)))


@sfx("rockfall_warn", 1, -7)
def _(rng, v):
    n = n_of(0.9)
    return rumble(rng, 0.9, 200) * np.linspace(0.3, 1, n) + crackle(rng, 0.9, 60, 1500, 5000)


@sfx("rockfall_hit", 1, -4)
def _(rng, v):
    return SFX["rock_break"][0](rng, 0)


# --- boss: five attacks, each a different warning shape --------------------------------------

@sfx("boss_wake", 1, -3)
def _(rng, v):
    n = n_of(2.5)
    drone = lp(saw_like(41, 2.5) + saw_like(61.7, 2.5) * 0.6, 500) * adsr(n, 1.2, 0.3, 0.9, 0.8) * 0.6
    return roomy(seq((0, drone), (1.6, chime(rng, [45, 52], 1.2, 0.1, 0.8, 1.41, 3.0) * 0.6)), 0.35)


@sfx("boss_warn_sweep", 1, -4)
def _(rng, v):
    # Long horizontal wind-up: rising wind across the whole floor.
    return whoosh(rng, 1.0, 200, 1400, 1.2) * np.linspace(0.3, 1.2, n_of(1.0)) + rumble(rng, 1.0, 120) * 0.4


@sfx("boss_act_sweep", 1, -3)
def _(rng, v):
    return seq((0, whoosh(rng, 0.5, 1800, 300, 1.2) * 1.4), (0.1, thud(rng, 60, 0.5, 0.15, 0.8)))


@sfx("boss_warn_slam", 1, -4)
def _(rng, v):
    # Pitch-rising tone with accelerating ticks: "something drops here".
    n = n_of(0.9)
    rise = glide(200, 800, 0.9, "tri") * adsr(n, 0.05, 0.1, 0.8, 0.05) * 0.4
    ticks = np.zeros(n)
    t, gap = 0.0, 0.2
    while t < 0.85:
        k = clang(rng, 2000, 0.04, 0.008, ratios=(1.0,), bright=0.2) * 0.5
        ticks[n_of(t):n_of(t) + len(k)] += k[:n - n_of(t)]
        t += gap
        gap = max(0.05, gap * 0.7)
    return lp(rise, 3000) + ticks


@sfx("boss_act_slam", 1, -2)
def _(rng, v):
    return roomy(seq((0, thud(rng, 38, 1.2, 0.35, 1.6, 600)), (0, crackle(rng, 0.8, 300, 600, 4000) * 2 * exp_decay(n_of(0.8), 0.25))), 0.3)


@sfx("boss_warn_ripple", 1, -4)
def _(rng, v):
    # Pulsing low "wub" travelling outward: three pulses.
    parts = [(0.25 * i, glide(90, 60, 0.3) * exp_decay(n_of(0.3), 0.12) * 0.9) for i in range(3)]
    x = seq(*parts)
    return x + lp(rng.standard_normal(len(x)), 300) * 0.2


@sfx("boss_act_ripple", 1, -3)
def _(rng, v):
    n = n_of(1.0)
    wave = lp(noise(rng, 1.0), 220, 4) * 5 * (0.5 + 0.5 * np.sin(2 * np.pi * 4 * np.arange(n) / SR)) * exp_decay(n, 0.5)
    return wave + glide(120, 50, 1.0) * exp_decay(n, 0.3) * 0.6


@sfx("boss_warn_crystals", 1, -5)
def _(rng, v):
    # High glassy tremolo: "marks appear, crystals will fall".
    n = n_of(0.9)
    t = np.arange(n) / SR
    trem = (np.sin(2 * np.pi * 1760 * t) + np.sin(2 * np.pi * 2637 * t) * 0.5) * (0.5 + 0.5 * np.sign(np.sin(2 * np.pi * 14 * t)))
    return trem * np.linspace(0.2, 0.7, n) * 0.5


@sfx("boss_act_crystals", 1, -4)
def _(rng, v):
    parts = [(0.08 * i, chime(rng, [96 - 2 * i], 0.4, 0, 0.12, 2.9, 2.0) * 0.5) for i in range(5)]
    x = seq(*parts)
    return seq((0, x), (0, crackle(rng, 0.9, 400, 3000, 11000) * exp_decay(n_of(0.9), 0.3) * 1.5))


@sfx("boss_warn_echo", 1, -4)
def _(rng, v):
    # Reversed bell: the warden's echo gathering.
    x = roomy(chime(rng, [64, 71, 76], 1.2, 0.0, 0.6, 1.41, 2.5), 0.6)[:n_of(1.1)]
    return x[::-1] * 1.3


@sfx("boss_act_echo", 1, -3)
def _(rng, v):
    return roomy(seq((0, chime(rng, [52, 59], 1.4, 0.0, 0.7, 1.41, 3.0) * 0.8), (0, thud(rng, 50, 0.6, 0.2, 0.6))), 0.4)


@sfx("boss_phase", 1, -2)
def _(rng, v):
    n = n_of(2.2)
    swell = lp(saw_like(55, 2.2) + saw_like(82.4, 2.2) * 0.7, 900) * adsr(n, 1.4, 0.1, 0.9, 0.6) * 0.5
    return roomy(seq((0, swell), (1.5, thud(rng, 40, 0.8, 0.3, 1.4, 600)), (1.5, chime(rng, [57, 64], 1.0, 0.05, 0.5, 1.41, 3.0) * 0.6)), 0.35)


@sfx("boss_exposed", 1, -3)
def _(rng, v):
    return roomy(chime(rng, [88, 92, 95, 100], 0.8, 0.06, 0.4, 2.0, 0.8), 0.3)


@sfx("boss_hit", 3, -7)
def _(rng, v):
    return chime(rng, [76 + v], 0.4, 0, 0.12, 1.41, 3.0) * 0.4 + thud(rng, 90, 0.4, 0.05, 0.6) * 0.8


@sfx("boss_defeat", 1, -2)
def _(rng, v):
    parts = [(0, thud(rng, 35, 2.0, 0.6, 1.5, 500))]
    for i, m in enumerate([76, 72, 69, 64, 60, 57]):
        parts.append((0.2 + 0.18 * i, chime(rng, [m], 1.4, 0, 0.6, 1.41, 2.0) * 0.4))
    parts.append((0.0, crackle(rng, 1.6, 300, 2000, 10000) * exp_decay(n_of(1.6), 0.6) * 2))
    return roomy(seq(*parts), 0.4)


# --- interaction --------------------------------------------------------------------------

@sfx("door", 2, -8)
def _(rng, v):
    n = n_of(0.7)
    creak = bp(noise(rng, 0.7), 500 + 100 * v, 1600) * (0.5 + 0.5 * np.sin(2 * np.pi * (22 + 4 * v) * np.arange(n) / SR)) * adsr(n, 0.05, 0.1, 0.7, 0.2)
    return seq((0, creak * 1.4), (0.55, thud(rng, 90, 0.3, 0.06, 0.8)))


@sfx("mechanism", 3, -8)
def _(rng, v):
    if v == 0:   # lever
        return seq((0, clang(rng, 600, 0.2, 0.04, (1.0, 2.4)) * 0.5), (0.18, thud(rng, 120, 0.25, 0.04, 0.8, 2000)))
    if v == 1:   # fuse / breaker
        return seq((0, bp(noise(rng, 0.03), 2000, 8000) * 2), (0.02, zap(rng, 0.12, 1500, 900, 100) * 0.4),
                   (0.04, clang(rng, 900, 0.15, 0.03, (1.0, 2.1)) * 0.5))
    parts = [(0.09 * i, clang(rng, 700 + 30 * i, 0.07, 0.015, (1.0, 2.6), 0.4) * 0.6) for i in range(5)]   # gears
    return seq(*parts)


@sfx("console", 2, -11)
def _(rng, v):
    notes = [(1320, 1760), (1568, 1175)][v]
    return seq((0, tone(notes[0], 0.07, kind="tri")), (0.09, tone(notes[1], 0.1, kind="tri")))


@sfx("lift", 1, -9)
def _(rng, v):
    n = n_of(2.0)
    t = np.arange(n) / SR
    motor = lp(saw_like(65, 2.0) + saw_like(130, 2.0) * 0.4, 600) * adsr(n, 0.3, 0.1, 0.8, 0.4) * 0.5
    rattle = bp(noise(rng, 2.0), 800, 3000) * (0.5 + 0.5 * np.sin(2 * np.pi * 13 * t)) * adsr(n, 0.3, 0.1, 0.6, 0.4) * 0.4
    return seq((0, clang(rng, 300, 0.3, 0.08) * 0.4), (0.1, motor + rattle), (1.9, thud(rng, 80, 0.3, 0.06, 0.8)))


@sfx("prism", 1, -10)
def _(rng, v):
    return chime(rng, [91, 95, 98], 0.5, 0.05, 0.2, 2.5, 1.0) * 0.6


@sfx("receiver", 1, -11)
def _(rng, v):
    n = n_of(0.6)
    sweep = sine(np.geomspace(600, 1400, n) * (1 + 0.02 * np.sin(2 * np.pi * 9 * np.arange(n) / SR)), 0.6) * adsr(n, 0.02, 0.1, 0.6, 0.2) * 0.4
    static = bp(noise(rng, 0.6), 2000, 6000) * 0.25 * np.linspace(1, 0.2, n)
    return sweep + static


@sfx("anchor", 1, -6)
def _(rng, v):
    n = n_of(2.0)
    hum = lp(saw_like(110, 2.0) + saw_like(165, 2.0), 1200) * adsr(n, 0.4, 0.3, 0.6, 1.0) * 0.3
    return roomy(seq((0, hum), (0.3, chime(rng, [74, 81, 86, 90], 0.9, 0.12, 0.5, 2.0, 0.8) * 0.6)), 0.35)


@sfx("travel", 1, -6)
def _(rng, v):
    return roomy(seq((0, whoosh(rng, 1.0, 300, 4000, 1.0) * 1.2), (0.2, chime(rng, [86, 93], 0.8, 0.1, 0.4, 2.0, 0.8) * 0.5)), 0.4)


@sfx("paper", 3, -12)
def _(rng, v):
    n = n_of(0.35)
    x = hp(noise(rng, 0.35), 1800 + 300 * v) * (0.4 + 0.6 * np.abs(np.sin(2 * np.pi * (9 + 3 * v) * np.arange(n) / SR)))
    return x * adsr(n, 0.02, 0.1, 0.6, 0.15)


@sfx("desk", 1, -10)
def _(rng, v):
    return seq((0, SFX["paper"][0](rng, 1)), (0.25, thud(rng, 180, 0.15, 0.03, 0.6, 2500) * 0.6), (0.35, chime(rng, [84], 0.4, 0, 0.2) * 0.25))


@sfx("cabinet", 1, -9)
def _(rng, v):
    return seq((0, SFX["door"][0](rng, 1)[:n_of(0.4)] * 0.8), (0.3, clang(rng, 700, 0.2, 0.05, (1.0, 2.5)) * 0.4),
               (0.35, crackle(rng, 0.25, 120, 800, 4000)))


@sfx("interact", 1, -13)
def _(rng, v):
    return seq((0, thud(rng, 220, 0.08, 0.015, 0.6, 3000)), (0.02, tone(1046, 0.06, kind="tri") * 0.3))


@sfx("chest_open", 1, -7)
def _(rng, v):
    return seq((0, SFX["door"][0](rng, 0)[:n_of(0.45)] * 0.7), (0.4, chime(rng, [79, 83, 86, 91], 0.6, 0.06, 0.3, 2.0, 0.7) * 0.6))


@sfx("coin", 2, -10)
def _(rng, v):
    return chime(rng, [96 + v, 100 + v], 0.35, 0.06, 0.12, 2.76, 1.5) * 0.6


@sfx("pickup", 1, -9)
def _(rng, v):
    return chime(rng, [84, 88, 91], 0.4, 0.05, 0.2, 2.0, 0.6) * 0.6


@sfx("checkpoint", 1, -7)
def _(rng, v):
    return roomy(seq((0, chime(rng, [79, 86, 91], 1.0, 0.1, 0.5, 2.0, 0.6) * 0.6), (0, lp(noise(rng, 1.2), 600) * exp_decay(n_of(1.2), 0.4) * 0.2)), 0.35)


@sfx("rubbing", 1, -11)
def _(rng, v):
    n = n_of(0.9)
    strokes = hp(noise(rng, 0.9), 1200) * np.abs(np.sin(2 * np.pi * 3.3 * np.arange(n) / SR)) ** 2
    return strokes * adsr(n, 0.05, 0.1, 0.8, 0.2)


# --- UI (UI bus) ------------------------------------------------------------------------

@sfx("ui_move", 1, -18, "UI")
def _(rng, v):
    return tone(1760, 0.03, r=0.02, kind="tri")


@sfx("ui_confirm", 1, -14, "UI")
def _(rng, v):
    return seq((0, tone(1175, 0.05, kind="tri")), (0.05, tone(1760, 0.09, r=0.06, kind="tri")))


@sfx("ui_back", 1, -15, "UI")
def _(rng, v):
    return seq((0, tone(1319, 0.05, kind="tri")), (0.05, tone(880, 0.08, r=0.05, kind="tri")))


@sfx("ui_open", 1, -15, "UI")
def _(rng, v):
    return seq((0, whoosh(rng, 0.15, 800, 3000, 0.6) * 0.6), (0, tone(1568, 0.1, r=0.07, kind="tri") * 0.5))


@sfx("ui_close", 1, -16, "UI")
def _(rng, v):
    return seq((0, whoosh(rng, 0.15, 3000, 800, 0.6) * 0.6), (0, tone(1047, 0.1, r=0.07, kind="tri") * 0.5))


@sfx("ui_tick", 1, -20, "UI")
def _(rng, v):
    return seq((0, bp(noise(rng, 0.03), 2000, 6000) * exp_decay(n_of(0.03), 0.006)), (0, tone(2093, 0.025, r=0.015, kind="tri") * 0.3))


@sfx("ui_toast", 1, -14, "UI")
def _(rng, v):
    return chime(rng, [88, 93], 0.35, 0.07, 0.15, 2.0, 0.6) * 0.6


@sfx("ui_quest", 1, -10, "UI")
def _(rng, v):
    return roomy(chime(rng, [81, 86, 88, 93], 0.7, 0.08, 0.35, 2.0, 0.7) * 0.6, 0.25)


@sfx("ui_journal", 1, -13, "UI")
def _(rng, v):
    return SFX["paper"][0](rng, 2)


@sfx("save_ok", 1, -14, "UI")
def _(rng, v):
    return chime(rng, [84, 91], 0.4, 0.06, 0.2, 2.0, 0.5) * 0.6


@sfx("save_fail", 1, -3, "UI")
def _(rng, v):
    # Must stand out: three insistent low-high-low square pulses.
    parts = []
    for i, f in enumerate([392, 523, 392]):
        x = square(f, 0.16, harmonics=8) * adsr(n_of(0.16), 0.005, 0.02, 0.8, 0.04)
        parts.append((0.2 * i, lp(x, 3500)))
    return seq(*parts)


@sfx("ai_wait", 1, -22, "UI")
def _(rng, v):
    # 2.0 s seamless loop: a soft pulse while a free-talk reply is pending.
    n = n_of(2.0)
    t = np.arange(n) / SR
    env = 0.5 - 0.5 * np.cos(2 * np.pi * 0.5 * t)
    return (np.sin(2 * np.pi * 660 * t) + 0.4 * np.sin(2 * np.pi * 990 * t)) * env ** 2


@sfx("ai_cancel", 1, -15, "UI")
def _(rng, v):
    return seq((0, tone(990, 0.06, kind="tri")), (0.06, tone(660, 0.1, r=0.07, kind="tri")))


# --- story stingers (SFX bus, sparse) ---------------------------------------------------------

@sfx("sting_evidence", 1, -6)
def _(rng, v):
    return roomy(seq((0, chime(rng, [74, 81, 86], 1.6, 0.18, 0.8, 2.0, 0.7) * 0.6), (0, lp(noise(rng, 1.5), 400) * exp_decay(n_of(1.5), 0.6) * 0.15)), 0.4)


@sfx("sting_bell", 1, -5)
def _(rng, v):
    # The town bell, wrong: two slightly detuned strikes that beat against each other.
    n = n_of(3.5)
    b1 = fm_bell(146.8, 3.5, 1.41, 3.0, 1.6)
    b2 = fm_bell(151.0, 3.5, 1.47, 2.5, 1.4) * 0.8
    return roomy(lp(b1 + np.pad(b2, (n_of(0.35), 0))[:n], 2500), 0.4)


@sfx("sting_memory", 1, -7)
def _(rng, v):
    n = n_of(3.0)
    t = np.arange(n) / SR
    pad_ = sum(np.sin(2 * np.pi * f * t) for f in (293.7, 440.0, 587.3, 659.3)) * adsr(n, 1.0, 0.5, 0.6, 1.2) * 0.2
    return roomy(seq((0, pad_), (0.6, chime(rng, [86, 81, 79, 74], 1.2, 0.3, 0.6, 3.0, 0.5) * 0.5)), 0.5)


@sfx("bell_distant", 2, -9)
def _(rng, v):
    # The ordinary town bell far away (ambience one-shot, never the story bell).
    b = fm_bell(98.0 * (1.0 if v == 0 else 1.122), 5.0, 1.41, 2.0, 2.0)
    return roomy(lp(b, 1400), 0.55)
