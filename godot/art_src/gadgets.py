"""Mobil sürümün yeni oyunlarının modelleri: hasta cihazlar, aletler, kasa, pencereler, vinç, fotoğraf makinesi."""
from kit import *
from props import _puffy, opts

WHITE, CREAM, INK = "#fffdf8", "#fff2d6", "#2b1c57"
NAVY, BLUE, SKY = "#25356e", "#2f7df0", "#6fc0ff"
RED, ORANGE, YELLOW, GOLD = "#f0384f", "#ff8a2c", "#ffce2e", "#ffb01f"
GREEN, MINT, PURPLE, PINK = "#2fbf5b", "#3fdcb0", "#8a55f0", "#ff78b0"
STEEL = "#c3cce4"


def plate(poly, depth=0.12, bev=0.03, color=WHITE, y=0.0, mat="satin"):
    return shape(poly, depth, bev).move(0, y, 0).col(color).mat(mat)


def xmark(s=0.6, w=0.17, d=0.12, color=WHITE):
    """İki yuvarlak çubuktan çarpı işareti."""
    return join([rbox(s, d, w, w * 0.40, 4, 0.08).rot(0, 45, 0), rbox(s, d * 0.98, w, w * 0.40, 4, 0.08).rot(0, -45, 0)]).col(color)


# ---------------------------------------------------------------------------
# Hasta cihazlar: yüzü olan tablet, telefon, dizüstü, oyun kolu, saat
# ---------------------------------------------------------------------------


def _limbs(m, body_color, arm_x, arm_z, leg_x, glove=WHITE):
    for side, s in (("L", 1), ("R", -1)):
        sh = (arm_x * s, 0.0, arm_z)
        arm = tube([sh, ((arm_x + 0.13) * s, -0.03, arm_z - 0.10), ((arm_x + 0.20) * s, -0.09, arm_z - 0.25)], 0.045, 12, 6).col(darken(body_color, 0.18))
        hand = sphere(0.10, 18, 12, 1, 0.9, 1.05).move((arm_x + 0.215) * s, -0.105, arm_z - 0.31).col(glove)
        m.node("Arm" + side, [arm, hand], sh, "Body")
        leg = cyl(0.055, 0.20, bev=0.015, seg=16).move(leg_x * s, 0, 0.08).col(darken(body_color, 0.18))
        shoe = clay([sphere(0.115, 16, 10, 0.95, 1.0, 0.75).move(leg_x * s, 0.0, 0.085), sphere(0.115, 16, 10, 0.95, 1.1, 0.70).move(leg_x * s, -0.09, 0.075)], 0.02, 4, target=420).col(glove)
        m.node("Leg" + side, [leg, shoe], (leg_x * s, 0, 0.26), "Body")


def _face(m, w, h, z, color, r=0.10, y=-0.10):
    m.node("Face", [pillow(w, h, 0.05, r, 0.018, rings=7).move(0, y, z).col(color).mat("face")], (0, y, z), "Body")


@opts(bake=dict(ground=0.0))
def pal_tablet():
    m = Model("pal_tablet")
    z = 0.86
    body = [plate(rrect2(1.50, 1.12, 0.19, 8), 0.20, 0.07, "#19b8a6").move(0, 0, z), plate(rrect2(1.36, 0.98, 0.14, 8), 0.05, 0.02, WHITE, -0.095).move(0, 0, z), sphere(0.030, 12, 8, 1, 0.4, 1).move(-0.655, -0.115, z).col("#9fd8d2")]
    body.append(rbox(0.16, 0.06, 0.045, 0.02, 2).move(0.45, 0, z + 0.565).col("#0f8f82"))
    m.node("Body", body, (0, 0, 0.28))
    _face(m, 1.20, 0.86, z, "#0d2b36")
    _limbs(m, "#19b8a6", 0.76, 0.86, 0.32)
    return m


@opts(bake=dict(ground=0.0))
def pal_phone():
    m = Model("pal_phone")
    z = 1.02
    body = [plate(rrect2(0.94, 1.50, 0.19, 8), 0.20, 0.07, "#ff6f9f").move(0, 0, z), plate(rrect2(0.81, 1.37, 0.14, 8), 0.05, 0.02, WHITE, -0.095).move(0, 0, z), rbox(0.05, 0.07, 0.20, 0.02, 2).move(0.475, 0, z + 0.30).col("#d1487a")]
    m.node("Body", body, (0, 0, 0.28))
    _face(m, 0.70, 1.22, z, "#31102b")
    _limbs(m, "#ff6f9f", 0.48, 0.98, 0.22)
    return m


@opts(bake=dict(ground=0.0))
def pal_laptop():
    m = Model("pal_laptop")
    z = 1.02
    body = [plate(rrect2(1.56, 1.00, 0.13, 7), 0.13, 0.045, "#7c5cf2").move(0, 0.02, z), plate(rrect2(1.43, 0.87, 0.09, 7), 0.04, 0.016, WHITE, -0.045).move(0, 0, z),
            rbox(1.62, 0.90, 0.13, 0.055, 4, 0.12).move(0, -0.40, 0.44).col("#6a49e0"), rbox(1.46, 0.66, 0.03, 0.012, 2).move(0, -0.44, 0.505).col("#9c84ff")]
    for r in range(3):
        for i in range(9):
            body.append(rbox(0.118, 0.115, 0.05, 0.018, 2).move(-0.60 + i * 0.15, -0.24 - r * 0.15, 0.525).col([WHITE, "#ffe27a", "#ffb1d3"][(i * 2 + r) % 3] if (i + r) % 4 == 0 else WHITE))
    body.append(rbox(0.62, 0.10, 0.05, 0.02, 2).move(0, -0.69, 0.522).col(WHITE))
    m.node("Body", body, (0, 0, 0.28))
    _face(m, 1.28, 0.76, z, "#1b1140", y=-0.05)
    _limbs(m, "#7c5cf2", 0.80, 0.86, 0.36)
    return m


