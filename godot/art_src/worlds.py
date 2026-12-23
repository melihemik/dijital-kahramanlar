"""Oyun dünyalarına özel modeller: bahçe, lagün, sahne, oyun odası, şehir, çalışma masası, logo."""
from kit import *
from props import _bush, _crown, _puffy, opts, rock_geo, WOOD_HI, WOOD_LO, LEAF_HI, LEAF_LO

WHITE = "#ffffff"
GOLD_LO, GOLD_HI = "#f59a12", "#ffe05c"


def plate(poly, depth=0.12, bev=0.03, color=WHITE, y=0.0, mat="satin"):
    return shape(poly, depth, bev).move(0, y, 0).col(color).mat(mat)


# ---------------------------------------------------------------------------
# Ev ve bahçe
# ---------------------------------------------------------------------------


@opts(bake=dict(ground=0.0, rays=32))
def house():
    m = Model("house")
    walls = rbox(2.3, 1.9, 1.5, 0.16, 4, 0.3).move(0, 0, 0.75).grad("#f1d6a8", "#fff6df", lo=0, hi=1.5)
    base = rbox(2.42, 2.02, 0.26, 0.09, 3, 0.4).move(0, 0, 0.13).grad("#8c7f9c", "#b9aecb")
    gable = shape(round_poly([(-1.12, 0), (1.12, 0), (0, 0.98)], 0.06), 1.86, 0.05).move(0, 0, 1.42).grad("#f1d6a8", "#fff6df", lo=1.4, hi=2.4)
    roof = []
    rows = 6
    for s in (1, -1):
        for i in range(rows):
            t = i / rows
            x = s * (1.42 * (1 - t) - 0.10)
            z = 1.38 + 1.12 * t
            n = 7
            for j in range(n):
                y = -1.12 + 2.24 * (j + 0.5) / n
                tile = rbox(0.40, 0.345, 0.075, 0.034, 2, 0.4).rot(0, 40 * s, 0).move(x - 0.05 * s, y, z + 0.035)
                roof.append(tile.col(mix("#e4442f", "#ff7f52", ((i * 5 + j * 3) % 7) / 7.0)))
    ridge = tube([(0, -1.14, 2.47), (0, 1.14, 2.47)], 0.085, 12).col("#c93527")
    door = plate(round_poly([(-0.27, 0.0), (0.27, 0.0), (0.27, 0.62), (0.17, 0.88), (-0.17, 0.88), (-0.27, 0.62)], 0.10), 0.10, 0.03, "#8a4b28", -0.965).move(-0.42, 0, 0.12)
    frame = plate(round_poly([(-0.34, 0.0), (0.34, 0.0), (0.34, 0.66), (0.21, 0.97), (-0.21, 0.97), (-0.34, 0.66)], 0.12), 0.06, 0.02, WHITE, -0.955).move(-0.42, 0, 0.10)
    knob = sphere(0.035, 12, 8).move(-0.26, -1.035, 0.50).col("#ffd23f").mat("gloss")
    wins = []
    for x, z, w, h, y in ((0.52, 0.88, 0.62, 0.52, -0.955), (0.0, 1.88, 0.40, 0.40, -0.935)):
        wins.append(plate(rrect2(w + 0.13, h + 0.13, 0.10), 0.08, 0.025, WHITE, y).move(x, 0, z))
        wins.append(plate(rrect2(w, h, 0.07), 0.06, 0.015, "#ffe9a0", y - 0.028, "emit").move(x, 0, z))
        wins.append(rbox(0.045, 0.05, h, 0.015, 2).move(x, y - 0.062, z).col(WHITE))
        wins.append(rbox(w, 0.05, 0.045, 0.015, 2).move(x, y - 0.062, z).col(WHITE))
    box = rbox(0.78, 0.18, 0.13, 0.04, 2).move(0.52, -1.06, 0.53).col("#8a4b28")
    fl = [sphere(0.075, 10, 8).move(0.22 + i * 0.12, -1.06, 0.64 + 0.02 * (i % 2)).col(["#ff5a7a", "#ffd23f", "#ff8fbf"][i % 3]) for i in range(6)]
    chim = [rbox(0.30, 0.30, 0.72, 0.05, 3).move(0.66, 0.42, 2.22).grad("#b0523a", "#d9795a"), rbox(0.38, 0.38, 0.12, 0.04, 2).move(0.66, 0.42, 2.58).col("#f3e4d0")]
    dish = lathe(profile([(0, 0.0), (0.17, 0.045, 0.05), (0.27, 0.15, 0.01), (0.25, 0.155), (0.15, 0.075, 0.05), (0, 0.035)], 5), 24)
    dish = join([dish, tube([(0, 0, 0.03), (0, 0, 0.20)], 0.012, 8, 1), sphere(0.034, 10, 8).move(0, 0, 0.21)]).rot(52, 0, -25).move(-0.80, -0.62, 2.10).col("#e9eefb")
    arm = tube([(-0.80, -0.55, 1.75), (-0.80, -0.60, 2.08)], 0.026, 8, 1).col("#8b97c0")
    step = [sphere(0.24 - 0.015 * i, 16, 8, 1.15, 0.85, 0.22).move(-0.42 + 0.06 * math.sin(i * 1.7), -1.30 - 0.44 * i, 0.02).col(mix("#d9cbb6", "#f3e9d8", (i % 2))) for i in range(4)]
    m.node("House", [walls, base, gable, ridge, frame, door, knob, box, dish, arm] + roof + wins + fl + chim + step)
    return m


@opts(bake=dict(ground=0.0, rays=20, strength=0.9), pitch=50)
def garden_hedge():
    """20x12 tahtayı çevreleyen çalı: tırtıl kenardan bunun içine girip karşıdan çıkar."""
    m = Model("garden_hedge")
    rng = random.Random(11)
    balls = []
    hx, hy = 10.0, 6.0

    def run(p0, p1, r, z):
        d = math.dist(p0, p1)
        n = int(d / 0.42)
        for i in range(n + 1):
            t = i / n
            x, y = p0[0] + (p1[0] - p0[0]) * t, p0[1] + (p1[1] - p0[1]) * t
            rr = r * rng.uniform(0.86, 1.14)
            balls.append(sphere(rr, 10, 7).move(x + rng.uniform(-.08, .08), y + rng.uniform(-.08, .08), z * rng.uniform(0.85, 1.12)))

    run((-hx - 0.62, hy + 0.62), (hx + 0.62, hy + 0.62), 0.56, 0.62)
    run((-hx - 0.62, -hy - 0.72), (-hx - 0.62, hy + 0.62), 0.56, 0.55)
    run((hx + 0.62, -hy - 0.72), (hx + 0.62, hy + 0.62), 0.56, 0.55)
    run((-hx - 0.62, -hy - 0.82), (hx + 0.62, -hy - 0.82), 0.52, 0.22)
    g = clay(balls, 0.12, 3, target=12000)
    g.v[:, 2] = np.maximum(g.v[:, 2], -0.05)
    g.noise(0.10, 2.4, 3).noise(0.05, 6.0, 8)
    nor = g.normals()
    cols = []
    for p, n in zip(g.v, nor):
        k = 0.55 * np.clip(p[2] / 1.1, 0, 1) + 0.45 * np.clip(n[2] * 0.5 + 0.5, 0, 1) + 0.12 * noise.noise(Vector(p) * 2.3)
        cols.append(mix("#1f8a48", "#9fe452", np.clip(k, 0, 1)))
    g.c = np.array(cols)
    g.sway(lambda p: 0.22 * np.clip(p[2], 0, 1))
    dots = []
    pal = ["#ff6fa5", "#ffffff", "#ffd23f", "#ff8f5a"]
    for k in range(120):
        side = rng.random()
        if side < 0.40:
            x, y, z = rng.uniform(-10.6, 10.6), hy + 0.62 + rng.uniform(-.45, .2), 1.05
        elif side < 0.60:
            x, y, z = rng.uniform(-10.6, 10.6), -hy - 0.92 + rng.uniform(-.1, .3), 0.66
        else:
            x, y, z = rng.choice((-1, 1)) * (hx + 0.62) + rng.uniform(-.35, .35), rng.uniform(-6.4, 6.4), 1.0
        d2 = ((g.v[:, 0] - x) ** 2 + (g.v[:, 1] - y) ** 2 - g.v[:, 2] * 0.03)
        i = int(np.argmin(d2))
        q = g.v[i]
        dots.append(sphere(rng.uniform(0.055, 0.085), 8, 6, 1, 1, 0.7).move(q[0], q[1], q[2] + 0.02).col(pal[k % 4]))
    m.node("Hedge", [g.mat("leaf")] + dots)
    return m


def _leafcap(z, r, col="#4fb84a", n=5):
    parts = []
    for i in range(n):
        parts.append(sphere(r, 10, 6, 1.4, 0.55, 0.22).rot(0, 18, 0).move(r * 1.05, 0, 0).rot(0, 0, 360 * i / n).move(0, 0, z).col(col))
    return parts


def fruit_green():
    """10 puan: yeşil elma."""
    m = Model("fruit_green")
    g = sphere(0.34, 24, 16, 1.05, 1.05, 0.95).move(0, 0, 0.34)

    def dent(p):
        r = np.linalg.norm(p[:, :2], axis=1)
        p[:, 2] -= 0.11 * np.exp(-(r / 0.10) ** 2) * (p[:, 2] > 0.35)
        return p

    g.deform(dent).grad("#3fae35", "#b6f04a").mat("gloss")
    m.node("Fruit", [g, tube([(0, 0, 0.56), (0.02, 0, 0.68), (0.07, 0, 0.75)], [0.026, 0.02, 0.028], 8, 4).col("#6b4326"), sphere(0.10, 12, 8, 1.35, 0.6, 0.22).rot(0, -22, 20).move(0.15, 0.03, 0.72).col("#2f9f3e")])
    return m


def fruit_blue():
    """20 puan: yaban mersini salkımı."""
    m = Model("fruit_blue")
    p = []
    for x, y, z, r in ((-0.17, -0.06, 0.20, 0.205), (0.19, -0.05, 0.20, 0.205), (0.0, 0.17, 0.20, 0.20), (0.0, -0.02, 0.48, 0.215)):
        p.append(sphere(r, 20, 14).move(x, y, z).grad("#2447c9", "#6fa0ff", lo=z - r, hi=z + r).mat("gloss"))
        p.append(torus(r * 0.30, r * 0.11, 10, 6).move(x, y, z + r * 0.96).col("#1c2f8a"))
    p += [sphere(0.12, 12, 8, 1.35, 0.6, 0.2).rot(0, -18, a).move(0.17 * math.cos(math.radians(a)), 0.17 * math.sin(math.radians(a)), 0.70).col("#3aa845") for a in (20, 160)]
    m.node("Fruit", p)
    return m


def fruit_red():
    """30 puan: çilek."""
    m = Model("fruit_red")
    g = lathe(profile([(0, 0.0), (0.16, 0.08, 0.08), (0.34, 0.42, 0.18), (0.20, 0.64, 0.10), (0, 0.64)], 7, 0.05), 26).grad("#d3122f", "#ff5a4f").mat("gloss")
    seeds = []
    for i in range(30):
        t = (i + 0.5) / 30
        z = 0.10 + 0.46 * t
        r = np.interp(z, [0.0, 0.08, 0.25, 0.42, 0.58, 0.64], [0.05, 0.15, 0.265, 0.325, 0.265, 0.19])
        a = i * 2.399963
        seeds.append(sphere(0.020, 6, 4, 0.7, 0.7, 1.3).move(r * math.cos(a), r * math.sin(a), z).col("#ffe27a"))
    leaves = _leafcap(0.645, 0.115, "#46b84a", 6)
    stem = tube([(0, 0, 0.64), (0.01, 0, 0.74), (0.05, 0, 0.80)], 0.022, 8, 4).col("#2f8f3a")
    m.node("Fruit", [g, stem] + seeds + leaves)
    return m


