"""Anlatıcının bütün cümlelerini seslendirir: data/*.json -> assets/voice/<anahtar>.ogg

    python build_voice.py --voice tr_TR-fettah-medium.onnx [--check whisper_klasörü] [--force] [anahtarlar...]

Ses, açık kaynaklı Piper modeliyle üretilir ve küçük bir robota yakışacak biçimde tizleştirilir.
--check verilirse her cümle konuşma tanımayla dinlenir; iyi anlaşılmayan yeniden üretilir, en iyisi seçilir.
Kendi seslendirmenizi kullanmak için aynı adla .ogg dosyası koymanız yeterlidir.
"""
import argparse
import difflib
import hashlib
import json
import os
import re
import subprocess
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
DATA = os.path.normpath(os.path.join(HERE, "..", "data"))
OUT = os.path.normpath(os.path.join(HERE, "..", "assets", "voice"))
SEMITONES = 4.0
SPEED = 0.80


def slug(text):
    """Seçenek yazılarının dosya adı; Voice.slug (GDScript) ile aynıdır."""
    table = str.maketrans("çğıöşüâîÇĞİÖŞÜI", "cgiosuaicgiosui")
    return re.sub(r"[^a-z0-9]+", "_", text.translate(table).lower()).strip("_")


def collect():
    def load(name):
        with open(os.path.join(DATA, name + ".json"), encoding="utf-8") as f:
            return json.load(f)

    todo = dict(load("lines"))
    for tip in load("tips"):
        todo["tip_" + tip["id"]] = tip["text"]
    for q in load("questions"):
        todo["q_%d" % q["id"]] = q["q"]
        todo["why_%d" % q["id"]] = q["why"]
        for option in q["options"]:
            todo["opt_" + slug(option["text"])] = option["text"] + "."
    words = load("words")
    for group in ("cards", "private", "public"):
        for item in words[group]:
            todo[("card_" if group == "cards" else "secret_") + item["id"]] = item["say"] + ("" if item["say"][-1] in ".!?" else ".")
    return todo


def plain(text):
    text = text.replace("İ", "i").replace("I", "ı").lower().replace("digital", "dijital")
    for number, word in (("1", " bir "), ("2", " iki "), ("3", " üç "), ("4", " dört ")):
        text = text.replace(number, word)
    return re.sub(r"[^a-zçğıöşüâ]+", " ", text).strip()


def likeness(a, b):
    a, b = plain(a).replace(" ", ""), plain(b).replace(" ", "")
    return difflib.SequenceMatcher(None, a, b, autojunk=False).ratio()


