"""Original music for 《雨界回声》 Chapter 1, composed in code (own work).

A tiny sequencer: tracks are written as chord progressions plus hand-written
melody phrases, played by the synthesised instruments in synth.py. One
leitmotif (the "rain motif", D minor: A D E F . E D C A) runs through the
title, town, epilogue and the Boss, in different keys and modes.

Exploration tracks that have a combat layer render both layers from the same
tempo and length, so the game can run them in sync and fade the combat layer
in and out (GDD decision 34).
"""
import numpy as np
from synth import (SR, n_of, midi_hz, note, soft_piano, pluck, fm_bell, pad, strings, bass, kick, snare, hat,
                   tick, taiko, saw, sine, lp, hp, bp, adsr, exp_decay, fade, make_ir, reverb, loopify, pan, place)

TAIL = 8.0
MUSIC = {}


def track(tid, loop=True, layer_of=None):
    def deco(fn):
        MUSIC[tid] = {"fn": fn, "loop": loop, "layer_of": layer_of}
        return fn
    return deco


# --- notation ------------------------------------------------------------------------

QUAL = {"": (0, 4, 7), "m": (0, 3, 7), "7": (0, 4, 7, 10), "m7": (0, 3, 7, 10), "maj7": (0, 4, 7, 11),
        "sus2": (0, 2, 7), "sus4": (0, 5, 7), "add9": (0, 4, 7, 14), "madd9": (0, 3, 7, 14), "dim": (0, 3, 6),
        "5": (0, 7)}


def chord(name):
    """'Dm' -> (root pitch class, intervals). 'Bb', 'F#m7', 'Csus2'."""
    root = name[0]
    i = 1
    acc = 0
    if len(name) > 1 and name[1] in "#b":
        acc = 1 if name[1] == "#" else -1
        i = 2
    pc = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}[root] + acc
    return pc % 12, QUAL[name[i:]]


def voicing(name, low, count=4):
    """Close-ish voicing starting from the first chord tone >= low."""
    pc, iv = chord(name)
    tones = sorted({(pc + x) % 12 for x in iv})
    out = []
    m = low
    while len(out) < count:
        if m % 12 in tones:
            out.append(m)
        m += 1
    return out


def bass_note(name, octave=2):
    pc, _ = chord(name)
    return 12 * (octave + 1) + pc


def phrase(text, start=0.0):
    """'A4 D5/.5 E5/.5 F5/1.5 r/.5 | D5/2' -> [(beat, dur, midi)]; default 1 beat."""
    out = []
    b = start
    for tok in text.split():
        if tok == "|":
            continue
        name, _, d = tok.partition("/")
        dur = float(d) if d else 1.0
        if name != "r":
            out.append((b, dur, note(name)))
        b += dur
    return out


def shift(notes, semis):
    return [(b, d, m + semis) for b, d, m in notes]


# --- instruments (mono) --------------------------------------------------------------------

def flute(f, dur, rng, vel=0.7):
    n = n_of(dur)
    t = np.arange(n) / SR
    vib = 1 + 0.006 * np.sin(2 * np.pi * 5.0 * t) * np.clip((t - 0.25) / 0.3, 0, 1)
    ph = 2 * np.pi * np.cumsum(f * vib) / SR
    tone = np.sin(ph) + 0.22 * np.sin(2 * ph) + 0.06 * np.sin(3 * ph)
    breath = bp(rng.standard_normal(n), f * 0.8, min(f * 3, 15000)) * 0.08
    return (tone + breath) * adsr(n, 0.06, 0.1, 0.85, min(0.15, dur * 0.4)) * vel


def brass(f, dur, rng, vel=0.8):
    n = n_of(dur)
    x = saw(f, dur, harmonics=18)
    env = adsr(n, 0.04, 0.15, 0.75, min(0.12, dur * 0.3))
    # Brightness follows the envelope (filter opening on the attack).
    lo = lp(x, 600)
    hi = lp(x, 2600)
    return (lo * (1 - env) + hi * env) * env * vel


