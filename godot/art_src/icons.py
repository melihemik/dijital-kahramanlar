"""Hafıza kartı simgeleri: 40 kavramın her biri küçük bir 3B oyuncak olarak modellenir.

build_images.py bunları saydam zeminli PNG'ye çevirir; kartların ön yüzünde kullanılır.
"""
from kit import *
from props import _puffy, opts

NAVY, BLUE, SKY = "#25356e", "#2f7df0", "#6fc0ff"
WHITE, CREAM = "#ffffff", "#fff4dc"
RED, ORANGE, YELLOW = "#f0384f", "#ff8a2c", "#ffce2e"
GREEN, MINT, PURPLE, PINK = "#2fbf5b", "#3fdcb0", "#8a55f0", "#ff78b0"


def plate(poly, depth=0.12, bev=0.03, color=WHITE, y=0.0, mat="satin"):
    return shape(poly, depth, bev).move(0, y, 0).col(color).mat(mat)


def plus3(s=0.42, w=0.34, d=0.12, color=WHITE):
    """İki yuvarlak kutudan artı işareti."""
    return join([rbox(s, d, s * w, s * w * 0.32, 4, 0.08), rbox(s * w, d * 0.985, s, s * w * 0.32, 4, 0.08)]).col(color)


def bust(x=0.0, y=0.0, z=0.0, s=1.0, shirt=BLUE, skin="#ffc99a", hair="#6b3f2a", style="short"):
    parts = [lathe(profile([(0, 0), (0.30, 0.0, 0.05), (0.29, 0.13, 0.10), (0.11, 0.30, 0.08), (0, 0.30)], 6, 0.05), 28).scale(1, 0.72, 1).grad(shirt, lighten(shirt, 0.25)),
             sphere(0.21, 26, 18, 1.0, 0.94, 1.02).move(0, 0, 0.50).grad(darken(skin, 0.06), lighten(skin, 0.12))]
    for sx in (1, -1):
        parts.append(sphere(0.024, 12, 8, 1, 0.6, 1.35).move(0.075 * sx, -0.190, 0.505).col("#2a1a30").mat("gloss"))
        parts.append(sphere(0.034, 10, 6, 1, 0.4, 0.75).move(0.125 * sx, -0.170, 0.445).col("#ff9a8a"))
        parts.append(sphere(0.045, 10, 8, 0.5, 0.9, 1.1).move(0.208 * sx, 0.0, 0.49).col(darken(skin, 0.08)))
    parts.append(tube([(-0.050, -0.190, 0.435), (0, -0.202, 0.415), (0.050, -0.190, 0.435)], 0.011, 8, 5).col("#a03a3a"))
    if style == "short":
        parts.append(clay([sphere(0.215, 18, 12).move(0, 0.035, 0.545), sphere(0.10, 12, 8).move(-0.08, -0.13, 0.66), sphere(0.10, 12, 8).move(0.07, -0.13, 0.67), sphere(0.08, 12, 8).move(0.0, -0.06, 0.73)], 0.02, 3, target=900)
                     .modify(("DECIMATE", {"ratio": 0.99})))
        g = parts[-1]
        front = (g.v[:, 1] < -0.02) & (g.v[:, 2] < 0.60)
        g.v[front, 1] = np.maximum(g.v[front, 1], -0.02)
        g.grad(hair, lighten(hair, 0.18))
    elif style == "long":
        for sx in (1, -1):
            parts.append(tube([(0.17 * sx, 0.05, 0.62), (0.235 * sx, 0.04, 0.45), (0.215 * sx, 0.02, 0.27)], [0.07, 0.075, 0.045], 12, 5).grad(hair, lighten(hair, 0.18)))
        g = clay([sphere(0.225, 18, 12).move(0, 0.04, 0.545), sphere(0.11, 12, 8).move(0.0, -0.12, 0.67)], 0.02, 3, target=800)
        front = (g.v[:, 1] < -0.02) & (g.v[:, 2] < 0.60)
        g.v[front, 1] = np.maximum(g.v[front, 1], -0.02)
        parts.append(g.grad(hair, lighten(hair, 0.18)))
    elif style == "curl":
        parts.append(tube([(0.0, -0.05, 0.70), (0.04, -0.12, 0.77), (0.10, -0.09, 0.80), (0.08, -0.03, 0.77)], [0.035, 0.03, 0.022, 0.012], 10, 5).col(hair))
        for sx in (1, -1):
            parts.append(sphere(0.06, 12, 8).move(0.16 * sx, 0.05, 0.64).col(hair))
    elif style == "cap":
        parts.append(lathe(profile([(0.218, 0.0), (0.21, 0.10, 0.08), (0, 0.20)], 5, 0.04), 26).move(0, 0.01, 0.545).col(RED))
        parts.append(sphere(0.16, 18, 8, 1.0, 1.0, 0.16).move(0, -0.18, 0.565).col(darken(RED, 0.15)))
        parts.append(sphere(0.03, 10, 8).move(0, 0.01, 0.75).col(WHITE))
    g = join(parts)
    return g.scale(s).move(x, y, z)


def headset(r=0.215, color=PURPLE):
    p = [tube([(r * 1.08 * math.sin(math.radians(a)), 0.0, 0.50 + r * 1.16 * math.cos(math.radians(a))) for a in range(-90, 91, 15)], 0.026, 10, 3).col(color)]
    for s in (1, -1):
        p.append(cyl(0.085, 0.075, bev=0.025, seg=20).rot(0, 90 * s, 0).move(r * 0.92 * s, 0, 0.50).col(color))
        p.append(cyl(0.055, 0.03, bev=0.01, seg=18).rot(0, 90 * s, 0).move((r * 0.92 + 0.07) * s, 0, 0.50).col(YELLOW))
    p.append(tube([(-r * 1.1, -0.02, 0.45), (-r * 0.95, -0.15, 0.38), (-0.06, -0.225, 0.385)], 0.013, 8, 5).col(NAVY))
    p.append(sphere(0.03, 10, 8).move(-0.06, -0.225, 0.385).col(NAVY))
    return join(p)


