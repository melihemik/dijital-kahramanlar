"""Karakterler: Bit, Bayt, Dede, tırtıl, virüsler ve küçük hayvanlar."""
from kit import *

WHITE = "#f8fbff"


# ---------------------------------------------------------------------------
# Kahramanlar
# ---------------------------------------------------------------------------


def _hero(name, c):
    m = Model(name)
    main_lo, main_hi, acc, acc_dk, joint, screen, glow = (c[k] for k in ("lo", "hi", "acc", "acc_dk", "joint", "screen", "glow"))

    # -- gövde
    body = lathe(profile([(0, 0.33), (0.17, 0.33, 0.08), (0.315, 0.50, 0.16), (0.27, 0.74, 0.12), (0.13, 0.86, 0.06), (0, 0.86)], 6, 0.035), 32)
    body.scale(1.0, 0.86, 1.0).grad(main_lo, main_hi, lo=0.33, hi=0.86)
    belly = sphere(0.225, 24, 16, 1.0, 0.42, 1.02).move(0, -0.195, 0.585).col(WHITE)
    belt = torus(0.292, 0.034, 36, 10, sz=1.25).scale(1, 0.87, 1).move(0, 0, 0.455).col(acc)
    buckle = shape(rrect2(0.15, 0.11, 0.035), 0.06, 0.018).move(0, -0.275, 0.455).col("#fff1b8").mat("gloss")
    badge = shape(shield2(0.215, 0.24), 0.06, 0.02).move(0, -0.300, 0.640).col(acc).mat("gloss")
    if c["emblem"] == "star":
        mark = shape(star2(0.072, 0.036, 5, 90, 0.014), 0.04, 0.012)
    else:
        mark = shape(heart2(0.125), 0.04, 0.012)
    mark.move(0, -0.332, 0.645).col(WHITE).mat("gloss")
    neck = cyl(0.12, 0.10, bev=0.02, seg=20).move(0, 0, 0.82).col(joint)
    m.node("Body", [body, belly, belt, buckle, badge, mark, neck], (0, 0, 0.42))

    # -- pelerin
    def cape(u, v):
        a = (u - 0.5) * 2.0
        w = 0.235 + 0.20 * v ** 0.8
        x = a * w
        y = 0.235 + 0.17 * v ** 1.3 - 0.12 * a * a * (1.0 - 0.35 * v) + 0.018 * math.sin(a * 7.5) * v
        z = 0.835 - 0.66 * v + 0.035 * abs(a) ** 2 * v
        return (x, y, z)

    cp = sheet(cape, 18, 14, 0.022)
    cp.grad(acc_dk, acc, lo=0.16, hi=0.80).mat("cloth")
    cp.sway(lambda p: max(0.0, min(1.0, (0.80 - p[2]) / 0.64)) ** 1.4)
    roll = tube([(-0.22, -0.13, 0.84), (-0.235, 0.05, 0.86), (-0.12, 0.20, 0.86), (0.12, 0.20, 0.86), (0.235, 0.05, 0.86), (0.22, -0.13, 0.84)],
                [0.035, 0.052, 0.058, 0.058, 0.052, 0.035], 12, 6).col(acc)
    clasp = sphere(0.045, 16, 10).move(0.20, -0.165, 0.825).col("#fff1b8").mat("gloss")
    clasp2 = clasp.mirror()
    m.node("Cape", [cp], (0, 0.19, 0.83), "Body")
    m.node("Collar", [roll, clasp, clasp2], (0, 0, 0.84), "Body")

    # -- bacaklar
    for side, s in (("L", 1), ("R", -1)):
        x = 0.155 * s
        leg = cyl(0.088, 0.30, 0.10, 0.02, 20).move(x, 0, 0.14).col(joint)
        boot = clay([rbox(0.235, 0.26, 0.20, 0.09, 4, 0.06).move(x, 0.01, 0.13),
                     sphere(0.138, 20, 14, 0.95, 1.0, 0.72).move(x, -0.115, 0.105)], 0.018, 5, target=620)
        boot.grad(main_lo, main_hi, lo=0.02, hi=0.24)
        sole = pillow(0.27, 0.445, 0.075, 0.13, 0.032, n=6, rings=2).rot(-90, 0, 0).move(x, -0.048, 0.038).col(WHITE)
        cuff = torus(0.112, 0.034, 24, 10).move(x, 0.005, 0.235).col(acc)
        m.node("Leg" + side, [leg, boot, sole, cuff], (x, 0, 0.40), "Body")

    # -- kollar
    for side, s in (("L", 1), ("R", -1)):
        sh = (0.275 * s, 0.0, 0.735)
        ball = sphere(0.098, 20, 12).move(*sh).grad(main_lo, main_hi, lo=0.6, hi=0.83)
        arm = tube([sh, (0.375 * s, 0.0, 0.655), (0.435 * s, -0.02, 0.545)], 0.058, 14, 6).col(joint)
        cuff = torus(0.074, 0.032, 22, 10).aim((0.45 * s, -0.12, -1.0)).move(0.446 * s, -0.026, 0.520).col(acc)
        hand = clay([sphere(0.108, 18, 12, 0.92, 0.95, 1.05).move(0.467 * s, -0.045, 0.415),
                     tube([(0.44 * s, -0.10, 0.45), (0.415 * s, -0.165, 0.425)], 0.040, 10)], 0.016, 4, target=420).col(WHITE)
        m.node("Arm" + side, [ball, arm, cuff, hand], sh, "Body")

    # -- kafa
    hz = 1.265

    def squash(p):
        k = 1.0 - 0.10 * np.clip((hz - p[:, 2]) / 0.39, 0, 1) ** 2
        p[:, 0] *= k
        return p

    skull = rbox(1.02, 0.84, 0.80, 0.36, 6, 0.16).move(0, 0, hz).deform(squash)
    skull.grad(main_lo, main_hi, lo=hz - 0.36, hi=hz + 0.40)
    visor = pillow(0.84, 0.61, 0.20, 0.25, 0.065, 0.26, 0.20).move(0, -0.355, hz - 0.015).col(WHITE)
    head = [skull, visor]
    for s in (1, -1):
        pad = cyl(0.185, 0.105, 0.165, 0.035, 28).rot(0, 90 * s, 0).move(0.475 * s, 0.02, hz - 0.01).col(acc)
        ring = torus(0.115, 0.022, 26, 8).rot(0, 90, 0).move(0.580 * s, 0.02, hz - 0.01).col(WHITE)
        led = sphere(0.088, 20, 10, 1, 1, 0.42).rot(0, 90 * s, 0).move(0.572 * s, 0.02, hz - 0.01).col(glow).mat("emit")
        head += [pad, ring, led]
    band = tube([(0.515 * math.sin(math.radians(a)), 0.02, hz + 0.445 * math.cos(math.radians(a))) for a in range(-78, 79, 13)],
                0.040, 12, 3, flat_y=1.7).col(acc)
    head.append(band)
    m.node("Head", head, (0, 0, 0.87), "Body")

    face = pillow(0.735, 0.505, 0.10, 0.205, 0.035, 0.26, 0.20, rings=7).move(0, -0.425, hz - 0.015).col(screen).mat("face")
    m.node("Face", [face], (0, -0.40, hz - 0.015), "Head")

    # -- anten / ibik
    top = hz + 0.40
    if c["crown"] == "antenna":
        base = cyl(0.085, 0.05, 0.06, 0.02, 20).move(0, 0.02, top + 0.02).col(WHITE)
        stem = tube([(0, 0.02, top + 0.04), (0.012, 0.03, top + 0.13), (0, 0.02, top + 0.215)], 0.020, 10).col(joint)
        ball = sphere(0.062, 18, 12).move(0, 0.02, top + 0.235).col(glow).mat("emit")
        arcs = [shape(arcband2(r, 0.042, 38, 142), 0.05, 0.018).move(0, 0.02, top + 0.235).col(acc).mat("gloss") for r in (0.135, 0.215)]
        m.node("Crown", [base, stem, ball] + arcs, (0, 0.02, top), "Head")
    else:
        plates = []
        for i, (y, z, h) in enumerate(((-0.21, top - 0.035, 0.17), (0.0, top + 0.01, 0.245), (0.21, top - 0.045, 0.17))):
            pl = shape(round_poly([(-0.115, -0.08), (0.115, -0.08), (0.095, h * 0.55), (0.03, h), (-0.03, h), (-0.095, h * 0.55)], 0.05), 0.105, 0.035)
            pl.rot(0, 0, 90).move(0, y + 0.02, z + 0.035).grad(acc_dk, acc).mat("gloss")
            plates.append(pl)
        tip = sphere(0.045, 16, 10).move(0, 0.02, top + 0.285).col(glow).mat("emit")
        m.node("Crown", plates + [tip], (0, 0.02, top), "Head")
    return m