def celesta(f, dur, rng, vel=0.6):
    return fm_bell(f, dur + 1.0, ratio=4.0, index=1.0, tau=0.6) * vel


def bell(f, dur, rng, vel=0.6):
    return fm_bell(f, dur + 2.0, ratio=1.41, index=2.2, tau=1.4) * vel


def piano(f, dur, rng, vel=0.7):
    return soft_piano(f, dur + 1.2, rng, vel)


def guitar(f, dur, rng, vel=0.6):
    return pluck(f, dur + 1.0, rng, decay=0.997, bright=0.45) * vel


def staccato(f, dur, rng, vel=0.6):
    x = strings([f], max(dur, 0.18), rng, attack=0.01, release=0.08, cutoff=3500)
    return x * vel * 2.2


def low_saw(f, dur, rng, vel=0.7):
    n = n_of(dur)
    return lp(saw(f, dur, harmonics=14), 500) * adsr(n, 0.01, 0.1, 0.8, 0.06) * vel


def clank(rng, f=620, dur=0.5):
    n = n_of(dur)
    out = np.zeros(n)
    for k, r in enumerate((1.0, 2.76, 5.4)):
        out += np.sin(2 * np.pi * f * r * np.arange(n) / SR) * exp_decay(n, 0.12 / (1 + k)) / (1 + k)
    return out


# --- track buffer ------------------------------------------------------------------------------

class Track:
    def __init__(self, bpm, bars, rng, beats_per_bar=4, tail=TAIL):
        self.bpm = bpm
        self.bars = bars
        self.bpb = beats_per_bar
        self.spb = 60.0 / bpm
        self.rng = rng
        self.length = n_of(bars * beats_per_bar * self.spb)
        self.buf = np.zeros((self.length + n_of(tail), 2))

    def s(self, beat):
        return n_of(beat * self.spb)

    def put(self, x, beat, p=0.0, gain=1.0):
        place(self.buf, pan(x * gain, p) if x.ndim == 1 else x * gain, self.s(beat))

    def notes(self, inst, notes, p=0.0, gain=1.0, offset=0.0, vel=0.7, humanize=0.01):
        for b, d, m in notes:
            jitter = self.rng.uniform(-humanize, humanize) if humanize else 0.0
            x = inst(float(midi_hz(m)), d * self.spb, self.rng, vel * self.rng.uniform(0.9, 1.05))
            self.put(x, b + offset + jitter, p, gain)

    def chords_pad(self, prog, bar0, low=55, beats=None, gain=0.5, cutoff=1600, attack=0.8, kind="pad", p=0.0, count=4):
        for i, c in enumerate(prog):
            beats_c = beats or self.bpb
            dur = beats_c * self.spb
            fs = midi_hz(voicing(c, low, count))
            if kind == "pad":
                x = pad(fs, dur + 1.0, self.rng, attack=attack, release=1.2, cutoff=cutoff)
            else:
                x = strings(fs, dur + 0.6, self.rng, attack=attack, release=0.7, cutoff=cutoff)
            self.put(x, (bar0 + i * beats_c / self.bpb) * self.bpb, p, gain)

    def arp(self, inst, prog, bar0, pattern, low=50, step=0.5, gain=0.4, vel=0.6, p=0.0, count=6, beats=None):
        beats_c = beats or self.bpb
        for i, c in enumerate(prog):
            tones = voicing(c, low, count)
            k = 0
            b = 0.0
            while b < beats_c - 1e-6:
                idx = pattern[k % len(pattern)]
                if idx is not None:
                    m = tones[idx % len(tones)]
                    x = inst(float(midi_hz(m)), step * self.spb * 1.5, self.rng, vel)
                    self.put(x, bar0 * self.bpb + i * beats_c + b, p, gain)
                k += 1
                b += step

    def bassline(self, prog, bar0, rhythm=((0, 2), (2, 2)), octave=2, gain=0.6, inst=None, beats=None):
        beats_c = beats or self.bpb
        for i, c in enumerate(prog):
            m = bass_note(c, octave)
            for b, d in rhythm:
                if inst is None:
                    x = bass(float(midi_hz(m)), d * self.spb * 0.95, bright=500)
                else:
                    x = inst(float(midi_hz(m)), d * self.spb * 0.9, self.rng, 0.8)
                self.put(x, bar0 * self.bpb + i * beats_c + b, 0.0, gain)

    def drum(self, fn, beats, bar0, bars, gain=0.5, p=0.0, **kw):
        for bar in range(bars):
            for b in beats:
                self.put(fn(self.rng, **kw), (bar0 + bar) * self.bpb + b, p, gain)

    def render(self, wet=0.25, seconds=2.6, damp=5000, loop=True):
        ir = make_ir(self.rng, seconds, damp)
        y = reverb(self.buf, ir, wet)
        if loop:
            return loopify(y, self.length)
        return y[:self.length + n_of(seconds)]


