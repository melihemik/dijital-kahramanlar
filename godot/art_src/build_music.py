"""Oyunun bütün müziklerini notadan başlayarak sentezler (numpy) ve assets/audio/music altına OGG yazar.

    python build_music.py [adlar...] [--check]

Her parça kesintisiz döngüdür: sona taşan sesler ve yankı başa sarılır.
--check: ses üretmeden ölçü uzunluklarını ve ezgi/akor uyumunu denetler.
"""
import os
import re
import subprocess
import sys
import wave
from functools import lru_cache
from multiprocessing import Pool

import numpy as np

SR = 44100
TAU = 2 * np.pi
OUT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "audio", "music"))
STEP = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}
QUALITY = {
    "": (0, 4, 7), "m": (0, 3, 7), "7": (0, 4, 7, 10), "m7": (0, 3, 7, 10), "maj7": (0, 4, 7, 11), "6": (0, 4, 7, 9), "m6": (0, 3, 7, 9),
    "m7b5": (0, 3, 6, 10), "sus4": (0, 5, 7), "9": (0, 4, 7, 10, 14), "add9": (0, 4, 7, 14), "dim": (0, 3, 6),
}


# ---------------------------------------------------------------- nota okuma

def midi(name):
    m = re.fullmatch(r"([A-G])([#b]?)(-?\d)", name)
    return 12 * (int(m[3]) + 1) + STEP[m[1]] + {"#": 1, "b": -1, "": 0}[m[2]]


def hz(n):
    return 440.0 * 2 ** ((n - 69) / 12)


class Chord:
    def __init__(self, text):
        body, _, low = text.partition("/")
        m = re.fullmatch(r"([A-G][#b]?)(.*)", body)
        self.name = text
        self.root = midi(m[1] + "4") % 12
        self.tones = [(self.root + i) % 12 for i in QUALITY[m[2]]]
        self.shape = QUALITY[m[2]]
        self.low = midi(low + "4") % 12 if low else self.root

    def bass(self, floor=40):
        return floor + (self.low - floor) % 12

    def fifth(self, floor=40):
        return self.bass(floor) + (7 if self.low == self.root and 7 in self.shape else (self.root - self.low) % 12 or 12)

    def voicing(self, floor, count=4):
        """floor'dan yukarı doğru en yakın akor sesleri."""
        out, n = [], floor
        while len(out) < count:
            if n % 12 in self.tones:
                out.append(n)
            n += 1
        return out


def chords(text, bar):
    """'C | Dm G7 | F' -> [(vuruş, süre, Chord)]"""
    out = []
    for i, part in enumerate(text.split("|")):
        names = part.split()
        for k, name in enumerate(names):
            out.append((i * bar + k * bar / len(names), bar / len(names), Chord(name)))
    return out


def tune(text, bar):
    """'E5:1 G5:.5 r:2.5 | ...' -> [(vuruş, süre, midi)]; her ölçünün boyunu denetler."""
    out = []
    for i, part in enumerate(text.split("|")):
        at = 0.0
        for token in part.split():
            name, length = token.split(":")
            if name != "r":
                out.append((i * bar + at, float(length), midi(name)))
            at += float(length)
        assert abs(at - bar) < 1e-6, f"ölçü {i + 1} uzunluğu {at}: {part}"
    return out


def chord_at(plan, beat):
    for at, length, chord in plan:
        if at <= beat + 1e-6 < at + length:
            return chord
    return plan[-1][2]


def under(notes, plan):
    """İkinci ses: her notanın en az bir küçük üçlü altındaki akor sesi."""
    out = []
    for at, length, n in notes:
        k = n - 3
        while k % 12 not in chord_at(plan, at).tones:
            k -= 1
        out.append((at, length, k))
    return out


def shift(notes, beats, tones=0):
    return [(a + beats, d, n + tones) for a, d, n in notes]


# ---------------------------------------------------------------- çalgılar

noise_rng = np.random.default_rng(11)


def tt(d):
    return np.arange(int(d * SR)) / SR


def ends(y, a=0.003, r=0.03):
    n = len(y)
    na, nr = min(n, max(1, int(a * SR))), min(n, max(1, int(r * SR)))
    y[:na] *= np.linspace(0, 1, na)
    y[-nr:] *= np.linspace(1, 0, nr)
    return y


def band(x, lo, hi):
    s = np.fft.rfft(x)
    f = np.fft.rfftfreq(len(x), 1 / SR)
    s *= 1 / (1 + (lo / np.maximum(f, 1)) ** 6) / (1 + (f / hi) ** 6)
    return np.fft.irfft(s, len(x))


def hiss(d, lo, hi):
    y = band(noise_rng.uniform(-1, 1, int(d * SR)), lo, hi)
    return y / (np.abs(y).max() + 1e-9)


def partials(f, d, rows):
    t = tt(d)
    y = np.zeros(len(t))
    for ratio, amp, fall, phase in rows:
        if f * ratio < 15500:
            y += amp * np.sin(TAU * f * ratio * t + phase) * np.exp(-t * fall)
    return y


def pluck(f, d, v, fall=1.0, spot=0.23):
    """Naylon telli çalgı (ukulele, arp)."""
    k = np.arange(1, 15)
    amp = np.abs(np.sin(np.pi * k * spot)) / k ** (1.35 - 0.25 * v)
    s = (f / 300) ** 0.35
    y = partials(f, min(2.2, d + 1.0), [(q * (1 + 0.00012 * q * q), a, (1.5 + 0.85 * q) * s * fall, 0.3 * q) for q, a in zip(k, amp)])
    n = int(0.010 * SR)
    y[:n] += hiss(0.010, 1500, 5200)[:n] * np.linspace(1, 0, n) * 0.16 * v
    return ends(y, 0.0015, 0.08)


def pizz(f, d, v):
    y = pluck(f, 0.1, v, 4.4, 0.18)
    t = tt(len(y) / SR)[:len(y)]
    return ends(y + 0.25 * np.sin(TAU * 190 * t) * np.exp(-t * 60), 0.002, 0.05)


def kalimba(f, d, v):
    y = partials(f, 1.7, [(1, 1, 3.0, 0), (2.0, .16, 5, .5), (5.95, .24 * v, 17, 1), (8.4, .10 * v, 30, 2)])
    t = tt(1.7)
    return ends(y + 0.22 * np.sin(TAU * 130 * t) * np.exp(-t * 55), 0.002, 0.1)


def glock(f, d, v):
    return ends(partials(f, 2.0, [(1, 1, 2.6, 0), (2.756, .30 * v, 5.0, .4), (5.404, .16 * v, 9, 1), (8.93, .06 * v, 16, 2)]), 0.001, 0.1)


def marimba(f, d, v):
    y = partials(f, 1.0, [(1, 1, 5.0, 0), (3.93, .26 * v, 19, .3), (9.6, .09 * v, 44, 1)])
    t = tt(1.0)
    return ends(y + 0.18 * np.sin(TAU * 150 * t) * np.exp(-t * 70), 0.002, 0.08)


def vibes(f, d, v):
    t = tt(d + 1.4)
    y = partials(f, d + 1.4, [(1, 1, 1.7, 0), (4.0, .20 * v, 4.4, .6), (10.1, .05 * v, 14, 1)])
    return ends(y * (1 + 0.16 * np.sin(TAU * 5.3 * t)), 0.002, 0.35)


