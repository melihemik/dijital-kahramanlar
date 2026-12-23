"""Modelleri üretir.

    python build.py                 # hepsi (çok çekirdekli)
    python build.py hero_a dede     # seçilenler
    python build.py --preview DIR   # Cycles önizlemeleri ve toplu görsel
"""
import argparse
import importlib
import multiprocessing as mp
import os
import sys
import time

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
MODULES = ["characters"]
for extra in ("props", "worlds", "icons", "tiles", "hats", "gadgets", "friends", "planet", "brand"):
    if os.path.exists(os.path.join(os.path.dirname(os.path.abspath(__file__)), extra + ".py")):
        MODULES.append(extra)


def catalog():
    out = {}
    for name in MODULES:
        mod = importlib.import_module(name)
        for fn in mod.ALL:
            out[fn.__name__] = (name, getattr(fn, "opts", {}))
    return out


def work(job):
    mod_name, fn_name, opts, preview, export, size, samples, yaw = job
    # Ana süreçteki bpy, sys.path'e kendi betik klasörünü ekler; alt süreçte asıl modülü gölgelemesin.
    if "bpy" not in sys.modules:
        sys.path[:] = [p for p in sys.path if os.path.join("scripts", "modules") not in p]
    import kit
    t0 = time.time()
    kit.reset_scene()
    fn = getattr(importlib.import_module(mod_name), fn_name)
    try:
        model = fn()
        t1 = time.time()
        bake = dict(opts.get("bake", {}))
        if opts.get("ao", True):
            model.bake(**bake)
        t2 = time.time()
        if export:
            model.export()
        img = None
        if preview:
            img = os.path.join(preview, fn_name + ".png")
            kit.render_model(model, img, size, samples, yaw=opts.get("yaw", yaw), pitch=opts.get("pitch", 16))
        return fn_name, model.tris(), round(t1 - t0, 1), round(t2 - t1, 1), round(time.time() - t2, 1), img
    except Exception as exc:  # noqa: BLE001 - hangi modelin bozuk olduğunu görmek için
        import traceback
        traceback.print_exc()
        return fn_name, -1, 0, 0, 0, repr(exc)


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("names", nargs="*")
    ap.add_argument("--preview", default="")
    ap.add_argument("--no-export", action="store_true")
    ap.add_argument("--size", type=int, default=340)
    ap.add_argument("--samples", type=int, default=16)
    ap.add_argument("--yaw", type=float, default=28)
    ap.add_argument("--jobs", type=int, default=4)
    ap.add_argument("--cols", type=int, default=6)
    ap.add_argument("--module", default="")
    a = ap.parse_args()
    cat = catalog()
    names = a.names or [n for n in cat if not a.module or cat[n][0] == a.module]
    if a.preview:
        os.makedirs(a.preview, exist_ok=True)
    jobs = [(cat[n][0], n, cat[n][1], a.preview, not a.no_export, a.size, a.samples, a.yaw) for n in names]
    results = {}
    ctx = mp.get_context("spawn")
    with ctx.Pool(min(a.jobs, len(jobs)), maxtasksperchild=6) as pool:
        for r in pool.imap_unordered(work, jobs):
            results[r[0]] = r
            print("%-22s üçgen %6d  kur %5.1fs  ao %5.1fs  yaz %5.1fs %s" % (r[0], r[1], r[2], r[3], r[4], r[5] if r[1] < 0 else ""), flush=True)
    if a.preview:
        import kit
        kit.montage([results[n][5] for n in names if results[n][1] > 0], os.path.join(a.preview, "_sheet.png"), a.cols)
    bad = [n for n in names if results[n][1] < 0]
    print("toplam %d model, %d üçgen, hata: %s" % (len(names), sum(max(0, r[1]) for r in results.values()), bad or "yok"))
    sys.exit(1 if bad else 0)