def cyc(prog, times):
    return list(prog) * times


# --- the rain motif ------------------------------------------------------------------------------

MOTIF_A = "A4 D5/.5 E5/.5 F5/1.5 E5/.5 | D5 C5 A4/2"
MOTIF_B = "Bb4 C5/.5 D5/.5 F5 E5 | D5/3 r"
MOTIF_A2 = "A4 D5/.5 E5/.5 F5/1.5 G5/.5 | A5 G5/.5 F5/.5 E5/2"
MOTIF_END = "F5 E5/.5 D5/.5 C5 A4 | D5/4"


# --- tracks ----------------------------------------------------------------------------------------

@track("title")
def _(rng):
    t = Track(72, 24, rng)
    prog = ["Dm", "Bb", "F", "C", "Dm", "Gm", "Bb", "A"]
    t.chords_pad(cyc(prog, 3), 0, low=53, gain=0.45, cutoff=1400, attack=1.5)
    t.arp(piano, cyc(prog, 3), 0, [0, 2, 3, 4, 3, 2, 1, 2], low=50, step=0.5, gain=0.35, vel=0.45)
    t.bassline(cyc(prog, 2), 4, rhythm=((0, 4),), gain=0.45)
    mel = phrase(MOTIF_A, 0) + phrase(MOTIF_B, 8) + phrase(MOTIF_A2, 16) + phrase(MOTIF_END, 24)
    t.notes(piano, mel, p=0.1, gain=0.9, offset=4 * 4, vel=0.75)
    t.notes(lambda f, d, r, v: strings([f], d, r, attack=0.25, release=0.6), shift(mel, -12), p=-0.2, gain=0.8,
            offset=12 * 4, vel=0.8)
    for bar in (0, 12, 20):
        t.put(bell(float(midi_hz(62)), 3.0, rng, 0.35), bar * 4, -0.4)
    return t.render(wet=0.35, seconds=3.2)


@track("dream")
def _(rng):
    t = Track(60, 16, rng)
    prog = ["Amadd9", "Fmaj7", "Amadd9", "Esus4"]
    t.chords_pad(cyc(prog, 4), 0, low=57, gain=0.5, cutoff=2200, attack=2.0)
    # The motif heard through water: whole-tone bent, slow, on wobbling bells.
    frag = phrase("E5/2 A5 B5 C6/3 r/2 | B5/2 A5/2 F5/4", 0)
    for rep, off in enumerate((4 * 4, 12 * 4)):
        for b, d, m in frag:
            x = fm_bell(float(midi_hz(m)) * (1 + 0.01 * np.sin(rep + b)), d * t.spb + 2.5, ratio=2.01, index=1.5, tau=1.6)
            t.put(x * 0.4, off + b, -0.5 + 0.25 * (b % 4))
    for bar in range(0, 16, 2):
        x = hp(rng.standard_normal(n_of(2.5)), 4000) * np.linspace(0, 1, n_of(2.5)) ** 3 * 0.05
        t.put(x, bar * 4 + 1.5, rng.uniform(-0.7, 0.7))
    return t.render(wet=0.55, seconds=4.5, damp=3500)