def toy(f, d, v):
    """Oyuncak piyano / müzik kutusu."""
    y = partials(f, 1.5, [(1, 1, 3.6, 0), (2.0, .22, 5, .2), (2.83, .24 * v, 8, .5), (5.7, .12 * v, 15, 1), (9.3, .05 * v, 28, 2)])
    n = int(.006 * SR)
    y[:n] += hiss(.006, 2500, 8000)[:n] * .10 * np.linspace(1, 0, n)
    return ends(y, 0.001, 0.1)


def steel(f, d, v):
    """Çelik davul: ikinci selen sonradan açılır."""
    t = tt(1.5)
    ph = TAU * f * (t + 0.00025 * (1 - np.exp(-t * 40)))
    bloom = 1 - np.exp(-t * 45)
    y = np.sin(ph) * np.exp(-t * 3.2) + .62 * bloom * np.sin(2.003 * ph) * np.exp(-t * 4.4) + .26 * bloom * np.sin(3.01 * ph) * np.exp(-t * 6.5)
    y += .16 * v * np.sin(4.05 * ph) * np.exp(-t * 10) + .08 * v * np.sin(5.2 * ph) * np.exp(-t * 16)
    return ends(y, 0.003, 0.12)


def blow(f, d, v, tones, air, vibrato, attack, slide=0.0, release=0.09):
    n = d + release
    t = tt(n)
    sway = 1 + vibrato * np.sin(TAU * 5.4 * t) * np.clip((t - 0.22) / 0.25, 0, 1) - slide * np.exp(-t * 38)
    ph = TAU * np.cumsum(f * sway) / SR
    y = sum(a * np.sin((k + 1) * ph + 0.2 * k) for k, a in enumerate(tones) if f * (k + 1) < 14000)
    if air > 0:
        y = y + air * hiss(n, f * 0.9, f * 3.2) * (0.5 + 1.6 * np.exp(-t * 26))
    shape = np.clip(t / attack, 0, 1) ** 0.8 * (0.86 + 0.14 * np.exp(-t * 5)) * np.clip((n - t) / release, 0, 1)
    return y * shape


def whistle(f, d, v):
    return blow(f, d * 0.94, v, (1, .07, .02), .05, .0075, .045, .030)


def flute(f, d, v):
    return blow(f, d * 0.96, v, (1, .34, .11, .045, .015), .06, .0055, .050, .006)


def clarinet(f, d, v):
    return blow(f, d * 0.92, v, (1, .05, .50, .04, .26, .03, .12, .02, .05), .012, .003, .026, .004, .06) * 0.8


def brass(f, d, v):
    t = tt(d + 0.08)
    y = np.zeros(len(t))
    for k in range(1, 13):
        if f * k < 12000:
            y += np.sin(TAU * f * k * t + 0.1 * k) / k ** 1.05 * np.exp(-0.16 * k * (1 - np.clip(t / 0.035, 0, 1)) * 5) * np.exp(-t * 0.45 * k)
    return ends(y * 0.6, 0.012, 0.08)


def strings(f, d, v):
    """Kısa yaylılar."""
    t = tt(d + 0.10)
    y = np.zeros(len(t))
    for c in (-7, 0, 6):
        g = f * 2 ** (c / 1200)
        for k in range(1, 15):
            if g * k < 9000:
                y += np.sin(TAU * g * k * t + k * c) / k ** 1.25
    return ends(y * 0.25, 0.020, 0.10)


def pad(f, d, v):
    t = tt(d + 0.55)
    y = np.zeros(len(t))
    for c, p in ((-6, 0.0), (0, 1.3), (7, 2.6)):
        g = f * 2 ** (c / 1200)
        for k in range(1, 7):
            y += np.sin(TAU * g * k * t + p * k) / k ** 1.9
    return y * 0.33 * np.clip(t / 0.34, 0, 1) ** 1.3 * np.clip((d + 0.55 - t) / 0.55, 0, 1) ** 1.2


def epiano(f, d, v):
    t = tt(d + 0.6)
    y = np.sin(TAU * f * t + (0.5 + 1.1 * v) * np.exp(-t * 4.5) * np.sin(TAU * f * t)) * np.exp(-t * 2.0)
    y += 0.10 * v * np.sin(TAU * f * 14 * t) * np.exp(-t * 24) * (f * 14 < 15000)
    return ends(y, 0.003, min(0.35, d))


def bass(f, d, v):
    """Yumuşak akustik bas."""
    y = partials(f, d + 0.12, [(1, 1, 1.9, 0), (2, .50, 3.2, .3), (3, .26, 5, .5), (4, .12, 7.5, .8), (5, .06, 11, 1)])
    n = int(.02 * SR)
    y[:n] += hiss(.02, 300, 1600)[:n] * .10 * np.linspace(1, 0, n)
    return ends(y, 0.004, 0.09)


def funk(f, d, v):
    """Parlak dans bası: üst selenler hızla kapanır."""
    t = tt(d + 0.05)
    y = np.zeros(len(t))
    for k in range(1, 16):
        if f * k < 7000:
            y += np.sin(TAU * f * k * t) / k ** 0.9 * np.exp(-t * (1.2 + 2.3 * (k - 1)))
    return ends(y * 0.75, 0.003, 0.04)


def lead(f, d, v):
    t = tt(d + 0.07)
    sway = 1 + 0.005 * np.sin(TAU * 5.6 * t) * np.clip((t - 0.2) / 0.2, 0, 1)
    ph = TAU * np.cumsum(f * sway) / SR
    y = np.zeros(len(t))
    for k in (1, 2, 3, 4, 5, 7, 9):
        if f * k < 12000:
            y += np.sin(k * ph) * {1: 1, 2: .32, 3: .38, 4: .12, 5: .20, 7: .10, 9: .05}[k] * np.exp(-t * 0.5 * (k - 1))
    return ends(y * 0.62 * (0.72 + 0.28 * np.exp(-t * 7)), 0.008, 0.06)


def clav(f, d, v):
    y = pluck(f, 0.12, 1.0, 2.6, 0.11)
    return ends(y, 0.001, 0.05)


PITCHED = {k: globals()[k] for k in ("pluck", "pizz", "kalimba", "glock", "marimba", "vibes", "toy", "steel", "whistle", "flute", "clarinet", "brass", "strings", "pad", "epiano", "bass", "funk", "lead", "clav")}


# ---------------------------------------------------------------- vurmalılar