def trim(x, sr):
    loud = np.convolve(np.abs(x), np.ones(sr // 100) / (sr // 100), "same")
    on = np.where(loud > 0.012 * max(1e-6, np.abs(x).max()))[0]
    return x[max(0, on[0] - sr // 50): min(len(x), on[-1] + sr // 12)] if len(on) else x


def robot(x, sr):
    """Tizleştirme, hafif metalik tını, dolgun ve eşit ses düzeyi."""
    x = trim(x, sr)
    ratio = 2 ** (SEMITONES / 12)
    n = int(len(x) / ratio)
    x = np.interp(np.arange(n) * ratio, np.arange(len(x)), x)
    comb = np.zeros_like(x)
    for delay, gain in ((0.0043, 0.20), (0.0071, 0.13)):
        d = int(delay * sr)
        comb[d:] += gain * x[:-d]
    x = x + comb
    spectrum = np.fft.rfft(x)
    f = np.fft.rfftfreq(len(x), 1 / sr)
    spectrum *= 1 / (1 + (130 / np.maximum(f, 1)) ** 4) * (1 + 0.45 / (1 + (2600 / np.maximum(f, 1)) ** 2))
    x = np.fft.irfft(spectrum, len(x))
    level = np.sqrt(np.convolve(x * x, np.ones(sr // 25) / (sr // 25), "same") + 1e-9)
    x = x * (np.maximum(level, 0.02 * level.max()) / level.max()) ** -0.28
    x = np.tanh(x / np.sqrt(np.mean(x * x)) * 0.17 * 1.15) * 0.92
    fade = sr // 60
    x[:fade] *= np.linspace(0, 1, fade)
    x[-fade * 2:] *= np.linspace(1, 0, fade * 2)
    return np.concatenate([x, np.zeros(sr // 20)]).astype(np.float32)


class Speaker:
    def __init__(self, path):
        from piper_tts import PiperVoice, SynthesisConfig
        self.voice = PiperVoice.load(path)
        self.config = SynthesisConfig
        self.sr = self.voice.config.sample_rate

    def say(self, text, take):
        c = self.config(length_scale=[1.0, 1.06, 0.96, 1.12, 1.0][take % 5] / SPEED, noise_scale=[0.55, 0.4, 0.667, 0.3, 0.2][take % 5], noise_w_scale=[0.7, 0.6, 0.8, 0.4, 0.3][take % 5])
        return robot(np.concatenate([k.audio_float_array for k in self.voice.synthesize(text, c)]).astype(np.float64), self.sr)


class Listener:
    def __init__(self, folder):
        import sherpa_onnx
        name = os.path.basename(os.path.normpath(folder)).rsplit("-", 1)[1]
        part = lambda kind: os.path.join(folder, name + "-" + kind)
        self.rec = sherpa_onnx.OfflineRecognizer.from_whisper(encoder=part("encoder.int8.onnx"), decoder=part("decoder.int8.onnx"), tokens=part("tokens.txt"), language="tr", task="transcribe", num_threads=2)

    def hear(self, x, sr):
        y = np.interp(np.arange(int(len(x) * 16000 / sr)) * sr / 16000, np.arange(len(x)), x)
        s = self.rec.create_stream()
        s.accept_waveform(16000, np.concatenate([np.zeros(4000), y, np.zeros(8000)]).astype(np.float32))
        self.rec.decode_stream(s)
        return s.result.text.strip()


def write(path, x, sr):
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "f32le", "-ar", str(sr), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "2", path], input=x.tobytes(), check=True)


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("names", nargs="*")
    ap.add_argument("--voice", required=True)
    ap.add_argument("--check", default="")
    ap.add_argument("--force", action="store_true")
    ap.add_argument("--takes", type=int, default=5, help="iyi anlaşılmayan cümle en çok kaç kez denensin")
    ap.add_argument("--part", default="0/1", help="işi bölmek için: 0/2 ve 1/2")
    a = ap.parse_args()
    os.makedirs(OUT, exist_ok=True)
    todo = collect()
    stamp_path = os.path.join(OUT, "index.json")
    known = json.load(open(stamp_path, encoding="utf-8")) if os.path.exists(stamp_path) else {}
    names = a.names or list(todo)
    part, parts = map(int, a.part.split("/"))
    names = [n for i, n in enumerate(names) if i % parts == part]
    fresh = lambda n: known.get(n) == hashlib.md5(todo[n].encode()).hexdigest()[:10] and os.path.exists(os.path.join(OUT, n + ".ogg"))
    names = [n for n in names if a.force or not fresh(n)]
    speaker = Speaker(a.voice)
    listener = Listener(a.check) if a.check else None
    weak, seconds = [], 0.0
    for name in names:
        best = (-1.0, None, "")
        for take in range(a.takes if listener else 1):
            x = speaker.say(todo[name], take)
            heard = listener.hear(x, speaker.sr) if listener else todo[name]
            score = likeness(heard, todo[name])
            if score > best[0]:
                best = (score, x, heard)
            if best[0] >= 0.94:
                break
        write(os.path.join(OUT, name + ".ogg"), best[1], speaker.sr)
        seconds += len(best[1]) / speaker.sr
        print("%.2f %4.1fs %-26s %s%s" % (best[0], len(best[1]) / speaker.sr, name, todo[name], "" if best[0] >= 0.94 else "   << " + best[2]), flush=True)
        if best[0] < 0.8:
            weak.append(name)
        # Başka parça da yazıyor olabilir: önce diskteki son hâli al.
        known = json.load(open(stamp_path, encoding="utf-8")) if os.path.exists(stamp_path) else {}
        known[name] = hashlib.md5(todo[name].encode()).hexdigest()[:10]
        with open(stamp_path + ".%d" % part, "w", encoding="utf-8") as f:
            json.dump(known, f, ensure_ascii=False, indent="\t", sort_keys=True)
        os.replace(stamp_path + ".%d" % part, stamp_path)
    print("bitti: %d satır, %.0f sn ses, zayıf: %s" % (len(names), seconds, weak or "yok"))
    sys.exit(0)