@track("town")
def _(rng):
    t = Track(84, 32, rng)
    prog = ["F", "C", "Dm", "Bb", "F", "C", "Bb", "C"]
    allp = cyc(prog, 4)
    t.arp(guitar, allp, 0, [0, 2, 1, 3, 2, 1, 3, 2], low=48, step=0.5, gain=0.45, vel=0.55, p=-0.25)
    t.chords_pad(allp[4:28], 4, low=55, gain=0.3, cutoff=1300, attack=1.0)
    t.bassline(allp[4:], 4, rhythm=((0, 1.5), (1.5, 0.5), (2, 2)), gain=0.5)
    t.drum(hat, [0.5, 1.5, 2.5, 3.5], 4, 28, gain=0.12, p=0.3)
    # The motif in F major, then an answer.
    a = phrase("C5 F5/.5 G5/.5 A5/1.5 G5/.5 | F5 E5 C5/2 | D5 E5/.5 F5/.5 A5 G5 | F5/3 r", 0)
    b = phrase("A5 Bb5/.5 A5/.5 G5 F5 | E5 F5/.5 G5/.5 C5/2 | D5 F5 Bb5/1.5 A5/.5 | G5/4", 0)
    t.notes(flute, a, p=0.15, gain=0.6, offset=4 * 4, vel=0.7)
    t.notes(flute, b, p=0.15, gain=0.6, offset=8 * 4, vel=0.7)
    t.notes(piano, a, p=0.1, gain=0.8, offset=12 * 4, vel=0.65)
    t.notes(piano, b, p=0.1, gain=0.8, offset=16 * 4, vel=0.65)
    t.chords_pad(allp[12:20], 12, low=60, gain=0.35, cutoff=2600, attack=0.5, kind="strings", p=-0.3, count=3)
    t.notes(flute, a, p=0.15, gain=0.6, offset=20 * 4, vel=0.7)
    t.notes(flute, shift(phrase("A4/2 G4/2 | A4 C5 F5/2 | F5 E5/.5 D5/.5 C5 Bb4 | C5/4"), 0), p=-0.2, gain=0.35,
            offset=20 * 4, vel=0.5)
    t.notes(flute, phrase("A5 Bb5/.5 A5/.5 G5 F5 | E5 F5/.5 G5/.5 C5/2 | D5 Bb4 C5/1.5 E5/.5 | F5/4"), p=0.15,
            gain=0.6, offset=24 * 4, vel=0.7)
    return t.render(wet=0.28, seconds=2.4)


FOREST_PROG = ["Em", "D", "C", "D", "Em", "D", "Am", "B"]


@track("forest")
def _(rng):
    t = Track(90, 32, rng)
    allp = cyc(FOREST_PROG, 4)
    t.arp(guitar, allp, 0, [0, 1, 2, 1, 3, 1, 2, 1], low=52, step=0.5, gain=0.4, vel=0.5, p=0.25)
    t.chords_pad(allp, 0, low=52, gain=0.35, cutoff=1200, attack=1.2)
    t.bassline(allp[8:], 8, rhythm=((0, 3), (3, 1)), gain=0.45)
    m = phrase("B4 E5/.5 F#5/.5 G5/1.5 F#5/.5 | E5 D5 B4/2 | C5 D5/.5 E5/.5 G5 F#5 | E5/3 r", 0)
    n = phrase("G5 A5/.5 B5/.5 A5 G5 | F#5 D5 E5/2 | C5 E5 A5/1.5 G5/.5 | F#5/2 D#5/2", 0)
    t.notes(flute, m, gain=0.55, offset=8 * 4, vel=0.65, p=-0.1)
    t.notes(flute, n, gain=0.55, offset=12 * 4, vel=0.65, p=-0.1)
    t.notes(celesta, m, gain=0.35, offset=20 * 4, vel=0.5, p=0.3)
    t.notes(flute, n, gain=0.55, offset=24 * 4, vel=0.65, p=-0.1)
    return t.render(wet=0.32, seconds=2.8)


