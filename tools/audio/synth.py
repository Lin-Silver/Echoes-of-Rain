"""Small synthesis toolkit for 《雨界回声》's procedural audio (own work).

Everything here is generated from code: oscillators, filtered noise,
Karplus-Strong plucks, FM bells, envelopes and a convolution reverb whose
impulse response is itself synthesised noise. No samples or third-party
recordings are used, so every rendered file is original work of the project.
Deterministic: every generator takes an explicit numpy Generator (seeded).
"""
import os
import subprocess
import numpy as np
from scipy import signal
from scipy.io import wavfile

SR = 44100
FFMPEG = os.environ.get("FFMPEG", "ffmpeg")


# --- basics -------------------------------------------------------------------

def n_of(dur):
    return max(1, int(round(dur * SR)))


def midi_hz(m):
    return 440.0 * 2.0 ** ((np.asarray(m, dtype=float) - 69.0) / 12.0)


def note(name):
    """'A4', 'C#5', 'Bb3' -> MIDI number."""
    names = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}
    base = names[name[0]]
    i = 1
    if name[i] == "#":
        base += 1
        i += 1
    elif name[i] == "b":
        base -= 1
        i += 1
    return 12 * (int(name[i:]) + 1) + base


def phase_of(freq, n):
    f = np.broadcast_to(np.asarray(freq, dtype=float), (n,))
    return 2 * np.pi * np.cumsum(f) / SR


def sine(freq, dur):
    n = n_of(dur)
    return np.sin(phase_of(freq, n))


def tri(freq, dur):
    n = n_of(dur)
    ph = phase_of(freq, n) / (2 * np.pi)
    return 2 * np.abs(2 * (ph - np.floor(ph + 0.5))) - 1


def saw(freq, dur, harmonics=24):
    """Band-limited saw by additive synthesis (enough harmonics for pads)."""
    n = n_of(dur)
    ph = phase_of(freq, n)
    f0 = float(np.max(np.asarray(freq)))
    out = np.zeros(n)
    for k in range(1, harmonics + 1):
        if f0 * k > SR * 0.45:
            break
        out += np.sin(k * ph) / k
    return out * 0.6


def square(freq, dur, harmonics=20):
    n = n_of(dur)
    ph = phase_of(freq, n)
    f0 = float(np.max(np.asarray(freq)))
    out = np.zeros(n)
    for k in range(1, 2 * harmonics, 2):
        if f0 * k > SR * 0.45:
            break
        out += np.sin(k * ph) / k
    return out * 0.8


def white(n, rng):
    return rng.standard_normal(n)


def pink(n, rng):
    # Paul Kellet-style filter of white noise (good enough, cheap).
    b = [0.049922035, -0.095993537, 0.050612699, -0.004408786]
    a = [1, -2.494956002, 2.017265875, -0.522189400]
    return signal.lfilter(b, a, rng.standard_normal(n)) * 6.0


def brown(n, rng):
    # Leaky integrator: brown spectrum without drifting away from zero.
    x = signal.lfilter([1.0], [1.0, -0.995], rng.standard_normal(n))
    return x / (np.max(np.abs(x)) + 1e-9)


# --- filters --------------------------------------------------------------------

def _sos(kind, fc, order):
    fc = np.atleast_1d(fc)
    fc = np.clip(fc, 20, SR * 0.49)
    return signal.butter(order, fc if len(fc) > 1 else fc[0], btype=kind, fs=SR, output="sos")


def lp(x, fc, order=2):
    return signal.sosfilt(_sos("lowpass", fc, order), x)


def hp(x, fc, order=2):
    return signal.sosfilt(_sos("highpass", fc, order), x)


def bp(x, lo, hi, order=2):
    return signal.sosfilt(_sos("bandpass", [lo, hi], order), x)


def sweep_lp(x, f_start, f_end, steps=48):
    """Time-varying low-pass by crossfading blocks (cheap filter sweep)."""
    n = len(x)
    out = np.zeros(n)
    edges = np.linspace(0, n, steps + 1).astype(int)
    for i in range(steps):
        f = f_start * (f_end / f_start) ** (i / max(steps - 1, 1))
        seg = lp(x[max(0, edges[i] - 2048):edges[i + 1]], f)
        out[edges[i]:edges[i + 1]] = seg[-(edges[i + 1] - edges[i]):]
    return out


# --- envelopes --------------------------------------------------------------------

def adsr(n, a=0.01, d=0.1, s=0.7, r=0.2, hold=None):
    a_n, d_n, r_n = n_of(a), n_of(d), n_of(r)
    h_n = n - a_n - d_n - r_n if hold is None else n_of(hold)
    h_n = max(h_n, 0)
    env = np.concatenate([np.linspace(0, 1, a_n, endpoint=False), np.linspace(1, s, d_n, endpoint=False),
                          np.full(h_n, s), np.linspace(s, 0, r_n)])
    if len(env) < n:
        env = np.pad(env, (0, n - len(env)))
    return env[:n]


