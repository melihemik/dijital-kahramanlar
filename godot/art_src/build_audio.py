"""Oyunun bütün efekt seslerini sıfırdan sentezler (numpy) ve assets/audio/sfx altına WAV yazar.

    python build_audio.py [adlar...]
"""
import os
import sys
import wave

import numpy as np

SR = 32000
OUT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "audio", "sfx"))
rng = np.random.default_rng(7)
A4 = 440.0
NOTE = {n: i for i, n in enumerate(["C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"])}


def hz(name):
    return A4 * 2 ** ((NOTE[name[:-1]] - 9 + 12 * (int(name[-1]) - 4)) / 12)


def t_(d):
    return np.arange(int(d * SR)) / SR


def env(n, a=0.004, r=0.03):
    e = np.ones(n)
    na, nr = max(1, int(a * SR)), max(1, int(r * SR))
    e[:na] = np.linspace(0, 1, na)
    e[-nr:] *= np.linspace(1, 0, nr)
    return e


def mallet(f, d=0.5, bright=1.0):
    """Marimba benzeri yumuşak vuruş."""
    t = t_(d)
    y = np.sin(TAU * f * t) * np.exp(-t * 6.5) + 0.42 * bright * np.sin(TAU * f * 3.93 * t) * np.exp(-t * 22) + 0.16 * bright * np.sin(TAU * f * 9.4 * t) * np.exp(-t * 48)
    return y * env(len(t), 0.002, 0.05)


def bell(f, d=0.9, bright=1.0):
    t = t_(d)
    y = sum(a * np.sin(TAU * f * k * t + p) * np.exp(-t * c) for k, a, c, p in ((1, 1, 4.2, 0), (2.0, .55 * bright, 6, .4), (3.01, .35 * bright, 8, 1), (4.2, .22 * bright, 12, 2), (6.8, .10 * bright, 18, .7)))
    return y * env(len(t), 0.002, 0.08)


def sweep(f0, f1, d, power=1.0):
    t = t_(d)
    f = f0 + (f1 - f0) * (t / d) ** power
    return np.sin(TAU * np.cumsum(f) / SR)


def noise(d):
    return rng.uniform(-1, 1, int(d * SR))


def band(x, lo, hi):
    """FFT ile bant geçiren süzgeç."""
    s = np.fft.rfft(x)
    f = np.fft.rfftfreq(len(x), 1 / SR)
    g = 1 / (1 + (lo / np.maximum(f, 1)) ** 6) / (1 + (f / hi) ** 6)
    return np.fft.irfft(s * g, len(x))


def moving_band(d, c0, c1, width=0.6, power=1.0):
    """Merkezi kayan süzgeçli gürültü (vınlama)."""
    n = int(d * SR)
    x = noise(d)
    out, low, bandp = np.zeros(n), 0.0, 0.0
    k = np.linspace(0, 1, n) ** power
    fc = c0 * (c1 / c0) ** k
    g = 2 * np.sin(np.pi * np.minimum(fc, SR * 0.16) / SR)
    for i in range(n):
        low += g[i] * bandp
        high = x[i] - low - width * bandp
        bandp += g[i] * high
        out[i] = bandp
    return out / (np.abs(out).max() + 1e-9)


def place(total, *items):
    y = np.zeros(int(total * SR))
    for start, sig, gain in items:
        i = int(start * SR)
        m = min(len(sig), len(y) - i)
        if m > 0:
            y[i:i + m] += sig[:m] * gain
    return y


def room(y, wet=0.18, size=0.05):
    """Küçük oda yankısı."""
    n = len(y) + int(0.35 * SR)
    out = np.zeros(n)
    out[:len(y)] = y
    for d, g in ((0.031, .55), (0.043, .42), (0.059, .33), (0.083, .25), (0.117, .18), (0.161, .12)):
        k = int((d + size * 0.2) * SR)
        out[k:k + len(y)] += y * g * wet * 2
    return out


TAU = 2 * np.pi