def monitor(w=0.92, h=0.60, frame=NAVY, screen=SKY, z=0.62):
    return [plate(rrect2(w, h, 0.07), 0.10, 0.03, frame).move(0, 0, z),
            plate(rrect2(w - 0.10, h - 0.10, 0.04), 0.04, 0.012, screen, -0.045, "gloss").move(0, 0, z)]


def ic_computer_bridge():
    m = Model("ic_computer_bridge")
    p = []
    for s, c in ((1, SKY), (-1, "#8df0c0")):
        p += [g.scale(0.52).move(0.36 * s, 0, 0.42) for g in monitor(0.92, 0.62, NAVY, c, 0.0)]
        p.append(cyl(0.05, 0.10, bev=0.01, seg=14).move(0.36 * s, 0.02, 0.17).col("#8b97c0"))
        p.append(rbox(0.26, 0.18, 0.05, 0.02, 2).move(0.36 * s, 0.02, 0.16).col("#aab5da"))
    p.append(tube([(-0.42, 0, 0.62), (-0.2, 0, 0.82), (0, 0, 0.88), (0.2, 0, 0.82), (0.42, 0, 0.62)], 0.045, 12, 6).col(ORANGE))
    p.append(tube([(-0.40, 0, 0.635), (0.40, 0, 0.635)], 0.036, 10).col(YELLOW))
    for x, h in ((-0.2, 0.18), (0, 0.24), (0.2, 0.18)):
        p.append(tube([(x, 0, 0.635), (x, 0, 0.635 + h)], 0.018, 8, 1).col("#fff1c9"))
    m.node("Icon", p)
    return m


def ic_url():
    m = Model("ic_url")
    links = []
    for s, c in ((1, BLUE), (-1, ORANGE)):
        ln = []
        path = [(0.20 * math.cos(a) + (0.12 if math.cos(a) > 0 else -0.12), 0, 0.155 * math.sin(a)) for a in np.linspace(0, TAU, 24, endpoint=False)]
        g = tube(path, 0.055, 12, 1, closed=True, smooth=False).col(c).mat("gloss")
        ln.append(g.rot(14 * s, 0, 0).rot(0, -35, 0).move(0.17 * s, 0, 0.60 + 0.118 * s))
        links += ln
    bar = plate(rrect2(0.98, 0.24, 0.11), 0.12, 0.04, WHITE).move(0, 0, 0.16)
    t = text("www", 0.23, 0.04, 0.004, spacing=1.12).move(-0.08, -0.075, 0.165).col(BLUE)
    lock = sphere(0.04, 12, 8).move(0.37, -0.07, 0.16).col(GREEN)
    m.node("Icon", links + [bar, t, lock])
    return m


def ic_phishing():
    m = Model("ic_phishing")
    env = [plate(rrect2(0.74, 0.48, 0.05), 0.12, 0.035, CREAM).move(0, 0, 0.28)]
    env.append(tube([(-0.32, -0.065, 0.47), (0, -0.075, 0.25), (0.32, -0.065, 0.47)], 0.020, 8, 1, smooth=False).col("#e0b46c"))
    seal = cyl(0.085, 0.05, bev=0.02, seg=22).rot(90, 0, 0).move(0, -0.055, 0.26).col(RED).mat("gloss")
    hook = tube([(0.10, -0.02, 1.02), (0.10, -0.02, 0.74), (0.09, -0.05, 0.60), (-0.02, -0.10, 0.52), (-0.13, -0.08, 0.60), (-0.12, -0.06, 0.70)], [0.030, 0.030, 0.032, 0.034, 0.030, 0.012], 12, 7).col("#a9b6d6").mat("metal")
    barb = lathe([(0.032, 0), (0, 0.10)], 10).rot(0, 24, 0).move(-0.115, -0.065, 0.66).col("#a9b6d6").mat("metal")
    eye = torus(0.045, 0.017, 18, 8).rot(90, 0, 0).move(0.10, -0.02, 1.05).col("#a9b6d6").mat("metal")
    m.node("Icon", env + [seal, hook, barb, eye])
    return m


def ic_secure():
    m = Model("ic_secure")
    m.node("Icon", [plate(shield2(0.86, 0.98), 0.20, 0.06, "#1f9e4d").move(0, 0, 0.5), plate(shield2(0.70, 0.80), 0.10, 0.035, "#4fe07f", -0.085, "gloss").move(0, 0, 0.51),
                    plate(check2(0.56), 0.10, 0.03, WHITE, -0.15).move(0, 0, 0.50)])
    return m


def ic_worm():
    m = Model("ic_worm")
    apple = sphere(0.36, 30, 20, 1.05, 1.0, 0.96).move(0.06, 0.05, 0.38)

    def dent(p):
        r = np.linalg.norm(p[:, :2] - np.array([0.06, 0.05]), axis=1)
        p[:, 2] -= 0.13 * np.exp(-(r / 0.11) ** 2) * (p[:, 2] > 0.4)
        return p

    apple.deform(dent).grad("#d21f36", "#ff6b5a").mat("gloss")
    stem = tube([(0.06, 0.05, 0.62), (0.08, 0.05, 0.75), (0.13, 0.05, 0.82)], [0.024, 0.02, 0.026], 8, 4).col("#6b4326")
    leaf = sphere(0.10, 12, 8, 1.3, 0.62, 0.22).rot(0, -25, 0).move(0.23, 0.05, 0.80).col("#46c14c")
    hole = sphere(0.115, 18, 10, 1, 0.4, 1).move(-0.13, -0.27, 0.42).col("#5a1420")
    body = tube([(-0.13, -0.24, 0.42), (-0.20, -0.40, 0.42), (-0.30, -0.44, 0.52), (-0.31, -0.42, 0.66)], [0.078, 0.080, 0.084, 0.092], 16, 7).grad("#46b84a", "#b1f268", lo=0.35, hi=0.75)
    eyes = [sphere(0.040, 12, 10).move(-0.31 + 0.045 * s, -0.495, 0.70).col(WHITE).mat("gloss") for s in (1, -1)]
    pup = [sphere(0.020, 10, 8).move(-0.305 + 0.045 * s, -0.530, 0.70).col("#231836").mat("gloss") for s in (1, -1)]
    smile = tube([(-0.345, -0.505, 0.635), (-0.31, -0.515, 0.615), (-0.275, -0.505, 0.635)], 0.009, 6, 4).col("#2c6a2e")
    m.node("Icon", [apple, stem, leaf, hole, body, smile] + eyes + pup)
    return m