@track("forest_combat", layer_of="forest")
def _(rng):
    t = Track(90, 32, rng)
    allp = cyc(FOREST_PROG, 4)
    t.drum(taiko, [0, 2.5], 0, 32, gain=0.7)
    t.drum(taiko, [1.5, 3, 3.5], 0, 32, gain=0.3, p=0.3, f0=150)
    t.drum(hat, [0.5, 1.5, 2.5, 3.5], 0, 32, gain=0.15, p=-0.3)
    t.bassline(allp, 0, rhythm=((0, .5), (.5, .5), (1.5, .5), (2, .5), (2.5, .5), (3.5, .5)), gain=0.5, inst=low_saw)
    t.arp(staccato, allp, 0, [0, None, 0, 1, None, 1, 2, None], low=52, step=0.5, gain=0.35, vel=0.6, count=3)
    return t.render(wet=0.2, seconds=2.0)


MINE_PROG = ["Cm", "Db", "Cm", "Bb", "Cm", "Ab", "Db", "G"]


@track("mine")
def _(rng):
    t = Track(80, 28, rng)
    allp = cyc(MINE_PROG, 4)[:28]
    t.chords_pad(allp, 0, low=43, gain=0.5, cutoff=700, attack=1.5, count=3)
    t.arp(guitar, allp, 0, [0, None, None, 2, None, 1, None, None], low=40, step=0.5, gain=0.5, vel=0.55, count=3)
    m = phrase("G4/2 Ab4 G4 | F4 Eb4 C4/2 | Eb4 F4/.5 G4/.5 Bb4 Ab4 | G4/4", 0)
    for off in (4, 12, 20):
        t.notes(lambda f, d, r, v: fm_bell(f, d + 2.5, ratio=3.51, index=1.8, tau=1.2) * v, m, gain=0.45,
                offset=off * 4, vel=0.6, p=rng.uniform(-0.4, 0.4))
    for bar in range(0, 28, 4):
        t.put(clank(rng, 330, 1.5) * 0.15, bar * 4 + 3.5, 0.6)
    return t.render(wet=0.45, seconds=3.8, damp=3200)


@track("mine_combat", layer_of="mine")
def _(rng):
    t = Track(80, 28, rng)
    allp = cyc(MINE_PROG, 4)[:28]
    t.drum(lambda r: kick(r, 0.4, 100, 40), [0, 1.5, 2, 3.5], 0, 28, gain=0.7)
    t.drum(lambda r: clank(r, 620, 0.4), [1, 3], 0, 28, gain=0.22, p=0.35)
    t.drum(hat, [0.5, 1.5, 2.5, 3.5], 0, 28, gain=0.13, p=-0.3)
    t.bassline(allp, 0, rhythm=tuple((b * 0.5, 0.5) for b in range(8)), octave=1, gain=0.55, inst=low_saw)
    return t.render(wet=0.25, seconds=2.4, damp=3200)


@track("archive")
def _(rng):
    t = Track(66, 20, rng)
    prog = ["Gm", "Eb", "Bb", "F", "Gm", "Cm", "Dsus4", "D"]
    allp = cyc(prog, 3)[:20]
    t.chords_pad(allp, 0, low=55, gain=0.3, cutoff=1100, attack=1.6)
    t.arp(piano, allp, 0, [0, None, 2, None, 1, None, 3, None], low=50, step=0.5, gain=0.4, vel=0.4)
    m = phrase("D5/1.5 Eb5/.5 D5 Bb4 | C5/2 A4/2 | Bb4 D5 G5/1.5 F5/.5 | F#5/4", 0)
    t.notes(celesta, m, gain=0.4, offset=4 * 4, vel=0.55, p=0.3)
    t.notes(celesta, shift(m, -5), gain=0.35, offset=12 * 4, vel=0.5, p=-0.3)
    return t.render(wet=0.4, seconds=3.0, damp=4000)


TOWER_PROG = ["Am", "F", "G", "Em", "Am", "F", "E", "E7"]