@opts(bake=dict(ground=0.0))
def pal_console():
    """El konsolu: iki yanında düğmeler."""
    m = Model("pal_console")
    z = 0.80
    body = [plate(rrect2(1.92, 0.98, 0.40, 10), 0.24, 0.085, "#ff9a2c").move(0, 0, z), plate(rrect2(1.10, 0.84, 0.12, 7), 0.05, 0.02, WHITE, -0.115).move(0, 0, z)]
    body += [rbox(0.26, 0.09, 0.085, 0.03, 3).move(0.74, -0.125, z + 0.02).col(NAVY), rbox(0.085, 0.088, 0.26, 0.03, 3).move(0.74, -0.125, z + 0.02).col(NAVY)]
    for x, zz, c in ((-0.66, 0.0, RED), (-0.82, 0.0, BLUE), (-0.74, 0.085, YELLOW), (-0.74, -0.085, GREEN)):
        body.append(sphere(0.055, 14, 10, 1, 0.7, 1).move(x, -0.135, z + 0.02 + zz).col(c).mat("gloss"))
    m.node("Body", body, (0, 0, 0.28))
    _face(m, 0.96, 0.72, z, "#33200a", y=-0.135)
    _limbs(m, "#ff9a2c", 0.94, 0.70, 0.36)
    return m


@opts(bake=dict(ground=0.0))
def pal_watch():
    m = Model("pal_watch")
    z = 0.98
    body = [plate(rrect2(0.60, 0.62, 0.12, 6), 0.12, 0.045, "#2f9dff", 0.03).move(0, 0, z + 0.72), plate(rrect2(0.60, 0.62, 0.12, 6), 0.12, 0.045, "#2f9dff", 0.03).move(0, 0, z - 0.56),
            plate(rrect2(1.18, 1.18, 0.36, 10), 0.24, 0.085, "#1f7ae6").move(0, 0, z), plate(rrect2(1.03, 1.03, 0.30, 10), 0.05, 0.02, WHITE, -0.115).move(0, 0, z), cyl(0.09, 0.10, bev=0.03, seg=18).rot(0, 90, 0).move(0.57, 0, z + 0.15).col(YELLOW)]
    body += [rbox(0.12, 0.08, 0.035, 0.014, 2).move(0, -0.03, z + 0.86 + k * 0.10).col("#1f7ae6") for k in range(2)]
    m.node("Body", body, (0, 0, 0.28))
    _face(m, 0.90, 0.90, z, "#0c1c44", r=0.24, y=-0.135)
    _limbs(m, "#1f7ae6", 0.60, 0.86, 0.24)
    return m


# ---------------------------------------------------------------------------
# Doktor aletleri (hepsi yaklaşık 1 birim, ortası sıfırda)
# ---------------------------------------------------------------------------


@opts()
def tool_cloth():
    def wave(u, v):
        x, z = (u - 0.5) * 0.95, (v - 0.5) * 0.80
        return (x + 0.03 * math.sin(v * 9), 0.07 * math.sin(u * 8 + v * 3) + 0.03 * math.cos(v * 10), z + 0.03 * math.sin(u * 7))
    c = sheet(wave, 24, 20, 0.055).col("#ffd23f")
    c.paint(lambda p, n: "#ff8a2c" if abs(abs(p[0]) - 0.36) < 0.045 or abs(abs(p[2]) - 0.29) < 0.04 else "#ffd23f")
    m = Model("tool_cloth")
    bubbles = [sphere(r, 16, 10).move(x, -0.16, z).col("#dff6ff").mat("gloss") for x, z, r in ((0.40, 0.34, 0.10), (0.27, 0.45, 0.065), (-0.42, -0.30, 0.085), (-0.48, 0.30, 0.055))]
    m.node("Tool", [c.rot(0, 12, 0)] + bubbles)
    return m


@opts()
def tool_plug():
    m = Model("tool_plug")
    p = [clay([rbox(0.44, 0.34, 0.40, 0.12, 4, 0.08).move(0, 0, 0.05), lathe(profile([(0.17, -0.02), (0.10, -0.30, 0.05), (0, -0.32)], 5, 0.05), 22).move(0, 0, -0.08)], 0.02, 5, target=1200).grad("#dfe6fb", WHITE),
         plate(bolt2(0.26), 0.05, 0.014, YELLOW, -0.175, "gloss").move(0, 0, 0.05)]
    p += [rbox(0.075, 0.05, 0.24, 0.02, 2).move(0.11 * s, 0, 0.34).col(STEEL).mat("metal") for s in (1, -1)]
    p.append(tube([(0, 0, -0.36), (0.02, 0, -0.52), (0.18, 0.02, -0.60), (0.32, 0.03, -0.50), (0.38, 0.03, -0.32)], 0.045, 12, 7).col(GREEN))
    m.node("Tool", p)
    return m