@opts(bake=dict(ground=0.0))
def watering_can():
    m = Model("watering_can")
    body = lathe(profile([(0, 0), (0.36, 0, 0.05), (0.30, 0.56, 0.06), (0.24, 0.56), (0.22, 0.50), (0, 0.48)], 5, 0.08), 28).grad("#1c8fd6", "#59c4ff")
    band = torus(0.352, 0.028, 30, 8).move(0, 0, 0.12).col("#ffd23f")
    spout = tube([(0.26, 0, 0.16), (0.50, 0, 0.30), (0.66, 0, 0.62)], [0.085, 0.062, 0.050], 12, 5).grad("#1c8fd6", "#59c4ff")
    rose = lathe(profile([(0.04, 0), (0.13, 0.10, 0.02), (0, 0.13)], 3), 18).rot(0, 38, 0).move(0.66, 0, 0.60).col("#ffd23f")
    handle = tube([(-0.26, 0, 0.12), (-0.52, 0, 0.26), (-0.50, 0, 0.56), (-0.20, 0, 0.74), (0.12, 0, 0.72), (0.24, 0, 0.55)], 0.036, 10, 6).col("#ffd23f")
    m.node("Can", [body, band, spout, rose, handle])
    return m


@opts(bake=dict(ground=0.0))
def pumpkin():
    m = Model("pumpkin")
    p = []
    for i in range(9):
        a = TAU * i / 9
        p.append(sphere(0.25, 14, 12, 0.95, 0.72, 1.12).move(0.20, 0, 0).rot(0, 0, math.degrees(a)).move(0, 0, 0.28).grad("#e8641a", "#ffab40", lo=0, hi=0.56))
    p.append(tube([(0, 0, 0.50), (0.03, 0, 0.62), (0.10, 0, 0.68)], [0.055, 0.04, 0.045], 10, 4).col("#4c8f38"))
    p.append(sphere(0.12, 12, 8, 1.4, 0.8, 0.18).rot(0, -14, 40).move(0.18, 0.10, 0.58).col("#58b84a"))
    m.node("Pumpkin", p)
    return m


@opts(bake=dict(ground=0.0))
def carrot():
    m = Model("carrot")
    g = lathe(profile([(0, -0.10), (0.12, 0.0, 0.05), (0.135, 0.12, 0.05), (0.04, 0.17, 0.02), (0, 0.17)], 5, 0.05), 18).grad("#f06a1a", "#ff9f43")
    leaves = []
    for i in range(6):
        a = TAU * i / 6
        leaves.append(tube([(0, 0, 0.15), (0.05 * math.cos(a), 0.05 * math.sin(a), 0.32), (0.15 * math.cos(a), 0.15 * math.sin(a), 0.46)], [0.028, 0.036, 0.010], 8, 4).grad("#2f9a43", "#8fe05a"))
    m.node("Carrot", [g] + [x.sway(lambda p: 0.5 * max(0, p[2] - 0.15)).mat("leaf") for x in leaves])
    return m


@opts(bake=dict(ground=0.0))
def ladybug():
    m = Model("ladybug")
    shell = sphere(0.22, 22, 14, 1.0, 1.15, 0.78).move(0, 0.03, 0.12)
    shell.v[:, 2] = np.maximum(shell.v[:, 2], 0.05)
    shell.grad("#d8182f", "#ff5a50").mat("gloss")
    head = sphere(0.125, 16, 12).move(0, -0.225, 0.13).col("#2a2036").mat("gloss")
    line = tube([(0, -0.17, 0.215), (0, 0.03, 0.300), (0, 0.24, 0.205)], 0.012, 6, 6).col("#2a2036")
    dots = [sphere(0.045, 10, 6, 1, 1, 0.4).aim((x * 3, y * 1.5, 1)).move(x, y + 0.03, z).col("#2a2036") for x, y, z in ((0.10, -0.08, 0.262), (-0.10, -0.08, 0.262), (0.13, 0.08, 0.242), (-0.13, 0.08, 0.242), (0.07, 0.19, 0.210), (-0.07, 0.19, 0.210))]
    eyes = [sphere(0.034, 10, 8).move(0.06 * s, -0.325, 0.17).col(WHITE).mat("gloss") for s in (1, -1)]
    ant = [tube([(0.04 * s, -0.28, 0.23), (0.09 * s, -0.36, 0.32)], 0.010, 6).col("#2a2036") for s in (1, -1)]
    legs = [tube([(0.14 * s, y, 0.07), (0.25 * s, y * 1.1, 0.02)], 0.018, 6).col("#2a2036") for s in (1, -1) for y in (-0.10, 0.03, 0.16)]
    m.node("Bug", [shell, head, line] + dots + eyes + ant + legs)
    return m


# ---------------------------------------------------------------------------
# Lagün
# ---------------------------------------------------------------------------


@opts(bake=dict(ground=-0.55))
def hop_stone():
    m = Model("hop_stone")
    g = lathe(profile([(0, -0.62), (0.70, -0.58, 0.1), (0.98, -0.20, 0.15), (0.92, 0.0, 0.10), (0, 0.02)], 6, 0.12), 36)
    off = Vector((3, 1, 0))

    def warp(p):
        a = np.arctan2(p[:, 1], p[:, 0])
        f = np.array([1 + 0.09 * noise.noise(Vector((math.cos(t) * 1.6, math.sin(t) * 1.6, z)) + off) for t, z in zip(a, p[:, 2])])
        p[:, 0] *= f
        p[:, 1] *= f
        return p

    g.deform(warp)
    nor = g.normals()
    g.c = np.array([mix(mix("#6f668a", "#c9c0dc", np.clip(0.8 + p[2], 0, 1)), "#ece6f5", np.clip(n[2] * 0.7, 0, 1)) for p, n in zip(g.v, nor)])
    ring = torus(0.62, 0.050, 40, 8, sz=0.55).move(0, 0, 0.022).col("#8be4ff").mat("emit")
    chip = plate(star2(0.24, 0.12, 5, 90, 0.04), 0.05, 0.018, "#ffd84a", 0, "gloss").rot(-90, 0, 0).move(0, 0, 0.03)
    moss = [sphere(r, 10, 6, 1, 1, 0.4).move(0.86 * math.cos(a), 0.86 * math.sin(a), 0.0).col("#7fd45a") for a, r in ((2.0, 0.14), (2.35, 0.10), (4.9, 0.12), (0.4, 0.09))]
    m.node("Stone", [g.mat("matte"), ring, chip] + moss)
    return m


@opts(bake=dict(ground=0.0))
def chest():
    m = Model("chest")
    wood_lo, wood_hi = "#7d3f1c", "#c97b3a"
    gold = "#ffc22e"
    body = rbox(1.40, 0.92, 0.62, 0.07, 3, 0.14).move(0, 0, 0.35).grad(wood_lo, wood_hi, lo=0.0, hi=0.7)
    grooves = [rbox(1.42, 0.94, 0.022, 0.008, 1, 0.5).move(0, 0, z).col("#5c2c12") for z in (0.24, 0.46)]
    bands = [rbox(0.15, 0.97, 0.66, 0.03, 2, 0.2).move(x, 0, 0.35).col(gold).mat("metal") for x in (-0.48, 0.48)]
    rim = rbox(1.46, 0.98, 0.10, 0.04, 2, 0.3).move(0, 0, 0.64).col(gold).mat("metal")
    inside = rbox(1.22, 0.74, 0.03, 0.01, 1, 0.5).move(0, 0, 0.665).col("#3b1a0a")
    lock = join([plate(shield2(0.27, 0.32), 0.08, 0.025, "#ffdf6b", -0.50, "metal").move(0, 0, 0.50), sphere(0.035, 10, 8).move(0, -0.545, 0.52).col("#5c2c12")])
    feet = [sphere(0.10, 12, 8, 1, 1, 0.7).move(0.60 * sx, 0.36 * sy, 0.04).col(gold).mat("metal") for sx in (1, -1) for sy in (1, -1)]
    m.node("Body", [body, rim, inside, lock] + grooves + bands + feet)
    seg = 12
    pts, faces = [], []
    for i in range(seg + 1):
        a = math.pi * i / seg
        for x in (-0.70, 0.70):
            pts.append((x, -0.46 * math.cos(a), 0.69 + 0.42 * math.sin(a)))
    for i in range(seg):
        faces.append((2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2))
    faces.append(tuple(2 * i for i in range(seg, -1, -1)))
    faces.append(tuple(2 * i + 1 for i in range(seg + 1)))
    faces.append((1, 0, 2 * seg, 2 * seg + 1))
    lid = Geo(pts, faces).bevel(0.045, 2).grad(wood_lo, wood_hi, lo=0.7, hi=1.1)
    lb = [torus(0.468, 0.035, 26, 8, math.pi, 1.0).scale(1, 0.94, 2.0).rot(90, 0, 90).move(x, 0, 0.69).col(gold).mat("metal") for x in (-0.48, 0.48)]
    lrim = rbox(1.46, 0.98, 0.07, 0.03, 2, 0.3).move(0, 0, 0.715).col(gold).mat("metal")
    m.node("Lid", [lid, lrim] + lb, (0, 0.46, 0.70))
    rng = random.Random(6)
    pile = [sphere(0.60, 24, 12, 0.98, 0.58, 0.36).move(0, 0, 0.62).grad(GOLD_LO, GOLD_HI).mat("metal")]
    for i in range(26):
        a, r = rng.uniform(0, TAU), math.sqrt(rng.random())
        x, y = 0.52 * r * math.cos(a), 0.30 * r * math.sin(a)
        z = 0.62 + 0.215 * math.sqrt(max(0.0, 1 - r * r * 0.9))
        pile.append(cyl(0.10, 0.032, bev=0.010, seg=14, bseg=2).rot(rng.uniform(-38, 38), rng.uniform(-38, 38), 0).move(x, y, z).col(rng.choice(["#ffd23f", "#ffe47a", "#ffbb26"])).mat("metal"))
    for x, y, z, c in ((-0.26, -0.12, 0.86, "#ff4f6d"), (0.24, -0.06, 0.87, "#37d67a"), (0.02, 0.10, 0.90, "#4aa8ff")):
        pile.append(ico(0.095, 1).move(x, y, z).col(c).mat("gloss"))
    m.node("Gold", pile, (0, 0, 0.6), "Body")
    return m


@opts(bake=dict(ground=0.0))
def flag_goal():
    m = Model("flag_goal")
    pole = cyl(0.055, 2.5, 0.045, 0.02, 14, step=0.5).col("#fff4dc")
    stripes = [torus(0.056, 0.012, 14, 6, sz=3.2).move(0, 0, z).col("#ff4f6d") for z in (0.5, 1.0, 1.5)]
    ball = sphere(0.11, 16, 12).move(0, 0, 2.56).col("#ffd23f").mat("gloss")
    foot = [rock_geo(31, 0.6, 0.55, 0.34, target=200)]
    fl = sheet(lambda u, v: (0.05 + 1.15 * u, 0, 2.42 - 0.75 * v), 16, 8, 0.016).mat("cloth")
    fl.paint_faces(lambda c, n: ("#2f8cff" if (int((c[0] - 0.05) / 0.2875 + 1e-6) + int((2.42 - c[2]) / 0.25 + 1e-6)) % 2 else "#ffffff"))
    fl.a = 1.0 - np.clip((fl.v[:, 0] - 0.05) / 1.15, 0, 1)
    m.node("Pole", [pole, ball] + stripes + foot)
    m.node("Flag", [fl], (0.05, 0, 2.05), "Pole")
    return m


@opts(bake=dict())
def boat():
    m = Model("boat")
    hull = sphere(0.75, 30, 18, 0.62, 1.35, 0.62)
    hull.v[:, 2] = np.minimum(hull.v[:, 2], 0.06)
    hull.move(0, 0, 0.30).grad("#c92f3c", "#ff6a5c")
    stripe = torus(0.75, 0.035, 40, 8).scale(0.60, 1.32, 1).move(0, 0, 0.27).col(WHITE)
    deck = lathe([(0, 0.372), (0.70, 0.368)], 30).scale(0.60, 1.33, 1).flip().col("#e0a862")
    rim = torus(0.735, 0.048, 40, 8).scale(0.62, 1.34, 1).move(0, 0, 0.365).col("#8a4b28")
    mast = cyl(0.045, 1.85, 0.034, 0.015, 12).move(0, 0.05, 0.36).col("#a8683a")
    boom = tube([(0, 0.05, 0.62), (0, 0.98, 0.64)], 0.030, 8).col("#a8683a")
    m.node("Hull", [hull, stripe, deck, rim, mast, boom])
    sail = sheet(lambda u, v: (0.16 * math.sin(math.pi * u) * math.sin(math.pi * v * 0.9), 0.08 + 0.86 * u * (1 - v), 0.70 + 1.38 * v), 10, 10, 0.014).mat("cloth")
    sail.paint_faces(lambda c, n: "#ffd23f" if int((c[2] - 0.7) / 0.23) % 2 else WHITE)
    jib = sheet(lambda u, v: (0.10 * math.sin(math.pi * u), -0.02 - 0.72 * u * (1 - v), 0.62 + 1.28 * v), 8, 8, 0.014).col("#ff8a5c").mat("cloth")
    sail.a[:] = 1.0
    jib.a[:] = 1.0
    m.node("Sail", [sail, jib], (0, 0.05, 0.7), "Hull")
    return m