def drum(name):
    if name in ("kick", "softkick"):
        t = tt(0.34)
        hard = name == "kick"
        y = np.sin(TAU * np.cumsum(47 + (95 if hard else 60) * np.exp(-t * 34)) / SR) * np.exp(-t * (11 if hard else 14))
        y[:300] += hiss(300 / SR, 900, 4500)[:300] * (0.32 if hard else 0.09) * np.linspace(1, 0, 300)
        return ends(y, 0.001, 0.05)
    if name == "snare":
        t = tt(0.26)
        return ends(0.55 * np.sin(TAU * np.cumsum(178 + 60 * np.exp(-t * 60)) / SR) * np.exp(-t * 26) + 0.62 * hiss(0.26, 1300, 9000) * np.exp(-t * 19), 0.001, 0.04)
    if name == "brush":
        t = tt(0.20)
        return ends(hiss(0.20, 1800, 8500) * np.exp(-t * 22) * np.clip(t / 0.008, 0, 1), 0.001, 0.04)
    if name == "clap":
        t = tt(0.26)
        e = sum(np.where(t >= s, np.exp(-(t - s) * c), 0) for s, c in ((0, 220), (0.010, 220), (0.021, 200), (0.031, 24)))
        return ends(hiss(0.26, 950, 5200) * e * 0.6, 0.0005, 0.05)
    if name == "snap":
        t = tt(0.16)
        return ends(hiss(0.16, 1700, 4200) * np.exp(-t * 62) + 0.5 * np.sin(TAU * 2350 * t) * np.exp(-t * 75), 0.0005, 0.03)
    if name in ("hat", "openhat"):
        d = 0.07 if name == "hat" else 0.28
        t = tt(d)
        return ends(hiss(d, 7200, 14500) * np.exp(-t * (70 if name == "hat" else 13)), 0.0005, 0.02)
    if name == "shaker":
        t = tt(0.10)
        return ends(hiss(0.10, 5200, 11500) * np.clip(t / 0.018, 0, 1) * np.exp(-t * 38), 0.001, 0.02)
    if name == "tamb":
        t = tt(0.24)
        ring = sum(np.sin(TAU * f * t + f) for f in (6150, 8120, 9730, 11050)) * 0.16
        return ends((hiss(0.24, 6000, 13500) * 0.7 + ring) * np.exp(-t * 21), 0.001, 0.04)
    if name in ("congahi", "congalo", "bongohi", "bongolo"):
        f = {"congahi": 305, "congalo": 200, "bongohi": 520, "bongolo": 390}[name]
        t = tt(0.32)
        y = np.sin(TAU * np.cumsum(f * (1 + 0.16 * np.exp(-t * 50))) / SR) * np.exp(-t * 15)
        return ends(y + 0.25 * hiss(0.32, 900, 4200) * np.exp(-t * 75), 0.001, 0.05)
    if name in ("woodhi", "woodlo"):
        f = 1180 if name == "woodhi" else 830
        t = tt(0.12)
        return ends(np.sin(TAU * f * t) * np.exp(-t * 48) + 0.4 * np.sin(TAU * f * 1.51 * t) * np.exp(-t * 70), 0.0007, 0.03)
    if name == "triangle":
        return ends(partials(1, 1.1, [(4180, 1, 4.6, 0), (6790, .6, 5.5, 1), (9150, .35, 7, 2), (12100, .2, 9, 3)]) * 0.5, 0.001, 0.2)
    if name in ("tomhi", "tommid", "tomlo"):
        f = {"tomhi": 190, "tommid": 138, "tomlo": 96}[name]
        t = tt(0.42)
        return ends(np.sin(TAU * np.cumsum(f * (1 + 0.45 * np.exp(-t * 24))) / SR) * np.exp(-t * 10) + 0.12 * hiss(0.42, 400, 2600) * np.exp(-t * 45), 0.001, 0.08)
    if name == "crash":
        t = tt(1.8)
        return ends(hiss(1.8, 4200, 14000) * np.exp(-t * 2.8) * 0.8, 0.002, 0.3)
    if name == "bell":
        t = tt(0.3)
        return ends((np.sin(TAU * 562 * t) + 0.8 * np.sin(TAU * 845 * t)) * np.exp(-t * 17) * 0.5, 0.001, 0.05)
    raise KeyError(name)


@lru_cache(maxsize=4096)
def sound(kind, n, length, loud):
    if kind in PITCHED:
        return PITCHED[kind](hz(n), length, loud).astype(np.float32)
    return drum(kind).astype(np.float32)


# ---------------------------------------------------------------- parça ve karışım

class Song:
    def __init__(self, bpm, bar, bars, swing=0.0, seed=1):
        self.bpm, self.bar, self.bars, self.swing = bpm, bar, bars, swing
        self.beat = 60.0 / bpm
        self.size = int(round(bars * bar * self.beat * SR))
        self.dry = np.zeros((2, self.size), np.float32)
        self.wet = np.zeros((2, self.size), np.float32)
        self.pumped = np.zeros((2, self.size), np.float32)
        self.rng = np.random.default_rng(seed)
        self.kicks = []

    def time(self, beat):
        whole = np.floor(beat)
        part = beat - whole
        if self.swing > 0:
            half = 0.5 + self.swing
            part = part / 0.5 * half if part < 0.5 else half + (part - 0.5) / 0.5 * (1 - half)
        return (whole + part) * self.beat

    def hit(self, kind, beat, length=0.5, note=60, gain=1.0, pan=0.0, send=0.18, loose=0.004, pump=False):
        loud = gain * self.rng.uniform(0.9, 1.06)
        seconds = max(0.05, self.time(beat + length) - self.time(beat))
        y = sound(kind, note, round(seconds, 3), round(min(1.0, 0.35 + 0.65 * min(1.0, gain)), 1))
        start = int((self.time(beat) + self.rng.uniform(-loose, loose)) * SR) % self.size
        a = (pan + 1) * np.pi / 4
        for side, g in ((0, np.cos(a) * loud), (1, np.sin(a) * loud)):
            for bus, amount in ((self.pumped if pump else self.dry, 1.0), (self.wet, send)):
                if amount > 0:
                    self._wrap(bus[side], start, y, g * amount)
        if kind == "kick":
            self.kicks.append(start)

    def _wrap(self, bus, start, y, gain):
        at, done = start, 0
        while done < len(y):
            n = min(len(y) - done, self.size - at)
            bus[at:at + n] += y[done:done + n] * gain
            done += n
            at = 0

    def play(self, kind, notes, gain=1.0, pan=0.0, send=0.2, **more):
        for at, length, n in notes:
            strong = 1.0 if at % self.bar == 0 else (0.94 if at % 1 == 0 else 0.86)
            self.hit(kind, at, length, n, gain * strong, pan, send, **more)

    def beat_box(self, pattern, first, last, gain=1.5):
        """pattern: {'kick': 'x...x...'} — her satır bir ölçüdür, büyük harf vurgudur."""
        for kind, (line, g, pan, send) in pattern.items():
            cell = self.bar / len(line)
            for b in range(first, last):
                for i, c in enumerate(line):
                    if c != ".":
                        self.hit(kind, b * self.bar + i * cell, 0.25, 60, g * gain * {"x": 0.72, "X": 1.0, "o": 0.42}[c], pan, send, 0.003)

    def mix(self, room=1.5, wet=0.9, pump=0.0):
        out = self.dry.astype(float)
        duck = np.ones(self.size)
        if pump > 0:
            t = np.arange(int(0.30 * SR)) / SR
            dip = 1 - pump * np.exp(-t * 11) * np.clip(t / 0.006, 0, 1)
            for k in self.kicks:
                idx = (k + np.arange(len(dip))) % self.size
                duck[idx] = np.minimum(duck[idx], dip)
        out += self.pumped * duck
        rng = np.random.default_rng(3)
        n = int(room * SR)
        t = np.arange(n) / SR
        for side in range(2):
            ir = band(rng.normal(0, 1, n), 260, 6500) * np.exp(-t * 4.6 / room) * np.clip((t - 0.010) / 0.012, 0, 1)
            for d, g in ((0.017, .5), (0.029, .4), (0.041, .34), (0.058, .26)):
                ir[int((d + 0.003 * side) * SR)] += g * 9
            ir /= np.sqrt((ir ** 2).sum())
            full = np.zeros(self.size)
            full[:n] = ir
            out[side] += np.fft.irfft(np.fft.rfft(self.wet[side] * duck) * np.fft.rfft(full), self.size) * wet
        return master(out)