def build():
    s = {}
    s["click"] = place(0.12, (0, mallet(hz("G5"), 0.10, 1.4), .8), (0.0, band(noise(0.02), 1500, 7000) * env(int(0.02 * SR), .001, .015), .25))
    s["hover"] = mallet(hz("E6"), 0.07, 0.6) * 0.5
    s["pop"] = place(0.16, (0, sweep(420, 1250, 0.05, 0.6) * env(int(0.05 * SR), .002, .03), .9), (0.0, band(noise(0.05), 700, 6000) * np.exp(-t_(0.05) * 90), .7))
    s["bubble"] = sweep(320, 980, 0.09, 1.6) * env(int(0.09 * SR), .004, .05)
    s["whoosh"] = moving_band(0.55, 350, 3200, 0.55) * np.sin(np.pi * np.linspace(0, 1, int(0.55 * SR))) ** 1.5
    s["whoosh_out"] = moving_band(0.50, 3000, 300, 0.55) * np.sin(np.pi * np.linspace(0, 1, int(0.50 * SR)) ** 0.7) ** 1.5
    s["swish"] = moving_band(0.24, 900, 3800, 0.5) * np.sin(np.pi * np.linspace(0, 1, int(0.24 * SR))) ** 1.6 * 0.7
    s["count"] = room(place(0.3, (0, mallet(hz("G4"), 0.3, 1.1), 1), (0, bell(hz("G5"), 0.3, .5), .25)), .12)
    s["go"] = room(place(0.8, *[(0.02 * i, bell(hz(n), 0.8), .6) for i, n in enumerate(("G5", "C6", "E6", "G6"))]), .2)
    s["correct"] = room(place(0.75, *[(0.075 * i, mallet(hz(n), 0.5, 1.1), .8) for i, n in enumerate(("C5", "E5", "G5", "C6"))], (0.24, bell(hz("C7"), 0.5, .7), .22)), .2)
    s["wrong"] = room(place(0.55, (0, sweep(330, 196, 0.20) * env(int(0.20 * SR), .004, .06), .55), (0.17, sweep(247, 123, 0.34, .7) * env(int(0.34 * SR), .004, .12), .65), (0.0, mallet(hz("C4"), .3, .4), .35)), .1)
    s["boing"] = (np.sin(TAU * np.cumsum(180 + 190 * np.exp(-t_(0.5) * 5) * (1 + 0.45 * np.sin(TAU * 15 * t_(0.5)))) / SR)) * np.exp(-t_(0.5) * 5) * env(int(0.5 * SR), .004, .05)
    s["hop"] = sweep(300, 720, 0.16, 0.8) * env(int(0.16 * SR), .006, .07) * 0.8
    s["land"] = place(0.16, (0, sweep(170, 70, 0.12, .6) * np.exp(-t_(0.12) * 22), 1), (0, band(noise(0.06), 200, 1800) * np.exp(-t_(0.06) * 60), .5))
    s["splash"] = place(0.75, (0, band(noise(0.7), 500, 5200) * np.exp(-t_(0.7) * 7) * env(int(0.7 * SR), .008, .1), .9), (0.05, sweep(700, 220, .22) * np.exp(-t_(.22) * 14), .3), (0.22, sweep(420, 1100, .07) * env(int(.07 * SR), .005, .04), .25), (0.34, sweep(500, 1300, .06) * env(int(.06 * SR), .005, .03), .2))
    s["rise"] = room(place(0.6, (0, moving_band(0.5, 200, 1200, .5) * np.sin(np.pi * np.linspace(0, 1, int(.5 * SR))), .55), (0.05, sweep(130, 260, 0.45) * env(int(.45 * SR), .05, .2), .4)), .1)
    s["flip"] = place(0.14, (0, moving_band(0.09, 1200, 5200, .5) * np.sin(np.pi * np.linspace(0, 1, int(.09 * SR))), .7), (0.055, mallet(hz("D6"), .08, .8), .35))
    s["deal"] = place(0.10, (0, moving_band(0.08, 2200, 5200, .4) * np.sin(np.pi * np.linspace(0, 1, int(.08 * SR))), .55))
    s["match"] = room(place(0.8, *[(0.06 * i, bell(hz(n), 0.6), .55) for i, n in enumerate(("E5", "G#5", "B5", "E6"))]), .2)
    s["coin"] = room(place(0.4, (0, bell(hz("B5"), 0.12, .7), .6), (0.07, bell(hz("E6"), 0.35, .7), .7)), .1)
    for i, n in enumerate(("C5", "D5", "E5", "G5", "A5")):
        s["dot%d" % i] = mallet(hz(n), 0.11, 0.7) * 0.75
    s["power"] = room(place(0.8, *[(0.055 * i, mallet(hz(n), 0.4, 1.3), .6) for i, n in enumerate(("C5", "G5", "C6", "E6", "G6"))], (0, moving_band(0.5, 400, 4000, .5) * np.sin(np.pi * np.linspace(0, 1, int(.5 * SR))), .22)), .2)
    s["zap"] = room(place(0.45, (0, sweep(1400, 240, 0.22, .5) * env(int(.22 * SR), .002, .08), .5), (0.10, bell(hz("G6"), .3, 1), .45), (0.16, bell(hz("C7"), .28, 1), .4)), .12)
    s["hurt"] = room(place(0.75, *[(0.11 * i, mallet(hz(n), .3, .7) + 0.35 * sweep(hz(n), hz(n) * .82, .3) * env(int(.3 * SR), .004, .1), .6) for i, n in enumerate(("A4", "F4", "D4", "A3"))]), .15)
    s["eat"] = place(0.28, (0, band(noise(0.05), 900, 4500) * np.exp(-t_(.05) * 60), .7), (0.07, band(noise(0.05), 700, 3800) * np.exp(-t_(.05) * 60), .6), (0.02, sweep(260, 620, .12) * env(int(.12 * SR), .004, .05), .5), (0.13, sweep(420, 760, .10) * env(int(.10 * SR), .004, .05), .35))
    s["star"] = room(place(0.9, *[(0.045 * i, bell(hz(n), 0.5, .8), .35) for i, n in enumerate(("E6", "G6", "B6", "D7", "E7"))]), .25)
    s["sparkle"] = room(place(0.8, *[(rng.uniform(0, .4), bell(hz(n), 0.35, .6), .22) for n in ("C7", "E7", "G7", "A6", "D7", "E6", "B6", "G6")]), .25)
    s["drumroll"] = place(1.25, *[(0.036 * i, band(noise(0.05), 180, 5200) * np.exp(-t_(.05) * 70) + .6 * sweep(210, 150, .05) * np.exp(-t_(.05) * 50), .18 + .42 * i / 30) for i in range(31)], (1.12, sweep(150, 62, .12) * np.exp(-t_(.12) * 18), .9))
    s["tada"] = room(place(1.5, *[(0, _brass(hz(n), 0.16), .28) for n in ("C5", "E5", "G5")], *[(0.17, _brass(hz(n), 1.1), .30) for n in ("C5", "E5", "G5", "C6")], (0.17, bell(hz("C7"), 1.0), .2)), .2)
    s["swap"] = place(0.26, (0, moving_band(0.22, 500, 1700, .45) * np.sin(np.pi * np.linspace(0, 1, int(.22 * SR))), .55), (0.19, sweep(220, 130, .05) * np.exp(-t_(.05) * 40), .5))
    s["lift"] = sweep(260, 620, 0.26, 1.3) * env(int(0.26 * SR), .01, .12) * 0.7
    s["drop"] = place(0.2, (0, sweep(420, 180, .11) * env(int(.11 * SR), .004, .04), .5), (0.10, band(noise(0.04), 200, 2400) * np.exp(-t_(.04) * 70), .8), (0.10, sweep(150, 90, .08) * np.exp(-t_(.08) * 30), .8))
    s["snap"] = place(0.32, (0, band(noise(0.018), 900, 7000) * np.exp(-t_(.018) * 160), .9), (0.01, mallet(hz("A5"), .25, 1.4), .7), (0.05, mallet(hz("E6"), .25, 1.2), .5))
    s["pick"] = place(0.1, (0, sweep(420, 760, .06) * env(int(.06 * SR), .003, .03), .6))
    s["slide"] = moving_band(0.35, 500, 1500, .7) * np.sin(np.pi * np.linspace(0, 1, int(.35 * SR))) * 0.45
    s["chest"] = room(place(0.9, (0, _creak(0.4), .35), (0.35, bell(hz("G5"), .5), .4), (0.42, bell(hz("C6"), .5), .4), (0.49, bell(hz("E6"), .5), .4)), .2)
    s["firework"] = room(place(1.0, (0, moving_band(0.32, 700, 2600, .2) * np.linspace(0, 1, int(.32 * SR)) ** 2, .25), (0.32, band(noise(0.55), 120, 4200) * np.exp(-t_(.55) * 8), .8), (0.40, band(noise(0.5), 3500, 9000) * np.exp(-t_(.5) * 6) * (rng.uniform(0, 1, int(.5 * SR)) > .93), .8)), .25)
    s["tick"] = mallet(hz("C6"), 0.06, 1.3) * 0.6
    s["cheer"] = _crowd(1.7)
    s["aww"] = _crowd(1.2, True)
    s["dig"] = place(0.22, (0, band(noise(0.18), 250, 1700) * np.exp(-t_(.18) * 16), .8))
    s["alarm"] = room(place(0.5, (0, mallet(hz("E5"), .2, 1.3), .7), (0.16, mallet(hz("E5"), .25, 1.3), .7)), .1)
    s["unlock"] = room(place(0.7, *[(0.09 * i, mallet(hz(n), .4, 1.2), .6) for i, n in enumerate(("G5", "B5", "D6"))], (0.27, bell(hz("G6"), .4), .4)), .2)
    # Mobil oyunların yeni sesleri
    for i, n in enumerate(("C5", "E5", "G5", "C6")):
        s["pad%d" % i] = room(place(0.8, (0, mallet(hz(n), 0.6, 1.2), .9), (0, bell(hz(n), 0.7, .5), .35)), .15)
    s["burst"] = room(place(1.5, (0, sweep(900, 110, .35, .5) * np.exp(-t_(.35) * 9), .8), (0, band(noise(0.6), 150, 6000) * np.exp(-t_(.6) * 8), .7), (0.02, sweep(140, 48, .3) * np.exp(-t_(.3) * 9), .9), *[(0.18 + 0.055 * i, bell(hz(n), 0.6, .8), .30) for i, n in enumerate(("C6", "E6", "G6", "C7", "E7", "G7"))]), .25)
    s["trash"] = place(0.5, *[(0.03 * i, band(noise(0.05), 900, 5200) * np.exp(-t_(.05) * 60), .3 + .1 * (i % 3)) for i in range(7)], (0.30, sweep(210, 90, .12) * np.exp(-t_(.12) * 22), .9))
    s["doorbell"] = room(place(1.4, (0, bell(hz("E6"), 0.8, .6), .7), (0.34, bell(hz("C6"), 1.0, .6), .7)), .2)
    s["knock"] = room(place(0.62, *[(0.16 * i, band(noise(0.05), 220, 2100) * np.exp(-t_(.05) * 75) + .8 * sweep(260, 170, .05) * np.exp(-t_(.05) * 55), .9) for i in range(3)]), .15)
    s["creak"] = place(0.5, (0, _creak(0.42), .7), (0.40, sweep(160, 90, .08) * np.exp(-t_(.08) * 30), .5))
    s["shutter"] = place(0.3, (0, band(noise(0.02), 1500, 8000) * np.exp(-t_(.02) * 140), .9), (0.075, band(noise(0.03), 900, 6000) * np.exp(-t_(.03) * 100), .8), (0.02, mallet(hz("E6"), .1, 1.4), .3))
    s["giggle"] = place(0.75, *[(0.115 * i, sweep(620 + 70 * (i % 2), 880 - 60 * i, .09, .7) * env(int(.09 * SR), .008, .04) * (1 + .4 * np.sin(TAU * 42 * t_(.09))), .8 - .06 * i) for i in range(6)])
    s["noirlang"] = _jingle()
    return s


