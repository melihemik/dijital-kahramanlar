"""Doğa, adalar, şenlik ve ortak eşyalar."""
from kit import *

LEAF_LO, LEAF_HI = "#23964a", "#b4ee55"
WOOD_LO, WOOD_HI = "#7a4526", "#c98a4f"


def opts(**kw):
    def deco(fn):
        fn.opts = kw
        return fn
    return deco


# ---------------------------------------------------------------------------
# Ağaçlar ve bitkiler
# ---------------------------------------------------------------------------


def _crown(balls, lo, hi, voxel=0.075, target=1700, bump=0.07, seed=1, z0=None, z1=None):
    g = clay([sphere(r, 14, 10).move(x, y, z) for x, y, z, r in balls], voxel, 3, target=target)
    g.noise(bump, 3.4, seed).noise(bump * 0.6, 7.5, seed + 4)
    zs = g.v[:, 2]
    lo_z = zs.min() if z0 is None else z0
    hi_z = zs.max() if z1 is None else z1
    nor = g.normals()

    def pt(i):
        k = np.clip((zs[i] - lo_z) / (hi_z - lo_z), 0, 1)
        k = 0.62 * k + 0.38 * np.clip(nor[i][2] * 0.5 + 0.5, 0, 1)
        n = noise.noise(Vector(g.v[i]) * 5.0) * 0.10
        return mix(lo, hi, np.clip(k + n, 0, 1))

    g.c = np.array([pt(i) for i in range(len(g.v))])
    span = max(0.1, hi_z)
    g.sway(lambda p: 0.15 + 0.55 * max(0.0, p[2] / span))
    return g.mat("leaf")


def _trunk(h, r, lean=0.0, lo=WOOD_LO, hi=WOOD_HI, roots=4):
    path = [(0, 0, 0.0), (lean * 0.25, 0.02, h * 0.35), (lean * 0.8, 0, h * 0.75), (lean, 0, h)]
    t = tube(path, [r * 1.35, r * 0.95, r * 0.85, r * 0.7], 14, 5)
    parts = [t]
    for i in range(roots):
        a = TAU * i / roots + 0.5
        parts.append(tube([(0, 0, r * 1.5), (r * 1.2 * math.cos(a), r * 1.2 * math.sin(a), r * 0.55), (r * 2.1 * math.cos(a), r * 2.1 * math.sin(a), 0.0)], [r * 0.6, r * 0.5, r * 0.18], 9, 4))
    g = clay(parts, r * 0.22, 3, target=520)
    return g.grad(lo, hi, lo=0, hi=h).mat("matte")


@opts(bake=dict(ground=0.0))
def tree_a():
    m = Model("tree_a")
    crown = _crown([(0, 0, 2.05, 0.82), (0.62, 0.1, 1.85, 0.60), (-0.62, -0.05, 1.9, 0.62), (0.1, 0.55, 1.95, 0.58), (0.05, -0.55, 1.85, 0.60), (0.25, 0.05, 2.62, 0.56), (-0.3, 0.1, 2.5, 0.52), (0.45, -0.38, 2.3, 0.45)],
                   LEAF_LO, LEAF_HI, seed=2)
    m.node("Tree", [_trunk(1.5, 0.19, 0.06), crown])
    return m


@opts(bake=dict(ground=0.0))
def tree_b():
    m = Model("tree_b")
    crown = _crown([(0, 0, 1.55, 0.62), (0.05, 0.02, 2.15, 0.60), (-0.02, 0, 2.75, 0.50), (0, 0.02, 3.22, 0.34)], "#0f8f6d", "#7be27a", seed=5, target=1300)
    m.node("Tree", [_trunk(1.2, 0.15, 0.0), crown])
    return m


@opts(bake=dict(ground=0.0))
def tree_pink():
    m = Model("tree_pink")
    crown = _crown([(0.1, 0, 2.0, 0.72), (0.72, 0.1, 2.02, 0.52), (-0.58, 0.1, 1.88, 0.56), (0.05, 0.5, 2.1, 0.5), (0.15, -0.5, 1.95, 0.52), (0.35, 0, 2.5, 0.5), (-0.25, 0, 2.42, 0.48)],
                   "#e0558f", "#ffd3e2", seed=8)
    m.node("Tree", [_trunk(1.55, 0.16, 0.18, "#6b4a52", "#a9797c"), crown])
    return m


@opts(bake=dict(ground=0.0))
def tree_apple():
    m = tree_a()
    m.name = "tree_apple"
    n = m.nodes[0]
    fruit = []
    for a, z, r in ((-1.9, 1.65, 0.93), (-1.2, 2.05, 0.95), (-0.35, 1.72, 1.0), (0.6, 2.1, 0.92), (1.6, 1.7, 0.92), (2.6, 2.0, 0.96), (3.6, 1.62, 1.0), (-1.55, 2.5, 0.66)):
        fruit.append(sphere(0.105, 14, 10, 1, 1, 0.95).move(r * math.cos(a), r * math.sin(a), z).grad("#c9182b", "#ff5a4d").mat("gloss"))
    n["geo"] = join([n["geo"]] + fruit)
    return m


@opts(bake=dict(ground=0.0))
def pine():
    m = Model("pine")
    parts = [cyl(0.15, 0.6, 0.12, 0.03, 14).grad(WOOD_LO, WOOD_HI).mat("matte")]
    for i, (z, r, h) in enumerate(((0.45, 0.88, 0.95), (1.05, 0.70, 0.90), (1.62, 0.50, 0.85), (2.12, 0.30, 0.62))):
        g = lathe(profile([(0, z + 0.10), (r * 0.72, z, 0.05), (r, z + 0.02, 0.07), (r * 0.40, z + h * 0.55, 0.2), (0.0, z + h)], 5, 0.12), 26)

        def scallop(p, z=z, h=h, i=i):
            a = np.arctan2(p[:, 1], p[:, 0]) + i * 0.4
            k = np.clip(1 - (p[:, 2] - z) / (h * 0.5), 0, 1)
            f = 1 + 0.085 * k * np.cos(a * 8)
            p[:, 0] *= f
            p[:, 1] *= f
            p[:, 2] -= 0.045 * k * np.cos(a * 8)
            return p

        g.deform(scallop).grad("#0d7f5e", "#5fd97f", lo=z, hi=z + h * 0.9).mat("leaf").sway(lambda p: 0.12 * p[2])
        parts.append(g)
    m.node("Tree", parts)
    return m


def _bush(balls, lo, hi, seed, extras=()):
    g = _crown(balls, lo, hi, 0.055, 800, 0.05, seed, 0.0)
    g.v[:, 2] = np.maximum(g.v[:, 2], 0.0)
    return [g] + list(extras)