def exp_decay(n, tau, attack=0.002):
    t = np.arange(n) / SR
    env = np.exp(-t / tau)
    a_n = min(n_of(attack), n)
    env[:a_n] *= np.linspace(0, 1, a_n)
    return env


def fade(x, fin=0.005, fout=0.02):
    x = x.copy()
    a, b = min(n_of(fin), len(x)), min(n_of(fout), len(x))
    x[:a] *= np.linspace(0, 1, a)
    x[len(x) - b:] *= np.linspace(1, 0, b)
    return x


# --- instruments -------------------------------------------------------------------

def pluck(freq, dur, rng, decay=0.996, bright=0.5):
    """Karplus-Strong string (lfilter comb; fast)."""
    n = n_of(dur)
    period = max(2, int(round(SR / freq)))
    burst = rng.uniform(-1, 1, period)
    burst = lp(burst, 800 + 7000 * bright) if period > 16 else burst
    x = np.zeros(n)
    x[:period] = burst
    a = np.zeros(period + 2)
    a[0] = 1.0
    a[period] = -decay * 0.5
    a[period + 1] = -decay * 0.5
    y = signal.lfilter([1.0], a, x)
    return fade(y / (np.max(np.abs(y)) + 1e-9), 0.0005, 0.03)


def fm_bell(freq, dur, ratio=1.4, index=3.0, tau=1.2):
    n = n_of(dur)
    t = np.arange(n) / SR
    env = exp_decay(n, tau, 0.001)
    mod = np.sin(2 * np.pi * freq * ratio * t) * index * env
    car = np.sin(2 * np.pi * freq * t + mod)
    return car * env


def soft_piano(freq, dur, rng, vel=0.8):
    """Pluck body + sine fundamental + hammer noise; mellow."""
    body = pluck(freq, dur, rng, decay=0.9985, bright=0.25 + 0.3 * vel)
    n = len(body)
    fund = np.sin(phase_of(freq, n)) * exp_decay(n, 0.9 + 1.5 * (220 / max(freq, 60)))
    hammer = lp(rng.standard_normal(n_of(0.015)), 2500) * 0.15
    out = 0.6 * body + 0.5 * fund
    out[:len(hammer)] += hammer
    return fade(out * vel, 0.001, 0.05)


def pad(freqs, dur, rng, attack=1.2, release=1.5, cutoff=1800, detune=0.006):
    n = n_of(dur)
    out = np.zeros(n)
    for f in np.atleast_1d(freqs):
        for d in (-detune, 0.0, detune):
            out += saw(f * (1 + d), dur, harmonics=16)
    out = lp(out, cutoff, 2)
    lfo = 1 + 0.08 * np.sin(2 * np.pi * 0.17 * np.arange(n) / SR + rng.uniform(0, 6.28))
    return out * adsr(n, attack, 0.5, 0.85, release) * lfo / (3 * len(np.atleast_1d(freqs)))


def strings(freqs, dur, rng, attack=0.4, release=0.8, cutoff=3200):
    n = n_of(dur)
    t = np.arange(n) / SR
    out = np.zeros(n)
    for f in np.atleast_1d(freqs):
        vib = 1 + 0.004 * np.sin(2 * np.pi * 5.2 * t + rng.uniform(0, 6.28))
        for d in (-0.004, 0.003):
            out += saw(f * (1 + d) * vib, dur, harmonics=20)
    out = lp(out, cutoff, 2)
    return out * adsr(n, attack, 0.3, 0.9, release) / (2 * len(np.atleast_1d(freqs)))


def bass(freq, dur, bright=600):
    n = n_of(dur)
    x = 0.7 * sine(freq, dur) + 0.35 * tri(freq * 2, dur)
    x = lp(x, bright)
    return x * adsr(n, 0.01, 0.15, 0.7, 0.12)


def kick(rng, dur=0.45, f0=110, f1=42):
    n = n_of(dur)
    t = np.arange(n) / SR
    f = f1 + (f0 - f1) * np.exp(-t / 0.05)
    body = np.sin(phase_of(f, n)) * exp_decay(n, 0.16)
    click = lp(rng.standard_normal(n_of(0.004)), 3000) * 0.3
    body[:len(click)] += click
    return body


def snare(rng, dur=0.25, tone=190):
    n = n_of(dur)
    noise = bp(rng.standard_normal(n), 900, 7000) * exp_decay(n, 0.07)
    body = sine(tone, dur) * exp_decay(n, 0.05)
    return 0.7 * noise + 0.5 * body


def hat(rng, dur=0.06, open_=False):
    n = n_of(0.25 if open_ else dur)
    return hp(rng.standard_normal(n), 7000) * exp_decay(n, 0.09 if open_ else 0.018) * 0.5


