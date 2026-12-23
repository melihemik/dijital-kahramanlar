"""Dijital Gezegen: 14 oyunun durduğu küçük küre. Ekseni öne bakar (Godot Z); yer işaretleri ekvatorda dizilir.

Renk kuşakları GameInfo.ORDER sırasıyla aynıdır.
"""
from kit import *
from props import opts

R = 10.0
# balloon doctor maze secret worm door tower match trap bridge photo dance cup puzzle
LAND = ["#7ddc6a", "#8fe8cf", "#b9a4f2", "#ffd777", "#63cf5a", "#a7e06a", "#8fc7ff", "#ffc38a", "#c79bff", "#ffe3a0", "#9fdc74", "#a98bff", "#ffa8b4", "#7fe0c0"]


@opts(ao=False)
def planet():
    from mathutils import Vector, noise
    nu, nv = 224, 88
    pts, cols = [], []
    sea, sea_lt, sand, path, stone = (hexc(c) for c in ("#2f9df2", "#58c8ff", "#ffe2a0", "#f7d590", "#eebd6c"))
    land = [hexc(c) for c in LAND]

    def fbm(x, y, z, f):
        return noise.noise(Vector((x * f, y * f, z * f))) + 0.5 * noise.noise(Vector((x * f * 2.1 + 7, y * f * 2.1, z * f * 2.1)))

    for j in range(nv + 1):
        phi = math.radians(-90 + 180 * j / nv)
        for i in range(nu):
            t = TAU * i / nu
            x, z, y = math.cos(phi) * math.sin(t), math.cos(phi) * math.cos(t), -math.sin(phi)
            n = fbm(x, y, z, 2.3)
            sector = t / TAU * 14.0 + 0.5 + 0.10 * fbm(x, y, z, 5.0)
            k = int(sector) % 14
            f = sector - math.floor(sector)
            c = land[k]
            if f > 0.90:
                c = c + (land[(k + 1) % 14] - c) * (f - 0.90) / 0.10
            deg = math.degrees(phi)
            coast = (31.0 if deg > 0 else 23.0) + 9.0 * n
            # Açık denizdeki yeşil adalar
            isle = fbm(x + 3.0, y, z, 2.6) - 0.20 - max(0.0, 40 - abs(deg)) * 0.06
            h = 0.0
            if abs(deg) < coast:
                shade = 1.0 + 0.10 * fbm(x, y, z, 7.0)
                c = np.clip(c * shade, 0, 1)
                edge = (coast - abs(deg)) / 3.2
                if edge < 1.0:
                    c = sand + (c - sand) * max(0.0, edge)
                    h = -0.10 * (1 - edge)
                elif abs(deg) > 15:
                    h = 0.16 * max(0.0, fbm(x, y, z, 4.0)) * min(1.0, (abs(deg) - 15) / 5)
                # Öndeki yürüyüş yolu
                off = abs(deg - 9.6) - 0.35 * math.sin(t * 28)
                if off < 3.0:
                    c = path if (int(t / TAU * 140) + int((deg + 90) / 1.6)) % 2 else stone
                    c = c + (hexc("#fff0c4") - c) * 0.15
            else:
                d = min(1.0, (abs(deg) - coast) / 9.0)
                c = sea_lt + (sea - sea_lt) * d
                c = hexc("#e6fbff") + (c - hexc("#e6fbff")) * min(1.0, d * 5.0)
                h = -0.14
                # Kıyı yumuşak geçer: deniz, kumsal, çimen
                shore = min(1.0, max(0.0, (isle + 0.13) / 0.13))
                c = c + (sand - c) * shore
                if isle > 0:
                    c = sand + (hexc("#76d765") - sand) * min(1.0, isle * 7)
                    h = min(0.24, isle * 1.1)
                else:
                    h = -0.14 + 0.14 * shore
            r = R + h
            pts.append((x * r, y * r, z * r))
            cols.append(c)
    faces = []
    for j in range(nv):
        for i in range(nu):
            a, b = j * nu + i, j * nu + (i + 1) % nu
            faces.append((a, a + nu, b + nu, b))
    g = Geo(pts, faces)
    g.c = np.array(cols)
    m = Model("planet")
    m.node("Globe", [g.mat("satin")])
    return m


ALL = [planet]