def round_smooth(x, seconds):
    """Döngüsel (başı sonuna bağlı) yumuşatma."""
    n = len(x)
    f = np.fft.rfftfreq(n, 1 / SR)
    return np.fft.irfft(np.fft.rfft(x) / (1 + (f * seconds * 2.2) ** 2), n)


def loudness(y):
    """Yaklaşık LUFS (K ağırlığı)."""
    n = y.shape[1]
    f = np.maximum(np.fft.rfftfreq(n, 1 / SR), 1)
    k = 1 / (1 + (60 / f) ** 4) * (1 + 1.5 / (1 + (1700 / f) ** 2)) ** 2 / (1 + 0.0)
    power = sum((np.abs(np.fft.rfft(c)) ** 2 * k).sum() * 2 / n ** 2 for c in y)
    return -0.691 + 10 * np.log10(power)


def master(y, target=-17.0):
    f = np.fft.rfftfreq(y.shape[1], 1 / SR)
    # Çok pesleri at, tizleri hafif aç (telefon hoparlörü için gövdeyi 200-400 Hz'te koru).
    eq = 1 / (1 + (38 / np.maximum(f, 1)) ** 6) ** 0.5 * (1 + 0.18 / (1 + (5200 / np.maximum(f, 1)) ** 2)) * (1 - 0.10 * np.exp(-((f - 320) / 160) ** 2))
    y = np.stack([np.fft.irfft(np.fft.rfft(c) * eq, len(c)) for c in y])
    y *= 10 ** ((target + 1.5 - loudness(y)) / 20)
    level = np.sqrt(np.maximum(round_smooth((y ** 2).mean(0), 0.06), 1e-9))
    knee = 10 ** (-17 / 20)
    y *= np.minimum(1.0, (np.maximum(level, 1e-6) / knee) ** -0.42)
    y *= 10 ** ((target - loudness(y)) / 20)
    ceiling = 0.89
    return np.where(np.abs(y) < 0.6, y, np.sign(y) * (0.6 + (ceiling - 0.6) * np.tanh((np.abs(y) - 0.6) / (ceiling - 0.6))))


# ---------------------------------------------------------------- eşlik kalıpları

def arp(plan, floor, order, cell=0.5, count=4):
    out = []
    for at, length, chord in plan:
        tones = chord.voicing(floor, count)
        for i in range(int(round(length / cell))):
            out.append((at + i * cell, cell, tones[order[i % len(order)]]))
    return out


def stabs(plan, floor, beats, length, count=3):
    """Akoru verilen vuruşlarda birlikte çalar."""
    out = []
    for at, span, chord in plan:
        for b in beats:
            if b < span - 1e-6:
                out += [(at + b, length, n) for n in chord.voicing(floor, count)]
    return out


def strum(song, kind, plan, floor, strokes, gain, pan, count=4, send=0.15):
    """strokes: (vuruş, yön, güç); teller peş peşe tınlar."""
    for at, span, chord in plan:
        tones = chord.voicing(floor, count)
        for b, way, power in strokes:
            if b < span - 1e-6:
                row = tones if way > 0 else tones[::-1]
                for i, n in enumerate(row):
                    song.hit(kind, at + b + 0.020 * i / song.beat * 0.6, 0.5, n, gain * power * (0.92 if i else 1.0), pan + 0.08 * (i - 1.5), send, 0.002)


def low(plan, beats, floor=36):
    """beats: (vuruş, süre, 'r'|'5'|'8'|'3')"""
    out = []
    for at, span, chord in plan:
        base = chord.bass(floor)
        for b, length, what in beats:
            if b < span - 1e-6:
                third = next((base + k for k in (3, 4) if (base + k) % 12 in chord.tones), base + 7)
                out.append((at + b, length, {"r": base, "5": chord.fifth(floor), "8": base + 12, "3": third}[what]))
    return out


def walk(plan, floor=36):
    """Yürüyen bas: kök, üçlü, beşli ve sonraki köke yarım ses yaklaşma."""
    out = []
    for i, (at, span, chord) in enumerate(plan):
        base = chord.bass(floor)
        nxt = plan[(i + 1) % len(plan)][2].bass(floor)
        line = [base, next(base + k for k in (3, 4) if (base + k) % 12 in chord.tones), chord.fifth(floor), nxt - 1 if nxt > base else nxt + 1]
        steps = int(round(span))
        for k in range(steps):
            out.append((at + k, 0.8, line[k] if steps == 4 else line[(0, 3)[k]]))
    return out


# ---------------------------------------------------------------- parçalar

SONGS = {}


def song(fn):
    SONGS[fn.__name__] = fn
    return fn


def score(bar, parts):
    """[(akorlar, ezgi)] bölümlerini uç uca ekler."""
    plan, line, at = [], [], 0.0
    for harmony, melody in parts:
        c = chords(harmony, bar)
        plan += [(a + at, d, k) for a, d, k in c]
        line.append(shift(tune(melody, bar), at) if melody else [])
        at += len(harmony.split("|")) * bar
    return plan, line, at


def section(plan, first, last, bar):
    return [c for c in plan if first * bar <= c[0] < last * bar]