BIT = dict(lo="#1b63e8", hi="#4fb0ff", acc="#ffc71f", acc_dk="#f08a12", joint="#46527c", screen="#101838", glow="#ffe25a",
           emblem="star", crown="antenna")
BAYT = dict(lo="#ee4b22", hi="#ff9a4a", acc="#14c9b2", acc_dk="#0a8f96", joint="#5b4a75", screen="#28112f", glow="#8dfbe4",
            emblem="heart", crown="crest")


def hero_a():
    return _hero("hero_a", BIT)


def hero_b():
    return _hero("hero_b", BAYT)


# ---------------------------------------------------------------------------
# Dede: logodaki güler yüzlü rehber
# ---------------------------------------------------------------------------


def dede():
    m = Model("dede")
    skin, skin_dk = "#f9b987", "#ee9461"
    hair_lo, hair_hi = "#cfcad2", "#fbfafc"
    card, card_dk, card_lt = "#8d4f27", "#6b3718", "#a9683a"
    shirt = "#f7e8c8"
    pants = "#4d4663"
    outline = "#2c1b22"

    # -- gövde: gömlek + açık hırka
    torso = lathe(profile([(0, 0.42), (0.26, 0.42, 0.08), (0.365, 0.62, 0.2), (0.33, 0.95, 0.2), (0.17, 1.16, 0.08), (0, 1.16)], 6, 0.045), 32)
    torso.scale(1, 0.84, 1).col(shirt)
    tr = lathe(profile([(0, 0.36), (0.25, 0.36, 0.06), (0.345, 0.55, 0.1), (0.335, 0.62, 0.02), (0, 0.62)], 5, 0.05), 30).scale(1.0, 0.86, 1).col(pants)
    prof = profile([(0.335, 0.47, 0), (0.408, 0.56, 0.05), (0.402, 0.75, 0.2), (0.365, 1.00, 0.15), (0.20, 1.175, 0.04), (0.165, 1.18, 0)], 6, 0.045)
    inner = [(max(0.05, r - 0.045), z) for r, z in reversed(prof)]
    ring = prof + inner
    pts, faces = [], []
    seg, gap = 40, 38
    for j in range(seg + 1):
        th = math.radians(-90 + gap / 2 + (360 - gap) * j / seg)
        for r, z in ring:
            # Önde aşağı doğru açılan yaka
            open_k = 1.0
            pts.append((r * math.cos(th) * open_k, r * math.sin(th) * 0.87, z))
    k = len(ring)
    for j in range(seg):
        for i in range(k):
            ii = (i + 1) % k
            a, b = j * k + i, (j + 1) * k + i
            faces.append((a, b, (j + 1) * k + ii, j * k + ii))
    faces.append(tuple(reversed(range(k))))
    faces.append(tuple(range(seg * k, seg * k + k)))
    cardigan = Geo(pts, faces).grad(card_dk, card_lt, lo=0.42, hi=1.2)
    hem = []
    for s in (1, -1):
        a = math.radians(-90 + s * gap / 2)
        path = [(r * math.cos(a) * 1.02, r * math.sin(a) * 0.89 - 0.008, z) for r, z in prof[2:-1:4]]
        hem.append(tube(path, 0.030, 10, 2).col(card_dk))
    ribs = tube([(0.352 * math.cos(math.radians(t)), 0.352 * 0.87 * math.sin(math.radians(t)), 0.490) for t in np.linspace(-70, 250, 26)], 0.040, 10, 2).col(card_dk)
    buttons = [sphere(0.020, 12, 8, 1, 0.55, 1).move(0, -0.313 + dz * 0.0, z).col("#b98a52").mat("gloss") for dz, z in ((0, 0.70), (0, 0.82), (0, 0.93))]
    for b, y in zip(buttons, (-0.312, -0.300, -0.268)):
        b.v[:, 1] += y - b.v[:, 1].mean()
    col_l = shape(round_poly([(0.0, 0.0), (0.155, 0.045), (0.145, -0.065), (0.045, -0.115)], 0.02), 0.035, 0.012).rot(-22, 0, 0).move(0.006, -0.215, 1.135).col("#fff6e0")
    bow = [sphere(0.05, 14, 10, 1.25, 0.55, 0.8).move(0.055 * s, -0.255, 1.075).col("#d8343f") for s in (1, -1)]
    knot = sphere(0.027, 12, 8, 1, 0.9, 1.1).move(0, -0.272, 1.075).col("#a9202c")
    neck = cyl(0.115, 0.16, bev=0.02, seg=20).move(0, 0, 1.10).col(skin_dk)
    pocket = [rbox(0.15, 0.03, 0.11, 0.014, 2).rot(0, 0, 32 * s).move(0.245 * s, -0.292, 0.645).col(card_dk) for s in (1, -1)]
    m.node("Body", [torso, tr, cardigan, ribs, col_l, col_l.mirror(), neck, knot] + hem + buttons + bow + pocket, (0, 0, 0.52))

    # -- bacaklar ve terlikler
    for side, s in (("L", 1), ("R", -1)):
        x = 0.155 * s
        leg = cyl(0.118, 0.42, 0.135, 0.03, 20, step=0.08).move(x, 0.0, 0.10).col(pants)
        shoe = clay([rbox(0.21, 0.26, 0.14, 0.065, 4, 0.06).move(x, 0.01, 0.10),
                     sphere(0.125, 20, 12, 0.95, 1.15, 0.72).move(x, -0.13, 0.095)], 0.018, 5, target=560).grad("#5a2f1c", "#93522d")
        sole = pillow(0.235, 0.44, 0.05, 0.115, 0.02, n=6, rings=2).rot(-90, 0, 0).move(x, -0.058, 0.026).col("#3b2320")
        m.node("Leg" + side, [leg, shoe, sole], (x, 0, 0.50), "Body")

    # -- kollar
    for side, s in (("L", 1), ("R", -1)):
        sh = (0.325 * s, 0.0, 1.03)
        sleeve = tube([sh, (0.44 * s, 0.0, 0.88), (0.475 * s, -0.04, 0.70)], [0.115, 0.112, 0.098], 16, 7).grad(card_dk, card_lt, lo=0.62, hi=1.15)
        cuff = torus(0.082, 0.034, 22, 10).aim((0.1 * s, -0.18, -1)).move(0.479 * s, -0.046, 0.675).col(card_dk)
        palm = clay([sphere(0.088, 18, 12, 0.72, 0.95, 1.05).move(0.487 * s, -0.062, 0.575),
                     tube([(0.482 * s, -0.10, 0.535), (0.482 * s, -0.115, 0.462)], 0.028, 10),
                     tube([(0.488 * s, -0.062, 0.52), (0.488 * s, -0.070, 0.440)], 0.030, 10),
                     tube([(0.490 * s, -0.022, 0.53), (0.490 * s, -0.025, 0.462)], 0.028, 10),
                     tube([(0.470 * s, -0.115, 0.61), (0.455 * s, -0.175, 0.575)], 0.029, 10)], 0.0125, 3, target=760).grad(skin_dk, skin, lo=0.42, hi=0.60)
        m.node("Arm" + side, [sleeve, cuff, palm], sh, "Body")

    # -- kafa
    hz = 1.52
    head = sphere(0.36, 36, 24, 1.0, 0.94, 1.02).move(0, 0, hz)

    def skin_paint(p, n):
        base = mix(skin_dk, skin, np.clip((p[2] - hz + 0.32) / 0.42, 0, 1))
        for s in (1, -1):
            d = math.dist(p, (0.215 * s, -0.285, hz - 0.075))
            base = mix(base, "#ff8262", max(0.0, 1 - d / 0.13) * 0.65)
        return base

    head.paint(skin_paint)
    nose = sphere(0.068, 18, 12, 1.08, 1.0, 0.92).move(0, -0.372, hz - 0.045).grad("#ee8455", "#ffbf90")
    ears = []
    for s in (1, -1):
        ears.append(sphere(0.088, 18, 12, 0.5, 0.9, 1.15).move(0.362 * s, 0.0, hz - 0.03).grad(skin_dk, skin))
        ears.append(sphere(0.05, 14, 10, 0.4, 0.8, 1.05).move(0.392 * s, -0.022, hz - 0.03).col("#e98a5e"))

    # Saç: kabarık beyaz dalgalar
    balls = []
    for a, z, r, y in ((-62, 0.27, 0.135, -0.10), (-36, 0.345, 0.150, -0.155), (-10, 0.375, 0.155, -0.165), (18, 0.365, 0.150, -0.150), (46, 0.31, 0.140, -0.115)):
        balls.append(sphere(r, 16, 10).move(0.36 * math.sin(math.radians(a)), y, hz + z))
    for a in range(0, 360, 36):
        ca, sa = math.cos(math.radians(a)), math.sin(math.radians(a))
        if sa > -0.35:
            balls.append(sphere(0.135, 14, 10).move(0.30 * ca, 0.27 * sa + 0.05, hz + 0.17))
            balls.append(sphere(0.120, 14, 10).move(0.31 * ca, 0.28 * sa + 0.07, hz + 0.02))
    for s in (1, -1):
        balls += [sphere(0.105, 14, 10).move(0.355 * s, 0.045, hz + 0.115), sphere(0.095, 14, 10).move(0.385 * s, 0.07, hz + 0.01),
                  sphere(0.085, 14, 10).move(0.36 * s, 0.10, hz - 0.09)]
    balls.append(sphere(0.30, 20, 14).move(0, 0.10, hz + 0.09))
    balls.append(sphere(0.07, 12, 8).move(0.10, -0.12, hz + 0.50))
    hair = clay(balls, 0.022, 4, target=2600)
    hair.noise(0.022, 9.0, 1.0).grad(hair_lo, hair_hi, lo=hz - 0.12, hi=hz + 0.42)
    fade = hair.v[:, 2]

    # Sakal ve bıyık
    bb = []
    for a in np.linspace(-90, 90, 13):
        sa, ca = math.sin(math.radians(a)), math.cos(math.radians(a))
        bb.append(sphere(0.088, 12, 8).move(0.315 * sa, -0.285 * ca - 0.015, hz - 0.135 - 0.075 * ca))
        bb.append(sphere(0.092, 12, 8).move(0.262 * sa, -0.262 * ca - 0.02, hz - 0.225 - 0.085 * ca))
    for x, z, r in ((-0.10, -0.355, 0.085), (0.0, -0.385, 0.092), (0.10, -0.355, 0.085)):
        bb.append(sphere(r, 12, 8).move(x, -0.235, hz + z))
    beard = clay(bb, 0.020, 3, target=2000).noise(0.020, 11.0, 4.0).grad(hair_lo, hair_hi, lo=hz - 0.44, hi=hz - 0.10)
    mus = []
    for s in (1, -1):
        mus.append(tube([(0.012 * s, -0.385, hz - 0.112), (0.085 * s, -0.392, hz - 0.118), (0.165 * s, -0.345, hz - 0.112), (0.205 * s, -0.302, hz - 0.075)],
                        [0.040, 0.050, 0.036, 0.012], 12, 5))
    mustache = join(mus).grad("#dcd8de", "#ffffff")
    brows = [tube([(0.06 * s, -0.362, hz + 0.150), (0.135 * s, -0.352, hz + 0.180), (0.215 * s, -0.302, hz + 0.145)], [0.020, 0.030, 0.014], 10, 4).col("#a49fac") for s in (1, -1)]
    m.node("Head", [head, nose, hair, beard, mustache] + ears + brows, (0, 0, 1.20), "Body")

    # Gözlük
    gl = []
    for s in (1, -1):
        gl.append(torus(0.108, 0.014, 32, 10).rot(90, 0, 14 * s).move(0.132 * s, -0.378, hz + 0.035))
        gl.append(tube([(0.236 * s, -0.348, hz + 0.055), (0.33 * s, -0.20, hz + 0.05), (0.372 * s, -0.02, hz + 0.045)], 0.012, 8, 4))
    gl.append(tube([(-0.030, -0.392, hz + 0.050), (0, -0.405, hz + 0.064), (0.030, -0.392, hz + 0.050)], 0.013, 8, 4))
    m.node("Glasses", [join(gl).col(outline).mat("gloss")], (0, -0.38, hz + 0.035), "Head")

    # Göz takımları: açık ve gülen (oyunda biri gösterilir)
    opened, happy = [], []
    for s in (1, -1):
        c = (0.130 * s, -0.328, hz + 0.030)
        opened.append(sphere(0.050, 18, 12, 0.86, 0.5, 1.12).move(*c).col("#2a1a24").mat("gloss"))
        opened.append(sphere(0.017, 10, 8, 1, 0.6, 1).move(c[0] + 0.014, c[1] - 0.026, c[2] + 0.020).col("#ffffff").mat("emit"))
        happy.append(tube([(c[0] - 0.052, c[1] - 0.012, c[2] - 0.014), (c[0], c[1] - 0.030, c[2] + 0.034), (c[0] + 0.052, c[1] - 0.012, c[2] - 0.014)], 0.015, 10, 6).col("#2a1a24"))
    m.node("EyesOpen", opened, (0, -0.33, hz + 0.03), "Head")
    m.node("EyesHappy", happy, (0, -0.33, hz + 0.03), "Head")
    smile = shape(round_poly([(-0.085, 0.012), (0.085, 0.012), (0.062, -0.040), (0.0, -0.062), (-0.062, -0.040)], 0.02), 0.03, 0.010).move(0, -0.372, hz - 0.185).col("#7d2430")
    tongue = sphere(0.032, 14, 8, 1.3, 0.4, 0.6).move(0, -0.386, hz - 0.222).col("#ff7d7d")
    m.node("Mouth", [smile, tongue], (0, -0.37, hz - 0.17), "Head")
    return m