@opts()
def golden_key():
    """Şifre anahtarı: kalp başlı, yuvarlak hatlı oyuncak anahtar."""
    m = Model("golden_key")
    gold, deep = "#ffc62e", "#f29a16"
    bow = [torus(0.235, 0.088, 36, 14).rot(90, 0, 0).move(0, 0, 0.98).col(gold).mat("gloss"),
           plate(heart2(0.29), 0.13, 0.010, "#ff5f8f", 0.0, "gloss").move(0, 0, 0.985)]
    shaft = [cyl(0.078, 0.66, bev=0.03, seg=22).move(0, 0, 0.09).col(gold).mat("gloss"),
             torus(0.095, 0.045, 24, 10).move(0, 0, 0.70).col(deep).mat("gloss"),
             torus(0.090, 0.036, 24, 10).move(0, 0, 0.60).col(deep).mat("gloss")]
    teeth = [rbox(0.24, 0.13, 0.12, 0.04, 3).move(0.15, 0, 0.17).col(gold).mat("gloss"),
             rbox(0.17, 0.13, 0.11, 0.04, 3).move(0.12, 0, 0.36).col(gold).mat("gloss")]
    m.node("Key", bow + shaft + teeth)
    return m


@opts()
def tool_fan():
    m = Model("tool_fan")
    p = [torus(0.42, 0.045, 40, 10).rot(90, 0, 0).move(0, 0, 0.12).col("#2fa8ff"), torus(0.27, 0.014, 32, 6).rot(90, 0, 0).move(0, -0.10, 0.12).col(WHITE)]
    p += [tube([(0.08 * math.cos(a), -0.115, 0.12 + 0.08 * math.sin(a)), (0.42 * math.cos(a), -0.03, 0.12 + 0.42 * math.sin(a))], 0.013, 6, 1).col(WHITE) for a in np.linspace(0, TAU, 10, endpoint=False)]
    p += [sphere(0.09, 16, 10, 1, 0.6, 1).move(0, -0.12, 0.12).col(YELLOW).mat("gloss"), cyl(0.05, 0.24, bev=0.01, seg=14).move(0, 0.03, -0.52).col(WHITE), cyl(0.24, 0.08, bev=0.03, seg=28).move(0, 0.03, -0.58).col("#2fa8ff"), cyl(0.10, 0.16, bev=0.03, seg=18).rot(90, 0, 0).move(0, 0.14, 0.12).col("#1f7ae6")]
    m.node("Tool", p)
    blades = [pillow(0.17, 0.30, 0.035, 0.08, 0.014, n=6, rings=3).rot(0, 0, 24).move(0, 0, 0.19).rot(0, a, 0).col("#bfe9ff") for a in (0, 90, 180, 270)]
    m.node("Blades", [b.move(0, -0.02, 0.12) for b in blades], (0, -0.02, 0.12), "Tool")
    return m


@opts()
def tool_bandage():
    m = Model("tool_bandage")
    p = [pillow(1.10, 0.36, 0.08, 0.18, 0.030, n=8, rings=5).col("#f6b98a"), pillow(0.40, 0.33, 0.05, 0.05, 0.018, n=5, rings=3).move(0, -0.045, 0).col("#ffdcbb")]
    p += [sphere(0.018, 8, 6, 1, 0.5, 1).move(x * s, -0.044, z).col("#d98f5d") for s in (1, -1) for x in (0.30, 0.38) for z in (-0.07, 0.0, 0.07)]
    p.append(_puffy(heart2(0.20, 30), 0.06).move(0, -0.085, 0.0).col(RED).mat("gloss"))
    m.node("Tool", [join(p).rot(0, -32, 0)])
    return m


@opts()
def tool_shield():
    m = Model("tool_shield")
    m.node("Tool", [plate(shield2(0.88, 1.0), 0.18, 0.06, "#1f7ae6"), plate(shield2(0.72, 0.82), 0.08, 0.03, "#5fc4ff", -0.085, "gloss"), plate(check2(0.52), 0.09, 0.03, WHITE, -0.145).move(0, 0, 0.0)])
    return m


def _gear(r=0.44, teeth=8, depth=0.18, color=GREEN):
    pts = []
    for i in range(teeth * 4):
        a = TAU * (i + 0.5) / (teeth * 4)
        rr = r if i % 4 in (0, 1) else r * 0.77
        pts.append((rr * math.cos(a), rr * math.sin(a)))
    disc = shape(round_poly(pts, 0.045, 4), depth, 0.045).col(color)
    return [disc, torus(r * 0.50, 0.035, 34, 10).rot(90, 0, 0).move(0, -depth / 2, 0).col(lighten(color, 0.35)), cyl(r * 0.30, 0.05, bev=0.02, seg=26).rot(90, 0, 0).move(0, -depth / 2 + 0.01, 0).col(WHITE)]


@opts()
def tool_gear():
    m = Model("tool_gear")
    ring = tube([(0.30 * math.cos(a), -0.14, 0.30 * math.sin(a)) for a in np.linspace(0.6, 5.2, 18)], 0.045, 12, 1).col(YELLOW)
    a = 5.2
    head = _puffy(round_poly([(-0.13, 0.0), (0.13, 0.0), (0.0, 0.19)], 0.02), 0.09).rot(0, 60 - 180 + 90, 0).move(0.30 * math.cos(a) + 0.03, -0.14, 0.30 * math.sin(a) + 0.01).col(YELLOW)
    m.node("Tool", _gear(0.50, 9, 0.18, GREEN) + [ring, head])
    return m


@opts(bake=dict(ground=0.0))
def clinic_bed():
    """Yuvarlak muayene kürsüsü: beyaz-turkuaz halkalar, önünde kalp."""
    m = Model("clinic_bed")
    p = [lathe(profile([(0, 0), (1.55, 0.0, 0.05), (1.55, 0.20, 0.06), (1.38, 0.24, 0.03), (1.34, 0.46, 0.05), (1.42, 0.50, 0.03), (1.42, 0.62, 0.06), (0, 0.62)], 6, 0.10), 64).col(WHITE)]
    p[0].paint(lambda q, n: "#24c6b4" if 0.03 < q[2] < 0.17 and math.hypot(q[0], q[1]) > 1.45 else ("#dff7f3" if n[2] > 0.8 else WHITE))
    p.append(torus(1.40, 0.055, 72, 10).move(0, 0, 0.56).col("#24c6b4"))
    p.append(_puffy(heart2(0.42, 40), 0.10).move(0, -1.40, 0.335).col(RED).mat("gloss"))
    for a in range(8):
        t = math.radians(a * 45 + 22.5 - 90)
        p.append(sphere(0.055, 14, 8).move(1.555 * math.cos(t), 1.555 * math.sin(t), 0.10).col("#fff6b0").mat("emit"))
    m.node("Bed", p)
    return m