def tick(rng, freq=2600, dur=0.05):
    n = n_of(dur)
    return (bp(rng.standard_normal(n), freq * 0.7, freq * 1.4) + 0.5 * sine(freq, dur)) * exp_decay(n, 0.008)


def taiko(rng, dur=0.7, f0=90):
    n = n_of(dur)
    t = np.arange(n) / SR
    f = f0 * (1 + 0.6 * np.exp(-t / 0.03))
    return (np.sin(phase_of(f, n)) + 0.3 * lp(rng.standard_normal(n), 400)) * exp_decay(n, 0.22)


# --- space and mix -----------------------------------------------------------------

def make_ir(rng, seconds=2.2, damp=4500, early=0.02):
    n = n_of(seconds)
    t = np.arange(n) / SR
    out = []
    for _ in range(2):
        ir = rng.standard_normal(n) * np.exp(-t * (6.9 / seconds))
        ir = lp(ir, damp)
        ir[:n_of(early)] *= np.linspace(0, 1, n_of(early))
        out.append(ir / np.sqrt(np.sum(ir ** 2)))
    return np.stack(out, axis=1)


def reverb(x, ir, wet=0.25):
    """x: mono (n,) or stereo (n, 2). Returns stereo, same length + IR tail."""
    if x.ndim == 1:
        x = np.stack([x, x], axis=1)
    n = len(x) + len(ir) - 1
    out = np.zeros((n, 2))
    out[:len(x)] = x * (1 - wet)
    for c in range(2):
        out[:, c] += signal.fftconvolve(x[:, c], ir[:, c]) * wet
    return out


def pan(mono, p=0.0):
    """p in [-1, 1]; equal-power."""
    a = (p + 1) * np.pi / 4
    return np.stack([mono * np.cos(a), mono * np.sin(a)], axis=1)


def place(buf, x, at):
    """Adds x (mono or stereo) into buf at sample index `at` (clipped)."""
    if at >= len(buf):
        return
    end = min(len(buf), at + len(x))
    if buf.ndim == 2 and x.ndim == 1:
        x = np.stack([x, x], axis=1)
    buf[at:end] += x[:end - at]


def loopify(x, length):
    """Folds everything past `length` back onto the start: a seamless loop
    whose reverb tails and ringing notes continue across the loop point."""
    out = x[:length].copy()
    rest = x[length:]
    while len(rest):
        k = min(len(rest), length)
        out[:k] += rest[:k]
        rest = rest[k:]
    return out


def normalize(x, peak_db=-1.0):
    m = np.max(np.abs(x)) + 1e-12
    return x * (10 ** (peak_db / 20) / m)


def soft_clip(x, drive=1.0):
    return np.tanh(x * drive) / np.tanh(drive)


# --- files ---------------------------------------------------------------------

def write_wav(path, x):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    x = np.clip(x, -1, 1)
    wavfile.write(path, SR, (x * 32767).astype(np.int16))


def encode_ogg(wav_path, ogg_path, quality=4, lufs=None, true_peak=-1.0):
    """WAV -> OGG Vorbis. With `lufs`, loudness-normalised (EBU R128, linear
    mode via measured two-pass loudnorm) to that integrated level."""
    os.makedirs(os.path.dirname(ogg_path), exist_ok=True)
    af = []
    if lufs is not None:
        import json
        probe = subprocess.run([FFMPEG, "-hide_banner", "-nostats", "-i", wav_path, "-af",
                                "loudnorm=I=%s:TP=%s:LRA=11:print_format=json" % (lufs, true_peak), "-f", "null", "-"],
                               capture_output=True, text=True, check=True)
        txt = probe.stderr[probe.stderr.rindex("{"):probe.stderr.rindex("}") + 1]
        m = json.loads(txt)
        af = ["-af", ("loudnorm=I=%s:TP=%s:LRA=11:measured_I=%s:measured_TP=%s:measured_LRA=%s:measured_thresh=%s:offset=%s:linear=true"
                      % (lufs, true_peak, m["input_i"], m["input_tp"], m["input_lra"], m["input_thresh"], m["target_offset"])),
              "-ar", str(SR)]
    subprocess.run([FFMPEG, "-hide_banner", "-loglevel", "error", "-y", "-i", wav_path] + af +
                   ["-c:a", "libvorbis", "-q:a", str(quality), ogg_path], check=True)


def measure_lufs(path):
    r = subprocess.run([FFMPEG, "-hide_banner", "-nostats", "-i", path, "-af", "ebur128=peak=true", "-f", "null", "-"],
                       capture_output=True, text=True)
    i, tp = None, None
    for line in r.stderr.splitlines()[::-1]:
        s = line.strip()
        if s.startswith("I:") and i is None:
            i = float(s.split()[1])
        if s.startswith("Peak:") and tp is None:
            tp = float(s.split()[1])
    return i, tp