# ---------------------------------------------------------------------------
# Tırtıl
# ---------------------------------------------------------------------------


def worm_head():
    m = Model("worm_head")
    lo, hi = "#2fae3f", "#8ee850"
    skull = sphere(0.50, 32, 20, 1.0, 0.98, 0.95).move(0, 0, 0.47).grad(lo, hi, lo=0.0, hi=0.95)
    muzzle = sphere(0.27, 24, 14, 1.25, 0.8, 0.72).move(0, -0.34, 0.36).grad("#b9f07a", "#e4ffb0", lo=0.15, hi=0.55)
    parts = [skull, muzzle]
    for s in (1, -1):
        parts.append(sphere(0.085, 14, 10, 1, 0.5, 0.8).move(0.335 * s, -0.335, 0.395).col("#ff8fa3"))
        parts.append(tube([(0.13 * s, 0.02, 0.86), (0.185 * s, -0.02, 1.04), (0.27 * s, -0.06, 1.16)], [0.036, 0.030, 0.026], 10, 5).col("#2b8f3a"))
        parts.append(sphere(0.082, 16, 12).move(0.285 * s, -0.065, 1.185).grad("#ff5d73", "#ff9aa8").mat("gloss"))
        parts.append(sphere(0.022, 8, 6).move(0.045 * s, -0.575, 0.455).col("#2f7d33"))
    m.node("Head", parts, (0, 0, 0))
    for side, s in (("L", 1), ("R", -1)):
        c = (0.185 * s, -0.335, 0.665)
        white = sphere(0.150, 22, 16, 0.92, 0.82, 1.10).move(*c).col("#ffffff").mat("gloss")
        iris = sphere(0.086, 18, 12, 0.95, 0.62, 1.1).move(c[0] - 0.018 * s, c[1] - 0.092, c[2] - 0.004).col("#24193a").mat("gloss")
        spark = sphere(0.028, 10, 8).move(c[0] - 0.018 * s + 0.026, c[1] - 0.142, c[2] + 0.040).col("#ffffff").mat("emit")
        m.node("Eye" + side, [white, iris, spark], c, "Head")
    smile = tube([(-0.13, -0.545, 0.335), (0, -0.590, 0.270), (0.13, -0.545, 0.335)], 0.019, 10, 8).col("#1f5e2b")
    m.node("Smile", [smile], (0, -0.55, 0.32), "Head")
    mouth = sphere(0.135, 20, 14, 1.1, 0.55, 1.0).move(0, -0.515, 0.300).col("#7a1f38")
    tongue = sphere(0.085, 14, 10, 1.05, 0.5, 0.6).move(0, -0.565, 0.235).col("#ff7a8a")
    m.node("Mouth", [mouth, tongue], (0, -0.50, 0.30), "Head")
    return m