@opts(bake=dict(ground=0.0))
def clinic():
    """Gezegendeki klinik: tablet biçimli küçük hastane."""
    m = Model("clinic")
    p = [plate(rrect2(2.7, 2.6, 0.34, 9), 1.25, 0.12, WHITE).move(0, 0, 1.42), plate(rrect2(2.35, 2.25, 0.22, 9), 0.08, 0.03, "#25c7b5", -0.62).move(0, 0, 1.42), rbox(3.3, 1.9, 0.16, 0.07, 3, 0.25).move(0, 0, 0.08).col("#c9f3ec")]
    p += [rbox(0.92, 0.16, 0.30, 0.09, 4).move(0, -0.70, 2.02).col(WHITE), rbox(0.30, 0.155, 0.92, 0.09, 4).move(0, -0.70, 2.02).col(WHITE)]
    p += [plate(rrect2(0.74, 1.02, 0.20, 8), 0.10, 0.03, WHITE, -0.66).move(0, 0, 0.68), plate(rrect2(0.58, 0.86, 0.14, 8), 0.08, 0.02, "#7fdcff", -0.70, "gloss").move(0, 0, 0.66)]
    for s in (1, -1):
        p += [cyl(0.24, 0.06, bev=0.02, seg=26).rot(90, 0, 0).move(0.80 * s, -0.63, 1.02).col(WHITE), cyl(0.18, 0.04, bev=0.01, seg=26).rot(90, 0, 0).move(0.80 * s, -0.67, 1.02).col("#7fdcff").mat("gloss")]
    p.append(lathe(profile([(0.62, 0), (0.60, 0.10, 0.04), (0.30, 0.34, 0.12), (0, 0.38)], 5, 0.05), 32).scale(1.4, 0.8, 1).move(0, 0, 2.70).col(RED))
    p += [cyl(0.05, 0.30, bev=0.01, seg=12).move(0, 0, 3.05).col(STEEL), sphere(0.12, 16, 10).move(0, 0, 3.42).col("#fff6b0").mat("emit")]
    m.node("Clinic", p)
    return m


# ---------------------------------------------------------------------------
# Sır Kasası
# ---------------------------------------------------------------------------


@opts(bake=dict(ground=0.0))
def vault():
    m = Model("vault")
    shell = rbox(2.5, 1.7, 2.5, 0.30, 5, 0.22).move(0, 0, 1.45)
    hole = rbox(1.80, 1.5, 1.80, 0.16, 3, 0.3).move(0, -0.45, 1.45)
    body = boolean(shell, hole)
    body.col("#7a4be8")
    p = [body, rbox(1.80, 0.06, 1.80, 0.02, 1, 0.3).move(0, 0.28, 1.45).col("#ffd94a"), torus(1.0, 0.055, 4, 8)]
    p.pop()
    p += [tube([(x * 0.93, -0.86, 1.45 + z * 0.93) for x, z in rrect2(2.0, 2.0, 0.22, 6)], 0.075, 10, 1, closed=True, smooth=False).col("#ffb01f").mat("metal")]
    p += [cyl(0.20, 0.22, 0.17, 0.05, 20).move(x, y, 0.0).col("#4a2aa8") for x in (0.92, -0.92) for y in (0.5, -0.5)]
    p += [sphere(0.075, 14, 10, 1, 0.6, 1).move(1.09 * sx, -0.86, 1.45 + 1.09 * sz).col("#ffe46b").mat("metal") for sx in (1, -1) for sz in (1, -1)]
    p += [rbox(1.70, 0.90, 0.06, 0.02, 1, 0.3).move(0, -0.1, 1.42).col("#5a32c4")]
    for x, z, c in ((-0.55, 1.62, "#ff6fa8"), (0.0, 1.62, "#6fd3ff"), (0.52, 1.62, "#8df08a"), (0.30, 0.72, "#ffb02e"), (-0.35, 0.72, "#ffffff")):
        p.append(rbox(0.36, 0.40, 0.42, 0.08, 3).move(x, -0.02, z + 0.02).col(c))
    m.node("Body", p)
    door = [plate(rrect2(1.86, 1.86, 0.20, 8), 0.24, 0.07, "#9a6bff").move(0, -0.86, 1.45), plate(rrect2(1.50, 1.50, 0.15, 8), 0.06, 0.02, "#b48dff", -0.985).move(0, 0, 1.45)]
    door += [sphere(0.05, 12, 8, 1, 0.6, 1).move(0.80 * sx, -0.99, 1.45 + 0.80 * sz).col("#ffe46b").mat("metal") for sx in (1, -1) for sz in (1, -1)]
    # Sevimli yüz: gözler ve gülümseme
    door += [sphere(0.13, 20, 12, 1, 0.42, 1.12).move(0.40 * s, -1.01, 1.86).col(WHITE).mat("gloss") for s in (1, -1)] + [sphere(0.070, 16, 10, 1, 0.42, 1.2).move(0.385 * s, -1.062, 1.855).col(INK).mat("gloss") for s in (1, -1)]
    door.append(tube([(0.22 * math.cos(a), -1.015, 0.93 + 0.13 * math.sin(a)) for a in np.linspace(math.pi + 0.2, TAU - 0.2, 9)], 0.030, 10, 2).col(INK))
    m.node("Door", door, (0.93, -0.74, 1.45), "Body")
    wheel = [torus(0.30, 0.055, 36, 12).rot(90, 0, 0).col("#ffb01f").mat("metal"), sphere(0.11, 18, 12, 1, 0.7, 1).move(0, -0.03, 0).col("#ffe46b").mat("metal")]
    wheel += [tube([(0, 0, 0), (0.38 * math.cos(a), 0, 0.38 * math.sin(a))], 0.036, 10, 1).col("#ffb01f").mat("metal") for a in np.linspace(0, TAU, 6, endpoint=False)]
    wheel += [sphere(0.058, 12, 8).move(0.40 * math.cos(a), 0, 0.40 * math.sin(a)).col("#ff5f8f").mat("gloss") for a in np.linspace(0, TAU, 6, endpoint=False)]
    m.node("Wheel", [w.move(0, -1.12, 1.40) for w in wheel], (0, -1.12, 1.40), "Door")
    return m