@opts(bake=dict(ground=0.0))
def lighthouse():
    m = Model("lighthouse")
    tower = lathe(profile([(0.62, 0.25), (0.40, 2.75)], 1, 0.12), 32)
    tower.paint_faces(lambda c, n: "#f2384f" if int((c[2] - 0.25) / 0.5) % 2 == 0 else WHITE)
    deck = lathe(profile([(0, 2.70), (0.58, 2.72, 0.04), (0.58, 2.84, 0.04), (0, 2.86)], 3), 30).col("#4b5a9c")
    rail = [torus(0.53, 0.020, 34, 6).move(0, 0, 3.02).col(WHITE)] + [tube([(0.53 * math.cos(a), 0.53 * math.sin(a), 2.84), (0.53 * math.cos(a), 0.53 * math.sin(a), 3.02)], 0.016, 6, 1).col(WHITE) for a in np.arange(10) * TAU / 10]
    lamp = lathe(profile([(0, 2.86), (0.27, 2.86, 0.02), (0.27, 3.30, 0.02), (0, 3.30)], 2), 24).col("#fff0a0").mat("emit")
    bars = [tube([(0.285 * math.cos(a), 0.285 * math.sin(a), 2.86), (0.285 * math.cos(a), 0.285 * math.sin(a), 3.30)], 0.022, 6, 1).col("#4b5a9c") for a in np.arange(8) * TAU / 8]
    roof = lathe(profile([(0.40, 3.28), (0.38, 3.36, 0.03), (0.06, 3.74, 0.04), (0, 3.76)], 4, 0.08), 28).col("#f2384f")
    ball = sphere(0.075, 12, 8).move(0, 0, 3.80).col("#ffd23f").mat("gloss")
    door = plate(round_poly([(-0.15, 0), (0.15, 0), (0.15, 0.36), (0, 0.50), (-0.15, 0.36)], 0.06), 0.06, 0.02, "#5a3424", -0.625).move(0, 0, 0.28)
    wins = [plate(rrect2(0.15, 0.22, 0.06), 0.05, 0.015, "#6fc6ff", -0.60 + 0.085 * (z - 0.25), "gloss").move(0, 0, z) for z in (1.35, 2.05)]
    rocks = [rock_geo(41, 1.9, 1.7, 0.62, target=420), rock_geo(43, 0.9, 0.8, 0.5, target=220).move(0.95, -0.45, 0), rock_geo(44, 0.8, 0.7, 0.45, target=220).move(-0.95, -0.35, 0)]
    m.node("Tower", [tower, deck, lamp, roof, ball, door] + rail + bars + wins + rocks)
    return m


@opts(bake=dict(ground=0.0))
def starfish():
    m = Model("starfish")
    g = _puffy(star2(0.30, 0.12, 5, 90, 0.05), 0.16).rot(-90, 0, 0).move(0, 0, 0.05).grad("#ff6a3c", "#ffb05c", axis=2)
    dots = [sphere(0.020, 8, 6).move(r * math.cos(a), r * math.sin(a), z).col("#ffe0b0") for k in range(5) for r, z in ((0.09, 0.125), (0.17, 0.105)) for a in (math.pi / 2 + k * TAU / 5,)]
    m.node("Star", [g] + dots)
    return m


@opts(bake=dict(ground=0.0))
def crab():
    m = Model("crab")
    body = sphere(0.28, 24, 16, 1.25, 0.85, 0.68).move(0, 0, 0.24).grad("#d8361f", "#ff7f5a")
    p = [body]
    for s in (1, -1):
        p.append(tube([(0.10 * s, -0.10, 0.38), (0.11 * s, -0.12, 0.50)], 0.026, 8).col("#ff7f5a"))
        p.append(sphere(0.068, 14, 10).move(0.11 * s, -0.13, 0.54).col(WHITE).mat("gloss"))
        p.append(sphere(0.034, 10, 8).move(0.105 * s, -0.185, 0.545).col("#231836").mat("gloss"))
        for i, y in enumerate((-0.05, 0.07, 0.18)):
            p.append(tube([(0.26 * s, y, 0.20), (0.44 * s, y * 1.35, 0.22), (0.50 * s, y * 1.6, 0.03)], [0.040, 0.034, 0.018], 8, 4).col("#e8502f"))
    p.append(tube([(-0.09, -0.225, 0.235), (0, -0.240, 0.205), (0.09, -0.225, 0.235)], 0.012, 6, 5).col("#8a1c12"))
    m.node("Body", p, (0, 0, 0.2))
    for side, s in (("L", 1), ("R", -1)):
        arm = tube([(0.28 * s, -0.12, 0.24), (0.42 * s, -0.24, 0.30), (0.42 * s, -0.32, 0.42)], [0.045, 0.045, 0.05], 10, 5).col("#e8502f")
        claw = clay([sphere(0.115, 14, 10, 0.85, 0.7, 1.05).move(0.42 * s, -0.33, 0.50), tube([(0.47 * s, -0.33, 0.55), (0.485 * s, -0.33, 0.67)], [0.055, 0.018], 10), tube([(0.36 * s, -0.33, 0.55), (0.36 * s, -0.33, 0.66)], [0.050, 0.018], 10)], 0.018, 3, target=420).grad("#e8502f", "#ff8f66")
        m.node("Claw" + side, [arm, claw], (0.28 * s, -0.12, 0.24), "Body")
    return m


@opts(bake=dict(ground=0.0))
def shell():
    m = Model("shell")
    n = 9
    pts = []
    for i in range(n * 6 + 1):
        t = i / (n * 6)
        a = math.radians(20 + 140 * t)
        r = 0.27 * (1 + 0.045 * math.cos(t * n * TAU))
        pts.append((r * math.cos(a), r * math.sin(a)))
    poly = pts + [(-0.05, -0.02), (0.05, -0.02)]
    g = _puffy(poly, 0.16)
    g.c = np.array([mix("#ff9fbe", "#fff0f4", 0.5 + 0.5 * math.cos((math.degrees(math.atan2(p[2], p[0])) - 20) / 140 * n * TAU)) for p in g.v])
    m.node("Shell", [g.rot(-52, 0, 0).move(0, 0, 0.06)])
    return m


@opts(bake=dict(ground=-0.6))
# ---------------------------------------------------------------------------
# Sihir sahnesi
# ---------------------------------------------------------------------------


def magic_cup():
    """Ters duran parlak bardak; taban çapı 1.24, yükseklik 1.55."""
    m = Model("magic_cup")
    prof = profile([(0.54, 0.05), (0.62, 0.05, 0.03), (0.60, 0.13, 0.03), (0.545, 0.16, 0.02), (0.415, 1.38, 0.02), (0.36, 1.53, 0.09), (0, 1.55)], 5, 0.12)
    cup = lathe(prof, 40).grad("#0a93b8", "#54ecd9", lo=0.0, hi=1.55).mat("shine")
    inner = lathe(profile([(0.54, 0.05), (0.375, 1.40, 0.06), (0, 1.42)], 4, 0.3), 32).flip().grad("#06324f", "#0f6f8f")
    rim = torus(0.595, 0.055, 44, 10).move(0, 0, 0.062).grad(GOLD_LO, GOLD_HI).mat("metal")
    band = torus(0.420, 0.030, 40, 8).move(0, 0, 1.385).grad(GOLD_LO, GOLD_HI).mat("metal")
    stars = []
    for i in range(6):
        a = 60 * i
        big = shape(star2(0.155, 0.075, 5, 90, 0.02, 2), 0.045, 0.014, 1).col("#ffe27a").mat("gloss")
        stars.append(big.rot(-6, 0, 0).move(0, -0.495, 0.74).rot(0, 0, a))
        sm = shape(star2(0.065, 0.031, 5, 90, 0.008, 1), 0.035, 0.010, 1).col("#fff3c4").mat("gloss").rot(-6, 0, 0)
        stars.append(sm.copy().move(0, -0.545, 0.36).rot(0, 0, a + 30))
        stars.append(sm.copy().move(0, -0.452, 1.13).rot(0, 0, a + 30))
    m.node("Cup", [cup, inner, rim, band] + stars)
    return m


@opts(bake=dict(ground=0.0, rays=24))
def magic_table():
    """Üstü z=1.15'te; 8.4 x 2.9."""
    m = Model("magic_table")
    top = rbox(8.4, 2.9, 0.22, 0.11, 4, 0.5).move(0, 0, 1.04).grad("#3a1a8f", "#6a35d8")
    felt = plate(rrect2(7.9, 2.45, 0.35), 0.05, 0.02, "#8b4df0").rot(-90, 0, 0).move(0, 0, 1.145)
    trim = tube([(x, y, 1.05) for x, y in rrect2(8.44, 2.94, 0.30, 6)], 0.055, 8, 1, closed=True, smooth=False).grad(GOLD_LO, GOLD_HI).mat("metal")
    path = rrect2(8.05, 2.6, 0.42, 7)
    pts = []
    for i in range(len(path)):
        a, b = np.array(path[i]), np.array(path[(i + 1) % len(path)])
        n = max(1, int(np.linalg.norm(b - a) / 0.11))
        pts += [a + (b - a) * k / n for k in range(n)]
    cum = np.cumsum([0] + [np.linalg.norm(pts[i + 1] - pts[i]) for i in range(len(pts) - 1)])
    v, f, c = [], [], []
    rows = 5
    N = len(pts)
    for r in range(rows + 1):
        t = r / rows
        for i in range(N):
            nrm = pts[(i + 1) % N] - pts[i - 1]
            nrm = np.array([nrm[1], -nrm[0]]) / np.linalg.norm(nrm)
            wob = math.sin(cum[i] * 8.5) * 0.055 * (0.35 + 0.65 * t)
            q = pts[i] + nrm * (wob + 0.10 * t)
            v.append((q[0], q[1], 0.98 - 0.95 * t))
            c.append(mix(mix("#c4193f", "#ff5468", 0.5 + 0.5 * math.sin(cum[i] * 8.5)), "#8e0f2e", 0.30 * t))
    for r in range(rows):
        for i in range(N):
            k = (i + 1) % N
            f.append((r * N + i, (r + 1) * N + i, (r + 1) * N + k, r * N + k))
    skirt = Geo(v, f)
    skirt.c = np.array(c)
    hem = tube([v[rows * N + i] for i in range(0, N, 2)], 0.035, 6, 1, closed=True, smooth=False).grad(GOLD_LO, GOLD_HI)
    m.node("Table", [top, felt, trim, skirt.mat("drape"), hem])
    return m


@opts(ao=False)
def curtain():
    """Yarım perde: x 0..6 (0 dış kenar), z 0..8."""
    m = Model("curtain")
    nu, nv = 60, 10

    def fn(u, v):
        x = 6.0 * u
        w = math.sin(x * 5.2) + 0.35 * math.sin(x * 9.7 + 1.0)
        return (x, 0.20 * w * (0.65 + 0.35 * v), 8.0 * (1 - v))

    g = sheet(fn, nu, nv)
    cols = []
    for p in g.v:
        w = -(math.sin(p[0] * 5.2) + 0.35 * math.sin(p[0] * 9.7 + 1.0)) / 1.35
        k = 0.5 + 0.5 * w
        cols.append(mix(mix("#8c0f33", "#ff4a62", k), "#5b0a2a", 0.30 * (1 - p[2] / 8.0)))
    g.c = np.array(cols)
    g.a = 1.0 - np.clip(1 - g.v[:, 2] / 8.0, 0, 1) ** 1.5 * 0.8
    hem = tube([(6.0 * i / 60, 0.20 * (math.sin(6.0 * i / 60 * 5.2) + 0.35 * math.sin(6.0 * i / 60 * 9.7 + 1)), 0.12) for i in range(61)], 0.07, 6, 1, smooth=False).col("#ffc73a").mat("drape")
    hem.a[:] = 0.2
    m.node("Curtain", [g.mat("drape"), hem])
    return m