def _jingle():
    """Noirlang açılış imzası: yumuşak akor, yükselen marimba, tepede iki çan."""
    d = 2.7
    t = t_(d)
    pad = sum(np.sin(TAU * hz(n) * t * (1 + .0009 * k)) + .35 * np.sin(TAU * hz(n) * 2 * t) for k, n in enumerate(("F3", "C4", "A4", "E5")))
    pad *= np.clip(t / .5, 0, 1) * np.clip((d - t) / 1.3, 0, 1) ** 1.5
    tune = [(0.18, "C5"), (0.34, "F5"), (0.50, "A5"), (0.66, "C6"), (0.98, "E6")]
    y = place(d, (0, pad, .10), *[(at, mallet(hz(n), .9, 1.1), .62) for at, n in tune], *[(at + .004, bell(hz(n) * 2, .8, .4), .10) for at, n in tune], (1.14, bell(hz("A6"), 1.3, .6), .34), (1.30, bell(hz("E7"), 1.2, .5), .20))
    return room(y, .28)


def _brass(f, d):
    t = t_(d)
    vib = 1 + 0.004 * np.sin(TAU * 5.5 * t)
    ph = np.cumsum(f * vib) / SR
    y = sum(np.sin(TAU * k * ph) / k ** 1.25 for k in range(1, 9))
    return y / 2.2 * env(len(t), 0.02, min(.25, d * .5)) * (0.75 + 0.25 * np.exp(-t * 6))