@opts(bake=dict(ground=0.0))
def notice_board():
    """Herkesin gördüğü pano: mantar yüzey, ahşap çerçeve, üstünde megafon, iki ayak."""
    m = Model("notice_board")
    p = [plate(rrect2(2.7, 1.95, 0.10, 5), 0.10, 0.03, "#e9b877").move(0, 0, 1.75)]
    g = p[0]
    rng = np.random.default_rng(3)
    p += [sphere(0.026, 8, 5, 1, 0.3, 1).move(x, -0.052, z).col("#c98f4c") for x, z in zip(rng.uniform(-1.2, 1.2, 42), rng.uniform(0.95, 2.55, 42))]
    p.append(tube([(x, -0.02, 1.75 + z) for x, z in rrect2(2.78, 2.03, 0.16, 5)], 0.095, 12, 1, closed=True, smooth=False, flat_y=1.2).grad("#ff8a2c", "#ffb45e"))
    for s in (1, -1):
        p.append(tube([(1.10 * s, 0.10, 0.85), (1.18 * s, 0.10, 0.0)], 0.075, 12, 1).col("#d9691a"))
        p.append(tube([(1.10 * s, 0.10, 0.75), (1.12 * s, 0.62, 0.0)], 0.060, 12, 1).col("#c25a12"))
    horn = lathe(profile([(0.10, 0.0), (0.13, 0.05), (0.36, 0.52, 0.02), (0.40, 0.56, 0.02), (0.36, 0.57), (0.10, 0.10), (0, 0.10)], 4, 0.06), 30)
    meg = [horn.grad(RED, "#ff8aa0"), cyl(0.14, 0.24, bev=0.04, seg=22).move(0, 0, -0.20).col(WHITE), tube([(0, -0.02, -0.08), (0.0, -0.24, -0.10), (0.0, -0.25, -0.22)], 0.045, 10, 5).col(YELLOW)]
    p.append(join(meg).rot(62, 0, 0).rot(0, 0, 32).move(0, -0.10, 3.02))
    p.append(cyl(0.09, 0.20, bev=0.02, seg=16).move(0, 0, 2.74).col("#d9691a"))
    m.node("Board", p)
    return m


@opts(bake=dict(ground=0.0))
def mail_robot():
    """Kartları getiren küçük posta robotu: önü yarıklı kutu gövde, tekerlek, anten."""
    m = Model("mail_robot")
    p = [rbox(1.10, 0.90, 0.92, 0.22, 5, 0.12).move(0, 0, 0.82).grad("#ffb01f", "#ffe06a"), rbox(0.86, 0.10, 0.13, 0.05, 3).move(0, -0.435, 0.92).col(INK), rbox(1.16, 0.95, 0.12, 0.05, 3).move(0, 0, 0.62).col("#ff7a2c")]
    p += [cyl(0.24, 0.16, bev=0.05, seg=24).rot(0, 90, 0).move(x, 0.0, 0.24).col(INK) for x in (0.40, -0.56)]
    p += [cyl(0.11, 0.19, bev=0.02, seg=18).rot(0, 90, 0).move(x, 0.0, 0.24).col("#ffe06a") for x in (0.39, -0.57)]
    p += [cyl(0.025, 0.24, bev=0.005, seg=10).move(0.28, 0.1, 1.26).col(STEEL), sphere(0.075, 14, 10).move(0.28, 0.1, 1.53).col("#ff5f8f").mat("emit")]
    p.append(_puffy(heart2(0.20, 30), 0.05).move(0, -0.475, 0.62).col("#ffffff"))
    m.node("Body", p)
    m.node("Eyes", [sphere(0.105, 18, 12, 1, 0.45, 1.1).move(0.20 * s, -0.43, 1.13).col(WHITE).mat("gloss") for s in (1, -1)] + [sphere(0.055, 14, 10, 1, 0.45, 1.2).move(0.19 * s, -0.475, 1.125).col(INK).mat("gloss") for s in (1, -1)], (0, -0.43, 1.13), "Body")
    return m


# ---------------------------------------------------------------------------
# Şifre Kulesi
# ---------------------------------------------------------------------------


@opts()
def block():
    """Harf küpü; renk oyunda verilir (beyaz bölgeler renklenir, çerçeve açık kalır)."""
    m = Model("block")
    s = 1.0
    m.node("Cube", [rbox(s, s, s, 0.11, 5, 0.16).col("#ffffff")])
    face = [plate(rrect2(0.76, 0.76, 0.10, 6), 0.05, 0.016, "#fffaf0", -s / 2 + 0.004).rot(0, 0, a) for a in (0, 90, 180, 270)]
    m.node("Faces", face, (0, 0, 0), "Cube")
    return m