@opts(bake=dict(ground=0.0))
def bush_a():
    m = Model("bush_a")
    m.node("Bush", _bush([(0, 0, 0.28, 0.36), (0.36, 0.05, 0.22, 0.28), (-0.36, 0, 0.24, 0.30), (0.1, -0.22, 0.2, 0.26), (0.05, 0.05, 0.48, 0.26)], LEAF_LO, LEAF_HI, 3))
    return m


@opts(bake=dict(ground=0.0))
def bush_b():
    m = Model("bush_b")
    dots = []
    for a, z, r, c in ((-2.2, 0.30, 0.50, "#ff6fa5"), (-1.6, 0.42, 0.40, "#ffd23f"), (-1.0, 0.26, 0.50, "#ff6fa5"), (-0.3, 0.40, 0.46, "#ffffff"), (0.8, 0.36, 0.42, "#ffd23f"), (2.0, 0.34, 0.45, "#ff6fa5"), (3.0, 0.42, 0.44, "#ffffff"), (-1.4, 0.62, 0.16, "#ff6fa5")):
        dots.append(sphere(0.058, 10, 8).move(r * math.cos(a), r * math.sin(a), z).col(c))
    m.node("Bush", _bush([(0, 0, 0.30, 0.38), (0.26, 0.12, 0.24, 0.30), (-0.28, -0.05, 0.24, 0.32), (0.02, -0.22, 0.2, 0.28), (0, 0.02, 0.44, 0.26)], "#18935c", "#8be86a", 9, dots))
    return m


def _palm(name, h, lean, seed, fronds=8):
    m = Model(name)
    rng = random.Random(seed)
    path = [np.array(p) for p in catmull([(0, 0, 0), (lean * 0.10, 0, h * 0.35), (lean * 0.45, 0, h * 0.72), (lean, 0, h)], 9)]
    parts = [tube(path, [0.17, 0.125, 0.11, 0.10], 14, 1, smooth=False).grad("#8a5a33", "#d8a366").mat("matte")]
    for i in range(2, len(path) - 1, 2):
        d = path[i + 1] - path[i - 1]
        r = 0.150 - 0.045 * i / len(path)
        parts.append(torus(r, 0.028, 16, 6).aim(d).move(*path[i]).col(mix("#7a4b29", "#c08a50", i / len(path))).mat("matte"))
    top = path[-1] + np.array([0, 0, 0.05])
    leaves = []
    for i in range(fronds):
        a = TAU * i / fronds + rng.uniform(-0.12, 0.12)
        ln = rng.uniform(1.15, 1.4)
        rise = rng.uniform(0.30, 0.55)

        def frond(u, v, a=a, ln=ln, rise=rise):
            t = u
            s = (v - 0.5) * 2
            w = 0.26 * math.sin(math.pi * min(1.0, (t * 0.92 + 0.08)) ** 0.75) * (1.0 - 0.14 * abs(math.sin(t * 20.0)) * abs(s))
            x = ln * t
            z = rise * math.sin(t * 2.2) - 1.05 * t ** 2.3
            z -= abs(s) * w * 0.55
            y = s * w
            return (x * math.cos(a) - y * math.sin(a), x * math.sin(a) + y * math.cos(a), z)

        g = sheet(frond, 13, 6, 0.028).move(*top)
        dd = np.linalg.norm(g.v[:, :2] - top[:2], axis=1) / ln
        g.c = np.array([mix("#1c9a4a", "#a5e84e", np.clip(1 - k * 0.8 + 0.1 * math.sin(k * 40), 0, 1)) for k in dd])
        g.a = 1.0 - np.clip(dd, 0, 1) * 0.9
        leaves.append(g.mat("leaf"))
    nuts = [sphere(0.105, 14, 10).move(top[0] + 0.13 * math.cos(a), top[1] + 0.13 * math.sin(a), top[2] - 0.10).grad("#5a3320", "#93603a") for a in (0.4, 2.4, 4.4)]
    hub = sphere(0.13, 14, 10, 1, 1, 0.8).move(*top).col("#3aa53f")
    m.node("Palm", parts + leaves + nuts + [hub])
    return m


@opts(bake=dict(ground=0.0))
def palm_a():
    return _palm("palm_a", 2.6, 0.75, 1)


@opts(bake=dict(ground=0.0))
def palm_b():
    return _palm("palm_b", 1.9, -0.45, 4, 7)


@opts(ao=False)
def grass_tuft():
    m = Model("grass_tuft")
    rng = random.Random(2)
    parts = []
    for i in range(7):
        a = TAU * i / 7 + rng.uniform(-0.3, 0.3)
        h, ln, w = rng.uniform(0.20, 0.34), rng.uniform(0.05, 0.14), rng.uniform(0.026, 0.036)

        def blade(u, v, a=a, h=h, ln=ln, w=w):
            s = (v - 0.5) * 2
            ww = w * (1 - u ** 1.6)
            x = 0.03 + ln * u * u
            return (x * math.cos(a) - s * ww * math.sin(a), x * math.sin(a) + s * ww * math.cos(a), h * u)

        g = sheet(blade, 4, 1)
        g = join([g, g.copy().flip()])
        g.grad("#3fae45", "#b7ee58", lo=0.0, hi=0.30)
        g.a = 1.0 - np.clip(g.v[:, 2] / 0.3, 0, 1)
        parts.append(g.mat("leaf"))
    m.node("Grass", parts)
    return m


def _stem(h, bend=0.06, r=0.020):
    g = tube([(0, 0, 0), (bend * 0.4, 0, h * 0.5), (bend, 0, h)], r, 8, 3).grad("#2f9a43", "#6fce4c")
    leaf = sheet(lambda u, v: ((0.16 * u) * math.cos(0.9), (v - 0.5) * 0.085 * math.sin(math.pi * min(1, u + 0.05)) + 0.16 * u * math.sin(0.9), h * 0.30 + 0.10 * math.sin(u * 2.2)), 5, 2, 0.012).col("#4fbf4c")
    return [g, leaf]


@opts(ao=False)
def flower_a():
    """Papatya."""
    m = Model("flower_a")
    h, b = 0.42, 0.05
    parts = _stem(h, b)
    for i in range(8):
        parts.append(sphere(0.062, 7, 4, 1.25, 0.72, 0.30).move(0.105, 0, 0).rot(0, -14, 360 * i / 8).move(b, 0, h + 0.02).grad("#ffffff", "#ffffff"))
    parts.append(sphere(0.062, 8, 5, 1, 1, 0.65).move(b, 0, h + 0.03).grad("#ffab1f", "#ffd84a"))
    m.node("Flower", [g.sway(lambda p: p[2] / 0.45).mat("leaf") for g in parts])
    return m


