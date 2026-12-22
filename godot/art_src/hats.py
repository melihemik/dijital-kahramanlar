"""Kahramanların şapkaları. Başlangıç noktası kafanın tepesidir (hero_a/hero_b kafasına göre ölçülü); ön yüz -Y."""
from kit import *
from props import _puffy, opts

GOLD, GOLD_LT = "#ffb01f", "#ffe46b"
WHITE = "#fffdf8"


def each(fn):
    """Nokta nokta çalışan bükme işlevini deform() için sarar."""
    return lambda pts: np.array([fn(np.array(p, dtype=float)) for p in pts])


def _one(name, geos, **extra):
    m = Model("hat_" + name)
    m.node("Hat", geos)
    for key, (parts, origin) in extra.items():
        m.node(key, parts, origin, "Hat")
    return m


@opts()
def hat_party():
    # Şeritler yüzey örgüsüyle birlikte döner; böylece kenarları pürüzsüz kalır.
    def cone(u, v):
        a = TAU * (u + 0.42 * v)
        r = 0.315 * (1 - v) + 0.02 * v + 0.018 * math.sin(math.pi * v)
        return (r * math.cos(a), 0.92 * r * math.sin(a), -0.07 + 0.70 * v)
    body = sheet(cone, 48, 16, 0.02)
    cols = ["#ff4f8b", "#ffd23f", "#37c6ff", "#ffffff"]
    body.paint_faces(lambda p, n: cols[int(((math.atan2(p[1] / 0.92, p[0]) / TAU - 0.42 * (p[2] + 0.07) / 0.70) % 1.0) * 8) % 4])
    fluff = [sphere(0.062, 12, 8).move(0.315 * math.cos(a), 0.29 * math.sin(a), -0.055 + 0.012 * math.sin(a * 5)).col(WHITE) for a in np.linspace(0, TAU, 18, endpoint=False)]
    pom = [sphere(0.075, 12, 8).move(0.055 * math.cos(a) * math.cos(b), 0.055 * math.sin(a) * math.cos(b), 0.655 + 0.055 * math.sin(b)).col("#ffd23f") for a in np.linspace(0, TAU, 6, endpoint=False) for b in (-0.6, 0.7)]
    return _one("party", [body] + fluff + pom)


@opts()
def hat_cap():
    dome = lathe(profile([(0.505, -0.17), (0.50, 0.0, 0.10), (0.38, 0.235, 0.16), (0.10, 0.335, 0.10), (0, 0.34)], 7, 0.05), 40).scale(1, 0.88, 1)
    dome.paint(lambda p, n: "#ff4a5f" if abs(math.atan2(p[0], -p[1])) < 0.62 else "#2f7df0")
    band = torus(0.50, 0.026, 44, 10).scale(1, 0.88, 1).move(0, 0, -0.155).col("#1f56b8")

    def bill(p):
        # Siperlik öne doğru hafifçe kalkar; gözler her açıdan görünür.
        k = max(0.0, (-p[1] - 0.40) / 0.40)
        p[2] = p[2] + 0.15 * k - 0.05 * k * k - 0.20 * p[0] * p[0]
        return p
    visor = pillow(0.78, 0.54, 0.055, 0.27, 0.024, n=8, rings=5).rot(-90, 0, 0).move(0, -0.50, -0.055)
    visor.deform(each(bill))
    visor.col("#ff4a5f")
    button = sphere(0.05, 14, 8, 1, 1, 0.7).move(0, 0, 0.345).col("#ffd23f")
    star = _puffy(star2(0.135, 0.068, 5, 90, 0.022), 0.05).rot(-24, 0, 0).move(0, -0.415, 0.085).col("#ffe46b").mat("gloss")
    return _one("cap", [dome, band, visor, button, star])