def ic_antivirus():
    m = Model("ic_antivirus")
    p = [plate(shield2(0.86, 0.98), 0.20, 0.06, "#1c56c9").move(0, 0, 0.5), plate(shield2(0.70, 0.80), 0.10, 0.035, "#58b6ff", -0.085, "gloss").move(0, 0, 0.51),
         plus3(0.44, 0.34, 0.13).move(0, -0.15, 0.53)]
    for x, z in ((-0.40, 0.90), (0.43, 0.86)):
        p.append(plate(star2(0.10, 0.035, 4, 90, 0.015), 0.05, 0.014, YELLOW, -0.05, "gloss").move(x, 0, z))
    m.node("Icon", p)
    return m


def ic_firewall():
    m = Model("ic_firewall")
    p = [rbox(1.0, 0.18, 0.60, 0.03, 2, 0.2).move(0, 0.05, 0.31).col("#f3d9bd")]
    for r in range(4):
        w = 0.31
        off = 0 if r % 2 else -w / 2
        for i in range(4):
            x0 = max(-0.49, -0.49 + off + i * (w + 0.02))
            x1 = min(0.49, -0.49 + off + i * (w + 0.02) + w)
            if x1 - x0 > 0.06:
                p.append(rbox(x1 - x0, 0.12, 0.125, 0.025, 2).move((x0 + x1) / 2, -0.03, 0.09 + r * 0.147).col(mix("#e2553a", "#ff8a58", ((i * 7 + r * 5) % 4) / 3)))
    for x, s, c in ((0.0, 1.0, 0), (-0.27, 0.66, 0), (0.28, 0.72, 0)):
        poly = [(-0.17, 0.0), (-0.20, 0.14), (-0.13, 0.30), (-0.10, 0.20), (-0.02, 0.50), (0.08, 0.32), (0.10, 0.22), (0.16, 0.28), (0.20, 0.12), (0.15, 0.0)]
        fl = [tuple(q[:2]) for q in catmull([(a * s, b * s, 0) for a, b in poly], 5, True)]
        p.append(plate(fl, 0.13, 0.045, "#ff7a1f").move(x, 0.02, 0.60))
        inn = [(a * 0.55, b * 0.55 + 0.02) for a, b in fl]
        p.append(plate(inn, 0.08, 0.025, "#ffd93f", -0.05).move(x, 0.0, 0.60))
    m.node("Icon", p)
    return m


def ic_software():
    m = Model("ic_software")
    p = [plate(rrect2(1.0, 0.80, 0.08), 0.13, 0.04, "#35357a").move(0, 0, 0.45), plate(rrect2(0.90, 0.54, 0.04), 0.04, 0.012, "#14143c", -0.058).move(0, 0, 0.36)]
    for i, c in enumerate((RED, YELLOW, GREEN)):
        p.append(sphere(0.036, 14, 8, 1, 0.5, 1).move(-0.40 + i * 0.10, -0.075, 0.745).col(c).mat("gloss"))
    p.append(tube([(-0.17, -0.10, 0.50), (-0.33, -0.10, 0.36), (-0.17, -0.10, 0.22)], 0.034, 10, 1, smooth=False).col(MINT))
    p.append(tube([(0.17, -0.10, 0.50), (0.33, -0.10, 0.36), (0.17, -0.10, 0.22)], 0.034, 10, 1, smooth=False).col(MINT))
    p.append(tube([(0.06, -0.10, 0.53), (-0.06, -0.10, 0.19)], 0.034, 10).col(YELLOW))
    m.node("Icon", p)
    return m


def gamepad(c1=PURPLE, c2="#b58cff", s=1.0):
    body = clay([sphere(0.24, 18, 12, 1, 0.55, 0.9).move(-0.30, 0, 0.0), sphere(0.24, 18, 12, 1, 0.55, 0.9).move(0.30, 0, 0.0), rbox(0.62, 0.23, 0.34, 0.10, 4, 0.08).move(0, 0, 0.06),
                 sphere(0.13, 14, 10, 0.9, 0.7, 1.4).move(-0.40, 0.0, -0.20), sphere(0.13, 14, 10, 0.9, 0.7, 1.4).move(0.40, 0.0, -0.20)], 0.028, 5, target=1700).grad(c1, c2)
    p = [body, plus3(0.21, 0.36, 0.08, NAVY).move(-0.29, -0.14, 0.05)]
    for dx, dz, c in ((0, 0.075, YELLOW), (0.075, 0, RED), (0, -0.075, GREEN), (-0.075, 0, SKY)):
        p.append(sphere(0.040, 12, 8, 1, 0.7, 1).move(0.29 + dx, -0.145, 0.05 + dz).col(c).mat("gloss"))
    for x in (-0.12, 0.12):
        p.append(cyl(0.062, 0.07, bev=0.02, seg=18).rot(90, 0, 0).move(x, -0.085, -0.10).col("#3a3570"))
    p.append(sphere(0.03, 10, 8, 1, 0.5, 1).move(0, -0.115, 0.12).col("#fff3b0").mat("emit"))
    return join(p).scale(s)


def ic_player():
    m = Model("ic_player")
    m.node("Icon", [bust(0, 0.06, 0.20, 1.12, ORANGE, "#ffc99a", "#5a3524", "short"), headset().scale(1.12).move(0, 0.06, 0.20), gamepad(BLUE, SKY, 0.62).move(0, -0.28, 0.22)])
    return m


