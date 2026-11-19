"""Looping ambience beds for 《雨界回声》 (synthesised, own work).

Each bed is stereo, LOOP seconds long, and loops seamlessly: it is rendered
longer and the overlap is crossfaded back onto the start (equal power, since
the material is noise-like and uncorrelated across the seam).
"""
import numpy as np
from synth import SR, n_of, lp, hp, bp, exp_decay, fm_bell, pink, brown, make_ir, reverb, phase_of

LOOP = 24.0
XF = 2.0
AMB = {}


def amb(aid, peak=-6.0):
    def deco(fn):
        AMB[aid] = fn
        return fn
    return deco


def loop_xfade(x, length, xf):
    """x: (n, 2) with n >= length + xf. Equal-power crossfade of the tail onto the head."""
    out = x[:length].copy()
    k = xf
    w = np.linspace(0, 1, k)[:, None]
    out[:k] = x[:k] * np.sqrt(w) + x[length:length + k] * np.sqrt(1 - w)
    return out


def stereo_noise(rng, n, kind=pink):
    return np.stack([kind(n, rng), kind(n, rng)], axis=1)


def drops(rng, n, rate, lo, hi, tau=(0.002, 0.01), amp=(0.2, 1.0), width=1.0):
    """Scattered short droplet clicks across the stereo field."""
    out = np.zeros((n, 2))
    count = int(rate * n / SR)
    for _ in range(count):
        at = int(rng.integers(0, n - 2000))
        k = n_of(rng.uniform(0.003, 0.02))
        d = rng.standard_normal(k) * np.exp(-np.arange(k) / (SR * rng.uniform(*tau))) * rng.uniform(*amp)
        p = rng.uniform(-width, width)
        a = (p + 1) * np.pi / 4
        out[at:at + k, 0] += d * np.cos(a)
        out[at:at + k, 1] += d * np.sin(a)
    for c in range(2):
        out[:, c] = bp(out[:, c], lo, hi)
    return out


def plinks(rng, n, rate, f=(900, 2600)):
    """Drops on water: short upward chirps (bubble resonance)."""
    out = np.zeros((n, 2))
    for _ in range(int(rate * n / SR)):
        at = int(rng.integers(0, n - 4000))
        dur = rng.uniform(0.02, 0.06)
        k = n_of(dur)
        f0 = rng.uniform(*f)
        fr = f0 * (1 + 1.5 * np.arange(k) / k)
        d = np.sin(phase_of(fr, k)) * np.exp(-np.arange(k) / (SR * dur * 0.3)) * rng.uniform(0.1, 0.5)
        p = rng.uniform(-0.9, 0.9)
        a = (p + 1) * np.pi / 4
        out[at:at + k, 0] += d * np.cos(a)
        out[at:at + k, 1] += d * np.sin(a)
    return out


def slow_lfo(n, rate, rng, depth=0.3):
    t = np.arange(n) / SR
    return 1 - depth + depth * (0.5 + 0.5 * np.sin(2 * np.pi * rate * t + rng.uniform(0, 6.28)))


def render(aid, rng):
    n = n_of(LOOP + XF)
    x = AMB[aid](rng, n)
    return loop_xfade(x, n_of(LOOP), n_of(XF))


@amb("rain_light")
def _(rng, n):
    bed = stereo_noise(rng, n)
    for c in range(2):
        bed[:, c] = bp(bed[:, c], 1500, 9000) * slow_lfo(n, 0.07, rng, 0.2)
    return bed * 0.25 + drops(rng, n, 140, 1200, 9000) * 0.6


@amb("rain_heavy")
def _(rng, n):
    bed = stereo_noise(rng, n)
    roar = stereo_noise(rng, n, brown)
    for c in range(2):
        bed[:, c] = bp(bed[:, c], 600, 10000) * slow_lfo(n, 0.05, rng, 0.15)
        roar[:, c] = lp(roar[:, c], 400) * slow_lfo(n, 0.03, rng, 0.3)
    return bed * 0.5 + roar * 0.35 + drops(rng, n, 420, 900, 8000) * 0.7


@amb("rain_indoor")
def _(rng, n):
    bed = stereo_noise(rng, n)
    for c in range(2):
        bed[:, c] = lp(bed[:, c], 500, 4) * slow_lfo(n, 0.06, rng, 0.25)
    knocks = drops(rng, n, 25, 150, 900, tau=(0.01, 0.03), amp=(0.3, 1.0))
    return bed * 0.9 + knocks * 0.8


@amb("rain_water")
def _(rng, n):
    return plinks(rng, n, 30) + drops(rng, n, 80, 2000, 9000, amp=(0.1, 0.4)) * 0.4


@amb("forest")
def _(rng, n):
    wind = stereo_noise(rng, n, brown)
    leaves = stereo_noise(rng, n)
    for c in range(2):
        wind[:, c] = bp(wind[:, c], 120, 700) * slow_lfo(n, 0.09, rng, 0.6)
        leaves[:, c] = bp(leaves[:, c], 2500, 7000) * slow_lfo(n, 0.13, rng, 0.8)
    big_drips = plinks(rng, n, 4, (500, 1100)) * 1.5
    return wind * 0.7 + leaves * 0.08 + big_drips