@opts(ao=False)
def valance():
    """Üst perde: genişlik 16, z=0'dan aşağı sarkar."""
    m = Model("valance")
    parts = []
    n = 6
    w = 16.0 / n
    for i in range(n):
        x0 = -8 + w * i

        def fn(u, v, x0=x0):
            x = x0 + w * u
            sag = (0.55 + 1.05 * math.sin(math.pi * u)) * v
            return (x, -0.35 * math.sin(math.pi * u) * (0.4 + 0.6 * v) + 0.09 * math.sin(v * 16) * math.sin(math.pi * u), -sag)

        g = sheet(fn, 16, 14)
        g.c = np.array([mix("#9a1138", "#ff5a6c", np.clip(0.55 + 0.45 * math.sin(k * 16 + 0.6), 0, 1)) for k in [q[1] for q in g.uv]])
        parts.append(g.mat("drape"))
        edge = [(x0 + w * u, -0.35 * math.sin(math.pi * u), -(0.55 + 1.05 * math.sin(math.pi * u))) for u in np.linspace(0, 1, 15)]
        parts.append(tube(edge, 0.06, 6, 1, smooth=False).col("#ffc73a"))
        parts.append(join([sphere(0.15, 12, 8), lathe([(0.05, -0.1), (0.13, -0.42), (0, -0.42)], 12)]).move(x0, -0.05, -0.62).col("#ffc73a"))
    m.node("Valance", parts)
    return m


@opts(bake=dict(rays=16, strength=0.8))
def stage_arch():
    """Sahne ağzı: iç açıklık 15 x 8, ampullü çerçeve."""
    m = Model("stage_arch")
    p = []
    for s in (1, -1):
        p.append(rbox(1.5, 1.1, 9.0, 0.22, 3, 0.9).move(8.2 * s, 0, 4.4).grad("#4a1f9e", "#7e44e0"))
        p.append(rbox(1.75, 1.35, 0.55, 0.12, 3, 0.6).move(8.2 * s, 0, 0.27).grad(GOLD_LO, GOLD_HI).mat("metal"))
        p.append(rbox(1.75, 1.35, 0.45, 0.12, 3, 0.6).move(8.2 * s, 0, 8.6).grad(GOLD_LO, GOLD_HI).mat("metal"))
    p.append(rbox(18.6, 1.15, 1.35, 0.25, 3, 0.9).move(0, 0, 9.35).grad("#4a1f9e", "#7e44e0"))
    crest = [plate(star2(0.95, 0.46, 5, 90, 0.14), 0.30, 0.10, "#ffd23f", -0.62, "gloss").move(0, 0, 9.55)]
    for s in (1, -1):
        crest.append(plate(star2(0.42, 0.20, 5, 90, 0.06), 0.22, 0.07, "#ff7ab0", -0.60, "gloss").move(1.55 * s, 0, 9.40))
    bulbs = []
    for i in range(18):
        x = -7.65 + 0.9 * i
        if abs(x) > 2.2:
            bulbs.append(sphere(0.13, 12, 8).move(x, -0.60, 9.35).col("#fff0a8").mat("emit"))
    for i in range(9):
        for s in (1, -1):
            bulbs.append(sphere(0.13, 12, 8).move(8.2 * s, -0.58, 0.95 + 0.88 * i).col("#fff0a8").mat("emit"))
    m.node("Arch", p + crest)
    m.node("Bulbs", bulbs)
    return m


@opts(bake=dict(ground=0.0))
def magic_hat():
    m = Model("magic_hat")
    brim = lathe(profile([(0, 0.0), (0.72, 0.0, 0.04), (0.74, 0.09, 0.04), (0.44, 0.09, 0.02), (0, 0.09)], 4, 0.12), 34).grad("#1b1438", "#3a2d78")
    tube_g = lathe(profile([(0.44, 0.06), (0.40, 0.30, 0.1), (0.50, 0.92, 0.03), (0.44, 0.95, 0.02), (0.36, 0.40), (0, 0.38)], 4, 0.09), 34).grad("#1b1438", "#3a2d78").mat("satin")
    band = lathe(profile([(0.445, 0.10), (0.425, 0.28)], 1), 34).scale(1.02, 1.02, 1).col("#ff4f6d")
    m.node("Hat", [brim, tube_g, band, plate(star2(0.10, 0.05, 5, 90, 0.015), 0.04, 0.012, "#ffd23f", -0.46, "gloss").move(0, 0, 0.19)])
    ears = []
    for s in (1, -1):
        ears.append(sphere(0.10, 14, 12, 0.75, 0.45, 2.6).rot(0, 9 * s, 0).move(0.12 * s, 0, 1.36).col("#fff7fb"))
        ears.append(sphere(0.06, 12, 10, 0.75, 0.35, 2.8).rot(0, 9 * s, 0).move(0.12 * s, -0.030, 1.36).col("#ff9fc0"))
        ears.append(sphere(0.034, 10, 8, 1, 0.7, 1.3).move(0.10 * s, -0.225, 0.98).col("#2a1a30").mat("gloss"))
        ears.append(sphere(0.045, 10, 6, 1, 0.5, 0.7).move(0.165 * s, -0.200, 0.915).col("#ffb0c8"))
    face = [sphere(0.25, 22, 16, 1.05, 0.95, 0.95).move(0, 0, 0.94).col("#fff7fb"), sphere(0.030, 10, 8, 1.2, 0.8, 0.8).move(0, -0.245, 0.935).col("#ff7aa0"),
            rbox(0.055, 0.03, 0.055, 0.012, 2).move(0, -0.235, 0.860).col(WHITE)]
    paws = [sphere(0.075, 12, 8, 1, 0.9, 0.75).move(0.22 * s, -0.40, 0.96).col("#fff7fb") for s in (1, -1)]
    m.node("Bunny", ears + face + paws, (0, 0, 0.6), "Hat")
    return m


@opts(bake=dict())
def spotlight():
    """Işık -Y yönüne bakar."""
    m = Model("spotlight")
    can = lathe(profile([(0, -0.42), (0.17, -0.42, 0.06), (0.21, 0.0, 0.05), (0.27, 0.34, 0.03), (0.235, 0.34), (0.20, 0.10), (0, 0.08)], 5, 0.09), 26).grad("#28224f", "#5a50a8")
    lens = lathe(profile([(0, 0.27), (0.225, 0.26)], 1), 26).flip().col("#fff6cf").mat("emit")
    m.node("Lamp", [join([can, lens]).rot(90, 0, 0), torus(0.33, 0.030, 24, 8, math.pi).rot(0, 0, 0).rot(0, 90, 0).rot(0, 0, 90).col("#8b97c0")])
    return m


# ---------------------------------------------------------------------------
# Oyun odası
# ---------------------------------------------------------------------------


def card():
    """Kalın, yatay hafıza kartı: 1.52 x 1.16, kalınlık 0.10; ön yüz -Y (oyunda +Z)."""
    m = Model("card")
    body = pillow(1.52, 1.16, 0.10, 0.17, 0.034, n=8, rings=2, bseg=3).col("#fffaf0")
    m.node("Card", [body])
    back = pillow(1.41, 1.05, 0.02, 0.13, 0.008, n=8, rings=4, back=False, bseg=1).move(0, -0.052, 0)
    back.grad("#2f5bff", "#8f4dff", lo=-0.55, hi=0.55)
    emb = [plate(shield2(0.52, 0.60), 0.05, 0.018, "#ffffff", 0).move(0, -0.060, 0.01), plate(shield2(0.41, 0.48), 0.04, 0.014, "#ffc82e", 0, "gloss").move(0, -0.086, 0.015),
           plate(star2(0.135, 0.066, 5, 90, 0.02), 0.035, 0.010, "#ffffff", 0).move(0, -0.112, 0.025)]
    deco = []
    for x, z in ((-0.545, 0.375), (0.545, 0.375), (-0.545, -0.375), (0.545, -0.375)):
        deco.append(plate(star2(0.070, 0.034, 4, 90, 0.012), 0.03, 0.008, "#d9e2ff", 0).move(x, -0.062, z))
    for s in (1, -1):
        for i, r in enumerate((0.050, 0.038, 0.028)):
            deco.append(sphere(r, 12, 6, 1, 0.35, 1).move(s * (0.375 + 0.115 * i), -0.064, 0.01).col(("#ffd84a", "#9fe8ff", "#ff9ccc")[i]))
    ring = tube([(x, -0.060, y) for x, y in rrect2(1.29, 0.93, 0.10, 6)], 0.012, 6, 1, closed=True, smooth=False).col("#c9d6ff")
    m.node("Back", [join([back] + emb + deco + [ring]).rot(0, 0, 180)], (0, 0, 0), "Card")
    return m


@opts(bake=dict(rays=14, strength=0.9), yaw=8, pitch=10)
def match_board():
    """Eşleştirme panosu; keçe yüzeyi y=0'da (oyunda z=0), iç alan 8.6 x 5.5."""
    m = Model("match_board")
    felt = pillow(8.8, 5.7, 0.16, 0.30, 0.03, n=8, rings=7, bseg=2).move(0, 0.08, 0).grad("#1fa7b5", "#4fd6c4", lo=-2.8, hi=2.8).mat("matte")
    stitch = []
    loop = rrect2(8.36, 5.26, 0.26, 6)
    total = 0.0
    for i in range(len(loop)):
        a, b = loop[i], loop[(i + 1) % len(loop)]
        ln = math.hypot(b[0] - a[0], b[1] - a[1])
        n = max(1, round(ln / 0.24))
        if ln < 0.12:
            continue
        for k in range(n):
            t = (k + 0.5) / n
            ang = math.degrees(math.atan2(b[1] - a[1], b[0] - a[0]))
            stitch.append(rbox(0.13, 0.02, 0.028, 0.008, 1).rot(0, -ang, 0).move(a[0] + (b[0] - a[0]) * t, -0.008, a[1] + (b[1] - a[1]) * t).col("#d6fff6"))
    frame = shape([rrect2(9.70, 6.22, 0.62, 10), rrect2(8.56, 5.46, 0.32, 8)], 0.46, 0.09).move(0, -0.06, 0).grad("#5a2bd6", "#a25cff", lo=-3.1, hi=3.1).mat("gloss")
    groove = [tube([(x, -0.292, y) for x, y in rrect2(9.50, 6.02, 0.54, 9)], 0.030, 8, 1, closed=True, smooth=False).col("#ffd23f"),
              tube([(x, -0.292, y) for x, y in rrect2(8.70, 5.60, 0.36, 9)], 0.030, 8, 1, closed=True, smooth=False).col("#ffd23f")]
    caps = []
    for sx in (1, -1):
        for i in range(6):
            caps.append(cyl(0.205, 0.05, bev=0.015, seg=24, bseg=2).rot(90, 0, 0).move(4.565 * sx, -0.300, -1.96 + 0.784 * i).col("#34158a"))
    rail = []
    legs = []
    for s in (1, -1):
        legs.append(rbox(0.42, 0.42, 1.5, 0.12, 3, 0.4).move(3.3 * s, 0.05, -3.6).col("#5a2bd6").mat("gloss"))
        legs.append(rbox(0.62, 1.5, 0.26, 0.12, 3, 0.4).move(3.3 * s, 0.05, -4.28).col("#ffb01f").mat("gloss"))
        for y in (-0.55, 0.65):
            legs.append(cyl(0.17, 0.30, bev=0.05, seg=20).rot(0, 90, 0).move(3.3 * s, y, -4.42).col("#3a2d58"))
    m.node("Board", [felt, frame] + groove + stitch + caps + rail + legs)
    return m