def ic_equipment():
    m = Model("ic_equipment")
    p = [rbox(0.94, 0.44, 0.40, 0.06, 3, 0.15).move(0, 0, 0.24).grad("#d42f3f", "#ff5f5c"), rbox(0.98, 0.48, 0.17, 0.06, 3, 0.15).move(0, 0, 0.50).col("#ff7168"),
         tube([(-0.20, 0, 0.57), (-0.20, 0, 0.74), (-0.12, 0, 0.80), (0.12, 0, 0.80), (0.20, 0, 0.74), (0.20, 0, 0.57)], 0.036, 12, 4).col(NAVY)]
    for x in (-0.28, 0.28):
        p.append(rbox(0.11, 0.05, 0.17, 0.02, 2).move(x, -0.245, 0.44).col(YELLOW).mat("gloss"))
    p.append(plate(star2(0.10, 0.05, 5, 90, 0.015), 0.05, 0.015, WHITE, -0.235).move(0, 0, 0.24))
    wr = [tube([(0.36, 0.05, 0.55), (0.50, 0.05, 0.90)], 0.038, 10).col("#b9c4de").mat("metal"), torus(0.075, 0.034, 20, 8, TAU * 0.80).rot(90, 0, 0).rot(0, -100, 0).move(0.53, 0.05, 0.97).col("#b9c4de").mat("metal")]
    sd = [tube([(-0.36, 0.05, 0.55), (-0.40, 0.05, 0.80)], 0.022, 8).col("#b9c4de").mat("metal"), tube([(-0.40, 0.05, 0.80), (-0.445, 0.05, 1.03)], 0.050, 12).col(GREEN)]
    m.node("Icon", p + wr + sd)
    return m


def ic_screen():
    m = Model("ic_screen")
    p = monitor(1.02, 0.68, NAVY, "#4fb2ff", 0.62)
    p += [cyl(0.075, 0.20, bev=0.02, seg=16).move(0, 0.03, 0.10).col("#8b97c0"), rbox(0.46, 0.28, 0.07, 0.03, 3).move(0, 0.03, 0.04).col("#aab5da")]
    p.append(plate(round_poly([(-0.10, -0.13), (0.14, 0.0), (-0.10, 0.13)], 0.04), 0.05, 0.016, WHITE, -0.085).move(0, 0, 0.62))
    p.append(plate(rrect2(0.30, 0.045, 0.02), 0.02, 0.006, "#bfe6ff", -0.066).move(-0.24, 0, 0.85))
    m.node("Icon", p)
    return m


def ic_level():
    m = Model("ic_level")
    p = []
    cols = ["#3fc46a", "#ffce2e", "#ff8a2c", "#f0384f"]
    for i in range(4):
        h = 0.17 + 0.16 * i
        p.append(rbox(0.25, 0.36, h, 0.035, 3, 0.12).move(-0.39 + 0.255 * i, 0, h / 2).col(cols[i]))
    p.append(cyl(0.020, 0.42, bev=0.008, seg=10).move(0.33, 0, 0.62).col("#fff4dc"))
    p.append(plate(round_poly([(0, 0.0), (0.27, 0.10), (0.0, 0.20)], 0.02), 0.035, 0.010, BLUE).move(0.345, 0, 0.82))
    p.append(sphere(0.034, 10, 8).move(0.33, 0, 1.05).col(YELLOW).mat("gloss"))
    m.node("Icon", p)
    return m


def ic_score():
    m = Model("ic_score")
    import props
    t = props.trophy()
    m.node("Icon", [t.nodes[0]["geo"].scale(0.76).move(0, 0, 0)])
    return m


def ic_multiplayer():
    m = Model("ic_multiplayer")
    m.node("Icon", [bust(-0.33, 0.12, 0.10, 0.88, GREEN, "#f0b283", "#2d2030", "long"), bust(0.33, 0.12, 0.10, 0.88, PURPLE, "#8d5a3b", "#241812", "short"), bust(0, -0.12, 0.0, 1.08, ORANGE, "#ffd0a6", "#c7762e", "cap")])
    return m


def bubble(w=0.92, h=0.62, c=WHITE, z=0.58, tail=-0.22, y=0.0):
    poly = rrect2(w, h, 0.17, 8)
    g = plate(poly, 0.16, 0.055, c, y).move(0, 0, z)
    t = tube([(tail + 0.04, y, z - h / 2 + 0.06), (tail - 0.02, y, z - h / 2 - 0.06), (tail - 0.10, y, z - h / 2 - 0.15)], [0.085, 0.055, 0.012], 14, 4).col(c)
    return [g, t]


def ic_insult():
    """Çizgi roman usulü kötü söz balonu: sarmal, şimşek, ünlem."""
    m = Model("ic_insult")
    p = bubble(1.04, 0.66, "#e8334d")
    spiral = [(-0.31 + 0.115 * k * math.cos(k * 11.0), -0.115, 0.585 + 0.115 * k * math.sin(k * 11.0)) for k in np.linspace(0.08, 1.0, 26)]
    p.append(tube(spiral, 0.021, 10, 1, smooth=False).col(WHITE))
    p.append(plate(bolt2(0.40), 0.08, 0.018, YELLOW, -0.115).move(0.01, 0, 0.585))
    p.append(tube([(0.305, -0.115, 0.715), (0.300, -0.115, 0.575)], [0.044, 0.026], 12, 3).col(WHITE))
    p.append(sphere(0.036, 14, 10).move(0.298, -0.115, 0.475).col(WHITE))
    m.node("Icon", p)
    return m


def ic_threat():
    m = Model("ic_threat")
    tri = round_poly([(-0.52, -0.40), (0.52, -0.40), (0.0, 0.50)], 0.16, 7)
    inn = round_poly([(-0.36, -0.31), (0.36, -0.31), (0.0, 0.31)], 0.10, 7)
    m.node("Icon", [plate(tri, 0.18, 0.055, "#e0861a").move(0, 0, 0.45), plate(inn, 0.08, 0.025, "#ffd83d", -0.085, "gloss").move(0, 0, 0.45),
                    tube([(0, -0.15, 0.62), (0, -0.15, 0.42)], [0.058, 0.040], 14, 3).col("#3b2145"), sphere(0.050, 14, 10).move(0, -0.15, 0.27).col("#3b2145")])
    return m