@opts()
def hat_flowers():
    parts = [torus(1.0, 0.045 / 0.42, 48, 10).scale(0.44, 0.375, 0.42).move(0, 0, -0.06).col("#3fae4f"),
             torus(1.0, 0.03 / 0.42, 48, 8).scale(0.455, 0.39, 0.42).rot(4, 3, 0).move(0, 0, -0.045).col("#6fd36a")]
    colors = ["#ff6fa8", "#ffffff", "#ffb02e", "#b57bff", "#ff5a5a", "#7fd6ff"]
    for i in range(12):
        a = TAU * i / 12 - math.pi / 2
        big = i % 2 == 0
        r = 0.105 if big else 0.075
        fl = [sphere(r * 0.52, 10, 6, 1, 1, 0.55).move(r * 0.72 * math.cos(b), r * 0.72 * math.sin(b), 0).col(colors[i % 6]) for b in np.linspace(0, TAU, 5, endpoint=False)]
        fl.append(sphere(r * 0.36, 10, 6, 1, 1, 0.8).move(0, 0, r * 0.22).col("#ffd93b" if i % 6 != 2 else "#8a4a1c"))
        g = join(fl).rot(58, 0, 0).rot(0, 0, math.degrees(a) + 90)
        parts.append(g.move(0.475 * math.cos(a), 0.405 * math.sin(a), -0.03 + (0.03 if big else 0.0)))
        b = a + TAU / 24
        parts.append(sphere(0.065, 10, 6, 1.0, 0.42, 0.28).rot(0, -30, math.degrees(b) + 90).move(0.47 * math.cos(b), 0.40 * math.sin(b), 0.012).col("#4fc65a"))
    return _one("flowers", parts)


@opts()
def hat_chef():
    band = lathe(profile([(0.40, -0.12), (0.415, 0.0, 0.02), (0.405, 0.15, 0.02), (0.36, 0.16), (0, 0.16)], 4, 0.05), 40).scale(1, 0.86, 1).col("#f3f6ff")
    puffs = [sphere(0.20, 18, 12).move(0.30 * math.cos(a), 0.25 * math.sin(a), 0.33 + 0.025 * math.sin(3 * a)) for a in np.linspace(0, TAU, 8, endpoint=False)] + [sphere(0.33, 20, 14, 1.1, 0.95, 0.75).move(0, 0, 0.42)]
    top = clay(puffs, 0.028, 5, target=2600).grad("#dfe6fb", "#ffffff", lo=0.18, hi=0.6)
    pleats = [tube([(0.408 * math.cos(a), 0.352 * math.sin(a), -0.08), (0.412 * math.cos(a), 0.355 * math.sin(a), 0.12)], 0.012, 6, 1).col("#d3dcf5") for a in np.linspace(0, TAU, 22, endpoint=False)]
    heart = _puffy(heart2(0.16, 30), 0.04).move(0, -0.365, 0.02).col("#ff4a5f").mat("gloss")
    return _one("chef", [band, top, heart] + pleats)


@opts()
def hat_bunny():
    parts = [tube([(0.47 * math.sin(math.radians(a)), 0.0, -0.33 + 0.405 * math.cos(math.radians(a))) for a in range(-80, 81, 16)], 0.045, 12, 3, flat_y=1.6).col("#ffffff")]
    for s in (1, -1):
        path = [(0.17 * s, 0.0, 0.03), (0.21 * s, 0.01, 0.30), (0.245 * s, 0.0, 0.52), (0.26 * s, -0.01, 0.66)] if s > 0 else [(-0.17, 0.0, 0.03), (-0.22, 0.01, 0.28), (-0.30, -0.02, 0.44), (-0.44, -0.07, 0.50), (-0.545, -0.11, 0.415)]
        parts.append(tube(path, [0.075, 0.115, 0.105, 0.035] if s > 0 else [0.075, 0.115, 0.115, 0.095, 0.035], 16, 7, flat_y=0.6).grad("#e9ecff", "#ffffff"))
        inner = [(x, y - 0.052, z) for x, y, z in path]
        parts.append(tube(inner[0:], [0.03, 0.068, 0.058, 0.014] if s > 0 else [0.03, 0.066, 0.066, 0.05, 0.012], 14, 7, flat_y=0.42).col("#ff9cc0"))
    parts.append(join([_puffy(round_poly([(0, 0), (0.17, 0.09), (0.17, -0.09)], 0.03), 0.07), _puffy(round_poly([(0, 0), (-0.17, 0.09), (-0.17, -0.09)], 0.03), 0.07), sphere(0.045, 12, 8)]).move(0.0, -0.09, 0.10).col("#ff5a9a").mat("gloss"))
    return _one("bunny", parts)