def worm_seg():
    m = Model("worm_seg")
    g = sphere(0.42, 28, 18, 1.0, 1.0, 0.92).move(0, 0, 0.40)

    def pt(p, n):
        base = mix("#2fae3f", "#93ea55", np.clip(p[2] / 0.75, 0, 1))
        return base

    g.paint(pt)
    dots = [sphere(0.085, 14, 8, 1, 1, 0.35).aim((math.cos(a) * 0.75, math.sin(a) * 0.75, 0.75)).move(
        0.385 * math.cos(a) * 0.75, 0.385 * math.sin(a) * 0.75, 0.40 + 0.345 * 0.78).col("#ffe25e") for a in (0, math.pi)]
    feet = [sphere(0.11, 14, 10, 0.95, 1.05, 0.8).move(0.27 * s, 0, 0.085).col("#ff8a3c") for s in (1, -1)]
    m.node("Seg", [g] + dots + feet)
    return m


def worm_tail():
    m = Model("worm_tail")
    g = sphere(0.33, 26, 16, 1, 1, 0.92).move(0, 0, 0.32).grad("#2fae3f", "#93ea55", lo=0, hi=0.62)
    tip = tube([(0, 0.16, 0.46), (0, 0.30, 0.60), (0, 0.33, 0.74)], [0.10, 0.065, 0.02], 12, 5).grad("#5ccb45", "#ffe25e", lo=0.45, hi=0.74)
    feet = [sphere(0.09, 14, 10, 0.95, 1.05, 0.8).move(0.21 * s, 0, 0.07).col("#ff8a3c") for s in (1, -1)]
    m.node("Tail", [g, tip] + feet)
    return m