@opts(ao=False)
def flower_b():
    """Lale."""
    m = Model("flower_b")
    h, b = 0.40, -0.04
    parts = _stem(h, b)
    for i in range(6):
        a = 60 * i
        r = 0.048 if i % 2 else 0.058
        parts.append(sphere(0.075, 7, 5, 0.75, 0.55, 1.35).move(r, 0, 0.07).rot(0, 6, a).move(b, 0, h).grad("#e0355f", "#ff9a7a"))
    m.node("Flower", [g.sway(lambda p: p[2] / 0.5).mat("leaf") for g in parts])
    return m


@opts(ao=False)
def flower_c():
    """Mavi yıldız çiçeği."""
    m = Model("flower_c")
    h, b = 0.34, 0.03
    parts = _stem(h, b)
    for i in range(5):
        parts.append(sphere(0.070, 7, 4, 1.1, 0.85, 0.32).move(0.082, 0, 0).rot(0, -20, 72 * i).move(b, 0, h + 0.02).col(mix("#5f7bff", "#a9c2ff", 0.4)))
    parts.append(sphere(0.045, 8, 5, 1, 1, 0.7).move(b, 0, h + 0.035).col("#fff2a8"))
    m.node("Flower", [g.sway(lambda p: p[2] / 0.4).mat("leaf") for g in parts])
    return m


@opts(bake=dict(ground=0.0))
def sunflower():
    m = Model("sunflower")
    parts = _stem(1.35, 0.10, 0.038)
    big = sheet(lambda u, v: (0.42 * u, (v - 0.5) * 0.26 * math.sin(math.pi * min(1, u + 0.05)), 0.55 + 0.20 * math.sin(u * 2.4)), 7, 3, 0.015).col("#4fbf4c")
    parts += [big, big.copy().rot(0, 0, 150).move(0, 0, 0.12)]
    head = []
    for i in range(14):
        head.append(sphere(0.12, 10, 6, 1.35, 0.55, 0.22).move(0.30, 0, 0).rot(0, 0, 360 * i / 14).grad("#ff9d1c", "#ffd83d", axis=0))
    for i in range(14):
        head[i].c[:] = mix("#ffb01f", "#ffe04f", (i % 2) * 0.8)
    head.append(lathe(profile([(0, -0.05), (0.20, -0.04, 0.03), (0.21, 0.05, 0.04), (0, 0.10)], 4), 20).grad("#6b3c1d", "#a5683a"))
    parts += [g.rot(78, 0, 0).move(0.10, -0.06, 1.42) for g in head]
    m.node("Flower", [g.sway(lambda p: 0.5 * p[2] / 1.4).mat("leaf") for g in parts])
    return m


@opts(bake=dict(ground=0.0))
def mushroom():
    m = Model("mushroom")
    stem = lathe(profile([(0, 0), (0.115, 0, 0.03), (0.075, 0.16, 0.08), (0.085, 0.30, 0.03), (0, 0.32)], 5, 0.05), 18).grad("#f1ddc0", "#fffaf0").mat("matte")
    cap = lathe(profile([(0, 0.25), (0.20, 0.235, 0.03), (0.275, 0.27, 0.05), (0.21, 0.42, 0.12), (0, 0.50)], 6, 0.045), 24).grad("#d3263f", "#ff6a5c")
    under = lathe([(0.26, 0.262), (0.09, 0.262)], 24).col("#ffe9cf")
    dots = [sphere(r, 12, 6, 1, 1, 0.3).aim((math.cos(a) * k, math.sin(a) * k, 1)).move(d * math.cos(a), d * math.sin(a), z).col("#fff7ea")
            for a, d, z, r, k in ((-1.5, 0.15, 0.440, 0.045, 0.8), (-0.4, 0.17, 0.425, 0.036, 1.0), (0.7, 0.13, 0.455, 0.042, 0.7), (1.9, 0.17, 0.427, 0.038, 1.0), (3.0, 0.14, 0.450, 0.044, 0.7), (-2.4, 0.20, 0.395, 0.030, 1.4), (0.2, 0.02, 0.495, 0.040, 0.1))]
    small = join([stem.copy(), cap.copy(), under.copy()]).scale(0.55).move(0.25, -0.08, 0)
    m.node("Mushroom", [stem, cap, under, small] + dots)
    return m


# ---------------------------------------------------------------------------
# Taşlar ve bulutlar
# ---------------------------------------------------------------------------


def rock_geo(seed, sx=1.0, sy=0.8, sz=0.65, cuts=11, lo="#7d7391", hi="#cfc7dc", target=420, moss=None):
    rng = random.Random(seed)
    g = ico(0.5, 4)
    for _ in range(cuts):
        n = np.array([rng.gauss(0, 1), rng.gauss(0, 1), rng.gauss(0.2, 0.8)])
        n /= np.linalg.norm(n)
        d = rng.uniform(0.32, 0.44)
        k = g.v @ n - d
        g.v = np.where((k > 0)[:, None], g.v - np.outer(np.maximum(k, 0), n), g.v)
    g.scale(sx, sy, sz)
    g = g.modify(("REMESH", {"mode": "VOXEL", "voxel_size": 0.045}), ("SMOOTH", {"iterations": 3, "factor": 0.5}))
    g = g.modify(("DECIMATE", {"ratio": min(1.0, target / max(1, g.tris()))}))
    zmin = g.v[:, 2].min()
    g.move(0, 0, -zmin - 0.10 * sz)
    nor = g.normals()
    cols = []
    for p, n in zip(g.v, nor):
        k = np.clip(0.35 + 0.45 * n[2] + 0.35 * p[2] / sz + 0.12 * noise.noise(Vector(p) * 4 + Vector((seed, 0, 0))), 0, 1)
        c = mix(lo, hi, k)
        if moss is not None and n[2] > 0.45:
            c = mix(c, moss, np.clip((n[2] - 0.45) * 3, 0, 1))
        cols.append(c)
    g.c = np.array(cols)
    return g.mat("matte")


@opts(bake=dict(ground=0.0))
def rock_a():
    m = Model("rock_a")
    m.node("Rock", [rock_geo(3, 1.1, 0.9, 0.75)])
    return m


@opts(bake=dict(ground=0.0))
def rock_b():
    m = Model("rock_b")
    m.node("Rock", [rock_geo(7, 0.9, 0.8, 1.0), rock_geo(12, 0.6, 0.55, 0.45, target=260).move(0.52, -0.22, 0)])
    return m