@opts()
def hat_pirate():
    dome = lathe(profile([(0.44, -0.12), (0.43, 0.03, 0.08), (0.27, 0.23, 0.12), (0, 0.28)], 6, 0.05), 36).scale(1, 0.86, 1).col("#2a2150")

    def brim(side):
        def fn(u, v):
            a = (u - 0.5) * 2.0
            x = 0.74 * a
            top = 0.44 * (1 - abs(a) ** 2.4) + 0.10
            z = -0.13 + (top + 0.13) * v * (1.0 - 0.15 * abs(a)) + 0.10 * a * a
            y = side * (0.40 * math.sqrt(max(0.0, 1 - a * a * 0.92)) + 0.05 + 0.03 * v)
            return (x, y, z)
        return sheet(fn, 26, 8, 0.045)
    front, back = brim(-1).col("#332864"), brim(1).col("#2a2150")
    hem = tube([(0.74 * a, -(0.40 * math.sqrt(max(0.0, 1 - a * a * 0.92)) + 0.08), 0.44 * (1 - abs(a) ** 2.4) * (1.0 - 0.15 * abs(a)) + 0.10 * a * a + 0.10 - 0.015 * abs(a)) for a in np.linspace(-1, 1, 23)], 0.030, 10, 1).col(GOLD_LT).mat("gloss")
    face = [sphere(0.125, 22, 14, 1, 0.45, 0.92).move(0, -0.475, 0.20).col(WHITE), rbox(0.13, 0.08, 0.08, 0.03, 3).move(0, -0.475, 0.095).col(WHITE)]
    face += [_puffy(heart2(0.075, 24), 0.03).move(0.048 * s, -0.535, 0.205).col("#ff4a7a") for s in (1, -1)]
    face += [tube([(-0.05, -0.525, 0.125), (0, -0.53, 0.108), (0.05, -0.525, 0.125)], 0.010, 8, 4).col("#332864")]
    return _one("pirate", [dome, front, back, hem] + face)


@opts()
def hat_wizard():
    path = [(0, 0, -0.02), (0.0, 0.0, 0.22), (0.03, 0.02, 0.44), (0.12, 0.06, 0.62), (0.26, 0.08, 0.70)]
    cone = tube(path, [0.40, 0.29, 0.18, 0.09, 0.018], 32, 9).scale(1, 0.90, 1).grad("#4a25c8", "#8f5cff")
    brim = lathe(profile([(0.36, -0.05), (0.70, -0.10, 0.02), (0.72, -0.075, 0.012), (0.70, -0.055, 0.02), (0.36, 0.0), (0.0, 0.0)], 4, 0.05), 44).scale(1, 0.88, 1).noise(0.018, 3.0, 2).col("#5a30dc")
    band = lathe(profile([(0.395, 0.0), (0.412, 0.03, 0.015), (0.375, 0.10, 0.015), (0.35, 0.11)], 4, 0.04), 40).scale(1, 0.90, 1).col(GOLD).mat("gloss")
    stars = []
    for ang, z, r, s in ((-92, 0.25, 0.262, 0.085), (-45, 0.16, 0.315, 0.06), (-140, 0.17, 0.31, 0.065), (-75, 0.42, 0.170, 0.055), (30, 0.2, 0.29, 0.07), (150, 0.3, 0.24, 0.07), (90, 0.18, 0.30, 0.08)):
        a = math.radians(ang)
        stars.append(_puffy(star2(s, s * 0.5, 5, 90, s * 0.15, 2), 0.035).rot(-26, 0, 0).rot(0, 0, ang + 90).move(r * math.cos(a), r * 0.90 * math.sin(a), z).col("#ffe46b").mat("emit"))
    tip = _puffy(star2(0.105, 0.052, 5, 90, 0.018), 0.05).move(0.30, 0.07, 0.69).col("#ffe46b").mat("emit")
    return _one("wizard", [cone, brim, band, tip] + stars)