# ---------------------------------------------------------------------------
# Virüsler: dört farklı siluet
# ---------------------------------------------------------------------------


def _virus_eyes(m, y, z, dx=0.155, r=0.135, brow=None, lid=None):
    for side, s in (("L", 1), ("R", -1)):
        c = (dx * s, y, z)
        white = sphere(r, 20, 14, 0.95, 0.72, 1.08).move(*c).col("#ffffff").mat("gloss")
        m.node("Eye" + side, [white], c, "Body")
        pupil = sphere(r * 0.52, 16, 10, 1, 0.55, 1.1).move(c[0], c[1] - r * 0.60, c[2]).col("#23123a").mat("gloss")
        shine = sphere(r * 0.17, 8, 6).move(c[0] + r * 0.18, c[1] - r * 0.90, c[2] + r * 0.24).col("#ffffff").mat("emit")
        m.node("Pupil" + side, [pupil, shine], c, "Eye" + side)
    if brow:
        parts = []
        for s in (1, -1):
            parts.append(tube([((dx - r * 0.75) * s, y - r * 0.62, z + r * brow[0]), ((dx + r * 0.95) * s, y - r * 0.45, z + r * brow[1])], r * 0.21, 10).col(brow[2]))
        m.node("Brows", parts, (0, y, z), "Body")