@opts(bake=dict(rays=18, strength=0.8), yaw=16, pitch=8)
def room_window():
    """Perdeli oda penceresi; duvar y=0 düzlemi, merkez pencerenin ortası (3.0 x 3.4)."""
    m = Model("room_window")
    outer = [(-1.4, -1.5), (1.4, -1.5)] + [(1.4 * math.cos(a), 0.35 + 1.25 * math.sin(a)) for a in np.linspace(0, math.pi, 22)]
    inner = [(-1.2, -1.32), (1.2, -1.32)] + [(1.2 * math.cos(a), 0.35 + 1.06 * math.sin(a)) for a in np.linspace(0, math.pi, 22)]
    sky = shape(inner, 0.04, 0.005).move(0, -0.01, 0).grad("#bff0ff", "#4aa9ff", lo=-1.3, hi=1.4).mat("emit")
    hill = shape([(-1.2, -1.32), (1.2, -1.32), (1.2, -0.72), (0.7, -0.52), (0.1, -0.70), (-0.5, -0.86), (-1.2, -0.60)], 0.03, 0.006).move(0, -0.04, 0).col("#7fdc5e").mat("emit")
    sun = cyl(0.24, 0.02, bev=0.004, seg=28).rot(90, 0, 0).move(0.55, -0.045, 0.72).col("#ffe469").mat("emit")
    cloud = [cyl(r, 0.02, bev=0.004, seg=22).rot(90, 0, 0).move(x, -0.055 - 0.004 * i, z).col("#ffffff").mat("emit") for i, (r, x, z) in enumerate(((0.17, -0.62, 0.22), (0.23, -0.38, 0.30), (0.16, -0.14, 0.22)))]
    frame = shape([outer, inner], 0.26, 0.05).move(0, -0.08, 0).col("#fffdf6").mat("gloss")
    bars = [rbox(0.09, 0.10, 2.7, 0.03, 2, 0.4).move(0, -0.10, 0.02).col("#fffdf6"), rbox(2.4, 0.10, 0.09, 0.03, 2, 0.4).move(0, -0.10, 0.12).col("#fffdf6")]
    sill = rbox(3.2, 0.58, 0.16, 0.06, 3, 0.5).move(0, -0.26, -1.56).col("#ffe3ae").mat("gloss")
    rod = tube([(-2.0, -0.34, 1.98), (2.0, -0.34, 1.98)], 0.05, 12, 1).col("#ff9a2e")
    balls = [sphere(0.12, 16, 10).move(2.03 * s, -0.34, 1.98).col("#ff5f7d").mat("gloss") for s in (1, -1)]
    cur = []
    for s in (1, -1):
        def fold(u, v, s=s):
            z = 1.96 - 3.5 * v
            tie = math.exp(-((v - 0.62) / 0.20) ** 2)
            w = 0.92 * (1 - 0.52 * tie)
            x = s * (1.95 - w * (1 - u))
            y = -0.34 - 0.075 * math.cos(u * math.pi * 7) * (1 - 0.4 * tie) - 0.05 * tie
            return (x, y, z)
        g = sheet(fold, 42, 22, 0.03)
        if s < 0:
            g.flip()
        cur.append(g.grad("#ff6f91", "#ffa2b8", lo=-1.5, hi=1.9).mat("drape"))
        cur.append(torus(0.24, 0.045, 22, 8, sz=1.0).scale(1.0, 0.62, 1.0).move(1.72 * s, -0.38, -0.21).col("#ffd23f"))
    m.node("Window", [sky, hill, sun] + cloud + [frame, sill, rod] + bars + balls + cur)
    return m


@opts(bake=dict(rays=22), yaw=20, pitch=14)
def wall_shelf():
    """Kitaplı, küreli duvar rafı; rafın üstü z=0, duvar y=0."""
    m = Model("wall_shelf")
    p = [rbox(3.1, 0.62, 0.15, 0.06, 3, 0.4).move(0, -0.31, -0.075).grad("#f0a24a", "#ffc87a")]
    for s in (1, -1):
        p.append(shape(round_poly([(0, 0), (-0.44, 0), (0, -0.46)], 0.05), 0.12, 0.03).rot(0, 0, 90).move(1.1 * s, 0, -0.14).col("#ff8a2c"))
    x = -1.38
    rng = random.Random(4)
    for i, (c, w, h) in enumerate((("#f0384f", 0.17, 0.74), ("#2f7df0", 0.21, 0.86), ("#ffce2e", 0.14, 0.66), ("#2fbf5b", 0.19, 0.80), ("#8a55f0", 0.16, 0.72), ("#ff8a2c", 0.20, 0.84))):
        lean = -9 if i == 5 else 0
        b = join([rbox(w, 0.44, h, 0.03, 2, 0.4).col(c), rbox(w * 1.02, 0.45, 0.06, 0.01, 1).move(0, 0, h * 0.28).col("#fff4d8"), rbox(w * 1.02, 0.45, 0.03, 0.008, 1).move(0, 0, -h * 0.30).col("#fff4d8")]).rot(0, lean, 0)
        p.append(b.move(x + w / 2 + (0.06 if lean else 0), -0.32, h / 2 + (0.012 if lean else 0)))
        x += w + 0.012
    # Küre
    globe = sphere(0.29, 30, 20)
    globe.paint(lambda q, n: "#57cf5a" if math.sin(q[0] * 9 + 1.0) * math.cos(q[2] * 8) + 0.6 * math.sin(q[1] * 11 + q[2] * 5) > 0.35 else "#3aa0ff")
    p.append(globe.rot(0, 20, 0).move(0.36, -0.33, 0.50).mat("gloss"))
    p.append(torus(0.335, 0.026, 30, 8, arc=math.pi * 1.1).rot(90, 0, 0).rot(0, -70, 0).move(0.36, -0.33, 0.50).col("#ffb01f").mat("metal"))
    p.append(cyl(0.035, 0.12, bev=0.01, seg=12).move(0.36, -0.33, 0.12).col("#ffb01f").mat("metal"))
    p.append(cyl(0.20, 0.07, bev=0.03, seg=24).move(0.36, -0.33, 0.035).col("#a8632f"))
    # Kalpli çerçeve
    p.append(plate(rrect2(0.60, 0.70, 0.08), 0.08, 0.025, "#ff8ab8", 0, "gloss").rot(-8, 0, 0).move(1.10, -0.28, 0.36))
    p.append(plate(rrect2(0.44, 0.54, 0.05), 0.03, 0.008, "#fff8ea", 0).rot(-8, 0, 0).move(1.10, -0.330, 0.355))
    p.append(plate(heart2(0.30), 0.04, 0.014, "#ff3f6e", 0, "gloss").rot(-8, 0, 0).move(1.10, -0.355, 0.36))
    m.node("Shelf", p)
    return m


@opts(bake=dict(ground=0.0, rays=20), yaw=20, pitch=14)
def toy_cabinet():
    """Renkli kutulu alçak oyuncak dolabı: 3.2 x 0.9 x 2.0."""
    m = Model("toy_cabinet")
    hole = [rrect2(0.90, 0.78, 0.07, 4, -1.0 + 1.0 * i, 0.56 + 0.90 * j) for i in range(3) for j in range(2)]
    p = [shape([rrect2(3.2, 1.96, 0.12, 5, 0, 1.0)] + hole, 0.88, 0.04).move(0, 0, 0).grad("#ffd9a0", "#fff0cf", lo=0, hi=2.0),
         rbox(3.1, 0.06, 1.86, 0.02, 1, 0.6).move(0, 0.42, 1.0).col("#e2a765"), rbox(3.36, 1.0, 0.14, 0.06, 3, 0.5).move(0, 0, 2.02).col("#ff9a3d").mat("gloss")]
    cols = (("#ff5f7d", "#3aa0ff", "#ffce2e"), ("#2fbf5b", "#9a62ff", "#ff8a2c"))
    for j in range(2):
        for i in range(3):
            x, z = -1.0 + i, 0.52 + 0.90 * j
            c = cols[j][i]
            p.append(rbox(0.82, 0.76, 0.62, 0.07, 3, 0.4).move(x, -0.02, z).grad(darken(c, 0.12), lighten(c, 0.08), lo=z - 0.3, hi=z + 0.3))
            p.append(plate(rrect2(0.34, 0.16, 0.07), 0.05, 0.02, "#fffdf4", 0).move(x, -0.42, z + 0.10))
    m.node("Cabinet", p)
    return m


@opts(bake=dict(ground=-0.02, strength=0.5), pitch=40)
def rug():
    """Halkalı yuvarlak oda halısı, yarıçap 3.2."""
    m = Model("rug")
    p, r = [], 3.2
    for i, (c, w) in enumerate((("#ff7d6b", 0.42), ("#fff3dc", 0.30), ("#37c2b4", 0.46), ("#fff3dc", 0.26), ("#ffcb45", 0.50), ("#fff3dc", 0.26), ("#6b7dff", 0.99))):
        inner = max(0.0, r - w)
        pr = [(r, 0.0), (r - 0.02, 0.045 + 0.002 * i), (inner + 0.02, 0.052 + 0.002 * i), (inner, 0.03)]
        p.append(lathe(pr if inner > 0.05 else [(r, 0.0), (r - 0.02, 0.06), (0, 0.062)], 72).col(c).mat("matte"))
        r = inner
    fringe = [rbox(0.20, 0.07, 0.03, 0.012, 1).move(3.26, 0, 0.018).rot(0, 0, 360 / 72 * i).col("#fff3dc" if i % 2 else "#ffcb45") for i in range(72)]
    m.node("Rug", p + fringe)
    return m


@opts(bake=dict(ground=0.0, rays=16), pitch=38)
def puzzle_frame():
    """Yapboz çerçevesi: iç açıklık 6.04 x 6.04, yerde yatar; zemini y=0.02."""
    m = Model("puzzle_frame")
    ring = shape([rrect2(7.06, 7.06, 0.55, 9), rrect2(6.04, 6.04, 0.10, 4)], 0.34, 0.09).rot(-90, 0, 0).move(0, 0, 0.17).grad("#5a2bd6", "#a25cff", axis=1, lo=3.5, hi=-3.5).mat("gloss")
    line = tube([(x, y, 0.345) for x, y in rrect2(6.56, 6.56, 0.34, 8)], 0.032, 8, 1, closed=True, smooth=False).col("#ffd23f")
    base = rbox(6.2, 6.2, 0.05, 0.01, 1, 0.8).move(0, 0, 0.0).col("#2a7f94").mat("matte")
    caps = []
    for sx in (1, -1):
        for sy in (1, -1):
            caps.append(cyl(0.30, 0.16, bev=0.06, seg=26).move(3.22 * sx, 3.22 * sy, 0.38).col("#ffd23f").mat("gloss"))
            caps.append(plate(star2(0.17, 0.085, 5, 90, 0.025), 0.05, 0.016, "#ff5fa3", 0, "gloss").rot(-90, 0, 0).move(3.22 * sx, 3.22 * sy, 0.47))
    m.node("Frame", [ring, line, base] + caps)
    return m


@opts(bake=dict(ground=0.0))
def toy_blocks():
    m = Model("toy_blocks")
    from icons import _cube
    p = [_cube("A", "#f0384f", 0, 0.24, 0, 0.48).rot(0, 0, 14).move(-0.30, 0, 0), _cube("B", "#2f7df0", 0, 0.24, 0, 0.48).rot(0, 0, -16).move(0.30, 0.05, 0), _cube("C", "#2fbf5b", 0, 0.72, 0, 0.48).rot(0, 0, 6)]
    m.node("Blocks", p)
    return m


def _crayon(c):
    g = [tube([(0, 0, 0.0), (0, 0, 1.0)], 0.10, 16, 1, cap=False).col(c), lathe(profile([(0.10, 1.0), (0.095, 1.04, 0.01), (0.035, 1.22, 0.01), (0.02, 1.26, 0.01), (0, 1.26)], 2), 16).col(lighten(c, 0.12)),
         lathe([(0.103, 0.12), (0.103, 0.86)], 16).col("#fff4dc"), torus(0.102, 0.010, 16, 6).move(0, 0, 0.18).col("#3a2d58"), torus(0.102, 0.010, 16, 6).move(0, 0, 0.80).col("#3a2d58")]
    return join(g)


@opts(bake=dict(ground=-0.10))
def crayons():
    m = Model("crayons")
    p = []
    for i, (c, a, x, y) in enumerate((("#f0384f", 12, -0.35, 0.0), ("#ffb91f", -20, 0.0, 0.12), ("#2f7df0", 38, 0.42, -0.10), ("#2fbf5b", -48, 0.75, 0.25))):
        p.append(_crayon(c).rot(-90, 0, a).move(x, y - 0.5, 0))
    m.node("Crayons", p)
    return m