@song
def hub():
    """Gezegen: sıcak, merak uyandıran; kalimba ve ıslık."""
    a = ("F | C/E | Dm7 | Bbmaj7 | F/A | Bb | Gm7 | C7",
         "C5:1 F5:1 A5:1.5 G5:.5 | G5:1 E5:1 C5:2 | D5:1 F5:1 A5:1.5 C6:.5 | A5:1 F5:1 D5:2 | C5:1 F5:1 A5:1.5 G5:.5 | F5:1 D5:1 Bb4:1 D5:1 | G5:1.5 F5:.5 D5:1 F5:1 | E5:3 r:1")
    a2 = ("F | C/E | Dm7 | Bbmaj7 | F/A | Bb | C7 | F",
          "C5:1 F5:1 A5:1.5 G5:.5 | G5:1 C6:1 G5:1 E5:1 | F5:1 A5:1 D6:1.5 C6:.5 | A5:1 F5:1 D5:1 F5:1 | C6:1.5 A5:.5 F5:1 A5:1 | Bb5:1 G5:.5 F5:.5 D5:1 F5:1 | E5:1 G5:1 Bb5:1 G5:1 | F5:3 r:1")
    b = ("Dm | Am7 | Bb | F/A | Gm7 | F/A | Bb | C",
         "A5:2 F5:1 D5:1 | C6:2 A5:1 E5:1 | D5:1 F5:1 Bb5:1.5 A5:.5 | A5:1 G5:.5 F5:.5 C5:2 | Bb5:2 G5:1 D5:1 | A5:2 F5:1 C5:1 | D5:1 F5:1 G5:.5 F5:1.5 | G5:3 r:1")
    plan, line, beats = score(4, [a, a2, b, a2])
    s = Song(100, 4, 32, 0.0, 1)
    yield plan, line
    s.play("pluck", arp(plan, 53, (0, 2, 1, 3, 2, 3, 1, 2)), 0.25, -0.35, 0.25)
    s.play("pad", stabs(plan, 53, (0,), 4.0, 4), 0.085, 0.1, 0.5, loose=0)
    s.play("bass", low(plan, ((0, 1.6, "r"), (2, 1.2, "5"), (3.5, .5, "r"))), 0.50, 0.0, 0.05)
    s.play("kalimba", line[0] + line[1], 0.52, 0.12, 0.34)
    s.play("glock", shift(line[1], 0, 12), 0.085, 0.4, 0.5)
    s.play("whistle", line[2], 0.27, 0.05, 0.45)
    s.play("kalimba", arp(section(plan, 16, 24, 4), 65, (0, 1, 2, 1), 1.0), 0.18, 0.45, 0.4)
    s.play("whistle", line[3], 0.21, -0.1, 0.45)
    s.play("kalimba", line[3], 0.42, 0.15, 0.34)
    s.play("kalimba", under(line[3], plan), 0.24, 0.45, 0.34)
    for at, notes in ((31, "C6 A5 F5 C5"), (63, "A5 C6 F6 A6"), (95, "G5 C6 E6 G6"), (127, "F6 C6 A5 F5")):
        for i, n in enumerate(notes.split()):
            s.hit("glock", at + 0.25 * i, 0.5, midi(n), 0.10, 0.5 - 0.3 * i, 0.6)
    s.beat_box({"shaker": ("xoXoxoXo", 0.13, 0.5, 0.1), "softkick": ("X...x...", 0.42, 0.0, 0.03)}, 0, 32)
    s.beat_box({"snap": ("..X...X.", 0.20, -0.25, 0.35), "triangle": ("X.......", 0.05, 0.6, 0.4)}, 8, 32)
    s.beat_box({"tamb": ("....x...", 0.10, 0.55, 0.2)}, 16, 32)
    yield s.mix(1.8, 0.85)


@song
def party():
    """Balon şenliği: ukulele, el çırpma, çan ve minik üflemeliler."""
    a = ("C | C | F | G | C | Am | Dm7 G7 | C",
         "G5:.5 E5:.5 G5:.5 A5:1 G5:.5 E5:1 | C5:.5 D5:.5 E5:1 G5:2 | A5:.5 F5:.5 A5:.5 C6:1 A5:.5 F5:1 | G5:.5 F5:.5 D5:1 B4:1 D5:1 | G5:.5 E5:.5 G5:.5 A5:1 G5:.5 E5:1 | C6:1 B5:.5 A5:1 E5:.5 A5:1 | F5:.5 A5:.5 G5:.5 F5:.5 D5:.5 F5:.5 B4:1 | C5:1 E5:.5 G5:.5 C6:1 r:1")
    b = ("F | G | Em | Am | F | G | C | G7",
         "A5:1 A5:.5 G5:.5 F5:1 A5:1 | B5:1 B5:.5 A5:.5 G5:1 B5:1 | G5:.5 B5:.5 E6:1 B5:1 G5:1 | A5:1 C6:1 E6:1 C6:1 | A5:1 A5:.5 G5:.5 F5:1 C6:1 | B5:.5 C6:.5 D6:1 B5:1 G5:1 | C6:1 G5:.5 E5:.5 G5:1 C6:1 | D6:.5 C6:.5 B5:.5 A5:.5 G5:1 r:1")
    plan, line, beats = score(4, [a, a, b, a])
    s = Song(126, 4, 32, 0.0, 2)
    yield plan, line
    strum(s, "pluck", plan, 60, ((0, 1, 1.0), (1, 1, .8), (1.5, -1, .55), (2.5, -1, .7), (3, 1, .85), (3.5, -1, .5)), 0.145, -0.35)
    s.play("bass", low(plan, ((0, .9, "r"), (1.5, .4, "r"), (2, .9, "5"), (3.5, .4, "3"))), 0.42, 0.0, 0.04)
    s.play("glock", line[0] + line[1] + line[3], 0.21, 0.25, 0.3)
    s.play("flute", line[1] + line[3], 0.20, -0.1, 0.3)
    s.play("toy", line[0] + line[1] + line[3], 0.27, 0.1, 0.22)
    s.play("marimba", under(line[3], plan), 0.28, 0.4, 0.25)
    s.play("flute", line[2], 0.25, 0.0, 0.3)
    s.play("glock", shift(line[2], 0, 0), 0.10, 0.3, 0.35)
    s.play("brass", stabs(section(plan, 16, 24, 4), 58, (1.5, 3.0), 0.22, 3), 0.085, 0.4, 0.25)
    s.play("marimba", arp(section(plan, 8, 16, 4), 60, (0, 2, 1, 2, 3, 2, 1, 2)), 0.20, 0.5, 0.2)
    s.beat_box({"kick": ("X...X.x.", 0.44, 0.0, 0.02), "clap": ("..X...X.", 0.30, 0.12, 0.25), "tamb": ("xoXoxoXo", 0.10, 0.45, 0.15)}, 0, 16)
    s.beat_box({"kick": ("X.X.X.X.", 0.42, 0.0, 0.02), "clap": ("..X...XX", 0.32, 0.12, 0.25), "tamb": ("XoXoXoXo", 0.12, 0.45, 0.15), "hat": (".x.x.x.x", 0.10, -0.4, 0.1)}, 16, 32)
    for b in (0, 16, 24):
        s.hit("crash", b * 4, 1, 60, 0.13, -0.3, 0.3)
    for b in (15, 23, 31):
        s.beat_box({"tomhi": ("....x.x.", 0.3, -0.3, 0.15), "tommid": (".....x..", 0.3, 0.0, 0.15), "tomlo": (".......X", 0.36, 0.3, 0.15)}, b, b + 1)
    yield s.mix(1.1, 0.7)


