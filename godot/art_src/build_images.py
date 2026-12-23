"""3B modellerden saydam zeminli arayüz görselleri üretir (kart simgeleri, avatarlar, düğme simgeleri).

    python build_images.py [--only cards|ui|avatars] [--size 256] [--sheet out.png] [adlar...]
"""
import argparse
import multiprocessing as mp
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
IMAGES = os.path.normpath(os.path.join(HERE, "..", "assets", "images"))


def render(job):
    kind, name, out, size, samples = job
    if "bpy" not in sys.modules:
        sys.path[:] = [p for p in sys.path if os.path.join("scripts", "modules") not in p]
    import kit
    import bpy
    kit.reset_scene()
    try:
        yaw, pitch, margin = 20, 13, 0.94
        if kind == "cards":
            import icons
            model = getattr(icons, "ic_" + name.replace("-", "_"))()
        else:
            import ui_art
            model, yaw, pitch, margin = ui_art.build(name)
        model.bake(rays=20)
        model.build()
        lo, hi = model.bounds()
        kit.setup_render(size, size, samples, True, "#d8ecff", 0.75)
        kit.add_sun((46, 14, -30), 2.7, 12)
        fill = kit.add_sun((70, 0, 130), 0.7, 40, "#bcd4ff")
        fill.name = "fill"
        kit.add_camera(lo, hi, yaw, pitch, 24, margin)
        if kind != "cards" and hasattr(ui_art, "after_build"):
            ui_art.after_build(name)
        bpy.context.scene.render.filepath = out
        bpy.ops.render.render(write_still=True)
        _tighten(out, size)
        return name, out, ""
    except Exception as exc:  # noqa: BLE001
        import traceback
        traceback.print_exc()
        return name, out, repr(exc)


def _tighten(path, size):
    """Boş kenarları kırpar, nesneyi karenin %94'üne ortalar."""
    from PIL import Image
    im = Image.open(path).convert("RGBA")
    box = im.getchannel("A").point(lambda a: 255 if a > 6 else 0).getbbox()
    if not box:
        return
    im = im.crop(box)
    k = size * 0.95 / max(im.size)
    im = im.resize((max(1, round(im.width * k)), max(1, round(im.height * k))), Image.LANCZOS)
    out = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    out.paste(im, ((size - im.width) // 2, (size - im.height) // 2))
    out.save(path, optimize=True)


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("names", nargs="*")
    ap.add_argument("--only", default="")
    ap.add_argument("--size", type=int, default=256)
    ap.add_argument("--samples", type=int, default=20)
    ap.add_argument("--sheet", default="")
    ap.add_argument("--jobs", type=int, default=4)
    a = ap.parse_args()
    jobs = []
    if a.only in ("", "cards"):
        import icons
        for n in icons.ICON_IDS:
            jobs.append(("cards", n, os.path.join(IMAGES, "cards", n + ".png"), a.size, a.samples))
    if a.only in ("", "ui") and os.path.exists(os.path.join(HERE, "ui_art.py")):
        import ui_art
        for n in ui_art.NAMES:
            jobs.append(("ui", n, os.path.join(IMAGES, "ui", n + ".png"), a.size, a.samples))
    if a.names:
        jobs = [j for j in jobs if j[1] in a.names]
    for j in jobs:
        os.makedirs(os.path.dirname(j[2]), exist_ok=True)
    done = []
    with mp.get_context("spawn").Pool(min(a.jobs, max(1, len(jobs)))) as pool:
        for name, path, err in pool.imap(render, jobs):
            if err:
                print("HATA", name, err, flush=True)
            else:
                done.append(path)
    print("%d görsel yazıldı" % len(done))
    if a.sheet and done:
        from PIL import Image, ImageDraw
        cell = 190
        cols = 10
        sh = Image.new("RGB", (cell * cols, cell * ((len(done) + cols - 1) // cols)), (120, 190, 235))
        d = ImageDraw.Draw(sh)
        for i, p in enumerate(done):
            im = Image.open(p).resize((cell - 24, cell - 24), Image.LANCZOS)
            x, y = i % cols * cell, i // cols * cell
            d.rounded_rectangle((x + 4, y + 4, x + cell - 4, y + cell - 4), 24, fill=(255, 250, 238))
            sh.paste(im, (x + 12, y + 12), im)
        sh.save(a.sheet)
    sys.exit(0 if len(done) == len(jobs) else 1)