def ic_glasses():
    m = Model("ic_glasses")
    p = []
    for s in (1, -1):
        p.append(torus(0.205, 0.042, 36, 12).rot(90, 0, 0).move(0.27 * s, -0.12, 0.45).col("#e8395a").mat("gloss"))
        p.append(cyl(0.19, 0.025, bev=0.008, seg=30).rot(90, 0, 0).move(0.27 * s, -0.105, 0.45).col("#bfe9ff").mat("gloss"))
        p.append(tube([(0.30 * s - 0.09, -0.142, 0.50), (0.30 * s - 0.02, -0.142, 0.57)], 0.014, 8).col(WHITE))
        p.append(tube([(0.47 * s, -0.11, 0.49), (0.51 * s, 0.05, 0.50), (0.51 * s, 0.36, 0.50), (0.50 * s, 0.47, 0.40)], 0.030, 10, 6).col("#c42745").mat("gloss"))
    p.append(tube([(-0.075, -0.12, 0.49), (0, -0.14, 0.525), (0.075, -0.12, 0.49)], 0.034, 10, 5).col("#e8395a").mat("gloss"))
    m.node("Icon", p)
    return m


def ic_headphones():
    m = Model("ic_headphones")
    p = [tube([(0.36 * math.sin(math.radians(a)), 0, 0.52 + 0.40 * math.cos(math.radians(a))) for a in range(-90, 91, 15)], 0.060, 14, 3).col(BLUE),
         tube([(0.31 * math.sin(math.radians(a)), 0, 0.52 + 0.345 * math.cos(math.radians(a))) for a in range(-55, 56, 11)], 0.046, 12, 3).col("#bfe0ff")]
    for s in (1, -1):
        p.append(cyl(0.205, 0.12, 0.185, 0.045, 28).rot(0, 90 * s, 0).move(0.34 * s, 0, 0.36).col(BLUE))
        p.append(cyl(0.185, 0.10, 0.175, 0.045, 26).rot(0, -90 * s, 0).move(0.355 * s, 0, 0.36).col("#33406f"))
        p.append(cyl(0.115, 0.03, bev=0.012, seg=24).rot(0, 90 * s, 0).move(0.455 * s, 0, 0.36).col(YELLOW).mat("gloss"))
    m.node("Icon", p)
    return m


def ic_keyboard():
    m = Model("ic_keyboard")
    p = [rbox(1.10, 0.52, 0.10, 0.045, 3, 0.2).col("#3b4478")]
    cols = [WHITE, WHITE, WHITE, WHITE, SKY]
    for r in range(3):
        for i in range(8):
            c = RED if (r, i) == (0, 0) else (YELLOW if (r, i) == (2, 7) else cols[(i * 3 + r) % 5])
            p.append(rbox(0.105, 0.105, 0.075, 0.022, 2).move(-0.44 + i * 0.126, 0.155 - r * 0.126, 0.075).col(c))
    p.append(rbox(0.50, 0.085, 0.075, 0.022, 2).move(0, -0.205, 0.075).col(MINT))
    p.append(rbox(0.105, 0.085, 0.075, 0.022, 2).move(-0.44, -0.205, 0.075).col(ORANGE))
    p.append(rbox(0.105, 0.085, 0.075, 0.022, 2).move(0.44, -0.205, 0.075).col(PURPLE))
    m.node("Icon", [join(p).rot(42, 0, 0).move(0, 0, 0.45)])
    return m


def ic_mouse():
    m = Model("ic_mouse")

    def body_fn(p):
        k = 1.0 + 0.10 * p[:, 2] / 0.45
        p[:, 0] /= k
        return p

    body = sphere(0.45, 36, 24, 0.70, 0.46, 1.0).deform(body_fn).move(0, 0, 0.48).grad("#d3dcf2", "#ffffff").mat("gloss")

    def on_skin(x, z, lift=0.004):
        q = 1 - (x / 0.315) ** 2 - ((z - 0.48) / 0.45) ** 2
        return (x, -0.207 * math.sqrt(max(0.0, q)) - lift, z)

    seam = tube([on_skin(x, 0.60 + 0.35 * x * x) for x in np.linspace(-0.285, 0.285, 13)], 0.013, 8, 1, smooth=False).col("#7d8bb8")
    split = tube([on_skin(0, z) for z in np.linspace(0.605, 0.915, 9)], 0.013, 8, 1, smooth=False).col("#7d8bb8")
    wheel = cyl(0.070, 0.065, bev=0.022, seg=22).rot(0, 90, 0).move(-0.0325, -0.185, 0.745).col(ORANGE).mat("gloss")
    hole = sphere(0.075, 20, 12, 0.62, 0.30, 1.25).move(0, -0.170, 0.745).col(NAVY)
    cable = tube([(0, 0.0, 0.90), (0.01, 0.0, 1.00), (0.10, 0.0, 1.10), (0.24, 0.02, 1.07), (0.34, 0.03, 1.14)], 0.026, 10, 7).col(NAVY)
    led = plate(star2(0.055, 0.026, 5, 90, 0.008), 0.03, 0.008, "#5fc8ff", -0.205).move(0, 0, 0.34)
    m.node("Icon", [join([body, seam, split, wheel, hole, cable, led]).rot(0, 12, 0, (0, 0, 0.5))])
    return m


def ic_virus():
    m = Model("ic_virus")
    import characters
    v = characters.virus_chase()
    m.node("Icon", [join([n["geo"] for n in v.nodes]).scale(0.92).move(0, 0, 0.04)])
    return m


def ic_wifi():
    m = Model("ic_wifi")
    p = [sphere(0.105, 22, 14).move(0, 0, 0.16).col(BLUE).mat("gloss")]
    for r, c in ((0.27, "#2f7df0"), (0.46, "#4aa0ff"), (0.65, "#7cc6ff")):
        p.append(plate(arcband2(r, 0.125, 45, 135, 18), 0.17, 0.055, c, 0, "gloss").move(0, 0, 0.16))
    m.node("Icon", p)
    return m