@opts(bake=dict(ground=0.0))
def rock_moss():
    m = Model("rock_moss")
    m.node("Rock", [rock_geo(21, 1.25, 1.0, 0.72, moss="#8ddc55"), rock_geo(9, 0.5, 0.5, 0.42, target=240, moss="#8ddc55").move(-0.62, -0.25, 0)])
    return m


def _cloud(name, balls, seed):
    m = Model(name)
    g = clay([sphere(r, 16, 12).move(x, y, z) for x, y, z, r in balls], 0.085, 4, target=1300)
    g.noise(0.05, 2.0, seed)
    flat_z = -0.12
    z = g.v[:, 2]
    g.v[:, 2] = np.where(z < flat_z, flat_z + (z - flat_z) * 0.35, z)
    nor = g.normals()
    k = np.clip(0.55 + 0.42 * nor[:, 2] + 0.18 * g.v[:, 2], 0, 1)
    g.c = np.array([mix("#a8d4f7", "#ffffff", q) for q in k])
    m.node("Cloud", [g.mat("matte")])
    return m


@opts(bake=dict(strength=0.45, floor=0.75))
def cloud_a():
    return _cloud("cloud_a", [(0, 0, 0.30, 0.62), (0.72, 0.05, 0.12, 0.46), (-0.74, 0, 0.14, 0.48), (1.25, 0, -0.02, 0.30), (-1.28, 0.05, 0.0, 0.32), (0.32, -0.30, 0.10, 0.44), (-0.34, -0.26, 0.08, 0.42), (0.2, 0.3, 0.15, 0.4)], 1)


@opts(bake=dict(strength=0.45, floor=0.75))
def cloud_b():
    return _cloud("cloud_b", [(-0.35, 0, 0.22, 0.52), (0.35, 0.05, 0.34, 0.58), (0.98, 0, 0.08, 0.40), (-0.95, 0, 0.05, 0.36), (0.05, -0.28, 0.08, 0.40), (0.62, -0.22, 0.06, 0.38)], 5)


@opts(bake=dict(strength=0.45, floor=0.75))
def cloud_c():
    return _cloud("cloud_c", [(0, 0, 0.12, 0.40), (0.48, 0, 0.05, 0.30), (-0.48, 0.02, 0.06, 0.32), (0.08, -0.18, 0.02, 0.30)], 9)


# ---------------------------------------------------------------------------
# Adalar
# ---------------------------------------------------------------------------


def island_geo(R, H, seed, grass=("#58bf45", "#a6e85a"), edge="#3fa348", rock=("#6d4a63", "#c08a5e"), drip=0.30, seg=72, sand=False, bumps=0.05):
    off = Vector((seed * 3.7, seed * 1.9, 0))

    def outline(a):
        p = Vector((math.cos(a), math.sin(a), 0))
        return R * (1.0 + 0.085 * noise.noise(p * 1.6 + off) + 0.035 * noise.noise(p * 4.5 + off))

    # -- çim örtüsü
    pts, faces, cols = [(0, 0, 0)], [], [hexc(grass[1])]
    radial = [0.18, 0.36, 0.54, 0.70, 0.83, 0.92, 0.97]
    rows = []
    for t in radial:
        row = []
        for j in range(seg):
            a = TAU * j / seg
            r = outline(a) * t
            x, y = r * math.cos(a), r * math.sin(a)
            z = bumps * noise.noise(Vector((x, y, 0)) * 0.8 + off) * (1 - t ** 4)
            row.append(len(pts))
            pts.append((x, y, z))
            k = 0.5 + 0.5 * noise.noise(Vector((x, y, 3)) * (2.2 / max(1.0, R * 0.4)) + off)
            c = mix(grass[0], grass[1], np.clip(0.35 + 0.65 * k, 0, 1))
            cols.append(mix(c, edge, max(0.0, (t - 0.83)) * 1.6))
        rows.append(row)
    th = min(0.16 * R ** 0.4, 0.28)
    for step in range(1, 7):
        phi = math.pi / 2 * step / 4
        row = []
        for j in range(seg):
            a = TAU * j / seg
            base = outline(a)
            if step <= 4:
                r = base * 0.97 + th * math.sin(phi) * 0.9
                z = -th * (1 - math.cos(phi))
            else:
                d = drip * (0.55 + 0.75 * max(0.0, noise.noise(Vector((math.cos(a), math.sin(a), 1)) * (3.2 * max(1.0, R * 0.55)) + off) + 0.25))
                r = base * 0.97 + th * (0.9 - 0.18 * (step - 4))
                z = -th - d * (step - 4) / 2
            row.append(len(pts))
            pts.append((r * math.cos(a), r * math.sin(a), z))
            cols.append(mix(edge, darken(edge, 0.12), (step - 1) / 5))
        rows.append(row)
    # alt kenar içe kıvrılır
    row = []
    for j in range(seg):
        a = TAU * j / seg
        x, y, z = pts[rows[-1][j]]
        r = outline(a) * 0.90
        row.append(len(pts))
        pts.append((r * math.cos(a), r * math.sin(a), z + 0.02))
        cols.append(hexc(darken(edge, 0.35)))
    rows.append(row)
    for j in range(seg):
        faces.append((0, rows[0][j], rows[0][(j + 1) % seg]))
    for i in range(len(rows) - 1):
        for j in range(seg):
            k = (j + 1) % seg
            faces.append((rows[i][j], rows[i + 1][j], rows[i + 1][k], rows[i][k]))
    top = Geo(pts, faces)
    top.c = np.array(cols)
    top.mat("matte")

    # -- kaya gövde
    pts, faces, cols, rows = [], [], [], []
    levels = 11
    for i in range(levels + 1):
        t = i / levels
        row = []
        z = -th * 0.7 - H * t
        shrink = (1 - t ** 1.7) * (1 - 0.10 * math.sin(t * 9.0)) * 0.93
        for j in range(seg):
            a = TAU * j / seg
            r = outline(a) * shrink
            x, y = r * math.cos(a), r * math.sin(a)
            q = Vector((x, y, z * 1.25)) * (1.5 / max(1.0, R * 0.32)) + off
            d, _p = noise.voronoi(q)
            plate = min(0.30, d[1] - d[0])
            push = 1.0 + (plate - 0.12) * 0.55 * (1 - 0.4 * t)
            zz = z + noise.noise(Vector((x, y, 0)) * 0.9 + off) * H * 0.13 * t
            row.append(len(pts))
            pts.append((x * push, y * push, zz))
            k = np.clip(0.25 + 0.75 * (1 - t) + (plate - 0.12) * 1.3, 0, 1)
            c = mix(rock[0], rock[1], k)
            if math.sin(t * 17.0 + noise.noise(Vector((math.cos(a), math.sin(a), 0)) * 2 + off) * 2) > 0.62:
                c = lighten(c, 0.12)
            cols.append(c)
        rows.append(row)
    for i in range(levels):
        for j in range(seg):
            k = (j + 1) % seg
            faces.append((rows[i][j], rows[i + 1][j], rows[i + 1][k], rows[i][k]))
    tip = len(pts)
    pts.append((0, 0, -th - H * 1.04))
    cols.append(hexc(rock[0]))
    for j in range(seg):
        faces.append((rows[-1][j], tip, rows[-1][(j + 1) % seg]))
    body = Geo(pts, faces)
    body.c = np.array(cols)
    body.mat("matte")
    return [top, body]