@opts()
def claw():
    """Halatın ucundaki vinç kancası; Left ve Right kıskaçları açılır."""
    m = Model("claw")
    p = [cyl(0.30, 0.16, bev=0.05, seg=28).move(0, 0, 0.62).col("#ffb01f").mat("metal"), rbox(1.30, 0.34, 0.22, 0.10, 4, 0.1).move(0, 0, 0.56).grad("#ff5a4a", "#ff8f6a"), torus(0.13, 0.045, 24, 10).rot(90, 0, 0).move(0, 0, 0.86).col("#ffe46b").mat("metal")]
    p += [sphere(0.075, 14, 10, 1, 0.5, 1).move(0.17 * s, -0.17, 0.57).col(WHITE).mat("gloss") for s in (1, -1)] + [sphere(0.040, 12, 8, 1, 0.5, 1.2).move(0.165 * s, -0.205, 0.565).col(INK).mat("gloss") for s in (1, -1)]
    m.node("Body", p)
    for name, s in (("Left", 1), ("Right", -1)):
        arm = [tube([(0.58 * s, 0, 0.52), (0.66 * s, 0, 0.22), (0.63 * s, 0, -0.14), (0.52 * s, 0, -0.30)], [0.075, 0.080, 0.075, 0.055], 14, 6).col("#ffb01f").mat("metal"), sphere(0.10, 16, 10, 0.6, 1.2, 1).move(0.52 * s, 0, -0.27).col("#ff5f8f")]
        m.node(name, arm, (0.58 * s, 0, 0.52), "Body")
    return m


# ---------------------------------------------------------------------------
# Tuzak Kapanı
# ---------------------------------------------------------------------------


def _window(name, frame, bar, paper, close):
    m = Model(name)
    p = [plate(rrect2(2.0, 1.62, 0.17, 8), 0.20, 0.065, frame), plate(rrect2(1.80, 1.10, 0.10, 7), 0.05, 0.018, paper, -0.10).move(0, 0, -0.14), plate(rrect2(1.80, 0.26, 0.10, 7), 0.05, 0.018, bar, -0.10).move(0, 0, 0.60)]
    p += [sphere(0.052, 14, 8, 1, 0.5, 1).move(-0.78 + 0.15 * i, -0.13, 0.60).col(c).mat("gloss") for i, c in enumerate(("#ff5f6d", "#ffd23f", "#5fe08a"))]
    m.node("Frame", p)
    m.node("Close", [cyl(0.155, 0.08, bev=0.03, seg=28).rot(90, 0, 0).move(0.80, -0.10, 0.62).col(close).mat("gloss"), xmark(0.20, 0.058, 0.05).move(0.80, -0.195, 0.62)], (0.80, -0.10, 0.62), "Frame")
    return m


@opts()
def popup():
    return _window("popup", "#5b6cf0", "#8fa0ff", "#fffdf6", "#ff4a5f")


@opts()
def popup_bad():
    """Dev reklam: kızgın kaşlar, sivri dişler, küçük boynuzlar."""
    m = _window("popup_bad", "#e0304e", "#ff7f8f", "#fff1d6", "#5b2a8a")
    p = []
    for s in (1, -1):
        p += [sphere(0.20, 22, 14, 1, 0.42, 1.05).move(0.38 * s, -0.14, 0.06).col(WHITE).mat("gloss"), sphere(0.095, 16, 10, 1, 0.42, 1.15).move(0.34 * s, -0.225, 0.03).col(INK).mat("gloss"),
              tube([(0.62 * s, -0.20, 0.34), (0.16 * s, -0.23, 0.16)], [0.060, 0.050], 12, 2).col("#7a0f24"), tube([(0.70 * s, 0, 0.76), (0.86 * s, -0.02, 0.98), (0.80 * s, -0.04, 1.16)], [0.13, 0.09, 0.015], 14, 6).col("#ffb01f")]
    mouth = shape(round_poly([(-0.46, 0.10), (0.46, 0.10), (0.34, -0.16), (-0.34, -0.16)], 0.08), 0.05, 0.015).move(0, -0.12, -0.40).col("#4a1030")
    p.append(mouth)
    p += [lathe([(0.055, 0), (0.0, -0.13)], 10).move(-0.30 + 0.15 * i, -0.155, -0.315).flip().col(WHITE) for i in range(5)]
    m.node("Face", p, (0, 0, 0), "Frame")
    return m


# ---------------------------------------------------------------------------
# Kapıdaki Kim, Mola Dansı, Foto Dedektifi
# ---------------------------------------------------------------------------