def ic_network():
    m = Model("ic_network")
    pts = [((0, 0, 0.50), 0.17, BLUE), ((-0.38, 0, 0.80), 0.11, GREEN), ((0.40, 0, 0.76), 0.12, ORANGE), ((-0.40, 0, 0.20), 0.12, PINK), ((0.36, 0, 0.18), 0.11, PURPLE), ((0.02, 0, 1.0), 0.085, YELLOW)]
    p = []
    for (c, r, col) in pts[1:]:
        p.append(tube([pts[0][0], c], 0.034, 10).col("#aab5da"))
    p.append(tube([pts[1][0], pts[5][0]], 0.024, 8).col("#c6cfea"))
    p.append(tube([pts[2][0], pts[5][0]], 0.024, 8).col("#c6cfea"))
    p.append(tube([pts[3][0], pts[4][0]], 0.024, 8).col("#c6cfea"))
    for (c, r, col) in pts:
        p.append(sphere(r, 24, 16).move(*c).grad(darken(col, 0.1), lighten(col, 0.25)).mat("gloss"))
    m.node("Icon", p)
    return m


def globe(r=0.36, ocean="#2f8df5"):
    g = sphere(r, 40, 26)

    def paint(p, n):
        v = noise.noise(Vector(p) * (2.2 / r * 0.36) * 2.6 + Vector((4.2, 1.1, 7.7)))
        return mix("#35b85a", "#8fe36a", np.clip(v * 2, 0, 1)) if v > 0.06 else mix(ocean, "#6fc6ff", np.clip(p[2] / r * 0.5 + 0.5, 0, 1))

    return g.paint(paint).mat("gloss")


def ic_browser():
    m = Model("ic_browser")
    p = [plate(rrect2(1.02, 0.82, 0.08), 0.13, 0.04, "#ff8a2c").move(0, 0, 0.46), plate(rrect2(0.92, 0.57, 0.04), 0.04, 0.012, "#eaf6ff", -0.058).move(0, 0, 0.375)]
    p.append(plate(rrect2(0.60, 0.085, 0.04), 0.03, 0.010, WHITE, -0.065).move(0.14, 0, 0.765))
    for i, c in enumerate((RED, YELLOW, GREEN)):
        p.append(sphere(0.032, 12, 8, 1, 0.5, 1).move(-0.43 + i * 0.085, -0.070, 0.765).col(c).mat("gloss"))
    p.append(globe(0.21).move(-0.0, -0.13, 0.375))
    p.append(torus(0.275, 0.022, 36, 8).rot(24, 18, 0).move(0, -0.13, 0.375).col(PURPLE))
    m.node("Icon", p)
    return m


def ic_like():
    m = Model("ic_like")
    hand = clay([rbox(0.42, 0.24, 0.46, 0.10, 4, 0.08).move(0.12, 0, 0.36),
                 tube([(0.02, 0, 0.52), (0.04, 0, 0.68), (0.13, 0, 0.90)], [0.115, 0.100, 0.085], 14, 5)]
                + [tube([(0.12, -0.02, 0.51 - i * 0.115), (0.36, -0.02, 0.51 - i * 0.115)], 0.070, 12) for i in range(4)], 0.020, 3, target=2200).grad("#ffb27a", "#ffd9ab")
    cuff = rbox(0.17, 0.34, 0.52, 0.055, 3, 0.12).move(-0.20, 0, 0.35).col(BLUE)
    cuff2 = rbox(0.06, 0.36, 0.54, 0.028, 2, 0.14).move(-0.115, 0, 0.35).col(WHITE)
    btn = sphere(0.032, 12, 8, 1, 0.5, 1).move(-0.22, -0.175, 0.20).col(YELLOW).mat("gloss")
    m.node("Icon", [hand, cuff, cuff2, btn])
    return m


def ic_profile():
    m = Model("ic_profile")
    p = [plate(rrect2(1.0, 0.70, 0.08), 0.12, 0.04, "#17b8a6").move(0, 0, 0.42), plate(rrect2(0.90, 0.60, 0.05), 0.04, 0.012, WHITE, -0.055).move(0, 0, 0.42),
         plate(rrect2(0.34, 0.44, 0.05), 0.03, 0.010, "#bfe9ff", -0.075).move(-0.24, 0, 0.42)]
    p.append(bust(-0.24, -0.10, 0.235, 0.50, ORANGE, "#ffc99a", "#6b3f2a", "short"))
    for z, w, c in ((0.55, 0.34, NAVY), (0.44, 0.34, "#a9b6d6"), (0.34, 0.24, "#a9b6d6")):
        p.append(plate(rrect2(w, 0.052, 0.025), 0.03, 0.009, c, -0.080).move(0.05 + w / 2, 0, z))
    p.append(rbox(0.20, 0.10, 0.09, 0.03, 2).move(0, 0, 0.79).col("#8b97c0"))
    m.node("Icon", p)
    return m


def ic_clock():
    m = Model("ic_clock")
    p = [cyl(0.36, 0.22, bev=0.06, seg=40).rot(90, 0, 0).move(0, 0.11, 0.46).col(RED), cyl(0.29, 0.04, bev=0.012, seg=36).rot(90, 0, 0).move(0, -0.09, 0.46).col("#fffaf0")]
    for i in range(12):
        a = TAU * i / 12
        p.append(sphere(0.020 if i % 3 else 0.030, 10, 6, 1, 0.5, 1).move(0.235 * math.sin(a), -0.135, 0.46 + 0.235 * math.cos(a)).col(NAVY))
    p += [tube([(0, -0.145, 0.46), (0, -0.145, 0.63)], 0.022, 8).col(NAVY), tube([(0, -0.150, 0.46), (0.11, -0.150, 0.51)], 0.026, 8).col(NAVY), sphere(0.035, 12, 8).move(0, -0.150, 0.46).col(YELLOW).mat("gloss")]
    for s in (1, -1):
        p.append(sphere(0.135, 20, 12, 1, 0.85, 0.72).rot(0, 32 * s, 0).move(0.235 * s, 0, 0.83).col(YELLOW).mat("gloss"))
        p.append(tube([(0.20 * s, 0.02, 0.18), (0.29 * s, 0.02, 0.05)], 0.036, 10).col("#8b1c30"))
    p.append(tube([(-0.07, 0, 0.84), (-0.06, 0, 0.93), (0.06, 0, 0.93), (0.07, 0, 0.84)], 0.026, 10, 4).col("#8b1c30"))
    m.node("Icon", p)
    return m