@opts(bake=dict(ground=0.0))
def toy_train():
    m = Model("toy_train")
    p = [rbox(0.62, 1.45, 0.20, 0.07, 3, 0.3).move(0, 0, 0.30).col("#2f6fe8"), cyl(0.27, 0.85, bev=0.06, seg=26).rot(90, 0, 0).move(0, 0.10, 0.62).col("#f0384f"),
         rbox(0.64, 0.52, 0.78, 0.08, 3, 0.25).move(0, 0.42, 0.70).col("#ffce2e"), rbox(0.76, 0.66, 0.11, 0.05, 3, 0.3).move(0, 0.42, 1.12).col("#2fbf5b"),
         lathe(profile([(0.075, 0), (0.075, 0.18, 0.02), (0.14, 0.32, 0.03), (0.0, 0.32)], 3), 18).move(0, -0.45, 0.84).col("#3a2d78"), sphere(0.10, 16, 10).move(0, -0.08, 0.90).col("#ffce2e").mat("gloss"),
         sphere(0.075, 14, 10).move(0, -0.78, 0.66).col("#fff3b0").mat("emit"), torus(0.27, 0.030, 26, 8).rot(90, 0, 0).move(0, -0.68, 0.62).col("#ffce2e")]
    for s in (1, -1):
        p.append(plate(rrect2(0.26, 0.26, 0.06), 0.04, 0.012, "#bfe9ff", 0, "gloss").rot(0, 0, 90 * s).move(0.33 * s, 0.42, 0.82))
        for y in (-0.45, 0.0, 0.45):
            p.append(cyl(0.19, 0.10, bev=0.03, seg=22).rot(0, 90 * s, 0).move(0.30 * s, y, 0.19).col("#ff8a2c"))
            p.append(cyl(0.075, 0.03, bev=0.01, seg=14).rot(0, 90 * s, 0).move(0.40 * s, y, 0.19).col("#fff4dc"))
    cow = [rbox(0.60, 0.20, 0.13, 0.05, 2).move(0, -0.78, 0.16).col("#f0384f")]
    m.node("Train", p + cow)
    return m


@opts(bake=dict(ground=0.0))
def toy_ball():
    m = Model("toy_ball")
    g = sphere(0.46, 36, 24).move(0, 0, 0.46)
    cols = ["#f0384f", "#ffffff", "#2f7df0", "#ffce2e", "#2fbf5b", "#ffffff"]
    g.paint_faces(lambda c, n: cols[int((math.atan2(c[1], c[0]) % TAU) / TAU * 6 + 1e-6) % 6])
    caps = [sphere(0.13, 16, 8, 1, 1, 0.28).move(0, 0, 0.905).col("#ffffff")]
    m.node("Ball", [join([g.mat("gloss")] + caps).rot(28, -18, 0, (0, 0, 0.46))])
    return m


@opts(bake=dict(ground=0.0))
def teddy():
    m = Model("teddy")
    lo, hi, light = "#a8632f", "#e0a060", "#ffe3b8"
    p = [sphere(0.42, 28, 18, 1, 0.88, 1.02).move(0, 0, 0.42).grad(lo, hi), sphere(0.28, 22, 14, 1, 0.55, 1.05).move(0, -0.225, 0.42).col(light), sphere(0.38, 28, 18, 1.06, 0.95, 0.94).move(0, -0.03, 1.06).grad(lo, hi, lo=0.7, hi=1.4),
         sphere(0.17, 18, 12, 1.12, 0.8, 0.85).move(0, -0.335, 0.985).col(light), sphere(0.058, 12, 8, 1.3, 0.8, 0.85).move(0, -0.470, 1.045).col("#3a2230").mat("gloss")]
    for s in (1, -1):
        p += [sphere(0.145, 16, 12, 1, 0.6, 1).move(0.29 * s, 0.0, 1.36).col(hi), sphere(0.085, 14, 10, 1, 0.5, 1).move(0.29 * s, -0.060, 1.36).col(light), sphere(0.045, 12, 10).move(0.135 * s, -0.355, 1.13).col("#3a2230").mat("gloss"),
              sphere(0.17, 16, 12, 0.85, 1.35, 0.95).move(0.24 * s, -0.36, 0.17).grad(lo, hi, lo=0, hi=0.35), sphere(0.095, 14, 8, 1, 0.35, 1).move(0.245 * s, -0.565, 0.18).col(light),
              tube([(0.33 * s, -0.04, 0.66), (0.50 * s, -0.16, 0.52), (0.48 * s, -0.28, 0.40)], [0.12, 0.115, 0.11], 14, 5).grad(lo, hi, lo=0.3, hi=0.8)]
        p.append(sphere(0.095, 14, 10, 1.3, 0.5, 0.85).move(0.105 * s, -0.36, 0.755).col("#f0384f"))
    p.append(sphere(0.052, 12, 8).move(0, -0.40, 0.755).col("#c42742"))
    m.node("Teddy", p)
    return m


@opts(bake=dict(ground=0.0))
def book_stack():
    m = Model("book_stack")
    p, z = [], 0.0
    for c, w, d, h, a in (("#2f7df0", 1.10, 0.80, 0.17, 4), ("#ff8a2c", 1.00, 0.74, 0.14, -9), ("#2fbf5b", 0.92, 0.70, 0.19, 7), ("#f0384f", 0.84, 0.64, 0.13, -4)):
        p.append(join([rbox(w, d, h, 0.035, 2, 0.4).col(c), rbox(w * 0.96, d * 0.97, h * 0.62, 0.02, 1, 0.5).move(w * 0.035, -d * 0.030, 0).col("#fff8e6")]).rot(0, 0, a).move(0, 0, z + h / 2))
        z += h
    m.node("Books", p)
    return m


@opts(bake=dict(ground=0.0))
def toy_rocket():
    m = Model("toy_rocket")
    body = lathe(profile([(0, 0.24), (0.22, 0.24, 0.05), (0.34, 0.70, 0.2), (0.24, 1.25, 0.2), (0, 1.62)], 7, 0.07), 30).col("#fff8ee")
    nose = lathe(profile([(0.246, 1.225), (0.13, 1.47, 0.12), (0, 1.63)], 6, 0.05), 30).scale(1.02, 1.02, 1.0).col("#f0384f")
    band = torus(0.336, 0.028, 32, 8).move(0, 0, 0.70).col("#ffce2e")
    win = [torus(0.115, 0.032, 24, 8).rot(90, 0, 0).move(0, -0.305, 0.98).col("#2f7df0"), sphere(0.105, 18, 10, 1, 0.4, 1).move(0, -0.295, 0.98).col("#9fe0ff").mat("gloss")]
    fins = [plate(round_poly([(0.0, 0.0), (0.26, -0.26), (0.26, 0.02), (0.02, 0.42)], 0.05), 0.09, 0.03, "#2f7df0").move(0.23, 0, 0.32).rot(0, 0, a) for a in (30, 150, 270)]
    fire = lathe(profile([(0.15, 0.25), (0.13, 0.14, 0.04), (0, 0.0)], 4), 20).flip().grad("#ffce2e", "#ff7a1f").mat("emit")
    m.node("Rocket", [body, nose, band, fire] + win + fins)
    return m


# ---------------------------------------------------------------------------
# Şehir (Virüs Avı)
# ---------------------------------------------------------------------------

MAZE = [
    "111111111111111",
    "1......1......1",
    "1.11.1.1.1.11.1",
    "1.............1",
    "1.11.11111.11.1",
    " ....1GGG1.... ",
    "1.11.11-11.11.1",
    "1.............1",
    "1.11.1.1.1.11.1",
    "1......3......1",
    "111111111111111",
]
MAZE_X, MAZE_Y = (len(MAZE[0]) - 1) / 2, (len(MAZE) - 1) / 2


def _wall_components():
    rows, cols = len(MAZE), len(MAZE[0])
    wall = {(x, y) for y in range(rows) for x in range(cols) if MAZE[y][x] == "1"}
    seen, comps = set(), []
    for c in sorted(wall, key=lambda q: (q[1], q[0])):
        if c in seen:
            continue
        stack, comp = [c], set()
        while stack:
            q = stack.pop()
            if q in comp:
                continue
            comp.add(q)
            for d in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                n = (q[0] + d[0], q[1] + d[1])
                if n in wall and n not in comp:
                    stack.append(n)
        seen |= comp
        comps.append(comp)
    return comps


N4 = ((1, 0), (-1, 0), (0, 1), (0, -1))


def _edges(cells, wall):
    """Hücre birleşiminin sınırı: [(başlangıç, bitiş, komşu_duvar_mı)] çevrimleri (saat yönünün tersine, y yukarı)."""
    nxt = {}
    for x, y in cells:
        cx, cy = x - MAZE_X, -(y - MAZE_Y)
        a, b, c, d = (cx - .5, cy - .5), (cx + .5, cy - .5), (cx + .5, cy + .5), (cx - .5, cy + .5)
        for p, q, nb in ((a, b, (x, y + 1)), (b, c, (x + 1, y)), (c, d, (x, y - 1)), (d, a, (x - 1, y))):
            if nb not in cells:
                nxt.setdefault(p, []).append((q, nb in wall))
    loops = []
    while nxt:
        start = next(iter(nxt))
        loop, cur, prev = [], start, None
        while True:
            outs = nxt[cur]
            pick = outs[0]
            if len(outs) > 1 and prev is not None:
                d = (cur[0] - prev[0], cur[1] - prev[1])
                left = (-d[1], d[0])
                for o in outs:
                    if (round(o[0][0] - cur[0]), round(o[0][1] - cur[1])) == (round(left[0]), round(left[1])):
                        pick = o
            outs.remove(pick)
            if not outs:
                del nxt[cur]
            loop.append((cur, pick[0], pick[1]))
            prev, cur = cur, pick[0]
            if cur == start:
                break
        merged = []
        for e in loop:
            if merged:
                p = merged[-1]
                du = (p[1][0] - p[0][0], p[1][1] - p[0][1])
                dv = (e[1][0] - e[0][0], e[1][1] - e[0][1])
                if p[2] == e[2] and abs(du[0] * dv[1] - du[1] * dv[0]) < 1e-6:
                    merged[-1] = (p[0], e[1], p[2])
                    continue
            merged.append(e)
        if len(merged) > 1:
            p, e = merged[-1], merged[0]
            du = (p[1][0] - p[0][0], p[1][1] - p[0][1])
            dv = (e[1][0] - e[0][0], e[1][1] - e[0][1])
            if p[2] == e[2] and abs(du[0] * dv[1] - du[1] * dv[0]) < 1e-6:
                merged[0] = (p[0], e[1], p[2])
                merged.pop()
        loops.append(merged)
    return loops


def _footprint(loop, road, seam, r_big, r_small, n=5):
    """Sınırı içeri çeker: yola bakan kenarlar `road`, bitişik binaya bakanlar `seam` kadar."""
    pts, radii, m = [], [], len(loop)
    for i in range(m):
        e1, e2 = loop[i - 1], loop[i]
        b = np.array(e2[0], float)
        u = np.array(e1[1], float) - np.array(e1[0], float)
        v = np.array(e2[1], float) - np.array(e2[0], float)
        u, v = u / np.linalg.norm(u), v / np.linalg.norm(v)
        n1, n2 = np.array([-u[1], u[0]]), np.array([-v[1], v[0]])
        d1, d2 = (seam if e1[2] else road), (seam if e2[2] else road)
        if abs(u @ v) > 0.99:
            pts += [b + n1 * d1, b + n2 * d2]
            radii += [0.03, 0.03]
        else:
            pts.append(b + n1 * d1 + n2 * d2)
            radii.append(r_small if (e1[2] or e2[2]) else r_big)
    out = []
    k = len(pts)
    for i in range(k):
        a, b, c = pts[i - 1], pts[i], pts[(i + 1) % k]
        la, lc = np.linalg.norm(a - b), np.linalg.norm(c - b)
        r = min(radii[i], la * 0.48, lc * 0.48)
        p, q = b + (a - b) / la * r, b + (c - b) / lc * r
        for t in range(n + 1):
            t /= n
            out.append(tuple(p * (1 - t) ** 2 + b * 2 * t * (1 - t) + q * t * t))
    return out, pts