@opts(bake=dict(ground=0.0))
def door_house():
    """Evin ön cephesi: kapı (Leaf menteşeden döner), zil, tente, pencere, basamak."""
    m = Model("door_house")
    wall = rbox(7.6, 0.9, 5.0, 0.18, 2, 0.8).move(0, 0.45, 2.5)
    wall = boolean(wall, rbox(1.94, 2.0, 3.30, 0.10, 2, 0.5).move(-0.6, 0.45, 1.58))
    wall = boolean(wall, rbox(1.55, 2.0, 1.55, 0.10, 2, 0.5).move(2.25, 0.45, 2.55))
    wall.grad("#ffb27a", "#ffd9a0", lo=0, hi=5)
    p = [wall, rbox(1.94, 0.10, 3.30, 0.02, 1, 0.5).move(-0.6, 0.86, 1.58).col("#8b4fd0"), rbox(1.6, 0.10, 1.6, 0.02, 1, 0.5).move(2.25, 0.80, 2.55).col("#fff2b8").mat("emit")]
    # Taş kaplama ve çatı
    for i in range(11):
        p.append(rbox(0.62, 0.16, 0.30, 0.09, 2, 0.4).move(-3.45 + i * 0.69, -0.02, 0.17).col(["#c98cf0", "#b57be8", "#d6a2f5"][i % 3]))
    for r in range(3):
        for i in range(13):
            p.append(rbox(0.66, 0.42, 0.15, 0.07, 1, 0.7).rot(-28, 0, 0).move(-3.9 + i * 0.65 + 0.32 * (r % 2) - 0.16, -0.36 + r * 0.30, 4.98 + r * 0.20).col(["#ff5f6d", "#ff7680", "#ee4a5c"][(i + r) % 3]))
    # Kapı ve pencere çerçeveleri
    p.append(tube([(-1.62, -0.03, 0.02), (-1.62, -0.03, 3.05), (-1.42, -0.03, 3.27), (0.22, -0.03, 3.27), (0.42, -0.03, 3.05), (0.42, -0.03, 0.02)], 0.13, 12, 1, smooth=False).col(WHITE))
    p.append(tube([(2.25 + x, -0.03, 2.55 + z) for x, z in rrect2(1.66, 1.66, 0.14, 5)], 0.10, 12, 1, closed=True, smooth=False).col(WHITE))
    p += [rbox(0.09, 0.09, 1.55, 0.03, 2).move(2.25, 0.05, 2.55).col(WHITE), rbox(1.55, 0.09, 0.09, 0.03, 2).move(2.25, 0.05, 2.55).col(WHITE), rbox(2.0, 0.46, 0.16, 0.06, 3).move(2.25, -0.16, 1.60).col("#b56a35")]
    for i in range(6):
        c = ["#ff6fa8", "#ffd23f", "#ffffff", "#ff8a2c", "#b57bff", "#ff5a5a"][i]
        p += [sphere(0.13, 14, 10).move(1.50 + i * 0.30, -0.22, 1.86 + 0.05 * (i % 2)).col(c), sphere(0.10, 12, 8).move(1.62 + i * 0.27, -0.12, 1.75).col("#3fae4f")]
    # Tente
    for i in range(9):
        c = "#ff5f6d" if i % 2 == 0 else WHITE
        p.append(sheet(lambda u, v, i=i: (-1.95 + (i + u) * 0.30, -0.05 - 0.95 * v, 3.86 - 0.42 * v - 0.10 * v * v), 2, 6, 0.05).col(c))
        p.append(sphere(0.15, 16, 8, 1, 0.22, 0.85).move(-1.80 + i * 0.30, -1.0, 3.33).col(c))
    # Basamak, paspas, zil, posta kutusu, lamba
    p += [rbox(2.9, 1.25, 0.20, 0.08, 3, 0.3).move(-0.6, -0.62, 0.08).col("#e8d6ff"), rbox(1.5, 0.70, 0.07, 0.03, 2, 0.3).move(-0.6, -0.62, 0.21).col("#35c98a"),
          cyl(0.13, 0.07, bev=0.02, seg=22).rot(90, 0, 0).move(0.86, -0.0, 1.72).col(GOLD).mat("metal"), sphere(0.065, 14, 10, 1, 0.6, 1).move(0.86, -0.08, 1.72).col(RED).mat("gloss"),
          rbox(0.22, 0.24, 0.34, 0.07, 3).move(0.92, -0.14, 2.62).col("#fff3b0").mat("emit"), rbox(0.30, 0.30, 0.07, 0.03, 2).move(0.92, -0.14, 2.83).col("#5a32c4")]
    m.node("House", p)
    leaf = [rbox(1.78, 0.16, 3.14, 0.06, 3, 0.4).move(-0.6, 0.22, 1.60).grad("#2f9dff", "#5fc4ff"), rbox(1.30, 0.06, 1.05, 0.10, 4).move(-0.6, 0.13, 0.80).col("#1f7ae6"),
            cyl(0.44, 0.06, bev=0.02, seg=34).rot(90, 0, 0).move(-0.6, 0.17, 2.28).col(WHITE), cyl(0.36, 0.05, bev=0.012, seg=34).rot(90, 0, 0).move(-0.6, 0.13, 2.28).col("#bfe9ff").mat("gloss"),
            sphere(0.09, 16, 12).move(-1.30, 0.06, 1.50).col(GOLD).mat("metal"), _puffy(heart2(0.30, 30), 0.07).move(-0.6, 0.08, 1.42).col(RED).mat("gloss")]
    m.node("Leaf", leaf, (0.28, 0.24, 0.0), "House")
    return m


@opts()
def photo_card():
    """Fotoğraf çerçevesi: ortası boş kalın çerçeve (ince arka)."""
    m = Model("photo_card")
    p = [tube([(x, 0, z) for x, z in rrect2(2.0, 2.0, 0.20, 7)], 0.115, 14, 1, closed=True, smooth=False, flat_y=0.9).col("#ffffff")]
    p += [sphere(0.085, 14, 10, 1, 0.6, 1).move(0.98 * sx, -0.10, 0.98 * sz).col("#ffe46b").mat("gloss") for sx in (1, -1) for sz in (1, -1)]
    m.node("Frame", p)
    m.node("Back", [plate(rrect2(1.96, 1.96, 0.18, 6), 0.05, 0.015, "#ffffff", 0.10)], (0, 0, 0), "Frame")
    return m


