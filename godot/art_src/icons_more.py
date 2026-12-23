"""Mobil sürümün ek simgeleri: okuma bilmeyen çocuk için resimli seçenekler ve öğüt çıkartmaları."""
import gadgets
import hats
from kit import *
from icons import BLUE, CREAM, GREEN, MINT, NAVY, ORANGE, PINK, PURPLE, RED, SKY, WHITE, YELLOW, bubble, bust, globe, plate, plus3
from props import _puffy

INK, STEEL = "#2b1c57", "#c3cce4"


def one(name, *geos):
    m = Model("ic_" + name)
    m.node("Icon", list(geos))
    return m


def of_model(name, model, keep=None, scale=1.0):
    """Var olan bir oyun modelini simge olarak kullanır."""
    m = Model("ic_" + name)
    for i, n in enumerate(model.nodes):
        if n["geo"] is not None and (keep is None or n["name"] in keep):
            m.node("P%d" % i, [n["geo"].copy().scale(scale)])
    return m


def smiley(color=YELLOW, r=0.46, z=0.5):
    return sphere(r, 36, 24, 1, 0.55, 1).move(0, 0, z).grad(darken(color, 0.12), lighten(color, 0.25)).mat("gloss")


def eye_pair(dx, z, y, r=0.07, color=INK, sz=1.25):
    return [sphere(r, 16, 10, 1, 0.45, sz).move(dx * s, y, z).col(color).mat("gloss") for s in (1, -1)]


def ic_love():
    return one("love", _puffy(heart2(1.0, 60), 0.34).move(0, 0, 0.5).grad("#e81f4f", "#ff6f8f").mat("gloss"), *eye_pair(0.17, 0.56, -0.17, 0.055), tube([(-0.11, -0.19, 0.43), (0, -0.20, 0.37), (0.11, -0.19, 0.43)], 0.022, 10, 5).col(INK),
               sphere(0.075, 12, 8, 1.2, 0.35, 0.7).rot(0, -35, 0).move(-0.31, -0.13, 0.75).col("#ffd0dc"))


def ic_tease():
    """Alay eden yüz: dil çıkarır, kaşı kalkık."""
    p = [smiley("#ff8a2c"), *eye_pair(0.16, 0.60, -0.235, 0.062, sz=0.9), tube([(-0.24, -0.225, 0.42), (0, -0.265, 0.36), (0.24, -0.225, 0.42)], 0.026, 10, 5).col(INK), rbox(0.20, 0.10, 0.20, 0.09, 4).move(0.03, -0.27, 0.27).col(RED).mat("gloss")]
    p += [tube([(0.27, -0.225, 0.70), (0.08, -0.25, 0.76)], 0.026, 10, 1).col(INK), tube([(-0.27, -0.225, 0.78), (-0.08, -0.25, 0.70)], 0.026, 10, 1).col(INK)]
    return one("tease", *p)


def ic_moon():
    a = shape(circle2(0.48, 48), 0.24, 0.07)
    b = cyl(0.40, 1.0, bev=0, seg=44).rot(90, 0, 0).move(0.25, 0.5, 0.13)
    c = boolean(a, b).move(0, 0, 0.5).col("#ffd94a")
    stars = [_puffy(star2(s, s * 0.5, 5, 90, s * 0.16), 0.09).move(x, -0.02, z).col("#fff6c0").mat("gloss") for x, z, s in ((0.22, 0.70, 0.13), (0.38, 0.40, 0.09), (0.12, 0.42, 0.06))]
    return one("moon", c, *stars, tube([(-0.36, -0.13, 0.50), (-0.30, -0.14, 0.46), (-0.24, -0.13, 0.50)], 0.016, 8, 4).col(INK))