@opts()
def hat_propeller():
    dome = lathe(profile([(0.50, -0.15), (0.49, 0.02, 0.10), (0.33, 0.24, 0.16), (0, 0.32)], 7, 0.04), 48).scale(1, 0.88, 1)
    cols = ["#ff4a5f", "#ffd23f", "#37c95a", "#2f9dff", "#ff8a2c", "#a05cff"]
    dome.paint(lambda p, n: cols[int(((math.atan2(p[1], p[0]) + TAU) % TAU) / TAU * 6) % 6])
    band = torus(0.495, 0.034, 44, 10).scale(1, 0.88, 1).move(0, 0, -0.14).col(WHITE)
    stem = [cyl(0.05, 0.04, bev=0.014, seg=18).move(0, 0, 0.305).col(WHITE), cyl(0.018, 0.13, bev=0.004, seg=12).move(0, 0, 0.32).col("#c3cce4").mat("metal")]
    blades = []
    for s, c in ((0, "#ff4a5f"), (180, "#ffd23f")):
        b = pillow(0.36, 0.13, 0.032, 0.06, 0.013, n=6, rings=3).rot(-90, 0, 0).rot(14, 0, 0).move(0.20, 0, 0)
        blades.append(b.rot(0, 0, s).move(0, 0, 0.455).col(c).mat("gloss"))
    hub = sphere(0.05, 16, 10, 1, 1, 0.8).move(0, 0, 0.462).col("#2f9dff").mat("gloss")
    return _one("propeller", [dome, band] + stem, Rotor=(blades + [hub], (0, 0, 0.455)))


@opts()
def hat_cowboy():
    def crown(p):
        k = max(0.0, (p[2] - 0.16) / 0.26)
        p[2] -= 0.10 * k * math.exp(-(p[0] / 0.13) ** 2)
        p[0] *= 1.0 - 0.10 * k
        return p
    top = lathe(profile([(0.405, -0.08), (0.40, 0.10, 0.05), (0.345, 0.36, 0.12), (0.12, 0.42, 0.10), (0, 0.42)], 7, 0.035), 40).scale(1, 0.88, 1).deform(each(crown)).grad("#a4602c", "#cf8a48")

    def curl(p):
        r = math.hypot(p[0], p[1])
        k = max(0.0, (r - 0.36) / 0.44)
        side = (p[0] / max(r, 1e-5)) ** 2
        p[2] += 0.34 * side * k ** 1.7 - 0.10 * (1 - side) * k
        p[0] *= 1.0 - 0.16 * side * k * k
        return p
    brim = lathe(profile([(0.34, -0.09), (0.80, -0.095, 0.015), (0.82, -0.075, 0.01), (0.80, -0.05, 0.015), (0.34, -0.03)], 4, 0.04), 56).scale(1, 0.92, 1).deform(each(curl)).grad("#a4602c", "#cf8a48", lo=-0.15, hi=0.2)
    band = lathe(profile([(0.40, -0.03), (0.42, 0.0, 0.015), (0.41, 0.075, 0.015), (0.385, 0.085)], 4, 0.04), 40).scale(1, 0.885, 1).col("#6b3718")
    star = _puffy(star2(0.115, 0.058, 5, 90, 0.018), 0.05).move(0, -0.385, 0.035).col(GOLD_LT).mat("gloss")
    return _one("cowboy", [top, brim, band, star])