@song
def garden():
    """Solucan bahçesi: sallanarak yürüyen klarnet, pizzicato ve ıslık."""
    a = ("G | Em | Am7 | D7 | G | C | D7 | G",
         "B4:1 D5:.5 B4:.5 G4:1 B4:1 | E5:1 D5:.5 B4:.5 G4:2 | C5:1 E5:.5 C5:.5 A4:1 C5:1 | F#5:1 E5:.5 C5:.5 A4:2 | B4:1 D5:.5 G5:.5 B5:1 G5:1 | A5:.5 G5:.5 E5:1 C5:1 E5:1 | D5:.5 E5:.5 F#5:1 A5:1 F#5:1 | G5:2 r:2")
    b = ("C | G | A7 | D7 | C | G | Am7 D7 | G",
         "E5:1.5 G5:.5 C6:1 G5:1 | D5:1.5 G5:.5 B5:2 | C#5:1 E5:.5 G5:.5 A5:1 G5:1 | F#5:1 D5:1 A5:2 | E5:1.5 G5:.5 C6:1 E6:1 | D6:1 B5:1 G5:2 | A5:1 C6:1 A5:.5 F#5:.5 D5:1 | G5:2 r:2")
    plan, line, beats = score(4, [a, b, a, b])
    s = Song(114, 4, 32, 0.14, 3)
    yield plan, line
    s.play("pizz", low(plan, ((0, .5, "r"), (2, .5, "5")), 43), 0.55, 0.0, 0.12)
    s.play("bass", low(plan, ((0, .8, "r"), (2, .8, "5"))), 0.34, 0.0, 0.03)
    s.play("pizz", stabs(plan, 59, (1, 3), 0.3, 3), 0.20, -0.4, 0.2)
    s.play("clarinet", line[0], 0.27, -0.05, 0.25)
    s.play("whistle", line[1], 0.26, 0.1, 0.4)
    s.play("clarinet", shift(under(line[1], plan), 0, 0), 0.13, -0.3, 0.25)
    s.play("clarinet", line[2], 0.24, -0.05, 0.25)
    s.play("marimba", shift(line[2], 0, 12), 0.20, 0.35, 0.25)
    s.play("whistle", line[3], 0.25, 0.1, 0.4)
    s.play("marimba", under(line[3], plan), 0.26, 0.4, 0.25)
    for at, notes in ((30, "B5 G5 D5 B4"), (62, "D5 G5 B5 D6"), (94, "B5 G5 D5 B4"), (126, "D5 E5 F#5 A5")):
        for i, n in enumerate(notes.split()):
            s.hit("marimba", at + 0.5 * i, 0.5, midi(n), 0.34, 0.4, 0.3)
    s.beat_box({"woodhi": ("X.....x.", 0.10, 0.45, 0.2), "woodlo": ("...x....", 0.10, 0.30, 0.2), "brush": ("..X...X.", 0.17, -0.15, 0.15), "softkick": ("X...x...", 0.40, 0, 0.02), "shaker": ("oxoxoxox", 0.08, 0.5, 0.1)}, 0, 32)
    yield s.mix(1.3, 0.75)


@song
def sea():
    """Hazine yolu: çelik davul, kongalar ve ada esintisi."""
    a = ("D | D | G | A7 | D | Bm | G A7 | D",
         "F#5:.75 A5:.75 F#5:.5 D5:1 r:.5 A4:.5 | D5:.75 F#5:.75 A5:.5 F#5:2 | B5:.75 A5:.75 G5:.5 D5:1 r:.5 D5:.5 | E5:.75 G5:.75 E5:.5 C#5:2 | F#5:.75 A5:.75 D6:.5 A5:1 F#5:1 | B5:.75 D6:.75 B5:.5 F#5:2 | G5:.5 B5:.5 A5:.5 G5:.5 E5:.5 C#5:.5 E5:1 | D5:2 r:2")
    b = ("G | D | A7 | D | G | D | Em7 A7 | D",
         "B5:1.5 A5:.5 G5:1 B5:1 | A5:1.5 F#5:.5 D5:2 | C#5:.5 E5:.5 A5:1 G5:1 E5:1 | F#5:1 A5:1 D6:2 | D6:1.5 B5:.5 G5:1 B5:1 | A5:1.5 F#5:.5 D5:1 F#5:1 | G5:1 B5:1 A5:.5 G5:.5 E5:1 | D5:2 r:2")
    plan, line, beats = score(4, [a, a, b, a])
    s = Song(108, 4, 32, 0.0, 4)
    yield plan, line
    strum(s, "pluck", plan, 57, ((0.5, 1, .8), (1.5, 1, .9), (2.5, 1, .8), (3.5, -1, .9)), 0.17, -0.4)
    s.play("bass", low(plan, ((0, 1.2, "r"), (1.5, .9, "5"), (3, .8, "8"))), 0.52, 0, 0.04)
    s.play("steel", line[0], 0.38, 0.05, 0.28)
    s.play("steel", line[1], 0.36, 0.05, 0.28)
    s.play("steel", under(line[1], plan), 0.20, 0.4, 0.28)
    s.play("flute", line[2], 0.24, 0.0, 0.4)
    s.play("steel", arp(section(plan, 16, 24, 4), 62, (0, 1, 2, 1, 3, 2, 1, 2)), 0.13, 0.45, 0.3)
    s.play("steel", line[3], 0.36, 0.05, 0.28)
    s.play("flute", line[3], 0.13, -0.2, 0.4)
    s.play("marimba", under(line[3], plan), 0.26, 0.4, 0.25)
    s.play("pad", stabs(plan, 57, (0,), 4.0, 3), 0.05, 0.0, 0.4, loose=0)
    s.beat_box({"congahi": ("..x..xX...x.x.X.", 0.22, 0.35, 0.18), "congalo": ("X.......X..x....", 0.26, 0.2, 0.15), "shaker": ("XoxoXoxoXoxoXoxo", 0.10, -0.5, 0.1), "softkick": ("X.....x.X.......", 0.42, 0, 0.02)}, 0, 32)
    s.beat_box({"woodhi": ("X..X..X...X.X...", 0.08, -0.35, 0.2)}, 8, 32)
    s.beat_box({"triangle": ("..X...X.", 0.035, 0.6, 0.3)}, 16, 24)
    yield s.mix(1.4, 0.75)


@song
def sneaky():
    """Dedektif yürüyüşü: parmak şıklatma, yürüyen bas, klarnet sorar marimba yanıtlar."""
    a = ("Dm6 | Dm6 | Gm6 | A7 | Dm6 | Bb7 | A7 | Dm",
         "D5:.5 r:.5 F5:.5 r:.5 A5:.5 G#5:.5 A5:1 | r:4 | G5:.5 r:.5 Bb5:.5 r:.5 D6:.5 C#6:.5 D6:1 | r:4 | D5:.5 r:.5 F5:.5 r:.5 A5:.5 G#5:.5 A5:1 | Bb5:.5 G#5:.5 F5:.5 D5:.5 Bb4:1 r:1 | C#5:.5 E5:.5 G5:.5 Bb5:.5 A5:1 E5:1 | D5:1 r:3")
    b = ("Gm7 | C7 | Fmaj7 | Bbmaj7 | Em7b5 | A7 | Dm | A7",
         "D5:1 F5:1 G5:1 Bb5:1 | Bb5:1.5 G5:.5 E5:2 | C5:1 E5:1 F5:1 A5:1 | A5:1.5 F5:.5 D5:2 | G5:1 Bb5:1 D6:1 Bb5:1 | C#6:1.5 A5:.5 G5:1 E5:1 | F5:.5 E5:.5 D5:1 A4:1 D5:1 | C#5:1 E5:1 r:2")
    plan, line, beats = score(4, [a, b, a, b])
    reply = tune("r:4 | r:1 F5:.5 D5:.5 B4:.5 A4:.5 r:1 | r:4 | r:1 E5:.5 C#5:.5 A4:.5 G4:.5 r:1 | r:4 | r:4 | r:4 | r:1.5 A4:.5 D5:.5 F5:.5 D5:1", 4)
    s = Song(104, 4, 32, 0.15, 5)
    yield plan, line + [reply]
    s.play("pizz", walk(plan, 38), 0.62, 0.0, 0.14)
    s.play("bass", walk(plan, 38), 0.26, 0.0, 0.03)
    s.play("clarinet", line[0] + line[2], 0.30, -0.12, 0.28)
    s.play("marimba", reply + shift(reply, 64), 0.42, 0.35, 0.28)
    s.play("vibes", line[1] + line[3], 0.32, 0.12, 0.4)
    s.play("clarinet", under(line[3], plan), 0.14, -0.3, 0.3)
    s.play("epiano", stabs(plan, 57, (1.5,), 0.4, 3), 0.075, -0.4, 0.25)
    s.play("pizz", stabs(section(plan, 16, 24, 4), 62, (1, 3), .3, 3), 0.12, 0.45, 0.25)
    s.beat_box({"snap": ("..X...X.", 0.26, 0.2, 0.35), "hat": ("X.xoX.xo", 0.07, -0.4, 0.1), "softkick": ("X.....x.", 0.36, 0, 0.02)}, 0, 32)
    s.beat_box({"brush": ("..x...x.", 0.10, -0.1, 0.15), "triangle": ("X.......", 0.035, 0.6, 0.4)}, 8, 32)
    yield s.mix(1.5, 0.8)