def ic_internet():
    m = Model("ic_internet")
    p = [globe(0.37).move(0, 0, 0.50), torus(0.50, 0.030, 48, 10).rot(68, 0, 0).rot(0, 24, 0).move(0, 0, 0.50).col(YELLOW).mat("gloss")]
    for a, c in ((-60, RED), (75, MINT), (200, PINK)):
        ra = math.radians(a)
        q = np.array([0.50 * math.cos(ra), 0.50 * math.sin(ra), 0.0])
        q = np.array(Matrix.Rotation(math.radians(24), 3, "Y") @ Matrix.Rotation(math.radians(68), 3, "X") @ Vector(q))
        p.append(sphere(0.070, 18, 12).move(*q).move(0, 0, 0.50).col(c).mat("gloss"))
    m.node("Icon", p)
    return m


def ic_activity():
    m = Model("ic_activity")
    r = 0.44
    ball = sphere(r, 40, 28).move(0, 0, 0.47).grad("#e8661a", "#ffa04a")
    p = [ball]
    for rot in ((90, 0, 0), (0, 90, 0), (0, 0, 0)):
        p.append(torus(r + 0.002, 0.015, 48, 6).rot(*rot).rot(16, 22, 0).move(0, 0, 0.47).col("#5a2412"))
    for s in (1, -1):
        p.append(torus(r * 0.82, 0.015, 44, 6).rot(0, 90, 0).move(r * 0.575 * s, 0, 0).rot(16, 22, 0).move(0, 0, 0.47).col("#5a2412"))
    p.append(sphere(0.07, 14, 8, 1.4, 0.5, 0.7).rot(0, 25, 0).move(-0.18, -0.335, 0.70).col("#ffc58c"))
    m.node("Icon", p)
    return m


def ic_reminder():
    m = Model("ic_reminder")
    bell = lathe(profile([(0, 0.20), (0.36, 0.17, 0.04), (0.38, 0.235, 0.04), (0.27, 0.40, 0.12), (0.225, 0.68, 0.14), (0.08, 0.86, 0.08), (0, 0.87)], 7, 0.05), 38).grad("#ff9d12", "#ffe256").mat("gloss")
    clap = sphere(0.085, 18, 12).move(0, 0, 0.15).col("#c96a12")
    loop = torus(0.07, 0.028, 22, 10).rot(90, 0, 0).move(0, 0, 0.92).col("#c96a12")
    badge = [sphere(0.135, 22, 14, 1, 0.6, 1).move(0.28, -0.20, 0.72).col(RED).mat("gloss"), text("1", 0.20, 0.04, 0.010).move(0.275, -0.295, 0.725).col(WHITE)]
    arcs = [plate(arcband2(0.47, 0.045, a0, a1, 10), 0.06, 0.018, SKY).move(0, 0, 0.42) for a0, a1 in ((160, 200), (-20, 20))]
    m.node("Icon", [join([bell, clap, loop]).rot(0, 9, 0, (0, 0, 0.9))] + badge + arcs)
    return m


def ic_phone():
    m = Model("ic_phone")
    p = [plate(rrect2(0.58, 1.04, 0.11), 0.11, 0.035, NAVY).move(0, 0, 0.54), plate(rrect2(0.50, 0.92, 0.07), 0.03, 0.010, "#58b8ff", -0.05, "gloss").move(0, 0, 0.54),
         plate(rrect2(0.15, 0.030, 0.014), 0.02, 0.006, NAVY, -0.068).move(0, 0, 0.965)]
    cols = [RED, YELLOW, GREEN, PURPLE, ORANGE, PINK, WHITE, MINT, "#ff9ac8"]
    for r in range(3):
        for i in range(3):
            p.append(plate(rrect2(0.115, 0.115, 0.032), 0.04, 0.014, cols[r * 3 + i], -0.070).move(-0.145 + i * 0.145, 0, 0.80 - r * 0.155))
    p.append(plate(rrect2(0.42, 0.13, 0.05), 0.03, 0.010, "#dff2ff", -0.066).move(0, 0, 0.20))
    for i, c in enumerate((GREEN, BLUE)):
        p.append(plate(rrect2(0.095, 0.095, 0.03), 0.03, 0.010, c, -0.085).move(-0.10 + 0.2 * i, 0, 0.20))
    m.node("Icon", p)
    return m


def ic_signature():
    m = Model("ic_signature")
    p = [plate(rrect2(0.76, 0.96, 0.05), 0.07, 0.022, "#fffdf5").move(-0.05, 0.05, 0.49)]
    for z, w in ((0.82, 0.50), (0.72, 0.56), (0.62, 0.44)):
        p.append(plate(rrect2(w, 0.036, 0.016), 0.02, 0.006, "#c3cce4", 0.008).move(-0.33 + w / 2, 0, z))
    p.append(tube([(-0.32, 0.0, 0.28), (-0.24, 0.0, 0.42), (-0.17, 0.0, 0.26), (-0.09, 0.0, 0.38), (-0.02, 0.0, 0.24), (0.07, 0.0, 0.33), (0.17, 0.0, 0.29)], 0.017, 8, 7).col(BLUE))
    p.append(plate(rrect2(0.56, 0.018, 0.008), 0.02, 0.005, "#9aa7c8", 0.008).move(-0.05, 0, 0.18))
    pen = [tube([(0, 0, 0.10), (0, 0, 0.62)], 0.050, 14, 1, cap=True).col(RED), lathe([(0.0, -0.02), (0.045, 0.10), (0.05, 0.10)], 14).col("#ffd98f"), cyl(0.054, 0.07, bev=0.012, seg=16).move(0, 0, 0.55).col(YELLOW).mat("gloss"), sphere(0.012, 8, 6).move(0, 0, -0.015).col(BLUE)]
    p.append(join(pen).rot(18, 38, 0).move(0.18, -0.045, 0.30))
    m.node("Icon", p)
    return m