@opts()
def hat_dino():
    hood = lathe(profile([(0.545, -0.30), (0.555, -0.10, 0.12), (0.43, 0.19, 0.20), (0.14, 0.29, 0.10), (0, 0.295)], 7, 0.05), 44).scale(1, 0.90, 1)
    keep = boolean(hood, rbox(1.4, 0.60, 0.40, 0.02, 1).move(0, -0.66, -0.30))
    keep.grad("#2fae58", "#6fe07f", lo=-0.3, hi=0.28)
    back = lathe(profile([(0.40, -0.62), (0.555, -0.42, 0.10), (0.55, -0.28)], 5, 0.05), 40, math.pi).scale(1, 0.92, 1).solidify(0.05).col("#2fae58")
    snout = clay([sphere(0.24, 18, 12, 1.25, 0.85, 0.62).move(0, -0.43, 0.115), sphere(0.10, 12, 8).move(0.14, -0.565, 0.175), sphere(0.10, 12, 8).move(-0.14, -0.565, 0.175)], 0.022, 5, target=1100).grad("#4fcf6c", "#8ff09a", lo=-0.02, hi=0.26)
    parts = [keep, back, snout]
    for s in (1, -1):
        parts += [sphere(0.022, 10, 6).move(0.10 * s, -0.655, 0.195).col("#1d5a34"), sphere(0.125, 18, 12).move(0.245 * s, -0.255, 0.275).col("#6fe07f"), sphere(0.088, 18, 12, 1, 0.6, 1.1).move(0.255 * s, -0.350, 0.290).col(WHITE).mat("gloss"),
                  sphere(0.048, 14, 10, 1, 0.5, 1.2).move(0.250 * s, -0.402, 0.292).col("#2b1c57").mat("gloss")]
    for i, x in enumerate((-0.24, -0.12, 0.0, 0.12, 0.24)):
        parts.append(lathe([(0.042, 0), (0.0, -0.085)], 10).move(x, -0.545 + 0.35 * x * x, -0.005).flip().col(WHITE))
    for a, h in ((-22, 0.13), (8, 0.17), (38, 0.18), (68, 0.16), (98, 0.12)):
        r = math.radians(a)
        parts.append(_puffy(round_poly([(-0.10, 0), (0.10, 0), (0.0, h)], 0.02), 0.07).rot(0, 0, 90).rot(-a, 0, 0).move(0, 0.47 * math.sin(r), 0.285 * math.cos(r) if a < 60 else 0.285 * math.cos(r) - 0.03).col("#ffb02e"))
    return _one("dino", parts)


@opts()
def hat_crown():
    ring = []
    n = 80
    for k in range(n + 1):
        ring.append(k / n * TAU)

    def wall(u, v):
        a = u * TAU - math.pi / 2
        t = (u * 7.0) % 1.0
        tip = 0.17 + 0.21 * (1.0 - abs(2.0 * t - 1.0)) ** 0.9
        z = -0.09 + (tip + 0.09) * v
        r = 1.0 + 0.10 * v
        return (0.405 * r * math.cos(a), 0.355 * r * math.sin(a), z)
    band = sheet(wall, 112, 7, 0.045).grad(GOLD, GOLD_LT, lo=-0.09, hi=0.35).mat("metal")
    parts = [band, torus(1.0, 0.075, 48, 10).scale(0.418, 0.367, 0.42).move(0, 0, -0.075).col(GOLD).mat("metal")]
    gems = ["#ff3f6e", "#2fa8ff", "#37d67a", "#b061ff", "#ff8a2c", "#28d6d6", "#ffd23f"]
    for i in range(7):
        a = TAU * (i + 0.5) / 7 - math.pi / 2
        parts.append(sphere(0.045, 14, 10).move(0.45 * math.cos(a), 0.395 * math.sin(a), 0.395).col(gems[i]).mat("gloss"))
        b = TAU * i / 7 - math.pi / 2
        parts.append(sphere(0.052, 14, 10, 1, 0.55, 1.2).rot(0, 0, math.degrees(b) + 90).move(0.432 * math.cos(b), 0.380 * math.sin(b), 0.045).col(gems[(i + 3) % 7]).mat("gloss"))
    parts.append(lathe(profile([(0.38, -0.02), (0.36, 0.13, 0.10), (0.0, 0.20)], 6, 0.06), 32).scale(1, 0.88, 1).col("#d12b57").mat("cloth"))
    return _one("crown", parts)


HAT_IDS = ["party", "cap", "flowers", "chef", "bunny", "pirate", "wizard", "propeller", "cowboy", "dino", "crown"]
ALL = [globals()["hat_" + n] for n in HAT_IDS]
