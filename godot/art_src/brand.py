"""Noirlang logosu: noirlang_logo.png'den (beyaz, saydam zemin) çıkarılan 3B oyuncak ve arayüz çıkartması.

Harflerin biçimi değiştirilmez. Arkalarındaki yuvarlak mor dolgu, oyundaki başlıkların kalın dış çizgisidir.
    python build.py noirlang_logo   # 3B model
    python brand.py                 # arayüz çıkartması (assets/images/brand/noirlang.png)
"""
import os

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
LOGO = os.path.join(HERE, "noirlang_logo.png")
MARGIN = 100          # resimde logonun çevresindeki boşluk (piksel)
RIM = 44              # mor dolgunun harflerden taşması (piksel)


def _alpha():
    return np.asarray(Image.open(LOGO).getchannel("A"), dtype=float) / 255.0


def _far():
    """Her pikselin harflere uzaklığı."""
    from scipy.ndimage import distance_transform_edt
    return distance_transform_edt(_alpha() < 0.5)


def _thin(line, slack):
    """Kapalı çizgiyi, en çok `slack` piksel saparak az noktaya indirir (Douglas-Peucker)."""
    def cut(a, b):
        if b - a < 2:
            return []
        p, q, mid = line[a], line[b], line[a + 1:b]
        way = q - p
        size = np.hypot(*way)
        off = np.hypot(*(mid - p).T) if size < 1e-9 else np.abs(way[0] * (mid[:, 1] - p[1]) - way[1] * (mid[:, 0] - p[0])) / size
        k = int(off.argmax())
        return [] if off[k] <= slack else cut(a, a + 1 + k) + [a + 1 + k] + cut(a + 1 + k, b)
    half = int(np.hypot(*(line - line[0]).T).argmax())
    last = len(line) - 1
    return line[[0] + cut(0, half) + [half] + cut(half, last)]


def outlines(field, level, slack):
    """Resimdeki sınır çizgileri; logo ortada, yüksekliği 2 birim."""
    from contourpy import contour_generator
    high, wide = field.shape
    unit = 2.0 / (high - 2 * MARGIN)
    found = []
    for line in contour_generator(z=field).lines(level):
        if len(line) > 40:
            points = _thin(line, slack)
            found.append([((x - (wide - 1) / 2) * unit, ((high - 1) / 2 - y) * unit) for x, y in points])
    return found


def noirlang_logo():
    """Letters: beyaz harfler (oyunda alttan yukarı dolar). Base: arkadaki mor dolgu."""
    from kit import Model, shape
    m = Model("noirlang_logo")
    base = shape(outlines(_far(), RIM, 0.35), 0.40, 0.07, 5).move(0, 0.09, 0).grad("#6d38e6", "#a47dff").mat("shine")
    m.node("Base", [base])
    m.node("Letters", [shape(outlines(_alpha(), 0.5, 0.35), 0.16, 0.011, 2).move(0, -0.09, 0).col("#ffffff").mat("shine")])
    return m


noirlang_logo.opts = dict(ao=False)
ALL = [noirlang_logo]


def sticker():
    letters = _alpha()
    rim = np.clip(RIM + 0.5 - _far(), 0.0, 1.0)
    high, wide = letters.shape
    ramp = np.linspace(0.0, 1.0, high)[:, None, None]
    color = np.array([0x9A, 0x6E, 0xFF]) * (1 - ramp) + np.array([0x6A, 0x36, 0xDC]) * ramp
    color = np.broadcast_to(color, (high, wide, 3)) * (1 - letters[..., None]) + 255.0 * letters[..., None]
    image = Image.fromarray(np.uint8(np.dstack([color, rim * 255.0]).round()), "RGBA")
    side = max(high, wide)
    square = Image.new("RGBA", (side, side), (0x6A, 0x38, 0xE0, 0))
    square.paste(image, ((side - wide) // 2, (side - high) // 2))
    square.resize((384, 384), Image.LANCZOS).save(os.path.join(HERE, "..", "assets", "images", "brand", "noirlang.png"), optimize=True)


if __name__ == "__main__":
    sticker()