@opts(bake=dict(rays=28, strength=0.9), pitch=20)
def island_s():
    m = Model("island_s")
    m.node("Island", island_geo(1.7, 1.7, 3, seg=48, drip=0.20))
    return m


@opts(bake=dict(rays=28, strength=0.9), pitch=20)
def island_m():
    m = Model("island_m")
    m.node("Island", island_geo(3.4, 3.0, 8, seg=72, drip=0.30))
    return m


@opts(bake=dict(rays=24, strength=0.9), pitch=20)
def island_l():
    m = Model("island_l")
    m.node("Island", island_geo(7.0, 5.0, 14, seg=112, drip=0.42, bumps=0.10))
    return m


@opts(bake=dict(rays=24, strength=0.9), pitch=20)
def island_sand():
    """Deniz üstü kumsal ada: kum kıyı, ortası çimen."""
    m = Model("island_sand")
    off = Vector((5.1, 2.2, 0))
    R, seg = 3.0, 72
    pts, faces, cols, rows = [(0, 0, 0.62)], [], [hexc("#9be25a")], []
    prof = [(0.20, 0.61), (0.38, 0.58), (0.52, 0.53), (0.60, 0.47), (0.64, 0.36), (0.70, 0.29), (0.82, 0.19), (0.95, 0.06), (1.08, -0.10), (1.22, -0.30), (1.38, -0.62)]
    for i, (t, z) in enumerate(prof):
        row = []
        for j in range(seg):
            a = TAU * j / seg
            p = Vector((math.cos(a), math.sin(a), 0))
            k = R * (1 + 0.10 * noise.noise(p * 1.5 + off) + 0.04 * noise.noise(p * 4 + off))
            row.append(len(pts))
            pts.append((k * t * math.cos(a), k * t * math.sin(a), z + 0.03 * noise.noise(Vector((k * t * math.cos(a), k * t * math.sin(a), 0)) * 1.4)))
            if i <= 3:
                c = mix("#58bf45", "#a6e85a", np.clip(0.55 + 0.5 * noise.noise(p * t * 4 + off), 0, 1))
                if i == 3:
                    c = hexc("#46ab48")
            elif i == 4:
                c = hexc("#e8c07a")
            else:
                c = mix("#ffe9b8", "#f3cf8c", np.clip((i - 5) / 5, 0, 1))
            cols.append(c)
        rows.append(row)
    for j in range(seg):
        faces.append((0, rows[0][j], rows[0][(j + 1) % seg]))
    for i in range(len(rows) - 1):
        for j in range(seg):
            k = (j + 1) % seg
            faces.append((rows[i][j], rows[i + 1][j], rows[i + 1][k], rows[i][k]))
    g = Geo(pts, faces)
    g.c = np.array(cols)
    m.node("Island", [g.mat("matte")])
    return m


# ---------------------------------------------------------------------------
# Çit, tabela, şenlik
# ---------------------------------------------------------------------------


@opts(bake=dict(ground=0.0))
def fence():
    m = Model("fence")
    parts = []
    for i in range(5):
        x = -0.8 + 0.4 * i
        poly = round_poly([(-0.105, 0.0), (0.105, 0.0), (0.105, 0.56), (0.0, 0.72), (-0.105, 0.56)], 0.035)
        parts.append(shape(poly, 0.07, 0.02).move(x, -0.035, 0).grad("#dfe6f2", "#ffffff"))
    for z in (0.20, 0.46):
        parts.append(rbox(2.0, 0.06, 0.095, 0.025, 2, 0.25).move(0, 0.03, z).col("#eef2fa"))
    m.node("Fence", parts)
    return m


@opts(bake=dict(ground=0.0))
def fence_wood():
    m = Model("fence_wood")
    parts = []
    rng = random.Random(4)
    for x in (-0.95, 0.0):
        parts.append(cyl(0.085, 0.78, 0.075, 0.03, 12).move(x, 0, 0).grad(WOOD_LO, WOOD_HI))
    for z in (0.28, 0.56):
        parts.append(tube([(-1.0, 0.0, z + rng.uniform(-.02, .02)), (0, -0.02, z + rng.uniform(-.02, .02)), (1.0, 0.0, z)], 0.052, 10, 4).grad(WOOD_LO, "#dda163", lo=z - 0.05, hi=z + 0.05))
    m.node("Fence", [p.mat("matte") for p in parts])
    return m


@opts(bake=dict(ground=0.0))
def sign_post():
    m = Model("sign_post")
    post = cyl(0.07, 1.25, 0.06, 0.03, 12).grad(WOOD_LO, WOOD_HI)
    board = shape(round_poly([(-0.52, -0.19), (0.40, -0.19), (0.62, 0.0), (0.40, 0.19), (-0.52, 0.19)], 0.05), 0.10, 0.03).move(0, -0.09, 0.98).grad("#c98a4f", "#efbd7c")
    nails = [sphere(0.026, 10, 6).move(x, -0.145, 0.98).col("#6b4a3a").mat("gloss") for x in (-0.42, 0.34)]
    m.node("Sign", [post.mat("matte"), board.mat("matte")] + nails)
    return m


@opts(ao=False)
def balloon():
    """Beyaz-gri pişmiş gövde; oyunda takım/cevap rengiyle boyanır."""
    m = Model("balloon")
    prof = profile([(0, -0.62), (0.07, -0.60, 0.02), (0.30, -0.40, 0.15), (0.52, 0.02, 0.35), (0.36, 0.44, 0.30), (0, 0.56)], 9, 0.045)
    g = lathe(prof, 36)
    nor = g.normals()
    k = np.clip(0.72 + 0.28 * nor[:, 2] + 0.10 * nor[:, 0], 0, 1)
    g.c = np.array([[0.74 + 0.26 * q] * 3 for q in k])
    m.node("Body", [g.mat("gloss")], (0, 0, 0))
    knot = join([lathe(profile([(0, -0.60), (0.045, -0.62, 0.02), (0.085, -0.70, 0.02), (0.05, -0.715, 0.01), (0, -0.69)], 3), 16)])
    knot.c[:] = 0.78
    m.node("Knot", [knot], (0, 0, -0.6), "Body")
    return m