@amb("mine")
def _(rng, n):
    rumble = stereo_noise(rng, n, brown)
    for c in range(2):
        rumble[:, c] = lp(rumble[:, c], 110, 4) * slow_lfo(n, 0.04, rng, 0.4)
    drips = plinks(rng, n, 3, (700, 1400)) * 1.4
    ir = make_ir(rng, 2.5, 3000)
    wet = reverb(drips, ir, 0.6)[:n]
    creaks = np.zeros((n, 2))
    for at in rng.uniform(2, LOOP - 2, 2):
        k = n_of(0.8)
        c = bp(rng.standard_normal(k), 300, 900) * (0.5 + 0.5 * np.sin(2 * np.pi * 15 * np.arange(k) / SR)) \
            * np.sin(np.linspace(0, np.pi, k)) * 0.15
        creaks[n_of(at):n_of(at) + k] += c[:, None]
    return rumble * 1.6 + wet + creaks


@amb("archive")
def _(rng, n):
    room = stereo_noise(rng, n)
    for c in range(2):
        room[:, c] = lp(room[:, c], 350, 4) * 0.5
    hum = np.sin(2 * np.pi * 50 * np.arange(n) / SR)[:, None] * 0.02
    rustles = np.zeros((n, 2))
    for at in rng.uniform(1, LOOP - 1, 3):
        k = n_of(0.4)
        r = hp(rng.standard_normal(k), 2500) * np.sin(np.linspace(0, np.pi, k)) * 0.05
        rustles[n_of(at):n_of(at) + k] += np.stack([r * 0.7, r], axis=1)
    return room + hum + rustles


@amb("tower_machine")
def _(rng, n):
    t = np.arange(n) / SR
    hum = (np.sin(2 * np.pi * 55 * t) + 0.5 * np.sin(2 * np.pi * 110 * t) + 0.2 * np.sin(2 * np.pi * 165 * t)) * 0.12
    out = np.stack([hum, hum], axis=1)
    beat = 1.0
    i = 0
    while i * beat < LOOP + XF:
        k = n_of(0.08)
        f = 1400 if i % 2 == 0 else 1050
        tick = np.sin(2 * np.pi * f * np.arange(k) / SR) * np.exp(-np.arange(k) / (SR * 0.01)) * 0.18
        tick += rng.standard_normal(k) * np.exp(-np.arange(k) / (SR * 0.004)) * 0.1
        at = n_of(i * beat)
        p = -0.4 if i % 2 == 0 else 0.4
        a = (p + 1) * np.pi / 4
        out[at:at + k, 0] += tick[:max(0, min(k, n - at))] * np.cos(a)
        out[at:at + k, 1] += tick[:max(0, min(k, n - at))] * np.sin(a)
        i += 1
    steam = stereo_noise(rng, n)
    for c in range(2):
        steam[:, c] = hp(steam[:, c], 3000) * slow_lfo(n, 0.11, rng, 0.9) * 0.05
    return out + steam


@amb("core_hum")
def _(rng, n):
    t = np.arange(n) / SR
    l = np.sin(2 * np.pi * 41.25 * t) + 0.6 * np.sin(2 * np.pi * 82.5 * t) + 0.25 * np.sin(2 * np.pi * 123.75 * t)
    r = np.sin(2 * np.pi * 41.5 * t) + 0.6 * np.sin(2 * np.pi * 83.0 * t) + 0.25 * np.sin(2 * np.pi * 124.5 * t)
    shimmer = sum(np.sin(2 * np.pi * f * t + rng.uniform(0, 6)) * (0.5 + 0.5 * np.sin(2 * np.pi * 0.07 * (k + 1) * t))
                  for k, f in enumerate((659.25, 987.75, 1318.5))) * 0.04
    return np.stack([l * 0.25 + shimmer, r * 0.25 + shimmer], axis=1)


@amb("dream")
def _(rng, n):
    t = np.arange(n) / SR
    out = np.zeros((n, 2))
    for k, f in enumerate((220.0, 329.6, 440.0, 554.4, 659.3, 880.0)):
        env = 0.5 + 0.5 * np.sin(2 * np.pi * (0.03 + 0.017 * k) * t + rng.uniform(0, 6))
        w = np.sin(2 * np.pi * f * (1 + 0.003 * np.sin(2 * np.pi * 0.2 * t)) * t) * env ** 2 * (0.25 / (1 + k * 0.4))
        p = rng.uniform(-0.8, 0.8)
        a = (p + 1) * np.pi / 4
        out[:, 0] += w * np.cos(a)
        out[:, 1] += w * np.sin(a)
    air = stereo_noise(rng, n)
    for c in range(2):
        air[:, c] = bp(air[:, c], 3000, 8000) * 0.02
    return out + air