@song
def action():
    """Virüs avı: koşturan marimba, davullar ve kahramanca ezgi."""
    a = ("Em | Em | C | D | Em | G | C | D",
         "E5:1.5 B4:.5 E5:.5 F#5:.5 G5:1 | F#5:.5 G5:.5 F#5:.5 E5:.5 B4:2 | C5:1.5 E5:.5 G5:1 C6:1 | A5:1 F#5:1 D5:2 | E5:1.5 B4:.5 E5:.5 F#5:.5 G5:1 | B5:1 A5:.5 G5:.5 D5:2 | E5:.5 G5:.5 C6:1 A5:1 G5:1 | F#5:1 A5:1 D6:1 r:1")
    b = ("Am | Em | C | G | Am | Em | C | D",
         "C6:1 A5:1 E5:1 A5:1 | B5:1.5 G5:.5 E5:2 | G5:.5 C6:.5 E6:1 C6:1 G5:1 | D6:1.5 B5:.5 G5:2 | C6:1 A5:1 E5:1 A5:1 | B5:1.5 G5:.5 E5:1 G5:1 | E6:1 D6:.5 C6:.5 G5:1 C6:1 | D6:2 A5:1 F#5:1")
    c = ("C | D | Em | Em | C | D | G | B7", "")
    plan, line, beats = score(4, [a, a, b, c, a])
    s = Song(140, 4, 40, 0.0, 6)
    yield plan, line
    s.play("marimba", arp(plan, 64, (0, 2, 3, 2, 1, 2, 3, 2)), 0.17, 0.35, 0.18)
    s.play("strings", stabs(plan, 52, (0, .5, 1.5, 2, 3, 3.5), 0.26, 3), 0.10, -0.35, 0.22)
    s.play("bass", low(plan, ((0, .45, "r"), (.5, .45, "r"), (1.5, .45, "r"), (2, .45, "r"), (3, .45, "5"), (3.5, .45, "r")), 40), 0.34, 0, 0.03)
    s.play("lead", line[0] + line[1] + line[4], 0.25, 0.0, 0.25)
    s.play("flute", line[1] + line[4], 0.15, -0.15, 0.3)
    s.play("brass", line[2], 0.19, 0.05, 0.3)
    s.play("lead", line[2], 0.10, 0.15, 0.25)
    s.play("brass", under(line[4], plan), 0.075, 0.3, 0.3)
    s.play("glock", arp(section(plan, 24, 32, 4), 76, (0, 1, 2, 3, 2, 1, 2, 1)), 0.11, 0.3, 0.35)
    s.play("strings", stabs(section(plan, 24, 32, 4), 64, (0,), 3.8, 3), 0.09, 0.1, 0.4)
    s.beat_box({"kick": ("X..xX...", 0.46, 0, 0.02), "snare": ("..X...X.", 0.30, 0.05, 0.18), "hat": ("XxXxXxXx", 0.09, -0.4, 0.08), "tomlo": ("X.....x.", 0.22, 0.3, 0.15)}, 0, 24)
    s.beat_box({"kick": ("X...X...", 0.42, 0, 0.02), "tomhi": ("..x..x..", 0.24, -0.3, 0.2), "tommid": (".x....x.", 0.24, 0.1, 0.2), "tomlo": ("X...X..x", 0.28, 0.35, 0.2), "shaker": ("XoxoXoxo", 0.10, 0.5, 0.1)}, 24, 32)
    s.beat_box({"kick": ("X..xX.x.", 0.46, 0, 0.02), "snare": ("..X...Xx", 0.30, 0.05, 0.18), "hat": ("XxXxXxXx", 0.09, -0.4, 0.08), "tamb": (".x.x.x.x", 0.08, 0.5, 0.15)}, 32, 40)
    for b in (0, 8, 16, 32):
        s.hit("crash", b * 4, 1, 60, 0.15, -0.3, 0.3)
    yield s.mix(1.0, 0.65)


@song
def care():
    """Sakin vals: müzik kutusu, flüt ve yumuşak yaylı dolgu."""
    a = ("C | Am | F | G | C | Em | F | G | Am | Em | F | C | Dm | G7 | C | C",
         "E5:1 G5:1 C6:1 | A5:2 E5:1 | F5:1 A5:1 C6:1 | B5:2 G5:1 | E5:1 G5:1 C6:1 | B5:1 G5:1 E5:1 | A5:2 F5:1 | G5:3 | C6:1.5 B5:.5 A5:1 | G5:2 E5:1 | A5:1 G5:1 F5:1 | E5:2 C5:1 | D5:1 F5:1 A5:1 | G5:1 F5:1 D5:1 | C5:3 | r:3")
    b = ("F | C | Dm | Am | F | C | D7 | G | F | C/E | Dm | Am | F | G7 | C | C",
         "A5:2 C6:1 | G5:2 E5:1 | F5:2 A5:1 | E5:2 C5:1 | A5:2 C6:1 | E6:2 C6:1 | D6:1 C6:1 A5:1 | B5:3 | A5:2 C6:1 | G5:2 C6:1 | F5:1 A5:1 D6:1 | C6:2 A5:1 | F5:1 G5:1 A5:1 | B5:1 A5:1 G5:1 | C6:3 | r:3")
    end = ("C | Am | F | G | C | F | G7 | C", "E5:1 G5:1 C6:1 | A5:2 E5:1 | F5:1 A5:1 C6:1 | B5:2 G5:1 | E5:1 G5:1 C6:1 | A5:1 C6:1 A5:1 | G5:1 F5:1 D5:1 | C5:3")
    plan, line, beats = score(3, [a, b, end])
    s = Song(112, 3, 40, 0.0, 7)
    yield plan, line
    s.play("bass", low(plan, ((0, 2.4, "r"),)), 0.42, 0, 0.05)
    s.play("epiano", stabs(plan, 57, (1, 2), 0.7, 3), 0.085, -0.3, 0.3)
    s.play("pluck", arp(plan, 60, (0, 1, 2, 3, 2, 1)), 0.13, 0.4, 0.35)
    s.play("pad", stabs(plan, 55, (0,), 3.0, 4), 0.085, 0, 0.5, loose=0)
    s.play("toy", line[0], 0.42, 0.05, 0.38)
    s.play("flute", line[1], 0.23, -0.05, 0.42)
    s.play("toy", under(line[1], plan), 0.17, 0.3, 0.4)
    s.play("toy", line[2], 0.40, 0.05, 0.38)
    s.play("flute", line[2], 0.12, -0.2, 0.42)
    s.play("vibes", [c for c in arp(section(plan, 14, 16, 3) + section(plan, 30, 32, 3), 72, (0, 1, 2, 3, 2, 1))], 0.13, 0.4, 0.45)
    s.beat_box({"triangle": ("X..", 0.03, 0.55, 0.5), "shaker": (".xx", 0.07, 0.4, 0.15), "softkick": ("X..", 0.26, 0, 0.02)}, 0, 40)
    yield s.mix(2.0, 0.95)