@track("tower")
def _(rng):
    t = Track(100, 32, rng)
    allp = cyc(TOWER_PROG, 4)
    t.drum(lambda r: tick(r, 2400), [0, 1, 2, 3], 0, 32, gain=0.18, p=-0.35)
    t.drum(lambda r: tick(r, 1700), [0.5, 1.5, 2.5, 3.5], 0, 32, gain=0.1, p=0.35)
    t.arp(guitar, allp, 0, [0, 2, 4, 2, 1, 3, 4, 3], low=57, step=0.25, gain=0.3, vel=0.4, p=0.2)
    t.chords_pad(allp, 0, low=52, gain=0.32, cutoff=1500, attack=0.6, kind="strings", count=3)
    t.bassline(allp[8:], 8, rhythm=((0, 2), (2, 2)), gain=0.45)
    m = phrase("E5/2 A5 B5 | C6/1.5 B5/.5 A5 E5 | F5/2 E5 D5 | E5/4", 0)
    n = phrase("A5 G5/.5 F5/.5 E5 C5 | D5 E5 F5/2 | E5/1.5 D5/.5 C5 B4 | B4/2 G#4/2", 0)
    for off, seq_ in ((8, m), (12, n), (24, m), (28, n)):
        t.notes(bell, seq_, gain=0.4, offset=off * 4, vel=0.5, p=-0.15)
    return t.render(wet=0.3, seconds=2.6)


@track("tower_combat", layer_of="tower")
def _(rng):
    t = Track(100, 32, rng)
    allp = cyc(TOWER_PROG, 4)
    t.drum(lambda r: kick(r), [0, 2, 2.5], 0, 32, gain=0.7)
    t.drum(lambda r: snare(r), [1, 3], 0, 32, gain=0.4, p=0.1)
    t.drum(hat, [0.5, 1.5, 2.5, 3.5, 3.75], 0, 32, gain=0.14, p=-0.3)
    t.bassline(allp, 0, rhythm=tuple((b * 0.5, 0.5) for b in range(8)), gain=0.5, inst=low_saw)
    for bar, c in enumerate(allp):
        for b in (0, 1.5, 3):
            for m in voicing(c, 57, 3):
                t.put(brass(float(midi_hz(m)), 0.3, rng, 0.5), bar * 4 + b, 0.0, 0.22)
    return t.render(wet=0.2, seconds=2.0)


BOSS_PROG = ["Dm", "Dm", "Bb", "Bb", "Gm", "Gm", "A", "A7"]


def boss_base(rng, intensity):
    t = Track(120, 20, rng)
    allp = cyc(BOSS_PROG, 3)[:20]
    t.drum(lambda r: kick(r, 0.4, 120, 45), [0, 1.5, 2] + ([3, 3.5] if intensity >= 2 else []), 0, 20, gain=0.75)
    t.drum(lambda r: snare(r), [1, 3], 0, 20, gain=0.45)
    t.drum(hat, [b * (0.25 if intensity >= 3 else 0.5) for b in range(16 if intensity >= 3 else 8)], 0, 20, gain=0.12, p=-0.3)
    t.bassline(allp, 0, rhythm=tuple((b * 0.5, 0.5) for b in range(8)), octave=1 if intensity < 3 else 2, gain=0.55,
               inst=low_saw)
    # String tremolo: fast repeated chord tones.
    t.arp(staccato, allp, 0, [0, 1, 2, 1], low=50, step=0.25, gain=0.25, vel=0.5, count=3)
    return t, allp


@track("boss_1")
def _(rng):
    t, allp = boss_base(rng, 1)
    m = phrase("A4/2 D5 E5 | F5/3 E5 | D5/2 C5/2 | A4/4", 0)
    for off in (4, 12):
        t.notes(brass, shift(m, -12), gain=0.5, offset=off * 4, vel=0.7)
    return t.render(wet=0.22, seconds=2.2)


@track("boss_2")
def _(rng):
    t, allp = boss_base(rng, 2)
    t.chords_pad(allp, 0, low=62, gain=0.35, cutoff=2400, attack=0.3, kind="strings", count=3)
    m = phrase("A4 D5/.5 E5/.5 F5/1.5 E5/.5 | D5 C5 A4/2 | Bb4 C5/.5 D5/.5 F5 E5 | E5/2 C#5/2", 0)
    for off in (4, 12):
        t.notes(brass, m, gain=0.5, offset=off * 4, vel=0.75)
    t.drum(taiko, [0], 0, 20, gain=0.5)
    return t.render(wet=0.22, seconds=2.2)