@opts(bake=dict(ground=0.0))
def camera_toy():
    m = Model("camera_toy")
    z = 1.75
    p = [rbox(1.90, 0.80, 1.24, 0.24, 5, 0.18).move(0, 0, z).grad("#ff5f8f", "#ff93b5"), rbox(1.94, 0.84, 0.30, 0.10, 4, 0.2).move(0, 0, z - 0.02).col(WHITE), rbox(0.70, 0.56, 0.26, 0.10, 4).move(0, 0, z + 0.68).col("#e03a74"),
         cyl(0.13, 0.14, bev=0.04, seg=22).move(0.66, 0, z + 0.60).col(YELLOW).mat("gloss"), rbox(0.36, 0.10, 0.20, 0.05, 3).move(-0.64, -0.40, z + 0.40).col("#fff6b0").mat("emit")]
    p += [cyl(0.54, 0.24, bev=0.06, seg=44).rot(90, 0, 0).move(0, -0.38, z - 0.02).col("#3a2c7d"), torus(0.47, 0.045, 44, 10).rot(90, 0, 0).move(0, -0.62, z - 0.02).col(YELLOW), cyl(0.41, 0.06, bev=0.03, seg=40).rot(90, 0, 0).move(0, -0.58, z - 0.02).col("#6fd3ff").mat("gloss"),
          sphere(0.19, 20, 12, 1, 0.5, 1).move(0, -0.62, z - 0.02).col("#1b1140").mat("gloss"), sphere(0.065, 12, 8, 1, 0.5, 1).move(-0.13, -0.70, z + 0.14).col(WHITE).mat("gloss")]
    for a in (90, 210, 330):
        t = math.radians(a)
        p.append(tube([(0.12 * math.cos(t), 0.12 * math.sin(t), z - 0.60), (0.85 * math.cos(t), 0.85 * math.sin(t), 0.05)], [0.070, 0.055], 12, 1).col("#5a32c4"))
        p.append(sphere(0.095, 12, 8).move(0.86 * math.cos(t), 0.86 * math.sin(t), 0.075).col(YELLOW))
    p.append(cyl(0.22, 0.14, bev=0.04, seg=22).move(0, 0, z - 0.72).col("#5a32c4"))
    m.node("Camera", p)
    return m


@opts(bake=dict(ground=0.0))
def boombox():
    m = Model("boombox")
    z = 1.05
    p = [rbox(3.1, 0.95, 1.75, 0.28, 5, 0.22).move(0, 0, z).grad("#7a3df0", "#b36bff"), tube([(-1.15, 0, z + 0.80), (-1.10, 0, z + 1.18), (-0.85, 0, z + 1.36), (0.85, 0, z + 1.36), (1.10, 0, z + 1.18), (1.15, 0, z + 0.80)], 0.095, 14, 5).col("#ffd23f")]
    p += [plate(rrect2(0.92, 0.55, 0.10, 6), 0.08, 0.025, "#2b1c57", -0.47).move(0, 0, z + 0.40)]
    for i, h in enumerate((0.16, 0.30, 0.22, 0.36, 0.26, 0.14)):
        p.append(plate(rrect2(0.085, h, 0.03, 3), 0.04, 0.012, ["#4dffb5", "#4dffb5", "#ffe46b", "#ffe46b", "#ff8a2c", "#ff5f8f"][i], -0.53, "emit").move(-0.30 + i * 0.12, 0, z + 0.20 + h / 2))
    for i, c in enumerate((RED, YELLOW, GREEN, "#2fa8ff")):
        p.append(rbox(0.17, 0.16, 0.13, 0.05, 3).move(-0.33 + i * 0.22, -0.48, z - 0.22).col(c).mat("gloss"))
    for s in (1, -1):
        p.append(cyl(0.20, 0.12, 0.17, 0.04, 18).move(1.1 * s, 0, 0.0).col("#4a2aa8"))
        p += [torus(0.58, 0.075, 44, 12).rot(90, 0, 0).move(0.98 * s, -0.47, z - 0.05).col("#ffd23f"), cyl(0.56, 0.05, bev=0.01, seg=40).rot(90, 0, 0).move(0.98 * s, -0.44, z - 0.05).col("#2b1c57")]
    m.node("Body", p)
    for name, s in (("ConeL", 1), ("ConeR", -1)):
        m.node(name, [lathe(profile([(0, 0.02), (0.16, 0.02, 0.05), (0.50, 0.16, 0.03), (0.50, 0.12), (0, -0.04)], 4, 0.05), 40).rot(90, 0, 0).move(0.98 * s, -0.42, z - 0.05).col("#ff5f8f"), sphere(0.17, 20, 12, 1, 0.55, 1).move(0.98 * s, -0.47, z - 0.05).col("#ffe46b").mat("gloss")], (0.98 * s, -0.42, z - 0.05), "Body")
    return m


@opts(bake=dict(ground=0.0))
def dance_pad():
    """Büyük dans düğmesi: beyaz halka içinde renklenen kubbe (Top basılınca iner)."""
    m = Model("dance_pad")
    m.node("Ring", [lathe(profile([(0, 0), (1.12, 0.0, 0.05), (1.12, 0.16, 0.06), (0.96, 0.20, 0.03), (0.94, 0.10), (0, 0.10)], 6, 0.08), 56).col(WHITE)])
    m.node("Top", [lathe(profile([(0.92, 0.06), (0.92, 0.24, 0.09), (0.55, 0.30, 0.20), (0, 0.31)], 7, 0.08), 56).col("#ffffff")], (0, 0, 0), "Ring")
    return m


ALL = [golden_key, pal_tablet, pal_phone, pal_laptop, pal_console, pal_watch, tool_cloth, tool_plug, tool_fan, tool_bandage, tool_shield, tool_gear, clinic_bed, clinic, vault, notice_board, mail_robot,
       block, claw, popup, popup_bad, door_house, photo_card, camera_toy, boombox, dance_pad]