@opts(bake=dict(strength=0.8))
def hot_air_balloon():
    m = Model("hot_air_balloon")
    prof = profile([(0.20, 0.62), (0.34, 0.80, 0.1), (0.98, 1.72, 0.5), (0.72, 2.62, 0.5), (0, 2.80)], 8, 0.09)
    g = lathe(prof, 40)
    cols = ["#ff5a5f", "#ffd23f", "#ffffff", "#3fb8ff"]

    def lobes(p):
        a = np.arctan2(p[:, 1], p[:, 0])
        r = np.linalg.norm(p[:, :2], axis=1)
        f = 1 + 0.035 * np.abs(np.sin(a * 4)) * np.clip(r, 0, 1)
        p[:, 0] *= f
        p[:, 1] *= f
        return p

    g.deform(lobes)
    g.paint_faces(lambda c, n: cols[int((math.atan2(c[1], c[0]) % TAU) / TAU * 8 + 1e-6) % 4])
    rim = torus(0.215, 0.035, 24, 8).move(0, 0, 0.63).col("#ff9d2e")
    basket = lathe(profile([(0, -0.10), (0.20, -0.10, 0.05), (0.25, 0.22, 0.02), (0.21, 0.22, 0.0), (0.18, -0.02), (0, -0.02)], 4, 0.07), 20).grad("#9a5a2c", "#dba060").mat("matte")
    lip = torus(0.235, 0.032, 24, 8).move(0, 0, 0.225).col("#7a4526")
    ropes = [tube([(0.215 * math.cos(a), 0.215 * math.sin(a), 0.22), (0.21 * math.cos(a), 0.21 * math.sin(a), 0.64)], 0.012, 6, 1).col("#6b4a3a") for a in np.arange(4) * math.pi / 2 + 0.4]
    m.node("Balloon", [g, rim, basket, lip] + ropes)
    return m


def _tent(name, R, H, c1, c2, flag):
    m = Model(name)
    n = 12
    seg = n * 4
    wall = lathe(profile([(R * 0.98, 0.0), (R * 0.93, H * 0.45)], 1, 0.16), seg)
    wall.paint_faces(lambda c, nn: c1 if int((math.atan2(c[1], c[0]) % TAU) / TAU * n * 2 + 1e-6) % 2 else c2)
    roof = lathe(profile([(R * 1.08, H * 0.43), (R * 0.62, H * 0.66, 0.4), (0.09, H)], 7, 0.16), seg)

    def droop(p):
        a = np.arctan2(p[:, 1], p[:, 0])
        k = np.clip(1 - (p[:, 2] - H * 0.43) / (H * 0.4), 0, 1)
        p[:, 2] += 0.035 * R * k * np.cos(a * n)
        return p

    roof.deform(droop)
    roof.paint_faces(lambda c, nn: c2 if int((math.atan2(c[1], c[0]) % TAU) / TAU * n * 2 + 1e-6) % 2 else c1)
    val = []
    for i in range(n * 2):
        a = TAU * (i + 0.5) / (n * 2)
        s = shape(round_poly([(-0.135 * R, 0.0), (0.135 * R, 0.0), (0.11 * R, -0.10 * H), (0, -0.155 * H), (-0.11 * R, -0.10 * H)], 0.05), 0.04, 0.014)
        val.append(s.rot(0, 0, math.degrees(a) + 90).move(R * 1.055 * math.cos(a), R * 1.055 * math.sin(a), H * 0.445).col(c1 if i % 2 else c2))
    door = shape(round_poly([(-0.26 * R, 0.0), (0.26 * R, 0.0), (0.15 * R, H * 0.34), (0, H * 0.40), (-0.15 * R, H * 0.34)], 0.06), 0.05, 0.015).move(0, -R * 0.965, 0).col("#4a1f4f")
    pole = cyl(0.028, 0.55, bev=0.01, seg=10).move(0, 0, H - 0.05).col("#fff1c9")
    ball = sphere(0.06, 12, 8).move(0, 0, H + 0.52).col("#ffd23f").mat("gloss")
    m.node("Tent", [wall, roof, door, pole, ball] + val)
    fl = sheet(lambda u, v: (0.02 + 0.55 * u, 0.0, H + 0.45 - 0.30 * v - 0.0 * u + (0.15 * u if v < 0.5 else -0.15 * u) * -1 * (1 if v < 0.5 else 1) * 0), 10, 5, 0.012).col(flag).mat("cloth")
    fl.a = 1.0 - np.clip(fl.v[:, 0] / 0.57, 0, 1)
    m.node("Flag", [fl], (0, 0, H + 0.3), "Tent")
    return m


@opts(bake=dict(ground=0.0))
def tent_a():
    return _tent("tent_a", 1.45, 2.5, "#f2384f", "#fff6e8", "#ffd23f")


@opts(bake=dict(ground=0.0))
def tent_b():
    return _tent("tent_b", 1.05, 1.9, "#2f8cff", "#ffe27a", "#ff5a8a")


@opts(ao=False)
def bunting():
    """4 birimlik bayrak dizisi; X boyunca, uçları z=0'da."""
    m = Model("bunting")
    cols = ["#ff4f6d", "#ffd23f", "#35c36a", "#2f8cff", "#ff8a3c", "#a45cff"]
    path = [(x, 0, -0.42 * (1 - (x / 2) ** 2)) for x in np.linspace(-2, 2, 25)]
    rope = tube(path, 0.014, 6, 1, smooth=False).col("#fff6e8")
    rope.a[:] = 1.0
    flags = []
    for i in range(10):
        x = -1.8 + 0.4 * i
        z = -0.42 * (1 - (x / 2) ** 2)
        g = sheet(lambda u, v, x=x, z=z: (x + (u - 0.5) * 0.31 * (1 - v * 0.94), 0, z - 0.36 * v), 4, 5, 0.012).col(cols[i % 6])
        g.a = 1.0 - np.clip((z - g.v[:, 2]) / 0.36, 0, 1) * 0.8
        flags.append(g.mat("cloth"))
    m.node("Bunting", [rope.mat("cloth")] + flags)
    return m


@opts(ao=False, pitch=6)
def rainbow():
    m = Model("rainbow")
    cols = ["#ff4d5e", "#ff9a3c", "#ffe04a", "#4fd46a", "#3fa9ff", "#a06bff"]
    parts = []
    for i, c in enumerate(cols):
        R = 6.0 - i * 0.42
        parts.append(torus(R, 0.225, 56, 10, math.pi, 1.0).rot(90, 0, 0).grad(lighten(c, 0.28), c, lo=-0.2, hi=2.4))
    m.node("Rainbow", [p.mat("matte") for p in parts])
    return m