@track("boss_3")
def _(rng):
    t, allp = boss_base(rng, 3)
    t.chords_pad(allp, 0, low=62, gain=0.4, cutoff=3000, attack=0.2, kind="strings", count=4)
    # The motif turned upside down, high and urgent.
    m = phrase("D6 A5/.5 G5/.5 F5/1.5 G5/.5 | A5 Bb5 D6/2 | C#6 Bb5/.5 A5/.5 G5 E5 | A5/4", 0)
    for off in (4, 12):
        t.notes(brass, m, gain=0.45, offset=off * 4, vel=0.8)
        t.notes(bell, shift(m, 12), gain=0.15, offset=off * 4, vel=0.4)
    t.drum(taiko, [0, 2], 0, 20, gain=0.55)
    return t.render(wet=0.22, seconds=2.2)


@track("victory", loop=False)
def _(rng):
    t = Track(80, 3, rng, tail=5.0)
    t.chords_pad(["F", "Bb", "F"], 0, low=53, gain=0.45, cutoff=2400, attack=0.15, kind="strings")
    t.notes(bell, phrase("C5/.5 F5/.5 A5 C6/2 | Bb5 A5 G5 D6 | C6/4"), gain=0.5, vel=0.6)
    t.notes(brass, phrase("F3/.5 C4/.5 F4/3 | Bb3/4 | F3/4"), gain=0.35, vel=0.6)
    t.put(taiko(rng, 1.2, 70), 0, 0, 0.5)
    return t.render(wet=0.35, seconds=3.0, loop=False)


@track("epilogue")
def _(rng):
    t = Track(70, 24, rng)
    prog = ["F", "Am", "Bb", "C", "Dm", "Bb", "Gm", "C"]
    allp = cyc(prog, 3)
    t.arp(piano, allp, 0, [0, 2, 4, 2, 3, 2, 4, 1], low=48, step=0.5, gain=0.35, vel=0.45)
    t.chords_pad(allp[4:20], 4, low=55, gain=0.3, cutoff=1800, attack=1.2, kind="strings", count=3)
    t.bassline(allp[4:], 4, rhythm=((0, 4),), gain=0.4)
    # The motif, finally in major and allowed to rise.
    m = phrase("C5 F5/.5 G5/.5 A5/1.5 G5/.5 | F5 E5 C5/2 | D5 F5/.5 G5/.5 Bb5 A5 | G5/3 r", 0)
    e = phrase("A5 C6/.5 Bb5/.5 A5 G5 | F5 A5 D5/2 | Bb4 D5 G5/1.5 F5/.5 | F5/4", 0)
    t.notes(piano, m, gain=0.8, offset=4 * 4, vel=0.65, p=0.1)
    t.notes(piano, e, gain=0.8, offset=8 * 4, vel=0.65, p=0.1)
    t.notes(flute, m, gain=0.45, offset=12 * 4, vel=0.6, p=-0.15)
    t.notes(flute, e, gain=0.45, offset=16 * 4, vel=0.6, p=-0.15)
    return t.render(wet=0.38, seconds=3.4)


@track("emotion", loop=False)
def _(rng):
    t = Track(60, 7, rng, tail=6.0)
    prog = ["Dm", "Bb", "F", "C", "Gm", "Asus4", "D"]
    t.chords_pad(prog, 0, low=55, gain=0.35, cutoff=1600, attack=1.5, kind="strings", count=3)
    t.arp(piano, prog, 0, [0, 2, 3, 2], low=50, step=1.0, gain=0.3, vel=0.4)
    m = phrase(MOTIF_A + " | " + MOTIF_B + " | F5 E5/.5 D5/.5 C5 E5 | F#5/4", 4)
    t.notes(piano, m, gain=0.8, vel=0.6, p=0.1)
    return t.render(wet=0.45, seconds=4.0, loop=False)