def _buildings(comp, rng):
    """Uzun duvarı 2-5 hücrelik bitişik binalara böler."""
    left, groups = set(comp), []
    while left:
        start = min(left, key=lambda c: (sum((c[0] + d[0], c[1] + d[1]) in left for d in N4), c[1], c[0]))
        grp, want = [start], rng.randint(2, 4)
        left.discard(start)
        while len(grp) < want:
            c = grp[-1]
            cand = [(c[0] + d[0], c[1] + d[1]) for d in N4 if (c[0] + d[0], c[1] + d[1]) in left]
            if not cand:
                break
            grp.append(cand[0])
            left.discard(cand[0])
        groups.append(grp)
    out = []
    for g in groups:
        if len(g) > 1:
            out.append(g)
    for g in groups:
        if len(g) == 1:
            c = g[0]
            near = [o for o in out if any((c[0] + d[0], c[1] + d[1]) in o for d in N4)]
            if near:
                min(near, key=len).append(c)
            else:
                out.append(g)
    return out


ROOFS = [("#f0603f", "#ff9a78"), ("#f59a17", "#ffd05c"), ("#14ad86", "#66e6bb"), ("#e0508f", "#ff9ac6"), ("#2f93ef", "#86ccff"), ("#8a55ee", "#c2a2ff")]
DEN = ("#0f8f8c", "#d9fff2")