def _creak(d):
    t = t_(d)
    f = 90 + 70 * t / d + 14 * np.sin(TAU * 9 * t)
    saw = 2 * ((np.cumsum(f) / SR) % 1) - 1
    return band(saw, 300, 2400) * env(len(t), .03, .12)


def _crowd(d, sad=False):
    """Çocuk kalabalığı: çok sayıda kayan ünlü sesin toplamı."""
    n = int(d * SR)
    t = t_(d)
    y = np.zeros(n)
    for _ in range(26):
        f0 = rng.uniform(250, 420)
        bend = (1.0 - 0.28 * t / d) if sad else (1.0 + 0.30 * np.sin(np.pi * np.clip(t / d * rng.uniform(.8, 1.2), 0, 1)))
        f = f0 * bend * (1 + 0.012 * np.sin(TAU * rng.uniform(4, 7) * t + rng.uniform(0, 6)))
        ph = np.cumsum(f) / SR + rng.uniform()
        v = sum(np.sin(TAU * k * ph) * np.exp(-((k * f0 - fm) / 420.0) ** 2) for k in range(1, 12) for fm in ((720, 1150) if not sad else (560, 900)))
        st = rng.uniform(0, 0.12)
        y += v * np.clip((t - st) / 0.08, 0, 1)
    y += band(noise(d), 1200, 6000) * 0.45
    return y * np.sin(np.pi * np.linspace(0, 1, n) ** 0.6) ** 0.9


GAIN = {"hover": .25, "swish": .45, "deal": .4, "slide": .4, "dot0": .4, "dot1": .4, "dot2": .4, "dot3": .4, "dot4": .4, "tick": .45, "cheer": .55, "aww": .4, "whoosh": .5, "whoosh_out": .5, "drumroll": .7, "click": .55, "pick": .5, "hop": .5, "land": .6, "swap": .55, "creak": .4, "giggle": .5, "noirlang": .8}

if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    total = 0
    for name, y in build().items():
        if len(sys.argv) > 1 and name not in sys.argv[1:]:
            continue
        y = np.asarray(y, float)
        y = y / (np.abs(y).max() + 1e-9) * GAIN.get(name, .72)
        y[-int(.004 * SR):] *= np.linspace(1, 0, int(.004 * SR))
        data = (np.clip(y, -1, 1) * 32767).astype("<i2").tobytes()
        with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
            w.setnchannels(1)
            w.setsampwidth(2)
            w.setframerate(SR)
            w.writeframes(data)
        total += len(data)
    print("ses yazıldı, toplam %.0f KB" % (total / 1024))