def ic_photo():
    m = Model("ic_photo")
    p = [plate(rrect2(1.0, 0.84, 0.05), 0.12, 0.035, "#d9914a").move(0, 0, 0.45), plate(rrect2(0.84, 0.68, 0.03), 0.03, 0.010, "#8ad6ff", -0.052).move(0, 0, 0.45)]
    p.append(plate(round_poly([(-0.42, -0.34), (0.16, -0.34), (-0.13, 0.12)], [0.0, 0.0, 0.06]), 0.04, 0.012, "#3aa85c", -0.070).move(0, 0, 0.45))
    p.append(plate(round_poly([(-0.10, -0.34), (0.42, -0.34), (0.42, -0.10), (0.20, 0.02)], [0, 0, 0, 0.06]), 0.04, 0.012, "#7ad06a", -0.085).move(0, 0, 0.45))
    p.append(sphere(0.095, 20, 12, 1, 0.5, 1).move(0.21, -0.075, 0.64).col(YELLOW).mat("gloss"))
    for x, z, r in ((-0.24, 0.69, 0.06), (-0.16, 0.70, 0.075), (-0.07, 0.685, 0.055)):
        p.append(sphere(r, 14, 10, 1, 0.45, 0.8).move(x, -0.075, z).col(WHITE))
    m.node("Icon", p)
    return m


def ic_character():
    m = Model("ic_character")
    m.node("Icon", [bust(0, 0, 0.05, 1.32, PURPLE, "#ffcfa3", "#e08a2e", "long")])
    return m


def _cube(ch, c, x, z, rot, s=0.44):
    b = rbox(s, s, s, 0.06, 4, 0.12).grad(darken(c, 0.12), lighten(c, 0.12))
    f = plate(rrect2(s * 0.76, s * 0.76, 0.05), 0.03, 0.010, WHITE, -s / 2 - 0.004)
    t = text(ch, s * 0.86, 0.045, 0.004).move(0, -s / 2 - 0.030, 0.0).col(c)
    return join([b, f, t]).rot(0, rot, 0).move(x, 0, z)


def ic_number():
    m = Model("ic_number")
    m.node("Icon", [_cube("1", RED, -0.26, 0.23, 0), _cube("2", BLUE, 0.25, 0.23, 0), _cube("3", GREEN, 0.0, 0.69, -6)])
    return m


def ic_symbol():
    m = Model("ic_symbol")
    m.node("Icon", [_cube("#", PURPLE, -0.26, 0.23, 0), _cube("&", ORANGE, 0.25, 0.23, 0), _cube("?", PINK, 0.0, 0.69, 7)])
    return m


def ic_password():
    m = Model("ic_password")
    p = [tube([(-0.20, 0.0, 0.50), (-0.20, 0.0, 0.76), (-0.11, 0, 0.90), (0.11, 0, 0.90), (0.20, 0, 0.76), (0.20, 0, 0.50)], 0.056, 14, 6).col("#c3cce4").mat("metal"),
         rbox(0.68, 0.28, 0.52, 0.09, 4, 0.12).move(0, 0, 0.34).grad("#ff9d12", "#ffd94a"),
         cyl(0.078, 0.05, bev=0.015, seg=22).rot(90, 0, 0).move(0, -0.125, 0.44).col("#5a3410"), plate(round_poly([(-0.028, 0.0), (0.028, 0.0), (0.045, -0.15), (-0.045, -0.15)], 0.015), 0.05, 0.012, "#5a3410", -0.150).move(0, 0, 0.42)]
    bar = plate(rrect2(0.86, 0.20, 0.09), 0.10, 0.035, WHITE, -0.22).move(0, 0, 0.09)
    stars = [plate(star2(0.066, 0.030, 6, 90, 0.010), 0.04, 0.012, NAVY, -0.285).move(-0.27 + 0.18 * i, 0, 0.09) for i in range(4)]
    m.node("Icon", p + [bar] + stars)
    return m


def ic_child():
    m = Model("ic_child")
    m.node("Icon", [bust(0, 0, 0.02, 1.38, "#ffce2e", "#ffd3ab", "#b8632a", "curl")])
    return m


def ic_tree():
    m = Model("ic_tree")
    import props
    t = props.tree_apple()
    m.node("Icon", [t.nodes[0]["geo"].scale(0.34)])
    return m


def ic_parent():
    m = Model("ic_parent")
    m.node("Icon", [bust(-0.24, 0.08, 0.10, 1.12, BLUE, "#f3b98c", "#4a2f22", "short"), bust(0.27, 0.05, 0.04, 1.02, RED, "#ffd0a6", "#7a4526", "long"), bust(0.02, -0.24, 0.0, 0.68, YELLOW, "#ffd3ab", "#b8632a", "curl")])
    return m


ICON_IDS = ["computer-bridge", "url", "phishing", "secure", "worm", "antivirus", "firewall", "software", "player", "equipment", "screen", "level", "score",
            "multiplayer", "insult", "threat", "glasses", "headphones", "keyboard", "mouse", "virus", "wifi", "network", "browser", "like", "profile", "clock",
            "internet", "activity", "reminder", "phone", "signature", "photo", "character", "number", "symbol", "password", "child", "tree", "parent"]

# Oyunda gerçek 3B nesne olarak da kullanılanlar (bardak oyunu).
# Bunlar yalnız kart resimlerinde kullanılır; oyuna model olarak girmez.
ALL = []

# Mobil sürümün ek simgeleri
import icons_more  # noqa: E402
from icons_more import *  # noqa: E402,F401,F403

ICON_IDS += icons_more.IDS