def virus_chase():
    """Kırmızı dikenli top."""
    m = Model("virus_chase")
    lo, hi = "#c71f3e", "#ff6a63"
    core = sphere(0.36, 32, 20).move(0, 0, 0.46).grad(lo, hi)
    parts = [core]
    dirs = []
    n = 22
    for i in range(n):
        z = 1 - 2 * (i + 0.5) / n
        a = i * 2.399963
        rr = math.sqrt(1 - z * z)
        dirs.append((rr * math.cos(a), rr * math.sin(a), z))
    for d in dirs:
        if d[1] < -0.62 and abs(d[0]) < 0.75:
            continue
        spike = lathe(profile([(0.075, 0.30), (0.035, 0.45, 0.03), (0.030, 0.49, 0.01), (0.062, 0.505, 0.02), (0.062, 0.56, 0.03), (0, 0.575)], 3), 12)
        spike.grad(hi, "#ffd0a8", lo=0.3, hi=0.57).aim(d).move(0, 0, 0.46)
        parts.append(spike)
    mouth = shape(round_poly([(-0.13, 0.03), (0.13, 0.03), (0.09, -0.055), (-0.09, -0.055)], 0.03), 0.05, 0.015).move(0, -0.335, 0.30).col("#5a0d22")
    fang = [shape([(-0.03, 0.02), (0.03, 0.02), (0.0, -0.045)], 0.03, 0.006).move(0.06 * s, -0.362, 0.318).col("#ffffff") for s in (1, -1)]
    m.node("Body", parts + [mouth] + fang, (0, 0, 0.46))
    _virus_eyes(m, -0.285, 0.53, brow=(0.62, 1.25, "#7d1027"))
    return m


def virus_ambush():
    """Mor hayaletimsi damla (denizanası gibi dalgalı etek)."""
    m = Model("virus_ambush")
    lo, hi = "#7a2fd6", "#d08bff"
    dome = lathe(profile([(0.30, 0.16), (0.37, 0.24, 0.05), (0.36, 0.52, 0.2), (0.20, 0.82, 0.18), (0, 0.86)], 7, 0.04), 32)

    def wave(p):
        a = np.arctan2(p[:, 1], p[:, 0])
        k = np.clip((0.36 - p[:, 2]) / 0.2, 0, 1)
        f = 1 + 0.10 * k * np.cos(a * 7)
        p[:, 0] *= f
        p[:, 1] *= f
        return p

    dome.deform(wave).grad(lo, hi, lo=0.15, hi=0.86)
    base = lathe([(0, 0.17), (0.29, 0.16)], 32).deform(wave).flip().col("#4e1a92")
    legs = []
    for i in range(7):
        a = TAU * i / 7
        x, y = 0.30 * math.cos(a), 0.30 * math.sin(a)
        legs.append(tube([(x, y, 0.22), (x * 1.08, y * 1.08, 0.12), (x * 1.0, y * 1.0, 0.03)], [0.075, 0.062, 0.030], 10, 4).grad("#5f22b4", "#a558f0", lo=0, hi=0.24))
    spots = [sphere(r, 12, 8, 1, 1, 0.3).aim(d).move(*(np.array(d) / np.linalg.norm(d) * 0.335 + np.array([0, 0, 0.50]))).col("#efc6ff")
             for r, d in ((0.06, (0.7, 0.4, 0.9)), (0.045, (-0.6, 0.5, 0.95)), (0.05, (0.2, 0.9, 0.7)), (0.04, (-0.95, 0.1, 0.35)), (0.045, (0.95, -0.1, 0.3)))]
    ant = []
    for s in (1, -1):
        ant.append(tube([(0.10 * s, 0, 0.82), (0.17 * s, -0.02, 0.96), (0.27 * s, -0.04, 0.98)], 0.024, 8, 5).col("#9a4bea"))
        ant.append(sphere(0.052, 14, 10).move(0.285 * s, -0.04, 0.985).col("#ffe25e").mat("emit"))
    smirk = tube([(-0.09, -0.366, 0.365), (0.01, -0.378, 0.335), (0.11, -0.360, 0.385)], 0.018, 8, 6).col("#3c0f6e")
    m.node("Body", [dome, base, smirk] + legs + spots + ant, (0, 0, 0.40))
    _virus_eyes(m, -0.290, 0.560, brow=(1.05, 0.72, "#4e1a92"))
    return m


