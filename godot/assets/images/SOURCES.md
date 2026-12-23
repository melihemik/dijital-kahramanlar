# Görsellerin kaynağı

Bu klasördeki her şey bu proje için üretildi; dışarıdan indirilen görsel yoktur.

- `ui/`, `cards/`: `art_src/build_images.py` ile projenin kendi 3B modellerinden çizilir.
- `ui/avatar_*.png`: `art_src/render_avatars.gd` ile oyunun kendi motorunda çizilir.
- `splash.png`, `brand/` ve `../../icon.png`: `art_src/render_brand.gd`.
- `brand/noirlang.png` ve açılıştaki 3B logo: Noirlang'ın verdiği logodan (`art_src/noirlang_logo.png`)
  `art_src/brand.py` ile üretilir. Logo Noirlang'ındır.
- `puzzles/a1, a2, b1, b2`: web sürümündeki yapboz resimleriyle aynıdır (`src/assets`).
- `puzzles/c_*.jpg`: Foto Dedektifi oyununun dört sahnesi, `art_src/render_brand.gd -- puzzles`.
- `../models/`: `art_src/build.py` ile koddan modellenir (Blender Python modülü).

Yazı tipi: Baloo 2 (SIL Open Font License 1.1, `../fonts/Baloo2-OFL.txt`).
