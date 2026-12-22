"""Arayüz simgeleri: hepsi 3B modellenip saydam zeminli PNG olarak işlenir."""
from kit import *
from icons import BLUE, CREAM, GREEN, MINT, NAVY, ORANGE, PINK, PURPLE, RED, SKY, WHITE, YELLOW, bubble, gamepad, globe, headset, monitor, plate, plus3
from props import _puffy
import worlds

GLYPH = "#ffffff"


def soft(geos, color=GLYPH, voxel=0.017, smooth=7, target=5200):
    """Parçaları tek hamurda birleştirip köşelerini yumuşatır."""
    return clay(geos, voxel, smooth, target=target).col(color)


def glyph(*polys, depth=0.26, color=GLYPH, bev=0.0):
    """Beyaz, kalın oyuncak simge."""
    return [soft([shape(p, depth, 0.004, 1) for p in polys], color)]


def ring_arrow(r=0.34, w=0.13, a0=60, a1=350):
    pts = [(r * math.cos(math.radians(a)), 0, r * math.sin(math.radians(a))) for a in np.linspace(a0, a1, 26)]
    ang = math.radians(a0)
    tip = np.array([r * math.cos(ang), r * math.sin(ang)])
    d = np.array([math.sin(ang), -math.cos(ang)])
    n = np.array([-d[1], d[0]])
    head = [tuple(tip + d * 0.25), tuple(tip - d * 0.04 + n * 0.21), tuple(tip - d * 0.04 - n * 0.21)]
    return [soft([tube(pts, w * 0.62, 14, 1, flat_y=1.05), shape(head, 0.22, 0.004, 1)])]


def jigsaw(size=0.62, sides=(1, 1, -1, 1)):
    """Klasik yapboz parçası; kenar sırası: alt, sağ, üst, sol (+1 çıkıntı, -1 girinti)."""
    base = [(0, 0), (0.20, -0.012), (0.34, -0.010), (0.415, 0.010), (0.430, 0.055), (0.400, 0.105), (0.378, 0.165), (0.400, 0.230), (0.455, 0.268), (0.5, 0.275),
            (0.545, 0.268), (0.600, 0.230), (0.622, 0.165), (0.600, 0.105), (0.570, 0.055), (0.585, 0.010), (0.66, -0.010), (0.80, -0.012), (1, 0)]
    out = []
    corners = [(-.5, -.5), (.5, -.5), (.5, .5), (-.5, .5)]
    for k in range(4):
        a, b = np.array(corners[k]), np.array(corners[(k + 1) % 4])
        u = b - a
        n = np.array([u[1], -u[0]]) * sides[k]
        pts = [a + u * x + n * y for x, y in base]
        cur = catmull([(p[0], p[1], 0) for p in pts], 4)
        out += [(p[0] * size, p[1] * size) for p in cur[:-1]]
    return out


def _speaker():
    return glyph([(-0.40, -0.13), (-0.24, -0.13), (0.02, -0.33), (0.02, 0.33), (-0.24, 0.13), (-0.40, 0.13)])


