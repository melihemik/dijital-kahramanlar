"""Kapıya gelen hayvan arkadaşlar. Tek modelin parçaları oyunda açılıp kapanır ve renklenir (beyaz bölgeler boyanır)."""
from kit import *
from props import _puffy, opts

WHITE, INK = "#ffffff", "#2b1c57"
HZ = 1.30


# Oyunda gizlenebilen parçalar öbürlerine gölge bırakmaz (kurbağanın alnında olmayan gözlerin lekesi kalmasın).
WEAR = ("Eyes", "EarsCat", "EarsBear", "EarsBunny", "EarsDog", "EarsFrog", "EarsChick", "Tuft", "Glasses", "Bow", "Tie", "Scarf", "Beanie")


@opts(bake=dict(ground=0.0, skip=WEAR))
def friend():
    m = Model("friend")
    # Gövde ve kollar gömlek rengini, kafa/eller/ayaklar post rengini alır.
    torso = lathe(profile([(0, 0.24), (0.24, 0.24, 0.10), (0.36, 0.42, 0.16), (0.30, 0.74, 0.16), (0.16, 0.92, 0.06), (0, 0.92)], 6, 0.05), 32).scale(1, 0.86, 1).col(WHITE)
    m.node("Shirt", [torso], (0, 0, 0.30))
    m.node("Buttons", [sphere(0.030, 10, 8, 1, 0.5, 1).move(0, -0.302 + 0.10 * (z - 0.5) ** 2 + 0.012 * k, z).col("#fff2b8").mat("gloss") for k, z in ((0, 0.46), (1, 0.60))], (0, 0, 0.5), "Shirt")
    for side, s in (("L", 1), ("R", -1)):
        sh = (0.27 * s, 0, 0.78)
        sleeve = tube([sh, (0.40 * s, -0.02, 0.68), (0.46 * s, -0.05, 0.56)], [0.095, 0.10, 0.092], 14, 5).col(WHITE)
        m.node("Arm" + side, [sleeve], sh, "Shirt")
        m.node("Hand" + side, [sphere(0.105, 18, 12, 1, 0.95, 1.05).move(0.475 * s, -0.065, 0.47).col(WHITE)], (0.475 * s, -0.065, 0.47), "Arm" + side)
        m.node("Leg" + side, [clay([sphere(0.135, 16, 12, 1, 1, 0.95).move(0.155 * s, 0.0, 0.17), sphere(0.14, 16, 12, 0.98, 1.15, 0.72).move(0.155 * s, -0.09, 0.105)], 0.02, 4, target=520).col(WHITE)], (0.155 * s, 0, 0.26), "Shirt")
    head = sphere(0.50, 40, 28, 1.08, 0.94, 0.90).move(0, 0, HZ).col(WHITE)
    m.node("Head", [head], (0, 0, 0.90), "Shirt")
    # Yüz
    face = [sphere(0.20, 24, 14, 1.25, 0.62, 0.82).move(0, -0.385, HZ - 0.13).col("#fff6e8")]
    face += [sphere(0.058, 16, 10, 1.35, 0.8, 0.95).move(0, -0.515, HZ - 0.055).col(INK).mat("gloss")]
    face += [tube([(0, -0.508, HZ - 0.10), (0, -0.506, HZ - 0.165), (0.045 * s, -0.494, HZ - 0.205), (0.095 * s, -0.470, HZ - 0.185)], 0.012, 8, 5).col("#7a3b4e") for s in (1, -1)]
    face += [sphere(0.075, 14, 8, 1, 0.4, 0.72).move(0.335 * s, -0.350, HZ - 0.10).col("#ff9aa8") for s in (1, -1)]
    m.node("Face", face, (0, -0.4, HZ), "Head")
    m.node("Eyes", [sphere(0.078, 18, 12, 1, 0.5, 1.25).move(0.185 * s, -0.432, HZ + 0.085).col(INK).mat("gloss") for s in (1, -1)] + [sphere(0.026, 10, 8, 1, 0.5, 1).move(0.165 * s, -0.472, HZ + 0.125).col(WHITE).mat("gloss") for s in (1, -1)], (0, -0.43, HZ + 0.085), "Head")

    # -- kulaklar (hangisi görünürse o hayvan olur)
    def pair(name, make):
        m.node(name, [make(1), make(-1)], (0, 0, HZ + 0.30), "Head")
    pair("EarsCat", lambda s: join([_puffy(round_poly([(-0.17, 0), (0.17, 0), (0.02, 0.36)], 0.05), 0.16).col(WHITE), _puffy(round_poly([(-0.095, 0.02), (0.095, 0.02), (0.01, 0.22)], 0.03), 0.10).move(0, -0.055, 0.01).col("#ffb3c1")]).rot(0, 20 * s, 0).move(0.30 * s, -0.02, HZ + 0.315))
    pair("EarsBear", lambda s: join([sphere(0.165, 20, 14, 1, 0.62, 1).col(WHITE), sphere(0.10, 16, 10, 1, 0.5, 1).move(0, -0.075, -0.01).col("#ffd3b8")]).move(0.36 * s, -0.02, HZ + 0.36))
    pair("EarsBunny", lambda s: join([tube([(0, 0, 0), (0.03 * s, 0, 0.25), (0.05 * s, 0.01, 0.50), (0.055 * s, 0.01, 0.66)], [0.085, 0.125, 0.105, 0.03], 14, 6, flat_y=0.6).col(WHITE), tube([(0.005 * s, -0.058, 0.05), (0.03 * s, -0.068, 0.25), (0.05 * s, -0.050, 0.48)], [0.03, 0.068, 0.03], 12, 6, flat_y=0.4).col("#ffb3c1")]).move(0.19 * s, 0.0, HZ + 0.36))
    pair("EarsDog", lambda s: tube([(0, 0, 0), (0.13 * s, -0.02, -0.03), (0.20 * s, -0.05, -0.24), (0.19 * s, -0.07, -0.42)], [0.07, 0.115, 0.135, 0.06], 14, 6, flat_y=0.7).col("#e6d3c4").move(0.37 * s, -0.02, HZ + 0.30))
    pair("EarsFrog", lambda s: join([sphere(0.17, 22, 14).col(WHITE), sphere(0.115, 18, 12, 1, 0.5, 1).move(0, -0.115, 0.02).col("#fffef8").mat("gloss"), sphere(0.062, 14, 10, 1, 0.5, 1.2).move(-0.01 * s, -0.168, 0.025).col(INK).mat("gloss")]).move(0.25 * s, -0.06, HZ + 0.42))
    fluff = [_puffy(round_poly([(-0.055, 0), (0.055, 0), (0.03 + 0.05 * k, 0.24 - 0.05 * abs(k)), (-0.03 + 0.05 * k, 0.22 - 0.05 * abs(k))], 0.03), 0.07).rot(0, 24 * k, 0).move(0.03 * k, 0, HZ + 0.42).col("#ffcf4a") for k in (-1, 0, 1)]
    beak = [lathe([(0.115, 0), (0.075, 0.09), (0.0, 0.17)], 18).rot(90, 0, 0).scale(1.2, 1, 0.75).move(0, -0.475, HZ - 0.06).col("#ff9a2c").mat("gloss")]
    m.node("EarsChick", beak, (0, 0, HZ + 0.40), "Head")
    m.node("Tuft", fluff, (0, 0, HZ + 0.42), "EarsChick")

    # -- aksesuarlar
    m.node("Glasses", [torus(0.135, 0.030, 28, 10).rot(90, 0, 0).move(0.185 * s, -0.505, HZ + 0.085).col(WHITE) for s in (1, -1)] + [tube([(-0.055, -0.515, HZ + 0.10), (0, -0.525, HZ + 0.115), (0.055, -0.515, HZ + 0.10)], 0.024, 8, 4).col(WHITE)] +
           [tube([(0.315 * s, -0.495, HZ + 0.10), (0.46 * s, -0.33, HZ + 0.11), (0.53 * s, -0.05, HZ + 0.10)], 0.020, 8, 5).col(WHITE) for s in (1, -1)], (0, -0.5, HZ + 0.085), "Head")
    bow = [_puffy(round_poly([(0, 0), (0.24 * s, 0.13), (0.24 * s, -0.13)], 0.04), 0.12) for s in (1, -1)] + [sphere(0.062, 14, 10)]
    # Fiyonk kafanın eğimini izler; ters yatarsa bir kanadı kafanın içinde kalır.
    m.node("Bow", [join(bow).rot(0, 20, 0).move(0.19, -0.20, HZ + 0.445).col(WHITE)], (0.19, -0.2, HZ + 0.40), "Head")
    m.node("Tie", [join(bow).scale(0.85).move(0, -0.30, 0.86).col(WHITE)], (0, -0.3, 0.86), "Shirt")
    scarf = [torus(0.27, 0.085, 36, 12, sz=0.95).scale(1, 0.92, 1).move(0, 0, 0.875).col(WHITE), rbox(0.15, 0.075, 0.36, 0.035, 3).rot(-8, 8, 0).move(0.13, -0.315, 0.66).col(WHITE)]
    m.node("Scarf", scarf, (0, 0, 0.88), "Shirt")
    # Kalın kenar alnın önünde durur (içinde kalırsa kafa berenin arasından görünür) ve gözleri kapatmaz.
    beanie = [lathe(profile([(0.455, 0.0), (0.41, 0.13, 0.10), (0.22, 0.27, 0.12), (0, 0.315)], 6, 0.05), 34).scale(1, 0.88, 1).col("#ddd6ea"),
              torus(0.455, 0.070, 36, 12, sz=1.15).scale(1, 0.88, 1).col(WHITE), sphere(0.105, 16, 12).move(0, 0, 0.36).col(WHITE)]
    m.node("Beanie", [join(beanie).rot(-7, 0, 0).move(0, 0.035, HZ + 0.262)], (0, 0, HZ + 0.25), "Head")
    return m


@opts()
def eye_mask():
    """Taklitçinin düşen maskesi."""
    m = Model("eye_mask")
    a = join([_puffy(round_poly([(0.0, 0.16), (0.30, 0.20), (0.56, 0.34), (0.50, -0.02), (0.30, -0.22), (0.10, -0.14), (0.0, -0.05)], 0.05), 0.10), _puffy(round_poly([(0.0, 0.16), (-0.30, 0.20), (-0.56, 0.34), (-0.50, -0.02), (-0.30, -0.22), (-0.10, -0.14), (0.0, -0.05)], 0.05), 0.10)]).col("#5b2a8a")
    p = [a] + [sphere(0.105, 18, 10, 1.15, 0.45, 0.85).move(0.24 * s, -0.045, 0.02).col("#fff6d8").mat("gloss") for s in (1, -1)]
    p += [_puffy(star2(0.07, 0.034, 5, 90, 0.012), 0.035).move(0.43 * s, -0.055, 0.17).col("#ffe46b") for s in (1, -1)]
    m.node("Mask", p)
    return m


ALL = [friend]  # eye_mask yalnız kart resminde kullanılır