def virus_patrol():
    """Turuncu köşeli 'hata' küpü."""
    m = Model("virus_patrol")
    lo, hi = "#f07a12", "#ffd23c"
    cube = rbox(0.66, 0.62, 0.62, 0.12, 5, 0.10).move(0, 0, 0.46).grad(lo, hi)
    parts = [cube]
    rng = random.Random(5)
    for x, y, z, sx in ((0.33, 0.12, 0.62, 0.16), (-0.33, 0.10, 0.34, 0.18), (0.18, 0.10, 0.78, 0.17), (-0.20, -0.05, 0.775, 0.13), (0.33, -0.06, 0.30, 0.13), (-0.33, -0.10, 0.64, 0.12), (0.05, 0.31, 0.55, 0.18)):
        parts.append(rbox(sx, sx, sx, 0.03, 3).move(x, y, z).col(rng.choice(["#ff9d1f", "#ffe37a", "#e85f10"])))
    feet = [rbox(0.17, 0.22, 0.13, 0.05, 3).move(0.17 * s, -0.02, 0.09).col("#a63f0a") for s in (1, -1)]
    teeth = [rbox(0.055, 0.04, 0.06, 0.014, 2).move(-0.09 + 0.06 * i, -0.318, 0.315).col("#ffffff") for i in range(4)]
    mouth = shape(rrect2(0.29, 0.10, 0.04), 0.03, 0.010).move(0, -0.312, 0.305).col("#6b2203")
    ant = [tube([(0, 0.02, 0.78), (0.02, 0.02, 0.92)], 0.022, 8).col("#a63f0a"), rbox(0.11, 0.11, 0.11, 0.03, 3).rot(0, 0, 20).move(0.02, 0.02, 0.96).col("#ff5470").mat("emit")]
    m.node("Body", parts + feet + teeth + [mouth] + ant, (0, 0, 0.42))
    _virus_eyes(m, -0.300, 0.545, 0.145, 0.125, brow=(1.15, 1.15, "#8f3506"))
    return m


def virus_corner():
    """Yeşil, kocaman tek gözlü mantar-böcek."""
    m = Model("virus_corner")
    lo, hi = "#0f9d6c", "#7ef2a2"
    bodyg = sphere(0.33, 30, 20, 1, 0.95, 1.05).move(0, 0, 0.42).grad(lo, hi)
    cap = lathe(profile([(0, 0.62), (0.30, 0.60, 0.05), (0.42, 0.62, 0.05), (0.36, 0.82, 0.18), (0.12, 0.94, 0.12), (0, 0.945)], 7, 0.045), 32).grad("#0c7f8f", "#39d9d0", lo=0.6, hi=0.94)
    dots = [sphere(r, 14, 8, 1, 1, 0.35).aim((math.cos(a) * k, math.sin(a) * k, 1)).move(math.cos(a) * d, math.sin(a) * d, z).col("#e8fff4")
            for r, a, d, z, k in ((0.085, -1.3, 0.26, 0.835, 0.9), (0.065, 0.1, 0.30, 0.805, 1.1), (0.075, 1.5, 0.25, 0.84, 0.9), (0.060, 2.8, 0.31, 0.80, 1.2), (0.055, 4.0, 0.15, 0.90, 0.5))]
    legs = []
    for s in (1, -1):
        for y in (-0.14, 0.12):
            legs.append(tube([(0.20 * s, y, 0.24), (0.33 * s, y * 1.25, 0.17), (0.36 * s, y * 1.4, 0.035)], [0.050, 0.042, 0.036], 10, 4).col("#0b7a57"))
    grin = tube([(-0.12, -0.300, 0.275), (0, -0.330, 0.235), (0.12, -0.300, 0.275)], 0.020, 8, 6).col("#064a3a")
    tooth = rbox(0.055, 0.03, 0.055, 0.012, 2).move(0.045, -0.328, 0.232).col("#ffffff")
    m.node("Body", [bodyg, cap, grin, tooth] + dots + legs, (0, 0, 0.40))
    c = (0, -0.265, 0.455)
    m.node("EyeL", [sphere(0.175, 24, 16, 1.0, 0.62, 1.0).move(*c).col("#ffffff").mat("gloss")], c, "Body")
    m.node("PupilL", [sphere(0.090, 18, 12, 1, 0.5, 1.1).move(0, c[1] - 0.095, c[2]).col("#23123a").mat("gloss"),
                      sphere(0.028, 10, 8).move(0.034, c[1] - 0.140, c[2] + 0.045).col("#ffffff").mat("emit")], c, "EyeL")
    return m


# ---------------------------------------------------------------------------
# Küçük hayvanlar
# ---------------------------------------------------------------------------


def bird():
    m = Model("bird")
    body = clay([sphere(0.26, 20, 14, 0.92, 1.15, 0.95).move(0, 0, 0.30), sphere(0.20, 18, 12).move(0, -0.17, 0.47),
                 tube([(0, 0.2, 0.32), (0, 0.42, 0.42)], [0.12, 0.05], 12)], 0.026, 6, target=900)

    def pt(p, n):
        if n[2] < -0.1 or (p[1] < -0.12 and p[2] < 0.40 and n[1] < -0.2):
            return "#fff4d8"
        return mix("#ff4f6d", "#ff8f9d", np.clip(p[2] / 0.6, 0, 1))

    body.paint(pt)
    beak = lathe(profile([(0.055, 0), (0.035, 0.07, 0.02), (0, 0.115)], 3), 12).rot(90, 0, 0).move(0, -0.345, 0.455).col("#ffb21f")
    eyes = [sphere(0.036, 12, 10).move(0.115 * s, -0.300, 0.515).col("#23123a").mat("gloss") for s in (1, -1)]
    shine = [sphere(0.012, 8, 6).move(0.126 * s, -0.330, 0.530).col("#ffffff").mat("emit") for s in (1, -1)]
    tuft = tube([(0, -0.12, 0.64), (0.0, -0.06, 0.73), (0, 0.02, 0.75)], [0.045, 0.03, 0.01], 8, 4).col("#ffd34a")
    m.node("Body", [body, beak, tuft] + eyes + shine, (0, 0, 0.3))
    for side, s in (("L", 1), ("R", -1)):
        w = clay([sphere(0.15, 16, 10, 1.25, 0.85, 0.28).move(0.36 * s, 0.02, 0.36), sphere(0.10, 14, 8, 1.3, 0.8, 0.28).move(0.53 * s, 0.08, 0.36)], 0.022, 4, target=300)
        w.grad("#ff4f6d", "#ffd34a", axis=0, lo=0.20 if s > 0 else -0.66, hi=0.66 if s > 0 else -0.20)
        if s < 0:
            w.grad("#ffd34a", "#ff4f6d", axis=0)
        m.node("Wing" + side, [w], (0.20 * s, 0.0, 0.36), "Body")
    return m