@song
def dance():
    """Mola dansı: diskoya göz kırpan neşeli ritim (112 vuruş; pist ışıklarıyla aynı)."""
    a = ("Fmaj7 | G6 | Em7 | Am7 | Fmaj7 | G6 | Em7 | Am7",
         "A5:.75 C6:.75 A5:.5 r:.5 G5:.5 A5:1 | B5:.75 D6:.75 B5:.5 r:.5 A5:.5 G5:1 | G5:.5 G5:.5 r:.5 B5:.5 r:.5 G5:.5 E5:1 | A5:.75 C6:.75 E6:.5 D6:.5 C6:.5 A5:1 | A5:.75 C6:.75 A5:.5 r:.5 G5:.5 A5:1 | B5:.75 D6:.75 B5:.5 r:.5 D6:.5 E6:1 | D6:.5 B5:.5 r:.5 G5:.5 r:.5 B5:.5 D6:1 | C6:1 A5:1 r:2")
    b = ("Dm7 | Em7 | Fmaj7 | G6 | Dm7 | Em7 | Fmaj7 | G6",
         "F5:1 A5:.5 F5:.5 D5:1 r:1 | G5:1 B5:.5 G5:.5 E5:1 r:1 | A5:1 C6:.5 A5:.5 F5:1 r:1 | B5:.5 A5:.5 B5:.5 D6:.5 G5:2 | F5:1 A5:.5 F5:.5 D5:1 r:1 | G5:1 B5:.5 G5:.5 E5:1 r:1 | A5:.5 C6:.5 E6:1 C6:1 A5:1 | B5:1 D6:1 G6:1 r:1")
    plan, line, beats = score(4, [a, b, a, b])
    s = Song(112, 4, 32, 0.0, 8)
    yield plan, line
    s.play("funk", low(plan, ((0, .4, "r"), (.5, .3, "8"), (1.5, .3, "8"), (1.75, .2, "r"), (2, .4, "r"), (2.5, .3, "8"), (3, .3, "5"), (3.5, .3, "8")), 36), 0.28, 0, 0.03, loose=0.002)
    s.play("epiano", stabs(plan, 57, (.5, 1.5, 2.75, 3.5), 0.22, 4), 0.085, -0.35, 0.2, pump=True)
    s.play("pad", stabs(plan, 60, (0,), 4.0, 4), 0.075, 0, 0.35, loose=0, pump=True)
    s.play("clav", arp(plan, 64, (0, 2, 1, 3, 2, 0, 3, 1, 2, 0, 1, 3, 2, 3, 1, 2), 0.25), 0.09, 0.45, 0.15, loose=0.002)
    s.play("lead", line[0], 0.24, 0.0, 0.25)
    s.play("marimba", line[1], 0.34, 0.1, 0.25)
    s.play("whistle", line[1], 0.12, -0.15, 0.4)
    s.play("lead", line[2], 0.22, 0.0, 0.25)
    s.play("glock", line[2], 0.10, 0.35, 0.35)
    s.play("lead", under(line[2], plan), 0.075, -0.3, 0.25)
    s.play("marimba", line[3], 0.34, 0.1, 0.25)
    s.play("brass", line[3], 0.085, -0.1, 0.3)
    s.beat_box({"kick": ("X.X.X.X.", 0.50, 0, 0.01), "clap": ("..X...X.", 0.33, 0.08, 0.22), "openhat": (".X.X.X.X", 0.10, -0.35, 0.08), "tamb": ("xoXoxoXo", 0.08, 0.5, 0.12)}, 0, 32)
    s.beat_box({"congahi": ("..x..x....x..xX.", 0.18, 0.4, 0.15), "congalo": ("x......x.x......", 0.20, 0.3, 0.15)}, 8, 32)
    s.beat_box({"bell": ("X.X.X.XX", 0.05, -0.5, 0.15)}, 16, 24)
    for b in (0, 8, 16, 24):
        s.hit("crash", b * 4, 1, 60, 0.13, -0.3, 0.3)
    for b in (7, 15, 23, 31):
        s.beat_box({"snare": ("....x.xx", 0.26, 0.1, 0.2)}, b, b + 1)
    yield s.mix(0.9, 0.6, 0.42)


# ---------------------------------------------------------------- denetim ve yazma

def check(name):
    """Ezginin güçlü vuruşlardaki notaları akorla uyumlu mu?"""
    plan, lines = next(SONGS[name]())
    odd = 0
    total = 0
    for line in lines:
        for at, length, n in line:
            if at % 1 == 0:
                chord = chord_at(plan, at)
                gap = min(min((n - t) % 12, (t - n) % 12) for t in chord.tones)
                total += 1
                # Yarım ses sürtüşen uzun nota kulağı tırmalar.
                if gap == 1 and length >= 1:
                    odd += 1
                    print(f"  {name}: vuruş {at:g} ({chord.name}) nota {n % 12} sürtüşüyor")
    print(f"{name}: {len(plan)} akor, {total} vurgulu nota, {odd} sürtüşme")
    return odd


def make(name):
    steps = SONGS[name]()
    next(steps)
    y = next(steps)
    os.makedirs(OUT, exist_ok=True)
    path = os.path.join(OUT, name)
    data = (np.clip(y, -1, 1).T * 32767).astype("<i2").tobytes()
    with wave.open(path + ".wav", "wb") as w:
        w.setnchannels(2)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(data)
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", path + ".wav", "-c:a", "libvorbis", "-q:a", "3", "-map_metadata", "-1", path + ".ogg"], check=True)
    os.remove(path + ".wav")
    seam = float(np.abs(y[:, 0] - y[:, -1]).max())
    f = np.fft.rfftfreq(y.shape[1], 1 / SR)
    p = np.abs(np.fft.rfft(y.mean(0))) ** 2
    share = [p[(f >= a) & (f < b)].sum() / p.sum() * 100 for a, b in ((30, 200), (200, 800), (800, 3000), (3000, 16000))]
    return "%-8s %5.1f sn  %5.1f LUFS  tepe %.2f  bağ %.3f  pes/orta/tiz %%: %s  %d KB" % (name, y.shape[1] / SR, loudness(y), np.abs(y).max(), seam, " ".join("%.0f" % v for v in share), os.path.getsize(path + ".ogg") // 1024)


if __name__ == "__main__":
    names = [n for n in sys.argv[1:] if not n.startswith("--")] or list(SONGS)
    bad = sum(check(n) for n in names)
    if "--check" not in sys.argv:
        with Pool(min(3, len(names))) as pool:
            for text in pool.imap_unordered(make, names):
                print(text, flush=True)