@opts(bake=dict(ground=0.0, rays=18, dist=1.1, strength=1.0), pitch=58, yaw=0)
def city_blocks():
    from icons import plus3
    m = Model("city_blocks")
    wall = {(x, y) for y in range(len(MAZE)) for x in range(len(MAZE[0])) if MAZE[y][x] == "1"}
    rng = random.Random(24)
    parts, windows, extras = [], [], []
    houses = []
    for comp in _wall_components():
        den = (7, 4) in comp
        groups = [list(comp)] if den or len(comp) <= 6 else _buildings(comp, rng)
        houses += [(set(g), den) for g in groups]
    colour, height = {}, {}
    for i, (cells, den) in enumerate(houses):
        near = {colour[j] for j, (o, _) in enumerate(houses[:i]) if any((c[0] + d[0], c[1] + d[1]) in o for c in cells for d in N4)}
        tall = {height[j] for j, (o, _) in enumerate(houses[:i]) if any((c[0] + d[0], c[1] + d[1]) in o for c in cells for d in N4)}
        usage = [sum(1 for v in colour.values() if v == k) for k in range(6)]
        free = [k for k in range(6) if k not in near]
        colour[i] = min(free, key=lambda k: (usage[k], rng.random()))
        hs = [h for h in (0.50, 0.60, 0.70, 0.80) if h not in tall]
        height[i] = 0.66 if den else rng.choice(hs)
    for i, (cells, den) in enumerate(houses):
        lo, hi = DEN if den else ROOFS[colour[i]]
        H = height[i]
        loops = _edges(cells, wall)
        outer = [_footprint(lp, 0.13, 0.012, 0.26, 0.05)[0] for lp in loops]
        body = shape(outer, H, 0.055, 3).rot(-90, 0, 0).move(0, 0, H / 2)
        parts.append(body.grad(darken(lo, 0.12), lighten(lo, 0.06), lo=0, hi=H))
        roof = [_footprint(lp, 0.225, 0.085, 0.19, 0.05)[0] for lp in loops]
        parts.append(shape(roof, 0.07, 0.022, 2).rot(-90, 0, 0).move(0, 0, H + 0.008).col(hi))
        for lp in loops:
            for a, b, seam in lp:
                if seam:
                    continue
                a, b = np.array(a, float), np.array(b, float)
                ln = np.linalg.norm(b - a)
                u = (b - a) / ln
                out = np.array([u[1], -u[0]])
                if out[1] > 0.5:
                    continue
                k = max(1, int((ln - 0.42) / 0.33 + 0.5))
                for j in range(k):
                    p = a + u * (0.21 + (ln - 0.42) * (j + 0.5) / k) - out * 0.127
                    lit = rng.random() < 0.6
                    tone = ("#d8fff0" if lit else "#8fe8d6") if den else ("#ffeaa4" if lit else "#d6ecff")
                    w = pillow(0.18, 0.23 if H > 0.55 else 0.19, 0.03, 0.05, 0.010, n=2, rings=1, back=False, bseg=1)
                    windows.append(w.rot(0, 0, math.degrees(math.atan2(u[1], u[0]))).move(p[0], p[1], H * 0.52).col(tone).mat("emit" if lit else "gloss"))
        spots = sorted(cells)
        rng.shuffle(spots)
        if den:
            # Karantina merkezinin çatısında yeşil daire içinde beyaz artılar (tabela oyunda eklenir)
            for cx, cy in ((5, 4), (9, 4), (5, 6), (9, 6)):
                x, y, z = cx - MAZE_X, -(cy - MAZE_Y), H + 0.04
                extras.append(cyl(0.33, 0.05, bev=0.018, seg=28, bseg=2).move(x, y, z).col("#12b981"))
                extras.append(plus3(0.40, 0.34, 0.07).rot(-90, 0, 0).move(x, y, z + 0.06))
            spots = []
        for c in spots[: 1 if len(cells) <= 2 else len(cells) // 2 + 1]:
            x, y, z = c[0] - MAZE_X, -(c[1] - MAZE_Y), H + 0.04
            kind = rng.randrange(6)
            if kind == 0:
                extras.append(sphere(0.20, 12, 8, 1, 1, 0.85).move(x, y, z + 0.13).grad(LEAF_LO, LEAF_HI))
                extras.append(sphere(0.13, 10, 7, 1, 1, 0.85).move(x + 0.17, y - 0.08, z + 0.08).grad(LEAF_LO, LEAF_HI))
            elif kind == 1:
                extras.append(rbox(0.44, 0.30, 0.03, 0.012, 1).rot(28, 0, 0).move(x, y, z + 0.11).col("#2b3f9e").mat("gloss"))
                extras.append(rbox(0.40, 0.012, 0.012, 0.004, 1).rot(28, 0, 0).move(x, y - 0.012, z + 0.125).col("#9fc4ff"))
            elif kind == 2:
                extras.append(rbox(0.28, 0.24, 0.17, 0.035, 2).move(x, y, z + 0.08).col("#eef2ff"))
                extras.append(cyl(0.08, 0.02, bev=0.006, seg=12, bseg=1).move(x, y, z + 0.165).col("#8b97c0"))
            elif kind == 3:
                extras.append(tube([(x, y, z), (x, y, z + 0.30)], 0.020, 6, 1).col("#eef2ff"))
                extras.append(sphere(0.050, 8, 6).move(x, y, z + 0.32).col("#ff5a7a").mat("emit"))
            elif kind == 4:
                extras.append(cyl(0.15, 0.20, bev=0.03, seg=14, bseg=2).move(x, y, z).col("#fff4dc"))
                extras.append(lathe([(0.17, 0.19), (0, 0.30)], 14).move(x, y, z).col("#ff7a5c"))
            else:
                extras.append(rbox(0.34, 0.34, 0.16, 0.05, 2).move(x, y, z + 0.07).col(lighten(hi, 0.35)))
    m.node("Blocks", parts)
    m.node("Windows", windows)
    m.node("Roofs", extras)
    return m


def _tower(name, w, d, h, lo, hi, top, seed, win="#ffe9a0"):
    m = Model(name)
    rng = random.Random(seed)
    p = [rbox(w, d, h, 0.12, 3, 0.8).move(0, 0, h / 2).grad(lo, hi), rbox(w + 0.14, d + 0.14, 0.16, 0.06, 2, 0.8).move(0, 0, h).col(lighten(hi, 0.35)), rbox(w + 0.10, d + 0.10, 0.22, 0.08, 2, 0.8).move(0, 0, 0.11).col(darken(lo, 0.2))]
    ws = []
    nx, nz = max(2, int(w / 0.42)), int((h - 0.7) / 0.50)
    ny = max(2, int(d / 0.42))
    for iz in range(nz):
        z = 0.62 + iz * 0.50
        for ix in range(nx):
            x = (ix - (nx - 1) / 2) * (w - 0.30) / nx
            c = rng.random()
            g = pillow(0.24, 0.30, 0.03, 0.05, 0.010, n=2, rings=1, back=False, bseg=1).move(x, -d / 2 - 0.004, z)
            ws.append(g.col(win if c < 0.6 else "#a8d8ff").mat("emit" if c < 0.6 else "gloss"))
        for s in (1, -1):
            for iy in range(ny):
                y = (iy - (ny - 1) / 2) * (d - 0.30) / ny
                c = rng.random()
                g = pillow(0.24, 0.30, 0.03, 0.05, 0.010, n=2, rings=1, back=False, bseg=1).rot(0, 0, 90 * s).move((w / 2 + 0.004) * s, y, z)
                ws.append(g.col(win if c < 0.5 else "#a8d8ff").mat("emit" if c < 0.5 else "gloss"))
    m.node("Tower", p + ws + top(h))
    return m


@opts(bake=dict(ground=0.0, rays=16))
def tower_a():
    return _tower("tower_a", 1.7, 1.5, 4.4, "#3f47b8", "#7d8bff", lambda h: [tube([(0, 0, h), (0, 0, h + 1.0)], [0.06, 0.02], 8, 2).col("#eef2ff"), sphere(0.09, 12, 8).move(0, 0, h + 1.05).col("#ff5a7a").mat("emit"),
                                                                                rbox(0.8, 0.7, 0.35, 0.08, 3).move(0, 0, h + 0.22).col("#a9b4ff")], 1)


@opts(bake=dict(ground=0.0, rays=16))
def tower_b():
    return _tower("tower_b", 1.4, 1.4, 3.3, "#d2516e", "#ff9d8a", lambda h: [lathe(profile([(0.74, h + 0.05), (0.50, h + 0.55, 0.2), (0, h + 0.80)], 5, 0.15), 24).col("#ffd166"), sphere(0.10, 12, 8).move(0, 0, h + 0.85).col("#ffffff").mat("emit")], 2)


@opts(bake=dict(ground=0.0, rays=16))
def tower_c():
    return _tower("tower_c", 2.1, 1.3, 2.5, "#139a86", "#5fe0b8", lambda h: [sphere(0.26, 12, 8, 1, 1, 0.8).move(x, 0.1, h + 0.22).grad(LEAF_LO, LEAF_HI) for x in (-0.6, -0.1, 0.5)] + [rbox(0.5, 0.36, 0.26, 0.06, 2).move(0.75, -0.2, h + 0.18).col("#fff4dc")], 3)


@opts(bake=dict(ground=0.0))
def car():
    m = Model("car")
    lo, hi = "#cfd3e6", "#ffffff"   # beyaz gövde: rengi oyunda verilir
    body = clay([rbox(0.62, 1.12, 0.30, 0.13, 4, 0.10).move(0, 0, 0.30), rbox(0.54, 0.62, 0.34, 0.15, 4, 0.08).move(0, 0.06, 0.52)], 0.035, 4, target=900).grad(lo, hi).mat("gloss")
    p = [body, pillow(0.42, 0.18, 0.05, 0.06, 0.02, n=3, rings=1).rot(-24, 0, 0).move(0, -0.255, 0.575).col("#bfe9ff"), rbox(0.60, 0.05, 0.09, 0.02, 2).move(0, -0.555, 0.21).col("#fff4dc")]
    for s in (1, -1):
        p.append(pillow(0.40, 0.17, 0.05, 0.06, 0.02, n=3, rings=1).rot(0, 0, 90 * s).move(0.265 * s, 0.07, 0.575).col("#bfe9ff"))
        p.append(sphere(0.058, 12, 8, 1, 0.5, 1).move(0.20 * s, -0.552, 0.325).col("#fff6c0").mat("emit"))
        for y in (-0.33, 0.33):
            p.append(cyl(0.145, 0.10, bev=0.035, seg=18, bseg=2).rot(0, 90 * s, 0).move(0.24 * s, y, 0.145).col("#2a2440"))
            p.append(sphere(0.06, 10, 6, 0.4, 1, 1).move(0.34 * s, y, 0.145).col("#eef2ff"))
    m.node("Car", p)
    return m


@opts(ao=False)
def bit_dot():
    """Toplanan veri parçası: küçük yuvarlak köşeli altın küp."""
    m = Model("bit_dot")
    g = rbox(0.24, 0.24, 0.24, 0.06, 2, 0.5).rot(35.26, 0, 45).grad("#ffab1a", "#fff08a").mat("satin")
    m.node("Bit", [g])
    return m


def power_shield():
    """Antivirüs kalkanı."""
    m = Model("power_shield")
    from icons import plus3
    m.node("Shield", [plate(shield2(0.62, 0.72), 0.16, 0.05, "#ffffff"), plate(shield2(0.50, 0.59), 0.18, 0.04, "#21c98b", 0, "gloss"), plus3(0.28, 0.36, 0.23)])
    return m


@opts(ao=False)
def parachute():
    """Güncelleme paraşütü: sekiz dilimli kubbe; ipler (0, 0, 0) noktasındaki yükte birleşir."""
    m = Model("parachute")
    R, H, Z, gores, nu, nv = 0.78, 0.50, 1.02, 8, 6, 7
    cloth, ropes = [], []
    for g in range(gores):
        v, f = [], []
        for j in range(nv + 1):
            t = j / nv
            for i in range(nu + 1):
                u = i / nu
                swell = math.sin(math.pi * u)
                a = TAU * (g + u) / gores
                r = R * math.sin(t * math.pi * 0.52) * (1 + 0.07 * swell * t)
                z = Z + H * math.cos(t * math.pi * 0.52) + 0.075 * swell * t ** 3
                v.append((r * math.cos(a), r * math.sin(a), z))
        for j in range(nv):
            for i in range(nu):
                k = j * (nu + 1) + i
                f.append((k, k + nu + 1, k + nu + 2, k + 1))
        lo, hi = ("#0fa877", "#4ff0b4") if g % 2 == 0 else ("#cfe9ff", "#ffffff")
        top = Geo(v, f).grad(lo, hi)
        cloth += [top, top.copy().move(0, 0, -0.02).flip()]
        a = TAU * g / gores
        rim = (R * math.sin(math.pi * 0.52) * math.cos(a), R * math.sin(math.pi * 0.52) * math.sin(a), Z + H * math.cos(math.pi * 0.52))
        ropes.append(tube([rim, (0, 0, 0.30)], 0.013, 5, 1, smooth=False).col("#fff4dc"))
    cloth.append(sphere(0.09, 14, 8, 1, 1, 0.55).move(0, 0, Z + H).col("#ffd23f").mat("gloss"))
    m.node("Cloth", cloth)
    m.node("Ropes", ropes)
    return m


@opts(bake=dict(ground=0.0))
def boom_gate():
    """Karantina kapısının bariyeri: Arm düğümü direğin tepesinde döner."""
    m = Model("boom_gate")
    m.node("Post", [cyl(0.15, 0.07, bev=0.025, seg=20, bseg=2).col("#2b3f9e"), rbox(0.17, 0.17, 0.44, 0.05, 3).move(0, 0, 0.25).grad("#f59a17", "#ffd05c"),
                    sphere(0.055, 12, 8).move(0, 0, 0.52).col("#ff5a5a").mat("emit")])
    arm = [rbox(0.16, 0.10, 0.16, 0.045, 3).move(-0.10, -0.11, 0.38).col("#2b3f9e")]
    for i in range(5):
        arm.append(rbox(0.186, 0.075, 0.115, 0.022, 2).move(0.09 + 0.18 * i, -0.11, 0.38).col("#ff3d57" if i % 2 == 0 else "#ffffff").mat("gloss"))
    m.node("Arm", arm, origin=(0, -0.11, 0.38))
    return m


# ---------------------------------------------------------------------------
# Çalışma masası (puzzle)
# ---------------------------------------------------------------------------


@opts(bake=dict(ground=0.0))
def desk_lamp():
    m = Model("desk_lamp")
    base = lathe(profile([(0, 0), (0.44, 0, 0.05), (0.40, 0.12, 0.06), (0, 0.15)], 5), 28).grad("#1c9c8e", "#4fe0c6")
    arm = [tube([(0, 0.05, 0.12), (0.0, 0.30, 0.95)], 0.045, 12).col("#fff4dc"), sphere(0.085, 14, 10).move(0, 0.30, 0.97).col("#ffce2e"), tube([(0, 0.30, 0.97), (0, -0.28, 1.62)], 0.045, 12).col("#fff4dc"), sphere(0.080, 14, 10).move(0, -0.28, 1.62).col("#ffce2e")]
    head = lathe(profile([(0, 0.30), (0.12, 0.28, 0.05), (0.16, 0.12, 0.05), (0.36, -0.22, 0.02), (0.32, -0.22), (0.12, 0.08), (0, 0.10)], 5, 0.08), 28).grad("#4fe0c6", "#1c9c8e")
    bulb = sphere(0.13, 16, 12).move(0, 0, -0.08).col("#fff3b0").mat("emit")
    m.node("Lamp", [base, join([head, bulb]).rot(-28, 0, 0).move(0, -0.45, 1.50)] + arm)
    return m


@opts(bake=dict(ground=0.0))
def mug():
    m = Model("mug")
    g = lathe(profile([(0, 0), (0.32, 0, 0.05), (0.34, 0.68, 0.02), (0.315, 0.70, 0.015), (0.29, 0.68), (0.27, 0.16, 0.05), (0, 0.14)], 4, 0.1), 32).grad("#ff5a7a", "#ff9ab0")
    handle = tube([(0.32, 0, 0.56), (0.54, 0, 0.56), (0.56, 0, 0.26), (0.32, 0, 0.18)], 0.050, 12, 6).col("#ff7f98")
    face = [sphere(0.030, 10, 8).move(0.09 * s, -0.33, 0.40).col("#3a2230").mat("gloss") for s in (1, -1)] + [tube([(-0.05, -0.335, 0.32), (0, -0.342, 0.295), (0.05, -0.335, 0.32)], 0.011, 6, 5).col("#3a2230")]
    pens = []
    for x, y, c, t in ((-0.12, 0.05, "#2f7df0", (-10, -8)), (0.05, 0.12, "#ffce2e", (-12, 6)), (0.13, -0.04, "#2fbf5b", (6, 11))):
        pens.append(join([tube([(0, 0, 0), (0, 0, 1.0)], 0.048, 6, 1, cap=False).col(c), lathe([(0.048, 1.0), (0.012, 1.13)], 6).col("#ffe0b0"), lathe([(0.012, 1.13), (0, 1.16)], 6).col("#3a2230")]).rot(t[0], t[1], 0).move(x, y, 0.16))
    m.node("Mug", [g, handle] + face + pens)
    return m


@opts(bake=dict(ground=-0.035))
def ruler():
    m = Model("ruler")
    p = [rbox(3.2, 0.46, 0.07, 0.03, 2, 0.6).col("#ffd94a")]
    for i in range(31):
        h = 0.20 if i % 5 == 0 else 0.11
        p.append(rbox(0.018, h, 0.012, 0.004, 1).move(-1.5 + 0.1 * i, 0.21 - h / 2, 0.036).col("#8a5a12"))
    m.node("Ruler", p)
    return m


@opts(bake=dict(ground=0.0))
def plant_pot():
    m = Model("plant_pot")
    pot = lathe(profile([(0, 0), (0.28, 0, 0.04), (0.36, 0.48, 0.02), (0.42, 0.48, 0.02), (0.42, 0.60, 0.03), (0.35, 0.60), (0.33, 0.52), (0, 0.52)], 4, 0.1), 28).grad("#d86a3c", "#ff9f6b")
    soil = lathe([(0, 0.545), (0.35, 0.535)], 24).flip().col("#5a3524")
    leaves = []
    rng = random.Random(8)
    for i in range(12):
        a, tilt = TAU * i / 12 + rng.uniform(-.2, .2), rng.uniform(18, 62)
        ln = rng.uniform(0.55, 0.85)
        g = sheet(lambda u, v, ln=ln: (ln * u * 0.45 * u, (v - 0.5) * 0.24 * math.sin(math.pi * min(1, u * 0.95 + 0.05)), ln * u), 7, 3, 0.018)
        leaves.append(g.rot(0, tilt * 0.6, math.degrees(a)).move(0, 0, 0.52).grad("#1f9a52", "#9be85c", lo=0.5, hi=1.3).sway(lambda p: 0.4 * max(0, p[2] - 0.5)).mat("leaf"))
    m.node("Pot", [pot, soil] + leaves)
    return m


@opts(bake=dict(ground=0.0))
def paint_set():
    m = Model("paint_set")
    p = [rbox(1.7, 0.62, 0.12, 0.05, 3, 0.4).move(0, 0, 0.06).col("#fff8ee")]
    for i, c in enumerate(("#f0384f", "#ff8a2c", "#ffce2e", "#2fbf5b", "#2f7df0", "#8a55f0")):
        x = -0.65 + 0.26 * i
        p.append(cyl(0.105, 0.05, bev=0.015, seg=18, bseg=2).move(x, 0.10, 0.10).col(c).mat("gloss"))
    brush = join([tube([(0, 0, 0), (0, 0, 1.0)], [0.028, 0.040, 0.026], 10, 4).col("#ff8a2c"), cyl(0.036, 0.14, bev=0.01, seg=12).move(0, 0, 1.0).col("#c3cce4").mat("metal"), sphere(0.055, 12, 10, 0.75, 0.75, 1.9).move(0, 0, 1.22).grad("#6b4326", "#2f7df0")])
    p.append(brush.rot(0, 90, 6).move(-0.60, -0.18, 0.16))
    m.node("Paint", p)
    return m


# ---------------------------------------------------------------------------
# Logo
# ---------------------------------------------------------------------------


def _word(m, word, size, z, face_lo, face_hi, side, prefix, spacing, y=0.0, depth=0.42):
    """Her harf ayrı düğüm: girişte tek tek zıplayarak yerine oturur."""
    probe = [text(ch, size, 0.1, 0.0, align="LEFT") if ch != " " else None for ch in word]
    widths = [(g.v[:, 0].max() - g.v[:, 0].min()) if g is not None else size * 0.3 for g in probe]
    lefts = [g.v[:, 0].min() if g is not None else 0 for g in probe]
    total = sum(widths) + spacing * (len(word) - 1)
    x = -total / 2
    for i, ch in enumerate(word):
        if ch == " ":
            x += widths[i] + spacing
            continue
        cx = x + widths[i] / 2
        curve = 0.035 * (cx / (total / 2)) ** 2 * size * -2.2
        if ch == "K":
            # K'nin dar iç köşeleri kontur kaydırınca sivri çapak yapıyor: çember boyunca kopyalarla kalınlaştır.
            ring = [text(ch, size, depth, 0.03, 1, align="LEFT").move(0.092 * math.cos(a), 0, 0.092 * math.sin(a)) for a in [math.tau * k / 14 for k in range(14)]]
            back = clay(ring, 0.024, 4, 0.5, target=4200).move(x - lefts[i], y + 0.06, z + curve).col(side)
        else:
            back = text(ch, size, depth, 0.055, 2, align="LEFT", offset=0.050).move(x - lefts[i], y + 0.06, z + curve).col(side)
        front = text(ch, size, 0.16, 0.030, 2, align="LEFT").move(x - lefts[i], y - depth / 2 - 0.04, z + curve)
        front.grad(face_lo, face_hi, lo=z - size * 0.36, hi=z + size * 0.36)
        m.node("%s%02d" % (prefix, i), [back, front], (cx, y, z + curve - size * 0.35))
        x += widths[i] + spacing


@opts(bake=dict(rays=20, strength=0.8), yaw=8, pitch=6)
def logo3d():
    m = Model("logo3d")
    _word(m, "DİJİTAL", 1.75, 1.22, "#ffe1a8", "#ffffff", "#5b1230", "D", 0.16)
    _word(m, "KAHRAMANLAR", 1.42, 0.0, "#f02b43", "#ff8a4a", "#5b1230", "K", 0.12, -0.10)
    h = _puffy(heart2(0.55, 40), 0.30).grad("#e01f46", "#ff6a7f").mat("gloss").move(0, -0.25, -0.98)
    m.node("Heart", [h], (0, -0.25, -0.98))
    return m


ALL = [house, garden_hedge, fruit_green, fruit_blue, fruit_red, watering_can, pumpkin, carrot, ladybug, hop_stone, chest, flag_goal, boat, lighthouse, starfish, crab,
       shell, magic_cup, magic_table, curtain, valance, stage_arch, magic_hat, spotlight, card, toy_blocks, crayons, toy_train, toy_ball, teddy, book_stack,
       toy_rocket, city_blocks, tower_a, tower_b, tower_c, car, bit_dot, power_shield, parachute, boom_gate, desk_lamp, mug, ruler, plant_pot, paint_set, logo3d, match_board, room_window, wall_shelf, toy_cabinet, rug, puzzle_frame]