@opts(bake=dict(ground=0.0, rays=24))
def ferris_wheel():
    m = Model("ferris_wheel")
    cz, R = 2.55, 1.95
    legs = []
    for y in (-0.42, 0.42):
        for s in (1, -1):
            legs.append(tube([(0, y * 0.55, cz), (0.62 * s, y, cz * 0.5), (1.12 * s, y * 1.15, 0.05)], 0.075, 12, 3).grad("#4a63d8", "#7fa5ff"))
        legs.append(tube([(-0.66, y * 1.05, cz * 0.44), (0.66, y * 1.05, cz * 0.44)], 0.045, 10).col("#7fa5ff"))
    base = rbox(2.9, 1.3, 0.16, 0.06, 3, 0.4).move(0, 0, 0.08).col("#ffd76a")
    m.node("Base", legs + [base])
    parts = []
    for y in (-0.27, 0.27):
        parts.append(torus(R, 0.055, 48, 8).rot(90, 0, 0).move(0, y, cz).col("#ff5a7a"))
        parts.append(torus(R * 0.62, 0.035, 40, 8).rot(90, 0, 0).move(0, y, cz).col("#ffffff"))
        for i in range(8):
            a = TAU * i / 8
            parts.append(tube([(0, y, cz), (R * math.cos(a), y, cz + R * math.sin(a))], 0.032, 8, 1).col("#fff2d6"))
    parts.append(cyl(0.21, 0.80, bev=0.05, seg=20).rot(90, 0, 0).move(0, 0.40, cz).col("#ffd23f").mat("gloss"))
    parts.append(shape(star2(0.20, 0.10, 5, 90, 0.03), 0.06, 0.02).move(0, -0.43, cz).col("#ff5a7a").mat("gloss"))
    for i in range(24):
        a = TAU * (i + 0.5) / 24
        parts.append(sphere(0.046, 10, 6).move(R * math.cos(a), -0.335, cz + R * math.sin(a)).col("#fff2a0").mat("emit"))
    m.node("Wheel", parts, (0, 0, cz))
    cols = ["#ff5a5f", "#ffb42e", "#35c36a", "#2f8cff", "#a45cff", "#ff7ab0", "#17c3b2", "#ff8a3c"]
    for i in range(8):
        a = TAU * i / 8
        px, pz = R * math.cos(a), cz + R * math.sin(a)
        cab = lathe(profile([(0, -0.62), (0.20, -0.60, 0.08), (0.27, -0.38, 0.03), (0.235, -0.38), (0.17, -0.55), (0, -0.55)], 4, 0.08), 20).col(cols[i])
        roof = lathe(profile([(0, -0.10), (0.02, -0.10), (0.29, -0.185, 0.02), (0.30, -0.21, 0.01), (0, -0.19)], 3), 20).flip().col("#ffffff")
        poles = [tube([(0.22 * math.cos(b), 0.22 * math.sin(b), -0.40), (0.22 * math.cos(b), 0.22 * math.sin(b), -0.19)], 0.014, 6, 1).col("#fff2d6") for b in (0.8, 2.3, 3.9, 5.5)]
        axle = tube([(0, -0.27, 0), (0, 0.27, 0)], 0.035, 8, 1).col("#ffd23f")
        hang = tube([(0, 0, 0), (0, 0, -0.12)], 0.025, 8, 1).col("#ffd23f")
        m.node("Cabin%d" % i, [join([cab, roof, axle, hang] + poles).move(px, 0, pz)], (px, 0, pz), "Wheel")
    return m


@opts(bake=dict(ground=0.0))
def gift():
    m = Model("gift")
    box = rbox(0.62, 0.62, 0.50, 0.05, 3, 0.2).move(0, 0, 0.25).grad("#d4357c", "#ff7ab0")
    lid = rbox(0.70, 0.70, 0.16, 0.05, 3, 0.2).move(0, 0, 0.56).col("#ff8fbf")
    r1 = rbox(0.13, 0.715, 0.655, 0.025, 2, 0.2).move(0, 0, 0.325).col("#ffd23f")
    r2 = rbox(0.715, 0.13, 0.655, 0.025, 2, 0.2).move(0, 0, 0.325).col("#ffd23f")
    bow = [torus(0.115, 0.045, 20, 8, sz=1.6).rot(90, 0, 0).scale(1.2, 1, 0.8).rot(0, -28 * s, 0).move(0.13 * s, 0, 0.74).col("#ffd23f") for s in (1, -1)]
    knot = sphere(0.065, 12, 8).move(0, 0, 0.70).col("#ffb71f")
    m.node("Gift", [box, lid, r1, r2, knot] + bow)
    return m


@opts(bake=dict(ground=0.0))
def lamp_post():
    m = Model("lamp_post")
    base = lathe(profile([(0, 0), (0.17, 0, 0.03), (0.14, 0.12, 0.04), (0.05, 0.24, 0.04), (0.042, 1.95, 0.0), (0, 1.95)], 4), 18).grad("#39306b", "#6a5fb5")
    ring = torus(0.055, 0.025, 16, 8).move(0, 0, 0.5).col("#ffd23f")
    globe = sphere(0.19, 20, 14).move(0, 0, 2.14).col("#fff3b8").mat("emit")
    cap = lathe(profile([(0.17, 2.24), (0.12, 2.32, 0.03), (0, 2.40)], 3), 18).col("#39306b")
    cup = lathe(profile([(0, 1.93), (0.13, 1.99, 0.03), (0.15, 2.05), (0, 2.05)], 3), 18).col("#39306b")
    m.node("Lamp", [base, ring, globe, cap, cup])
    return m


# ---------------------------------------------------------------------------
# Ödüller
# ---------------------------------------------------------------------------


def star():
    m = Model("star")
    m.node("Star", [_puffy(star2(0.5, 0.26, 5, 90, 0.11), 0.26).grad("#ff9d12", "#ffe45a").mat("gloss")])
    return m


def _puffy(poly, depth):
    """Kenardan ortaya kabaran yastık şekil."""
    pts = np.array(poly)
    c = pts.mean(axis=0)
    rows, v, f = [], [], []
    n = len(pts)
    for side in (1, -1):
        rr = []
        for k, t in enumerate((1.0, 0.93, 0.80, 0.60, 0.36, 0.14)):
            h = depth / 2 * math.sqrt(max(0.0, 1 - t ** 2.6))
            row = []
            for p in pts:
                q = c + (p - c) * t
                row.append(len(v))
                v.append((q[0], -h * side, q[1]))
            rr.append(row)
        ctr = len(v)
        v.append((c[0], -depth / 2 * side, c[1]))
        for a, b in zip(rr[:-1], rr[1:]):
            for j in range(n):
                k = (j + 1) % n
                quad = (a[j], a[k], b[k], b[j])
                f.append(quad if side > 0 else tuple(reversed(quad)))
        for j in range(n):
            tri = (rr[-1][j], rr[-1][(j + 1) % n], ctr)
            f.append(tri if side > 0 else tuple(reversed(tri)))
    return weld(Geo(v, f), 1e-5)


