"""Baloo 2 yazı tipini oyuna hazırlar.

    pip install fonttools skia-pathops
    python build_fonts.py                  # assets/fonts içindekileri yerinde işler
    godot --headless --path .. --import

1. Harflerin üst üste binen parçalarını birleştirir. Oyun harfleri "uzaklık alanı" (MSDF) olarak
   çizer; birleşmemiş parçalar bu çizimde harfin içinde yırtık gibi görünür.
2. İçe aktarma ayarlarını yazar: bütün boylar tek bir harf sayfasından çizilir ve oyunda geçen
   harfler önceden hazırlanır. Böylece oyun sırasında harf çizmek için hiç beklenmez.
"""
import re
from pathlib import Path

from fontTools.ttLib import TTFont
from fontTools.ttLib.removeOverlaps import removeOverlaps

FONTS = Path(__file__).resolve().parent.parent / "assets" / "fonts"
## 64'ün üstünde harfler 1024 piksellik tek dokuya sığar; ayrı dokulara dağılırsa her sözcük defalarca çizilir.
SIZE = 66
## Kenarlık yazı boyunun en çok 0,26'sıdır; ekranda bunun dörtte biri kadar kalınlaşır.
RANGE = 12
LETTERS = "".join(map(chr, range(32, 127))) + "ÇÖÜĞİŞçöüğışÂÎÛâîû×–—’‘“”…•"


def prepare(path: Path) -> None:
    font = TTFont(path)
    known = font.getBestCmap()
    missing = [c for c in LETTERS if ord(c) not in known]
    if missing:
        raise SystemExit(f"{path.name}: yazı tipinde olmayan harfler: {missing}")
    removeOverlaps(font, removeHinting=True)
    font.save(path)
    settings = path.with_name(path.name + ".import")
    text = settings.read_text()
    chars = ", ".join(str(ord(c)) for c in LETTERS)
    values = {
        "generate_mipmaps": "true",
        "multichannel_signed_distance_field": "true",
        "msdf_pixel_range": str(RANGE),
        "msdf_size": str(SIZE),
        # "fi" birleşik harfi i'nin noktasını yutar; Türkçede yazıyı bozar (1818847073 = liga).
        "opentype_features": "{1818847073: 0}",
        "preload": '[{\n"chars": [%s],\n"glyphs": [],\n"name": "Oyundaki harfler",\n"size": Vector2i(%d, 0)\n}]' % (chars, SIZE),
    }
    for key, value in values.items():
        text, count = re.subn(r"^%s=(\[.*?\n?\}?\]|[^\n]*)$" % key, lambda _: f"{key}={value}", text, count=1, flags=re.M | re.S)
        if count != 1:
            raise SystemExit(f"{settings.name}: {key} bulunamadı")
    settings.write_text(text)
    print(path.name, len(LETTERS), "harf hazır")


if __name__ == "__main__":
    for item in sorted(FONTS.glob("*.ttf")):
        prepare(item)