def _wing(outline, spots):
    """İçten dışa halkalı kanat: ortası beyaz (oyunda boyanır), kenarı koyu, benekli."""
    pts = np.array(outline)
    c = pts.mean(axis=0)
    n, rings = len(pts), (0.0, 0.35, 0.62, 0.80, 0.90, 1.0)
    v, f, col = [], [], []
    for k in rings:
        for q in pts:
            w = c + (q - c) * k
            v.append((w[0], w[1], 0.012 * (1 - k)))
            tone = mix("#ffffff", "#dcdce8", k)
            if k >= 0.9:
                tone = mix("#4a2d63", "#4a2d63", 0)
            for sx, sy, r in spots:
                if k < 0.9 and math.hypot(w[0] - sx, w[1] - sy) < r:
                    tone = mix("#fff6c8", "#fff6c8", 0)
            col.append(tone)
    for i in range(len(rings) - 1):
        for j in range(n):
            jj = (j + 1) % n
            f.append((i * n + j, (i + 1) * n + j, (i + 1) * n + jj, i * n + jj))
    top = Geo(v, f)
    if top.normals()[:, 2].mean() < 0:
        top.flip()
    top.c = np.array(col)
    low = top.copy().flip().move(0, 0, -0.012)
    return join([top, low])


def butterfly():
    m = Model("butterfly")
    body = tube([(0, -0.12, 0.10), (0, 0.0, 0.11), (0, 0.14, 0.09)], [0.030, 0.026, 0.014], 10, 4).col("#4a2d63")
    head = sphere(0.042, 12, 8).move(0, -0.15, 0.115).col("#4a2d63")
    ant = [tube([(0.012 * s, -0.17, 0.14), (0.05 * s, -0.24, 0.20)], 0.006, 6).col("#4a2d63") for s in (1, -1)]
    m.node("Body", [body, head] + ant, (0, 0, 0.1))
    for side, s in (("L", 1), ("R", -1)):
        up = _wing([(x * s, y) for x, y in catmull2([(0.01, 0.0), (0.10, -0.17), (0.27, -0.20), (0.30, -0.06), (0.16, 0.03)])], [(0.22 * s, -0.12, 0.032)])
        dn = _wing([(x * s, y) for x, y in catmull2([(0.01, 0.02), (0.15, 0.03), (0.23, 0.12), (0.15, 0.21), (0.05, 0.13)])], [(0.15 * s, 0.12, 0.026)])
        m.node("Wing" + side, [join([up, dn]).move(0, 0, 0.11)], (0.01 * s, 0, 0.11), "Body")
    return m


def catmull2(pts, per=6):
    return [tuple(p[:2]) for p in catmull([(x, y, 0) for x, y in pts], per, True)]


def fish():
    m = Model("fish")
    # Kutupları burun-kuyruk ekseninde olan küre: şeritler pürüzsüz halkalar olur.
    body = sphere(0.30, 26, 24).rot(90, 0, 0).scale(0.58, 1.15, 0.85).grad("#ff6f3c", "#ffc23c")

    def stripes(p, n):
        t = p[1]
        if -0.10 < t < -0.01 or 0.10 < t < 0.18:
            return "#ffffff"
        return None

    body.paint_faces(stripes)
    eyes = []
    for s in (1, -1):
        eyes.append(sphere(0.062, 14, 10).move(0.125 * s, -0.215, 0.065).col("#ffffff").mat("gloss"))
        eyes.append(sphere(0.034, 12, 8).move(0.162 * s, -0.238, 0.070).col("#23123a").mat("gloss"))
    dorsal = shape(round_poly([(-0.14, 0.0), (0.12, 0.0), (0.05, 0.16), (-0.02, 0.17)], 0.04), 0.045, 0.015).rot(0, 0, 90).move(0, 0.0, 0.215).col("#ff8a2c")
    lips = torus(0.036, 0.016, 14, 8).rot(90, 0, 0).move(0, -0.345, -0.015).col("#e6532a")
    m.node("Body", [body, dorsal, lips] + eyes, (0, 0, 0))
    tail = shape(round_poly([(0.0, 0.0), (0.20, 0.17), (0.15, 0.0), (0.20, -0.17)], 0.05), 0.05, 0.018).rot(0, 0, 90).move(0, 0.29, 0).col("#ff8a2c")
    m.node("Tail", [tail], (0, 0.30, 0), "Body")
    for side, s in (("L", 1), ("R", -1)):
        fin = sphere(0.08, 12, 8, 0.35, 1.2, 0.8).rot(0, 35 * s, 25 * s).move(0.19 * s, -0.02, -0.075).col("#ff8a2c")
        m.node("Fin" + side, [fin], (0.15 * s, -0.05, -0.05), "Body")
    return m


ALL = [hero_a, hero_b, dede, worm_head, worm_seg, worm_tail, virus_chase, virus_ambush, virus_patrol, virus_corner, bird, butterfly, fish]