def heart():
    m = Model("heart")
    m.node("Heart", [_puffy(heart2(0.95, 40), 0.36).grad("#d81e4a", "#ff6a86").mat("gloss")])
    return m


def coin():
    m = Model("coin")
    body = cyl(0.40, 0.12, bev=0.035, seg=32).rot(90, 0, 0).move(0, 0.06, 0).col("#ffc02b").mat("metal")
    rim = torus(0.335, 0.030, 32, 8).rot(90, 0, 0).move(0, -0.055, 0).col("#ffdf6b").mat("metal")
    rim2 = rim.copy().move(0, 0.11, 0)
    st = shape(star2(0.19, 0.095, 5, 90, 0.03), 0.17, 0.02).col("#ffe88a").mat("metal")
    m.node("Coin", [body, rim, rim2, st])
    return m


@opts(bake=dict(ground=0.0))
def trophy():
    m = Model("trophy")
    base = join([rbox(0.72, 0.72, 0.16, 0.05, 3, 0.2).move(0, 0, 0.08), rbox(0.56, 0.56, 0.16, 0.05, 3, 0.2).move(0, 0, 0.23)]).grad("#4a2f8f", "#7a5ad0")
    plate = rbox(0.34, 0.03, 0.09, 0.015, 2).move(0, -0.285, 0.235).col("#ffe27a").mat("gloss")
    cup = lathe(profile([(0, 0.30), (0.20, 0.31, 0.04), (0.075, 0.42, 0.06), (0.070, 0.56, 0.05), (0.16, 0.62, 0.06), (0.40, 0.82, 0.18), (0.45, 1.28, 0.02), (0.475, 1.31, 0.015), (0.44, 1.33, 0.01), (0.40, 1.28, 0.02), (0.34, 0.90, 0.1), (0, 0.80)], 6, 0.06), 36).grad("#ff9f0f", "#ffe05a", lo=0.3, hi=1.3).mat("metal")
    handles = [tube([(0.40 * s, 0, 1.20), (0.66 * s, 0, 1.22), (0.70 * s, 0, 0.98), (0.50 * s, 0, 0.80), (0.33 * s, 0, 0.78)], [0.045, 0.05, 0.05, 0.045, 0.035], 12, 6).col("#ffc62e").mat("metal") for s in (1, -1)]
    st = _puffy(star2(0.20, 0.10, 5, 90, 0.045), 0.10).move(0, -0.445, 1.06).col("#ffffff").mat("gloss")
    m.node("Trophy", [base, plate, cup, st] + handles)
    return m


@opts(bake=dict(ground=0.0, rays=28))
def podium():
    m = Model("podium")
    parts = []
    for x, h, c1, c2, num in ((0, 1.15, "#ff9d1f", "#ffd34a", "1"), (-1.62, 0.80, "#2f6fe8", "#69b4ff", "2"), (1.62, 0.80, "#e8532c", "#ff9d5c", "2")):
        parts.append(rbox(1.58, 1.5, h, 0.10, 4, 0.22).move(x, 0, h / 2).grad(c1, c2))
        parts.append(rbox(1.66, 1.58, 0.13, 0.06, 3, 0.3).move(x, 0, h).col("#ffffff"))
        parts.append(cyl(0.34, 0.07, bev=0.025, seg=28).rot(90, 0, 0).move(x, -0.735, h * 0.50).col("#ffffff"))
        parts.append(text(num, 0.56, 0.07, 0.015).move(x, -0.825, h * 0.50).col(c1))
        for sx in (-0.62, 0.62):
            parts.append(sphere(0.055, 12, 8).move(x + sx, -0.745, h * 0.5).col("#fff3b0").mat("emit"))
    m.node("Podium", parts)
    return m


@opts(bake=dict(rays=28))
def buoy():
    """Kelime tabelasını taşıyan can simidi (su yüzeyi z=0)."""
    m = Model("buoy")
    ring = torus(0.46, 0.17, 48, 16, sz=0.92)
    ring.paint_faces(lambda c, n: "#ffffff" if int((math.atan2(c[1], c[0]) / TAU + 1.0625) * 8) % 2 else "#ff4a5f")
    ropes = [tube([(math.cos(a - 0.36) * 0.62, math.sin(a - 0.36) * 0.62, 0.05), (math.cos(a) * 0.70, math.sin(a) * 0.70, 0.02), (math.cos(a + 0.36) * 0.62, math.sin(a + 0.36) * 0.62, 0.05)], 0.022, 8, 5).col("#ffe2a6") for a in [TAU * (k + 0.5) / 4 for k in range(4)]]
    deck = cyl(0.40, 0.08, bev=0.03, seg=32).move(0, 0, 0.05).col("#e8a65c")
    socket = cyl(0.13, 0.16, 0.10, 0.03, 20).move(0, 0, 0.14).col("#b56a34")
    m.node("Buoy", [ring.mat("satin"), deck, socket] + ropes)
    return m


@opts(bake=dict(rays=24))
def wand():
    """Sihirbaz değneği: ucu +Z yönünde yıldızlı."""
    m = Model("wand")
    stick = cyl(0.035, 0.80, 0.030, 0.012, 16, step=0.2).move(0, 0, 0.40).col("#2c1f6b").mat("satin")
    caps = [cyl(0.042, 0.12, 0.040, 0.012, 16).move(0, 0, z).col("#fff6df").mat("satin") for z in (0.06, 0.74)]
    st = _puffy(star2(0.17, 0.085, 5, 90, 0.04), 0.10).move(0, 0, 0.92).col("#ffd23f").mat("gloss")
    m.node("Wand", [stick, st] + caps)
    return m


ALL = [tree_a, tree_b, tree_pink, tree_apple, pine, bush_a, bush_b, palm_a, palm_b, grass_tuft, flower_a, flower_b, flower_c, sunflower,
       mushroom, rock_a, rock_b, rock_moss, cloud_a, cloud_b, cloud_c, island_s, island_m, island_l, island_sand, fence, fence_wood,
       sign_post, balloon, hot_air_balloon, tent_a, tent_b, bunting, rainbow, ferris_wheel, gift, lamp_post, star, heart, coin, trophy, podium, buoy, wand]