def ic_tablet():
    m = of_model("tablet", gadgets.pal_tablet(), ("Body",))
    z = 0.86
    m.node("Scr", [plate(rrect2(1.20, 0.86, 0.10, 7), 0.05, 0.018, "#58b8ff", -0.115, "gloss").move(0, 0, z)] + [plate(rrect2(0.20, 0.20, 0.055), 0.05, 0.016, c, -0.15).move(-0.36 + 0.24 * (i % 4), 0, z + 0.16 - 0.28 * (i // 4)) for i, c in enumerate((RED, YELLOW, GREEN, PURPLE, ORANGE, WHITE, PINK, MINT))])
    return m


def ic_camera():
    return of_model("camera", _no_legs(gadgets.camera_toy()))


def _no_legs(model):
    for n in model.nodes:
        g = n["geo"]
        keep = [i for i, f in enumerate(g.f) if g.v[list(f)][:, 2].min() > 1.10]
        used = sorted({v for i in keep for v in g.f[i]})
        back = {v: k for k, v in enumerate(used)}
        h = Geo(g.v[used], [tuple(back[v] for v in g.f[i]) for i in keep])
        h.c, h.a = g.c[used], g.a[used]
        h.m = [g.m[i] for i in keep]
        h.fc = {k: g.fc[i] for k, i in enumerate(keep) if i in g.fc}
        n["geo"] = h
    return model


def ic_cloth():
    return of_model("cloth", gadgets.tool_cloth())


def ic_fan():
    return of_model("fan", gadgets.tool_fan())


def ic_gear_color():
    return of_model("gear_color", gadgets.tool_gear())


def ic_bandage():
    return of_model("bandage", gadgets.tool_bandage())


def ic_plug():
    return of_model("plug", gadgets.tool_plug())


def ic_address():
    roof = _puffy(round_poly([(-0.52, 0), (0.52, 0), (0, 0.42)], 0.05), 0.55).move(0, 0, 0.58).col("#ff5a5f")
    return one("address", rbox(0.78, 0.56, 0.58, 0.07, 3).move(0, 0, 0.32).grad("#ffd9a0", "#fff0cf"), roof, plate(rrect2(0.22, 0.36, 0.09), 0.06, 0.02, "#2f9dff", -0.29).move(-0.12, 0, 0.21), plate(rrect2(0.17, 0.17, 0.04), 0.06, 0.02, "#8fe0ff", -0.29, "gloss").move(0.20, 0, 0.36),
               rbox(0.13, 0.13, 0.26, 0.03, 2).move(0.27, 0.05, 0.90).col("#c4683a"), cyl(0.14, 0.04, bev=0.01, seg=24).rot(90, 0, 0).move(0.36, -0.29, 0.62).col(WHITE), text("7", 0.20, 0.03, 0.004).move(0.36, -0.335, 0.62).col(BLUE))


def ic_pin():
    head = sphere(0.33, 30, 20, 1, 0.85, 1).move(0, 0, 0.72).grad("#e01f45", "#ff6f85").mat("gloss")
    tip = lathe([(0.29, 0.0), (0.17, -0.22), (0.0, -0.52)], 28).scale(1, 0.85, 1).move(0, 0, 0.58).col("#e01f45")
    return one("pin", tip, head, sphere(0.14, 20, 12, 1, 0.5, 1).move(0, -0.245, 0.74).col(WHITE).mat("gloss"), torus(0.34, 0.055, 40, 10, sz=0.6).scale(1.1, 0.7, 1).move(0, 0, 0.06).col("#6fd36a"))


def ic_keyring():
    gold = "#ffbe2e"
    ring = torus(0.20, 0.065, 34, 12).rot(90, 0, 0).move(0, 0, 0.78).col(gold).mat("metal")
    return one("keyring", ring, rbox(0.12, 0.12, 0.62, 0.05, 3).move(0, 0, 0.30).col(gold).mat("metal"), rbox(0.22, 0.11, 0.11, 0.04, 3).move(0.13, 0, 0.07).col(gold).mat("metal"), rbox(0.17, 0.11, 0.11, 0.04, 3).move(0.11, 0, 0.25).col(gold).mat("metal"),
               _puffy(heart2(0.19, 30), 0.10).move(0, -0.01, 0.78).col(RED).mat("gloss"))


def ic_mask():
    import friends
    m = of_model("mask", friends.eye_mask())
    return m


def ic_stop():
    oct_ = [(0.5 * math.cos(math.radians(22.5 + 45 * i)), 0.5 * math.sin(math.radians(22.5 + 45 * i))) for i in range(8)]
    hand = [rbox(0.30, 0.10, 0.26, 0.08, 4).move(0, -0.13, 0.38).col(WHITE)] + [tube([(x, -0.13, 0.42), (x * 1.08, -0.13, z)], 0.042, 12, 1).col(WHITE) for x, z in ((-0.115, 0.68), (-0.038, 0.735), (0.042, 0.725), (0.118, 0.665))] + [tube([(-0.12, -0.13, 0.36), (-0.24, -0.13, 0.49)], 0.043, 12, 1).col(WHITE)]
    return one("stop", plate(round_poly(oct_, 0.05), 0.16, 0.05, WHITE).move(0, 0, 0.5), plate([(x * 0.90, z * 0.90) for x, z in round_poly(oct_, 0.05)], 0.10, 0.03, "#ee2f45", -0.07, "gloss").move(0, 0, 0.5), *hand)


def ic_shoe():
    up = clay([sphere(0.27, 22, 14, 1.5, 0.82, 0.75).move(0.17, 0, 0.27), rbox(0.42, 0.40, 0.46, 0.15, 4, 0.08).move(-0.27, 0, 0.42)], 0.022, 6, target=1800).grad("#ff3f6e", "#ff7f9f")
    laces = [tube([(x, -0.17, z), (x + 0.03, 0, z + 0.055), (x, 0.17, z)], 0.026, 8, 5).col(WHITE) for x, z in ((0.02, 0.475), (0.13, 0.455), (0.24, 0.43))]
    return one("shoe", up, rbox(1.10, 0.46, 0.13, 0.06, 3, 0.1).move(0.03, 0, 0.085).col(WHITE), plate(bolt2(0.30), 0.05, 0.014, YELLOW, -0.215, "gloss").move(-0.20, 0, 0.33), torus(0.165, 0.045, 28, 10).scale(1.05, 1, 1).move(-0.27, 0, 0.655).col(WHITE), *laces)


def ic_magnifier():
    return one("magnifier", torus(0.33, 0.062, 44, 12).rot(90, 0, 0).move(-0.10, 0, 0.62).col("#ffb01f").mat("metal"), cyl(0.30, 0.05, bev=0.02, seg=40).rot(90, 0, 0).move(-0.10, 0.025, 0.62).col("#bfeaff").mat("gloss"), tube([(0.14, 0, 0.36), (0.44, 0, 0.05)], [0.055, 0.085], 14, 1).col("#7a3df0"),
               tube([(-0.28, -0.045, 0.68), (-0.23, -0.045, 0.78), (-0.13, -0.045, 0.83)], 0.026, 8, 5).col(WHITE), _puffy(star2(0.11, 0.055, 5, 90, 0.018), 0.05).move(-0.05, -0.05, 0.56).col(YELLOW).mat("gloss"))


def ic_robot():
    p = [rbox(0.78, 0.60, 0.62, 0.18, 5, 0.1).move(0, 0, 0.44).grad("#8f9bff", "#c5ccff"), rbox(0.58, 0.06, 0.34, 0.10, 4).move(0, -0.30, 0.47).col("#1b1140"), cyl(0.028, 0.16, bev=0.006, seg=12).move(0, 0, 0.74).col(STEEL), sphere(0.075, 16, 10).move(0, 0, 0.93).col(RED).mat("emit")]
    p += [sphere(0.062, 16, 10, 1, 0.4, 1.2).move(0.14 * s, -0.335, 0.52).col("#7cf0ff").mat("emit") for s in (1, -1)] + [cyl(0.10, 0.09, bev=0.03, seg=18).rot(0, 90 * s, 0).move(0.37 * s, 0, 0.44).col(YELLOW) for s in (1, -1)]
    p.append(tube([(-0.09, -0.335, 0.385), (0, -0.34, 0.355), (0.09, -0.335, 0.385)], 0.016, 8, 5).col("#7cf0ff").mat("emit"))
    return one("robot", *p)


def ic_stranger():
    """Tanınmayan kişi: gölge siluet, şapka, soru işareti."""
    b = join([lathe(profile([(0, 0), (0.42, 0.0, 0.05), (0.40, 0.18, 0.12), (0.15, 0.42, 0.10), (0, 0.42)], 6, 0.05), 32).scale(1, 0.70, 1), sphere(0.27, 26, 18, 1, 0.9, 1).move(0, 0, 0.60)]).grad("#4a3a8a", "#6f5cc0")
    hat = join([cyl(0.40, 0.045, bev=0.02, seg=36).move(0, 0, 0.74), lathe(profile([(0.245, 0.75), (0.225, 0.98, 0.05), (0, 0.98)], 5, 0.05), 32)]).scale(1, 0.9, 1).col("#2b1c57")
    return one("stranger", b, hat, torus(0.243, 0.022, 32, 8).scale(1, 0.9, 1).move(0, 0, 0.80).col(RED), text("?", 0.40, 0.06, 0.012).move(0, -0.27, 0.57).col(YELLOW))


def ic_icecream():
    p = [lathe([(0.0, 0.0), (0.21, 0.50), (0.235, 0.52), (0.0, 0.53)], 28).col("#e9a552")]
    p += [torus(0.055 + 0.030 * i, 0.012, 26, 6).move(0, 0, 0.13 + 0.072 * i).col("#c47f34") for i in range(5)]
    p += [sphere(0.25, 26, 18).move(0, 0, 0.66).grad("#ff7fae", "#ffb3cf"), sphere(0.20, 24, 16).move(0, 0, 0.90).grad("#fff1c4", "#fffbe8"), sphere(0.075, 16, 10).move(0.03, -0.02, 1.11).col(RED).mat("gloss")]
    p += [sphere(0.07, 12, 8, 1, 0.9, 1.3).move(0.21 * math.cos(a), 0.21 * math.sin(a), 0.535).col("#ff7fae") for a in np.linspace(0.3, TAU + 0.3, 7, endpoint=False)]
    p += [rbox(0.022, 0.022, 0.065, 0.010, 1).rot(0, k * 40, 0).move(0.13 * math.sin(k * 2.1), -0.155 - 0.02 * (k % 2), 0.86 + 0.026 * k).col([BLUE, RED, GREEN, PURPLE, ORANGE][k]) for k in range(5)]
    return one("icecream", *p)


def ic_no():
    return one("no", cyl(0.48, 0.16, bev=0.05, seg=52).rot(90, 0, 0).move(0, 0.08, 0.5).col(RED).mat("gloss"), gadgets.xmark(0.66, 0.18, 0.14).move(0, -0.11, 0.5))


def ic_tap():
    skin = "#ffc99a"
    hand = clay([rbox(0.40, 0.24, 0.32, 0.12, 4, 0.08).move(0.06, 0, 0.30), tube([(-0.05, 0, 0.36), (-0.05, -0.02, 0.76)], 0.075, 14, 1)] + [sphere(0.085, 14, 10, 0.85, 1.1, 0.95).move(x, -0.08, 0.42) for x in (0.06, 0.155, 0.24)] + [tube([(-0.08, 0, 0.24), (-0.22, -0.03, 0.40)], 0.065, 12, 1)], 0.017, 5, target=2600).grad(darken(skin, 0.05), lighten(skin, 0.15))
    rays = [tube([(-0.05 + 0.20 * math.sin(a), 0, 0.82 + 0.20 * math.cos(a)), (-0.05 + 0.31 * math.sin(a), 0, 0.82 + 0.31 * math.cos(a))], 0.032, 10, 1).col(YELLOW) for a in (-1.35, -0.68, 0.0, 0.68, 1.35)]
    return one("tap", hand, cyl(0.19, 0.16, bev=0.05, seg=24).scale(1.05, 0.75, 1).move(0.06, 0, 0.0).col(BLUE), *rays)


def ic_ask():
    return one("ask", *bubble(1.02, 0.72, "#2f9dff", 0.60), text("?", 0.62, 0.09, 0.018).move(0, -0.10, 0.605).col(WHITE))


def ic_megaphone():
    horn = lathe(profile([(0.10, 0.0), (0.13, 0.05), (0.36, 0.52, 0.02), (0.40, 0.56, 0.02), (0.36, 0.57), (0.10, 0.10), (0, 0.10)], 4, 0.06), 34).grad(RED, "#ff8aa0")
    g = join([horn, cyl(0.15, 0.26, bev=0.05, seg=24).move(0, 0, -0.20).col(WHITE), tube([(0, 0.0, -0.05), (0.0, 0.22, -0.02), (0.0, 0.24, -0.16)], 0.050, 10, 5).col(YELLOW)]).rot(0, 58, 0).rot(0, 0, -16)
    waves = [tube([(0.46 + r * math.cos(a), -0.12, 0.62 + r * math.sin(a)) for a in np.linspace(-0.35, 1.05, 8)], 0.032, 10, 2).col(YELLOW) for r in (0.20, 0.33)]
    return one("megaphone", g.move(-0.10, 0, 0.38), *waves)


def ic_palette():
    body = boolean(shape([(0.52 * math.cos(a) * (1 + 0.10 * math.sin(2 * a)), 0.42 * math.sin(a) * (1 + 0.08 * math.cos(3 * a))) for a in np.linspace(0, TAU, 48, endpoint=False)], 0.12, 0.04), cyl(0.085, 1.0, bev=0, seg=24).rot(90, 0, 0).move(0.18, 0.5, -0.16)).col("#e9b070")
    blobs = [sphere(0.088, 18, 10, 1, 0.45, 0.9).move(x, -0.075, z).col(c).mat("gloss") for x, z, c in ((-0.36, 0.02, RED), (-0.25, 0.20, ORANGE), (-0.04, 0.27, YELLOW), (0.18, 0.23, GREEN), (0.36, 0.08, BLUE), (-0.22, -0.18, PURPLE))]
    brush = join([tube([(0, 0, 0), (0, 0, 0.62)], [0.025, 0.036], 12, 1).col("#ff5f8f"), cyl(0.044, 0.09, bev=0.01, seg=14).move(0, 0, 0.61).col(STEEL).mat("metal"), lathe([(0.044, 0), (0.055, 0.07), (0.0, 0.20)], 14).move(0, 0, 0.69).col("#2f9dff")]).rot(0, 40, 0).move(-0.12, -0.16, -0.20)
    return one("palette", *[g.move(0, 0, 0.5) for g in [body, brush] + blobs])


def ic_cat():
    fur = "#ff9f45"
    p = [sphere(0.42, 34, 22, 1.08, 0.85, 0.92).move(0, 0, 0.44).grad(darken(fur, 0.08), lighten(fur, 0.18)), sphere(0.16, 20, 12, 1.25, 0.6, 0.8).move(0, -0.31, 0.32).col("#fff4e0"), sphere(0.045, 14, 10, 1.3, 0.8, 0.9).move(0, -0.42, 0.385).col("#ff6f8f").mat("gloss"), *eye_pair(0.17, 0.52, -0.335, 0.066)]
    for s in (1, -1):
        p += [_puffy(round_poly([(-0.16, 0), (0.16, 0), (0.03 * s, 0.32)], 0.04), 0.15).rot(0, 20 * s, 0).move(0.27 * s, 0, 0.70).col(fur), _puffy(round_poly([(-0.08, 0.02), (0.08, 0.02), (0.02 * s, 0.19)], 0.03), 0.08).rot(0, 20 * s, 0).move(0.275 * s, -0.06, 0.715).col("#ffb7c6"),
              tube([(0, -0.415, 0.345), (0, -0.41, 0.30), (0.05 * s, -0.40, 0.268), (0.10 * s, -0.385, 0.285)], 0.011, 8, 5).col(INK)]
        p += [tube([(0.24 * s, -0.33, 0.34 + 0.05 * k), (0.50 * s, -0.27, 0.33 + 0.10 * k)], 0.008, 6, 1).col(WHITE) for k in (-1, 0, 1)]
        p.append(tube([(0.10 * s, -0.19, 0.80), (0.08 * s, -0.27, 0.71)], 0.022, 8, 1).col("#d9742a"))
    return one("cat", *p)


def ic_water():
    cup = lathe(profile([(0.0, 0.0), (0.24, 0.0, 0.04), (0.32, 0.80, 0.02), (0.285, 0.80), (0.215, 0.06, 0.03), (0, 0.06)], 5, 0.10), 40).col("#d9f3ff").mat("gloss")
    return one("water", cup, lathe(profile([(0, 0.07), (0.216, 0.07, 0.02), (0.272, 0.60, 0.01), (0, 0.60)], 4, 0.08), 36).grad("#1f8fee", "#5fd0ff").scale(1.24, 1.24, 1).mat("gloss"), tube([(0.05, 0, 0.45), (0.14, 0, 1.0), (0.30, 0, 1.10)], 0.030, 10, 4).col(RED),
               lathe([(0.10, 0.0), (0.105, 0.06), (0.0, 0.26)], 20).rot(0, -14, 0).move(-0.42, -0.10, 0.62).col("#48b8ff").mat("gloss"), sphere(0.105, 18, 12).move(-0.42, -0.10, 0.62).col("#48b8ff").mat("gloss"))


def ic_school():
    p = [rbox(1.04, 0.44, 0.50, 0.05, 3, 0.15).move(0, 0.06, 0.27).grad("#ffb27a", "#ffd9a0"), rbox(0.38, 0.52, 0.74, 0.05, 3, 0.15).move(0, 0.02, 0.38).grad("#ff9a5f", "#ffc792"), _puffy(round_poly([(-0.27, 0), (0.27, 0), (0, 0.24)], 0.03), 0.56).move(0, 0.02, 0.74).col(RED)]
    p += [plate(rrect2(0.17, 0.25, 0.06), 0.05, 0.016, BLUE, -0.255).move(0, 0, 0.145), cyl(0.085, 0.04, bev=0.01, seg=24).rot(90, 0, 0).move(0, -0.235, 0.58).col(WHITE), tube([(0, -0.285, 0.62), (0, -0.285, 0.58), (0.035, -0.285, 0.565)], 0.010, 6, 1, smooth=False).col(INK)]
    p += [plate(rrect2(0.13, 0.13, 0.03), 0.04, 0.014, "#8fe0ff", -0.175, "gloss").move(x, 0, z) for x in (-0.42, -0.26, 0.26, 0.42) for z in (0.17, 0.37)]
    p += [cyl(0.014, 0.28, bev=0.003, seg=8).move(0, 0, 0.94).col(STEEL), plate([(0, 0), (0.22, -0.06), (0, -0.13)], 0.03, 0.008, GREEN).move(0.01, 0, 1.21)]
    return one("school", *p)


def ic_drawing():
    p = [plate(rrect2(0.96, 0.78, 0.04), 0.06, 0.020, "#fffdf5").move(0, 0, 0.46), plate(circle2(0.105, 28), 0.04, 0.012, YELLOW, -0.045).move(0.28, 0, 0.66), plate([(-0.14, -0.13), (0.14, -0.13), (0.14, 0.09), (-0.14, 0.09)], 0.04, 0.012, "#ff9a5f", -0.045).move(-0.18, 0, 0.32), plate([(-0.20, 0), (0.20, 0), (0, 0.17)], 0.04, 0.012, RED, -0.048).move(-0.18, 0, 0.41)]
    p += [tube([(-0.44, -0.045, 0.19), (-0.1, -0.045, 0.205), (0.2, -0.045, 0.185), (0.44, -0.045, 0.20)], 0.024, 8, 4).col(GREEN), tube([(0.24, -0.045, 0.20), (0.24, -0.045, 0.36)], 0.018, 8, 1).col(GREEN)]
    p += [sphere(0.045, 12, 8, 1, 0.5, 1).move(0.24 + 0.052 * math.cos(a), -0.055, 0.41 + 0.052 * math.sin(a)).col(PINK) for a in np.linspace(0, TAU, 5, endpoint=False)]
    pen = join([tube([(0, 0, 0.10), (0, 0, 0.56)], 0.055, 12, 1).col(BLUE), lathe([(0.0, -0.02), (0.055, 0.11), (0, 0.11)], 14).col("#ffd98f"), sphere(0.055, 12, 8).move(0, 0, 0.58).col(PINK)]).rot(14, 36, 0).move(0.26, -0.17, 0.16)
    return one("drawing", *p, pen)


def ic_trash_color():
    p = [lathe(profile([(0, 0), (0.29, 0.0, 0.05), (0.36, 0.72, 0.02), (0, 0.72)], 5, 0.08), 36).grad("#2fae58", "#6fe07f"), cyl(0.41, 0.08, bev=0.03, seg=36).move(0, 0, 0.72).col("#23924a"), torus(0.10, 0.030, 24, 10).rot(90, 0, 0).move(0, 0, 0.84).col("#23924a")]
    p += [tube([(0.31 * math.sin(a) * 1.02, -0.31 * math.cos(a) * 1.02, 0.14), (0.345 * math.sin(a) * 1.02, -0.345 * math.cos(a) * 1.02, 0.60)], 0.022, 8, 1).col("#c6f7cf") for a in (-0.75, -0.25, 0.25, 0.75)]
    return one("trash_color", *p)


def ic_song():
    def note(x, z, c, s=1.0):
        return join([sphere(0.13, 20, 14, 1.25, 0.8, 0.9).rot(0, -18, 0).move(0, 0, 0.10), tube([(0.125, 0, 0.12), (0.125, 0, 0.62)], 0.032, 10, 1), tube([(0.125, 0, 0.62), (0.24, 0, 0.52), (0.27, 0, 0.38)], [0.045, 0.045, 0.012], 10, 5)]).scale(s).move(x, 0, z).col(c).mat("gloss")
    a = join([sphere(0.14, 20, 14, 1.25, 0.8, 0.9).rot(0, -18, 0).move(-0.24, 0, 0.18), sphere(0.14, 20, 14, 1.25, 0.8, 0.9).rot(0, -18, 0).move(0.22, 0, 0.26), tube([(-0.105, 0, 0.20), (-0.105, 0, 0.80)], 0.035, 10, 1), tube([(0.355, 0, 0.28), (0.355, 0, 0.90)], 0.035, 10, 1), tube([(-0.105, 0, 0.78), (0.355, 0, 0.88)], 0.062, 12, 1)]).col(PURPLE).mat("gloss")
    return one("song", a, note(-0.50, 0.42, "#ff5f8f", 0.62), note(0.42, -0.02, YELLOW, 0.55))


def ic_birthday():
    p = [lathe(profile([(0, 0), (0.48, 0.0, 0.03), (0.48, 0.30, 0.06), (0, 0.30)], 5, 0.08), 44).grad("#ff9ac2", "#ffc2db"), lathe(profile([(0, 0.30), (0.33, 0.30, 0.02), (0.33, 0.56, 0.06), (0, 0.56)], 5, 0.08), 40).grad("#fff3d6", "#fffdf4"), cyl(0.56, 0.04, bev=0.015, seg=44).move(0, 0, -0.03).col("#bfe9ff")]
    p += [sphere(0.058, 12, 8).move(0.475 * math.cos(a), 0.475 * math.sin(a), 0.30).col(WHITE) for a in np.linspace(0, TAU, 20, endpoint=False)] + [sphere(0.045, 12, 8).move(0.325 * math.cos(a), 0.325 * math.sin(a), 0.555).col("#ff6fa8") for a in np.linspace(0, TAU, 16, endpoint=False)]
    for x, c in ((-0.16, BLUE), (0, YELLOW), (0.16, GREEN)):
        p += [cyl(0.032, 0.24, bev=0.008, seg=12).move(x, -0.04, 0.55).col(c), lathe([(0.0, 0.0), (0.042, 0.05), (0.0, 0.15)], 12).move(x, -0.04, 0.80).col("#ffb02e").mat("emit")]
    return one("birthday", *p)


def ic_family():
    import icons
    m = icons.ic_parent()
    m.name = "ic_family"
    g = m.nodes[0]["geo"].scale(0.66).move(0, -0.02, 0.13)
    m.node("Frame", [tube([(x, 0.10, z + 0.50) for x, z in rrect2(1.04, 0.92, 0.10, 5)], 0.065, 12, 1, closed=True, smooth=False).col("#ffb01f").mat("gloss"), plate(rrect2(1.0, 0.88, 0.08), 0.05, 0.015, "#bfeaff", 0.16).move(0, 0, 0.50)])
    m.nodes[0]["geo"] = g
    return m


def ic_joke():
    p = [smiley(YELLOW), tube([(-0.23, -0.225, 0.60), (-0.16, -0.255, 0.66), (-0.08, -0.25, 0.60)], 0.026, 10, 5).col(INK), tube([(0.23, -0.225, 0.60), (0.16, -0.255, 0.66), (0.08, -0.25, 0.60)], 0.026, 10, 5).col(INK)]
    mouth = shape([(0.25 * math.cos(a), 0.20 * math.sin(a)) for a in np.linspace(math.pi, TAU, 20)], 0.10, 0.025).move(0, -0.225, 0.47).col("#7a1f3a")
    p += [mouth, rbox(0.38, 0.05, 0.06, 0.02, 2).move(0, -0.275, 0.445).col(WHITE), sphere(0.09, 14, 8, 1.2, 0.3, 0.6).move(0, -0.272, 0.315).col("#ff6f8f")]
    p += [lathe([(0.055, 0.0), (0.058, 0.04), (0.0, 0.15)], 14).rot(0, 40 * s, 0).move(0.40 * s, -0.12, 0.62).col("#48b8ff").mat("gloss") for s in (1, -1)]
    return one("joke", *p)


def ic_weather():
    sun = [sphere(0.27, 28, 18, 1, 0.6, 1).move(0.17, 0.08, 0.68).col("#ffc62e").mat("gloss")] + [rbox(0.075, 0.10, 0.15, 0.035, 3).move(0, 0, 0.39).rot(0, a, 0).move(0.17, 0.08, 0.68).col("#ff9a2c") for a in range(0, 360, 45)]
    cloud = clay([sphere(r, 18, 12, 1, 0.75, 0.95).move(x, -0.10, z) for x, z, r in ((-0.33, 0.33, 0.19), (-0.10, 0.44, 0.25), (0.17, 0.36, 0.21), (0.35, 0.28, 0.15), (0.0, 0.27, 0.20))], 0.022, 5, target=2200).grad("#d5e6ff", WHITE)
    drops = [lathe([(0.042, 0.0), (0.045, 0.02), (0.0, 0.13)], 12).move(x, -0.10, z).col("#48b8ff").mat("gloss") for x, z in ((-0.26, 0.02), (0.0, -0.03), (0.25, 0.02))]
    return one("weather", *sun, cloud, *drops)


def ic_book():
    p = [rbox(0.80, 0.24, 1.0, 0.05, 3, 0.15).move(0, 0, 0.5).grad("#1f7ae6", "#4fa8ff"), rbox(0.76, 0.16, 0.94, 0.02, 2, 0.15).move(0.035, 0, 0.5).col("#fffaf0"), rbox(0.12, 0.26, 1.0, 0.05, 3, 0.15).move(-0.35, 0, 0.5).col("#155cb3")]
    p += [_puffy(star2(0.21, 0.105, 5, 90, 0.035), 0.08).move(0.05, -0.13, 0.62).col(YELLOW).mat("gloss"), plate(rrect2(0.44, 0.075, 0.035), 0.03, 0.010, WHITE, -0.125).move(0.05, 0, 0.27), plate([(-0.05, 0), (0.05, 0), (0.05, -0.22), (0, -0.16), (-0.05, -0.22)], 0.03, 0.006, RED).move(0.22, -0.05, 0.04)]
    return one("book", join(p).rot(0, 0, -14))


def ic_eye():
    lid = [(0.52 * math.cos(a), 0.30 * math.sin(a) * (1 - 0.12 * abs(math.cos(a)))) for a in np.linspace(0, TAU, 44, endpoint=False)]
    p = [plate(lid, 0.18, 0.06, WHITE, mat="gloss").move(0, 0, 0.45), cyl(0.215, 0.06, bev=0.02, seg=36).rot(90, 0, 0).move(0, -0.075, 0.45).col("#2f9dff").mat("gloss"), cyl(0.115, 0.05, bev=0.015, seg=28).rot(90, 0, 0).move(0, -0.11, 0.45).col(INK).mat("gloss"), sphere(0.05, 12, 8, 1, 0.4, 1).move(-0.07, -0.165, 0.53).col(WHITE).mat("gloss")]
    p.append(tube([(x * 1.03, -0.04, 0.45 + z * 1.06) for x, z in lid[0:23]], 0.042, 10, 1).col("#7a3df0"))
    p += [tube([(0.50 * math.cos(a), -0.05, 0.45 + 0.29 * math.sin(a)), (0.64 * math.cos(a), -0.06, 0.45 + 0.44 * math.sin(a))], [0.034, 0.016], 8, 1).col("#7a3df0") for a in (0.75, 1.15, 1.57, 1.99, 2.39)]
    return one("eye", *p)


IDS = ["love", "tease", "moon", "tablet", "camera", "cloth", "fan", "gear_color", "bandage", "plug", "address", "pin", "keyring", "mask", "stop", "shoe", "magnifier", "robot", "stranger", "icecream", "no", "tap", "ask", "megaphone",
       "palette", "cat", "water", "school", "drawing", "trash_color", "song", "birthday", "family", "joke", "weather", "book", "eye"]