def build(name):
    m = Model("ui_" + name)
    yaw, pitch, margin = 16, 11, 0.92
    p = []
    if name == "pause":
        p = [rbox(0.21, 0.24, 0.62, 0.09, 5, 0.08).move(0.17 * s, 0, 0).col(GLYPH) for s in (1, -1)]
    elif name == "play":
        p = glyph(round_poly([(-0.26, -0.36), (0.38, 0.0), (-0.26, 0.36)], 0.10, 8))
    elif name == "restart":
        p = ring_arrow()
    elif name == "home":
        p = glyph(round_poly([(-0.44, 0.02), (0, 0.44), (0.44, 0.02), (0.30, 0.02), (0.30, -0.36), (0.10, -0.36), (0.10, -0.10), (-0.10, -0.10), (-0.10, -0.36), (-0.30, -0.36), (-0.30, 0.02)], 0.04, 5), bev=0.045)
    elif name == "gear":
        pts = []
        for i in range(8):
            for da, r in ((-15, 0.30), (-9.5, 0.43), (9.5, 0.43), (15, 0.30)):
                a = math.radians(45 * i + da)
                pts.append((r * math.cos(a), r * math.sin(a)))
        p = [soft([shape([pts, list(reversed(circle2(0.135, 28)))], 0.24, 0.004, 1)])]
    elif name == "close":
        p = [join([rbox(0.74, 0.22, 0.19, 0.08, 5, 0.08), rbox(0.19, 0.216, 0.74, 0.08, 5, 0.08)]).rot(0, 45, 0).col(GLYPH)]
    elif name == "check":
        p = [tube([(-0.32, 0, 0.0), (-0.09, 0, -0.23), (0.34, 0, 0.27)], 0.095, 16, 1, smooth=False)]
        p = [soft(p + [sphere(0.095, 16, 12).move(x, 0, z) for x, z in ((-0.32, 0.0), (-0.09, -0.23), (0.34, 0.27))])]
    elif name in ("left", "right"):
        s = 1 if name == "right" else -1
        p = [tube([(-0.13 * s, 0, 0.30), (0.17 * s, 0, 0.0), (-0.13 * s, 0, -0.30)], 0.105, 16, 1, smooth=False)]
        p = [soft(p + [sphere(0.105, 16, 12).move(x * s, 0, z) for x, z in ((-0.13, 0.30), (0.17, 0.0), (-0.13, -0.30))])]
    elif name == "speaker":
        p = _speaker()
        for r in (0.20, 0.36):
            p.append(tube([(0.10 + r * math.cos(a), 0, r * math.sin(a)) for a in np.linspace(-0.85, 0.85, 12)], 0.050, 12, 1).col(GLYPH))
    elif name == "speaker_off":
        p = _speaker()
        for s in (1, -1):
            p.append(tube([(0.15, 0, -0.14 * s), (0.43, 0, 0.14 * s)], 0.050, 12, 1).col(GLYPH))
    elif name == "music":
        p = [sphere(0.15, 18, 14, 1.15, 0.8, 0.88).rot(0, -18, 0).move(x, 0, z).col(GLYPH) for x, z in ((-0.22, -0.28), (0.24, -0.20))]
        p += [tube([(-0.08, 0, -0.26), (-0.08, 0, 0.30)], 0.045, 12, 2).col(GLYPH), tube([(0.38, 0, -0.18), (0.38, 0, 0.38)], 0.045, 12, 2).col(GLYPH), tube([(-0.08, 0, 0.28), (0.38, 0, 0.36)], 0.075, 12, 2).col(GLYPH)]
    elif name == "plus":
        p = [join([rbox(0.74, 0.24, 0.22, 0.09, 5, 0.08), rbox(0.22, 0.236, 0.74, 0.09, 5, 0.08)]).col(GLYPH)]
    elif name == "question":
        p = [text("?", 1.15, 0.24, 0.022, 3).col(GLYPH)]
    elif name == "door":
        p = [shape([round_poly([(-0.36, -0.42), (0.16, -0.42), (0.16, 0.42), (-0.36, 0.42)], 0.07), list(reversed(round_poly([(-0.25, -0.32), (0.05, -0.32), (0.05, 0.32), (-0.25, 0.32)], 0.03)))], 0.22, 0.03, 3).col(GLYPH)]
        p += [tube([(-0.08, -0.06, 0), (0.30, -0.06, 0)], 0.060, 12, 1).col(GLYPH)] + [x.move(0.0, -0.06, 0) for x in glyph([(0.24, 0.19), (0.24, -0.19), (0.48, 0.0)], depth=0.20, bev=0.045)]
    elif name == "screen":
        for sx in (1, -1):
            for sz in (1, -1):
                p.append(tube([(0.36 * sx, 0, 0.13 * sz), (0.36 * sx, 0, 0.30 * sz), (0.15 * sx, 0, 0.30 * sz)], 0.062, 12, 1, smooth=False).col(GLYPH))
                p.append(sphere(0.062, 12, 10).move(0.36 * sx, 0, 0.30 * sz).col(GLYPH))
    elif name == "trash":
        p = [lathe(profile([(0, -0.36), (0.23, -0.36, 0.06), (0.29, 0.18, 0.02), (0, 0.20)], 4), 30).col(GLYPH), rbox(0.72, 0.60, 0.10, 0.045, 4, 0.1).move(0, 0, 0.27).col(GLYPH), tube([(-0.12, 0, 0.31), (-0.10, 0, 0.42), (0.10, 0, 0.42), (0.12, 0, 0.31)], 0.040, 10, 4).col(GLYPH)]
        p += [tube([(x, -0.285 + abs(x) * 0.25, -0.24), (x * 1.15, -0.300 + abs(x) * 0.25, 0.08)], 0.022, 8, 1).col("#c9d2ee") for x in (-0.13, 0, 0.13)]
    elif name == "wrench":
        p = [tube([(-0.26, 0, -0.26), (0.14, 0, 0.14)], 0.095, 14, 1).col(GLYPH), sphere(0.12, 16, 12).move(-0.27, 0, -0.27).col(GLYPH), torus(0.17, 0.085, 26, 12, math.radians(250)).rot(90, 0, 0).rot(0, -80, 0).move(0.24, 0, 0.24).col(GLYPH)]
        p = [soft(p)]
    elif name == "picture":
        p = [shape([rrect2(0.92, 0.72, 0.10), list(reversed(rrect2(0.72, 0.52, 0.05)))], 0.18, 0.04, 3).col(GLYPH), plate(rrect2(0.74, 0.54, 0.05), 0.05, 0.01, "#8fd8ff", 0.03), sphere(0.085, 16, 8, 1, 0.5, 1).move(0.18, -0.02, 0.12).col(YELLOW).mat("gloss")]
        p += [plate(round_poly([(-0.34, -0.24), (-0.10, 0.10), (0.06, -0.06), (0.14, 0.02), (0.34, -0.24)], 0.03), 0.08, 0.02, GREEN, -0.01)]
    elif name == "pencil":
        p = [join([tube([(0, 0, -0.20), (0, 0, 0.30)], 0.12, 6, 1, cap=True, smooth=False).col(YELLOW), lathe([(0.12, -0.20), (0.035, -0.40)], 6).flip().col("#ffe0b0"), lathe([(0.035, -0.40), (0, -0.47)], 6).flip().col(NAVY), cyl(0.122, 0.08, bev=0.01, seg=18).move(0, 0, 0.30).col("#c3cce4").mat("metal"), cyl(0.115, 0.13, bev=0.04, seg=18).move(0, 0, 0.38).col(PINK)]).rot(0, 38, 0)]
    elif name == "clock":
        p = [cyl(0.40, 0.22, bev=0.07, seg=44).rot(90, 0, 0).move(0, 0.11, 0).col(ORANGE), cyl(0.31, 0.04, bev=0.012, seg=40).rot(90, 0, 0).move(0, -0.095, 0).col("#fffaf0"), cyl(0.085, 0.12, bev=0.03, seg=20).move(0, 0, 0.38).col(YELLOW)]
        for i in range(12):
            a = TAU * i / 12
            p.append(sphere(0.022 if i % 3 else 0.034, 10, 6, 1, 0.5, 1).move(0.25 * math.sin(a), -0.140, 0.25 * math.cos(a)).col(NAVY))
        p += [tube([(0, -0.15, 0), (0, -0.15, 0.19)], 0.028, 8).col(RED), tube([(0, -0.155, 0), (0.12, -0.155, 0.06)], 0.030, 8).col(NAVY), sphere(0.045, 12, 8).move(0, -0.155, 0).col(NAVY).mat("gloss")]
        p.append(rbox(0.13, 0.13, 0.09, 0.03, 3).rot(0, 40, 0).move(0.32, 0, 0.36).col(YELLOW))
    elif name in ("star", "star_off"):
        g = _puffy(star2(0.50, 0.265, 5, 90, 0.10), 0.34)
        p = [g.grad("#ff9f12", "#ffe45c").mat("gloss") if name == "star" else g.grad("#8b8fc4", "#b9bde6")]
        yaw = 0
    elif name in ("heart", "heart_off"):
        g = _puffy(heart2(0.95, 48), 0.36)
        p = [g.grad("#d9173f", "#ff6a86").mat("gloss") if name == "heart" else g.grad("#7d80b8", "#a9adda")]
        yaw = 0
    elif name == "bulb":
        p = [lathe(profile([(0, -0.10), (0.13, -0.10, 0.03), (0.30, 0.20, 0.16), (0.20, 0.45, 0.14), (0, 0.50)], 8, 0.05), 32).grad("#ffc21a", "#fff39a").mat("emit"), lathe(profile([(0.14, -0.10), (0.15, -0.16, 0.02), (0.14, -0.30, 0.03), (0.07, -0.36, 0.02), (0, -0.37)], 4), 24).flip().col("#8b97c0")]
        p += [torus(0.148, 0.024, 24, 8).move(0, 0, z).col("#c3cce4") for z in (-0.15, -0.22, -0.29)]
        for a in (-70, -35, 0, 35, 70):
            r = math.radians(a)
            p.append(tube([(0.42 * math.sin(r), 0, 0.18 + 0.42 * math.cos(r)), (0.54 * math.sin(r), 0, 0.18 + 0.54 * math.cos(r))], 0.032, 10, 1).col(ORANGE))
    elif name == "coin":
        p = [cyl(0.42, 0.14, bev=0.05, seg=44).rot(90, 0, 0).move(0, 0.07, 0).col("#ffb81f").mat("gloss"), cyl(0.33, 0.03, bev=0.01, seg=40).rot(90, 0, 0).move(0, -0.06, 0).col("#ffd84a"), plate(star2(0.21, 0.11, 5, 90, 0.04), 0.07, 0.025, "#fff1a8", -0.10, "gloss")]
    elif name == "shield":
        p = [plate(shield2(0.86, 0.98), 0.22, 0.06, WHITE), plate(shield2(0.70, 0.80), 0.20, 0.05, BLUE, -0.05, "gloss"), _puffy(star2(0.21, 0.11, 5, 90, 0.04), 0.14).move(0, -0.17, 0.03).col(YELLOW)]
    elif name == "crown":
        pts = [(-0.42, -0.26), (0.42, -0.26), (0.48, 0.24), (0.22, 0.02), (0, 0.36), (-0.22, 0.02), (-0.48, 0.24)]
        p = [soft([shape(pts, 0.24, 0.004, 1)], YELLOW).mat("gloss"), rbox(0.88, 0.28, 0.13, 0.05, 4, 0.1).move(0, 0, -0.27).col("#ffab1a")]
        p += [sphere(0.062, 14, 10).move(x, 0, z).col(RED).mat("gloss") for x, z in ((-0.49, 0.28), (0, 0.41), (0.49, 0.28))] + [sphere(0.05, 12, 8).move(x, -0.135, -0.27).col(c).mat("gloss") for x, c in ((-0.24, SKY), (0, RED), (0.24, SKY))]
        yaw = 0
    elif name == "trophy":
        import props
        t = getattr(props, name)()
        t.name = "ui_" + name
        return t, 20, 10, 0.92
    elif name == "hand":
        skin = "#ffc99a"
        p = [clay([rbox(0.42, 0.22, 0.40, 0.12, 4, 0.05).move(0.02, 0, -0.16), tube([(-0.10, 0, 0.0), (-0.12, 0, 0.42)], 0.085, 14, 2), tube([(0.04, -0.02, 0.0), (0.05, -0.05, 0.13)], 0.085, 14, 2), tube([(0.17, -0.02, -0.04), (0.18, -0.05, 0.08)], 0.075, 14, 2),
                   tube([(-0.12, 0, -0.18), (-0.30, -0.02, -0.02)], 0.075, 14, 2), sphere(0.085, 14, 10).move(-0.12, 0, 0.42)], 0.018, 5, target=2600).grad(darken(skin, 0.06), lighten(skin, 0.15)),
             cyl(0.20, 0.16, bev=0.05, seg=24).scale(1.05, 0.72, 1).move(0.03, 0, -0.48).col(BLUE)]
    elif name == "keys":
        for x, z, a in ((0, 0.17, 0), (-0.34, -0.17, 90), (0, -0.17, 180), (0.34, -0.17, -90)):
            p.append(rbox(0.31, 0.20, 0.31, 0.07, 4, 0.08).move(x, 0, z).grad("#4d58b8", "#7f8bff", lo=z - 0.16, hi=z + 0.16))
            p.append(plate(round_poly([(-0.075, -0.045), (0.075, -0.045), (0, 0.075)], 0.02), 0.05, 0.015, WHITE).rot(0, -a if a in (90, -90) else a, 0).move(x, -0.115, z))
    elif name in ("apple", "blueberry", "strawberry"):
        t = getattr(worlds, {"apple": "fruit_green", "blueberry": "fruit_blue", "strawberry": "fruit_red"}[name])()
        t.name = "ui_" + name
        return t, 20, 14, 0.92
    elif name == "g_balloon":
        import props
        for x, z, c, s in ((-0.34, 0.10, "#ffce2e", 0.62), (0.36, 0.02, "#38c6ff", 0.62), (0.0, 0.34, "#ff4f6d", 0.80)):
            b = props.balloon()
            for n in b.nodes:
                g = n["geo"].copy().scale(s).move(x, 0.12 if s < 0.7 else -0.10, z)
                p.append(g.grad(darken(c, 0.06), lighten(c, 0.22)).mat("gloss"))
        for x, z in ((-0.34, -0.22), (0.36, -0.28), (0.0, -0.10)):
            p.append(tube([(x, 0.0, z), (x * 0.4, 0, -0.55), (0, 0, -0.85)], 0.012, 6, 5).col(WHITE))
    elif name == "g_worm":
        import characters
        t = characters.worm_head()
        t.name = "ui_worm"
        t.nodes = [n for n in t.nodes if n["name"] != "Mouth"]
        return t, 24, 10, 0.92
    elif name == "g_bridge":
        t = worlds.chest()
        t.name = "ui_bridge"
        lid = [n for n in t.nodes if n["name"] == "Lid"][0]
        lid["geo"].rot(-58, 0, 0, (0, 0.46, 0.70))
        return t, 26, 16, 0.92
    elif name == "g_cup":
        t = worlds.magic_cup()
        t.name = "ui_cup"
        return t, 16, 12, 0.92
    elif name == "g_match":
        for x, z, a, c1, c2 in ((-0.18, 0.02, -13, "#3b5bff", "#8f5bff"), (0.20, -0.03, 11, "#fffaf0", "#fffaf0")):
            g = [pillow(0.56, 0.72, 0.08, 0.10, 0.03, n=6, rings=3).grad(c1, c2)]
            if a < 0:
                g.append(plate(shield2(0.27, 0.32), 0.05, 0.015, YELLOW, -0.055, "gloss"))
            else:
                g.append(_puffy(heart2(0.32, 36), 0.12).move(0, -0.07, 0).col(RED).mat("gloss"))
            p.append(join(g).rot(0, -a, 0).move(x, 0.05 if a < 0 else -0.06, z))
    elif name == "g_maze":
        import characters
        t = characters.virus_chase()
        t.name = "ui_maze"
        return t, 18, 10, 0.92
    elif name == "g_puzzle":
        p = [clay([shape(jigsaw(0.60, (1, 1, -1, 1)), 0.18, 0.004, 1)], 0.013, 6, target=9000).rot(0, -12, 0).grad("#19b67a", "#7cf0a8").mat("gloss")]
    elif name == "arrow_down":
        p = glyph(round_poly([(-0.14, 0.40), (0.14, 0.40), (0.14, 0.02), (0.36, 0.02), (0, -0.42), (-0.36, 0.02), (-0.14, 0.02)], 0.05, 5), color=YELLOW)
    elif name == "lock":
        p = [rbox(0.62, 0.30, 0.50, 0.12, 4, 0.08).move(0, 0, -0.14).grad("#ffab1a", "#ffdf5c"), tube([(-0.19, 0, 0.08), (-0.19, 0, 0.30), (0, 0, 0.46), (0.19, 0, 0.30), (0.19, 0, 0.08)], 0.060, 14, 6).col("#c3cce4"), sphere(0.065, 14, 10, 1, 0.5, 1).move(0, -0.155, -0.10).col(NAVY), rbox(0.055, 0.06, 0.16, 0.02, 2).move(0, -0.150, -0.19).col(NAVY)]
    elif name.startswith("hat_"):
        import hats
        t = getattr(hats, name)()
        t.name = "ui_" + name
        # Kepin siperliği yandan bakınca çizgiye döner; ona biraz yukarıdan bakılır.
        return (t, 30, 34, 0.92) if name == "hat_cap" else (t, 24, 12, 0.92)
    elif name in ("g_doctor", "g_trap", "g_secret", "g_dance", "g_photo", "g_door"):
        import gadgets
        import icons_more
        if name == "g_doctor":
            t = icons_more.ic_tablet()
            t.nodes = t.nodes[:1]
            z = 0.86
            t.node("Scr", [plate(rrect2(1.20, 0.86, 0.10, 7), 0.05, 0.018, "#0d2b36", -0.115, "gloss").move(0, 0, z), tube([(-0.24, -0.16, z + 0.10), (-0.14, -0.16, z + 0.16), (-0.04, -0.16, z + 0.10)], 0.032, 10, 5).col("#8dfbe4").mat("emit"),
                           tube([(0.04 + 0.16, -0.16, z + 0.10), (0.14 + 0.16, -0.16, z + 0.16), (0.24 + 0.16, -0.16, z + 0.10)], 0.032, 10, 5).col("#8dfbe4").mat("emit"), tube([(-0.06, -0.16, z - 0.08), (0.08, -0.16, z - 0.16), (0.22, -0.16, z - 0.08)], 0.032, 10, 5).col("#8dfbe4").mat("emit")])
            t.node("Aid", [gadgets.tool_bandage().nodes[0]["geo"].scale(0.62).move(-0.52, -0.16, z + 0.40), plus3(0.50, 0.36, 0.16, RED).move(0.62, -0.14, z - 0.36)])
        elif name == "g_trap":
            t = gadgets.popup_bad()
        elif name == "g_secret":
            t = gadgets.vault()
        elif name == "g_dance":
            t = gadgets.boombox()
        elif name == "g_photo":
            t = icons_more.ic_camera()
        else:
            t = Model("ui_door")
            t.node("Door", [rbox(1.24, 0.30, 1.86, 0.10, 3, 0.3).move(0, 0.06, 0.93).col(WHITE), rbox(0.98, 0.16, 1.64, 0.06, 3, 0.3).move(0, -0.12, 0.86).grad("#2f9dff", "#5fc4ff"), cyl(0.29, 0.06, bev=0.02, seg=32).rot(90, 0, 0).move(0, -0.20, 1.24).col(WHITE), cyl(0.23, 0.05, bev=0.012, seg=32).rot(90, 0, 0).move(0, -0.235, 1.24).col("#bfe9ff").mat("gloss"),
                            sphere(0.075, 14, 10).move(-0.36, -0.25, 0.72).col("#ffb01f").mat("metal"), _puffy(heart2(0.26, 30), 0.08).move(0.02, -0.24, 0.62).col(RED).mat("gloss"), rbox(1.5, 0.56, 0.12, 0.05, 3).move(0, -0.06, 0.02).col("#ffd98f")])
        t.name = "ui_" + name
        return t, (22 if name != "g_door" else 26), 10, 0.92
    elif name == "g_tower":
        from icons import _cube
        p = [_cube("A", RED, 0.03, 0.22, 0), _cube("7", BLUE, -0.04, 0.665, 0), _cube("?", GREEN, 0.05, 1.11, 0)]
    elif name == "planet":
        g = globe(0.42)
        g = g if isinstance(g, list) else [g]
        ring = torus(0.62, 0.050, 60, 10, sz=0.45).rot(18, 14, 0).move(*tuple(join(g).v.mean(axis=0))).grad("#ffb01f", "#ffe46b")
        p = g + [ring]
    elif name == "grid":
        p = [pillow(0.36, 0.36, 0.16, 0.11, 0.05, n=7, rings=4).move(0.21 * sx, 0, 0.21 * sz).col(c).mat("gloss") for sx, sz, c in ((-1, 1, "#ff5f8f"), (1, 1, "#ffd23f"), (-1, -1, "#37c95a"), (1, -1, "#2fa8ff"))]
    elif name == "album":
        p = [rbox(0.92, 0.16, 0.80, 0.05, 3, 0.2).move(0, 0.05, 0).col("#ff8a2c"), rbox(0.86, 0.15, 0.74, 0.03, 2, 0.2).move(0, 0.0, 0).col("#fffaf0"), rbox(0.05, 0.17, 0.76, 0.02, 2, 0.2).move(0, -0.01, 0).col("#e9d8bf"),
             _puffy(star2(0.17, 0.085, 5, 90, 0.028), 0.07).move(-0.22, -0.09, 0.13).col(YELLOW).mat("gloss"), _puffy(heart2(0.26, 30), 0.07).move(0.22, -0.09, 0.14).col(RED).mat("gloss"), sphere(0.11, 18, 10, 1, 0.35, 1).move(-0.22, -0.09, -0.19).col("#2fa8ff").mat("gloss"), _puffy(round_poly([(-0.13, -0.11), (0.13, -0.11), (0, 0.13)], 0.03), 0.07).move(0.22, -0.09, -0.18).col("#37c95a").mat("gloss")]
    elif name == "gift":
        p = [rbox(0.80, 0.72, 0.58, 0.08, 4, 0.15).move(0, 0, -0.14).grad("#7a3df0", "#a873ff"), rbox(0.90, 0.82, 0.20, 0.07, 4, 0.15).move(0, 0, 0.23).grad("#8f55ff", "#c39bff"), rbox(0.17, 0.84, 0.21, 0.05, 2).move(0, 0, 0.23).col(YELLOW), rbox(0.92, 0.17, 0.205, 0.05, 2).move(0, 0, 0.23).col(YELLOW),
             rbox(0.17, 0.74, 0.56, 0.04, 2).move(0, 0, -0.14).col(YELLOW), rbox(0.82, 0.17, 0.56, 0.04, 2).move(0, 0, -0.14).col(YELLOW)]
        p += [torus(0.155, 0.062, 28, 12).rot(90, 0, 0).scale(1.15, 1, 0.8).rot(0, -28 * s, 0).move(0.20 * s, -0.02, 0.45).col("#ff5f8f").mat("gloss") for s in (1, -1)] + [sphere(0.095, 16, 12).move(0, -0.03, 0.37).col("#ff5f8f").mat("gloss")]
    elif name == "dice":
        def pip(x, z):
            return sphere(0.068, 14, 10, 1, 0.35, 1).move(x, -0.355, z).col(RED).mat("gloss")
        d = [rbox(0.72, 0.72, 0.72, 0.13, 5, 0.12).grad("#f3ecff", WHITE)] + [pip(0.19 * sx, 0.19 * sz) for sx in (1, -1) for sz in (1, -1)] + [pip(0, 0)]
        d += [sphere(0.068, 14, 10, 0.35, 1, 1).move(-0.355, 0.17 * k, 0.17 * k).col(BLUE).mat("gloss") for k in (-1, 0, 1)] + [sphere(0.075, 14, 10, 1, 1, 0.35).move(0, 0, 0.355).col(GREEN).mat("gloss")]
        p = [join(d).rot(0, 12, 0)]
        yaw, pitch = 34, 24
    else:
        raise KeyError(name)
    m.node("Icon", p)
    return m, yaw, pitch, margin


NAMES = ["pause", "play", "restart", "home", "gear", "close", "check", "left", "right", "speaker", "speaker_off", "music", "plus", "question", "door", "trash", "wrench", "picture", "pencil",
         "star", "star_off", "heart", "heart_off", "bulb", "coin", "shield", "crown", "trophy", "hand", "keys", "lock", "arrow_down", "apple", "blueberry", "strawberry",
         "g_balloon", "g_worm", "g_bridge", "g_cup", "g_match", "g_maze", "g_puzzle",
         "g_doctor", "g_trap", "g_secret", "g_tower", "g_door", "g_dance", "g_photo", "planet", "grid", "album", "gift", "dice",
         "hat_party", "hat_cap", "hat_flowers", "hat_chef", "hat_bunny", "hat_pirate", "hat_wizard", "hat_propeller", "hat_cowboy", "hat_dino", "hat_crown"]
