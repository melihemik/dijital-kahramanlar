"""Dijital Kahramanlar - model atölyesi.

Oyundaki bütün 3B modeller bu kit ile, Blender'ın Python modülü (bpy) üzerinden sıfırdan
üretilir. Hiçbir hazır model kullanılmaz: her şekil aşağıdaki ilkel fonksiyonlardan kurulur,
boyanır, köşelerine ortam gölgesi (AO) pişirilir ve GLB olarak dışa aktarılır.

Eksenler Blender düzenindedir: Z yukarı, karakterler -Y yönüne bakar.
(GLB'de Y yukarı, ön yüz +Z olur.)
"""
import math
import os
import random

import bpy
import bmesh
import numpy as np
from mathutils import Matrix, Vector, noise
from mathutils.bvhtree import BVHTree

HERE = os.path.dirname(os.path.abspath(__file__))
OUT_DIR = os.path.normpath(os.path.join(HERE, "..", "assets", "models"))
FONT_PATH = os.path.normpath(os.path.join(HERE, "..", "assets", "fonts", "Baloo2-ExtraBold.ttf"))
TAU = math.tau

# ---------------------------------------------------------------------------
# Renk
# ---------------------------------------------------------------------------


def hexc(value):
    """'#rrggbb' -> sRGB [0..1] dizisi."""
    if isinstance(value, str):
        value = value.lstrip("#")
        return np.array([int(value[i:i + 2], 16) / 255.0 for i in (0, 2, 4)])
    return np.array(value, dtype=float)


def to_lin(c):
    c = np.clip(np.asarray(c, dtype=float), 0.0, 1.0)
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


def to_srgb(c):
    c = np.clip(np.asarray(c, dtype=float), 0.0, 1.0)
    return np.where(c <= 0.0031308, c * 12.92, 1.055 * c ** (1 / 2.4) - 0.055)


def mix(a, b, t):
    a, b = hexc(a), hexc(b)
    return a + (b - a) * t


def lighten(c, t):
    return mix(c, "#ffffff", t)


def darken(c, t):
    return hexc(c) * (1.0 - t)


# ---------------------------------------------------------------------------
# Geometri kabı
# ---------------------------------------------------------------------------


class Geo:
    """Köşe rengi ve yüzey tipi taşıyan küçük ağ kabı."""

    def __init__(self, v, f, uv=None):
        self.v = np.asarray(v, dtype=float).reshape(-1, 3)
        self.f = [tuple(int(i) for i in face) for face in f]
        self.c = np.ones((len(self.v), 3))
        self.a = np.ones(len(self.v))
        self.m = ["satin"] * len(self.f)
        self.fc = {}
        self.uv = None if uv is None else np.asarray(uv, dtype=float).reshape(-1, 2)

    # -- kopya / birleştirme
    def copy(self):
        g = Geo(self.v.copy(), self.f, None if self.uv is None else self.uv.copy())
        g.c, g.a, g.m, g.fc = self.c.copy(), self.a.copy(), list(self.m), dict(self.fc)
        return g

    def __add__(self, other):
        return join([self, other])

    # -- dönüşümler
    def move(self, x=0.0, y=0.0, z=0.0):
        self.v = self.v + np.array([x, y, z], dtype=float)
        return self

    def scale(self, x, y=None, z=None, about=(0, 0, 0)):
        if y is None:
            y = z = x
        o = np.array(about, dtype=float)
        s = np.array([x, y, z], dtype=float)
        self.v = (self.v - o) * s + o
        if x * y * z < 0:
            self.flip()
        return self

    def rot(self, x=0.0, y=0.0, z=0.0, about=(0, 0, 0)):
        """Derece cinsinden XYZ Euler dönüşü."""
        m = (Matrix.Rotation(math.radians(z), 3, "Z")
             @ Matrix.Rotation(math.radians(y), 3, "Y")
             @ Matrix.Rotation(math.radians(x), 3, "X"))
        o = np.array(about, dtype=float)
        self.v = (self.v - o) @ np.array(m).T + o
        return self

    def matrix(self, m):
        m = np.array(m)
        self.v = self.v @ m[:3, :3].T + m[:3, 3]
        return self

    def aim(self, direction):
        """+Z eksenini verilen yöne çevirir."""
        q = Vector((0, 0, 1)).rotation_difference(Vector(direction))
        self.v = self.v @ np.array(q.to_matrix()).T
        return self

    def flip(self):
        self.f = [tuple(reversed(face)) for face in self.f]
        return self

    def mirror(self, axis=0):
        s = [1.0, 1.0, 1.0]
        s[axis] = -1.0
        return self.copy().scale(*s)

    def deform(self, fn):
        """fn(noktalar[n,3]) -> noktalar[n,3]"""
        self.v = np.asarray(fn(self.v.copy()), dtype=float)
        return self

    def noise(self, amp, freq=1.0, seed=0.0, along_normal=True):
        n = self.normals()
        off = Vector((seed * 13.1, seed * 7.7, seed * 3.3))
        for i, p in enumerate(self.v):
            d = noise.noise(Vector(p) * freq + off)
            if along_normal:
                self.v[i] = p + n[i] * d * amp
            else:
                self.v[i] = p + np.array(noise.noise_vector(Vector(p) * freq + off)) * amp
        return self

    def bend_x(self, k):
        """Z boyunca X yönünde yay gibi bükme."""
        def fn(p):
            z = p[:, 2]
            p[:, 0] = p[:, 0] + k * z * z
            return p
        return self.deform(fn)

    # -- boya
    def col(self, color):
        self.c[:] = hexc(color)
        self.fc = {}
        return self

    def grad(self, low, high, axis=2, lo=None, hi=None, power=1.0):
        t = self.v[:, axis]
        lo = t.min() if lo is None else lo
        hi = t.max() if hi is None else hi
        k = np.clip((t - lo) / max(1e-6, hi - lo), 0, 1) ** power
        self.c = hexc(low) + (hexc(high) - hexc(low)) * k[:, None]
        self.fc = {}
        return self

    def paint(self, fn):
        """fn(p, n) -> renk veya None (köşe başına)"""
        n = self.normals()
        for i in range(len(self.v)):
            r = fn(self.v[i], n[i])
            if r is not None:
                self.c[i] = hexc(r)
        return self

    def paint_faces(self, fn):
        """fn(merkez, normal) -> renk veya None (yüz başına, keskin sınır)"""
        for i, face in enumerate(self.f):
            pts = self.v[list(face)]
            nrm = np.cross(pts[1] - pts[0], pts[2] - pts[0])
            nrm = nrm / max(1e-9, np.linalg.norm(nrm))
            r = fn(pts.mean(axis=0), nrm)
            if r is not None:
                self.fc[i] = hexc(r)
        return self

    def mat(self, name):
        self.m = [name] * len(self.f)
        return self

    def sway(self, fn):
        """Rüzgâr ağırlığı: 0 sabit, 1 tam salınım (alfa kanalında 1-ağırlık tutulur)."""
        w = np.array([fn(p) for p in self.v], dtype=float)
        self.a = 1.0 - np.clip(w, 0, 1)
        return self

    # -- ölçüm
    def normals(self):
        n = np.zeros_like(self.v)
        for face in self.f:
            p = self.v[list(face)]
            fn = np.zeros(3)
            for k in range(1, len(face) - 1):
                fn += np.cross(p[k] - p[0], p[k + 1] - p[0])
            for i in face:
                n[i] += fn
        ln = np.linalg.norm(n, axis=1)
        ln[ln < 1e-12] = 1.0
        return n / ln[:, None]

    def tris(self):
        return sum(len(f) - 2 for f in self.f)

    # -- blender köprüsü
    def to_object(self, name="tmp"):
        mesh = bpy.data.meshes.new(name)
        mesh.from_pydata([tuple(p) for p in self.v], [], self.f)
        layer = mesh.color_attributes.new("c", "FLOAT_COLOR", "POINT")
        rgba = np.concatenate([self.c, self.a[:, None]], axis=1).astype(np.float32)
        layer.data.foreach_set("color", rgba.ravel())
        mesh.update()
        ob = bpy.data.objects.new(name, mesh)
        bpy.context.scene.collection.objects.link(ob)
        return ob

    def modify(self, *mods, keep_color=True):
        """mods: (tip, {özellikler}) çiftleri; değiştiricileri uygular."""
        ob = self.to_object()
        for kind, props in mods:
            m = ob.modifiers.new(kind.lower(), kind)
            for key, val in props.items():
                setattr(m, key, val)
        g = from_object(ob)
        if not keep_color:
            g.c[:] = self.c[0] if len(self.c) else 1.0
            g.a[:] = 1.0
        g.m = [self.m[0] if self.m else "satin"] * len(g.f)
        bpy.data.objects.remove(ob, do_unlink=True)
        return g

    def subsurf(self, levels=1):
        return self.modify(("SUBSURF", {"levels": levels, "render_levels": levels}))

    def bevel(self, width=0.02, segments=3, angle=35):
        return self.modify(("BEVEL", {"width": width, "segments": segments, "limit_method": "ANGLE",
                                      "angle_limit": math.radians(angle)}))

    def solidify(self, thickness=0.03, offset=0.0):
        return self.modify(("SOLIDIFY", {"thickness": thickness, "offset": offset}))

    def decimate(self, ratio):
        return self.modify(("DECIMATE", {"ratio": ratio}))

    def cut(self, other):
        """Boole farkı."""
        return boolean(self, other, "DIFFERENCE")

    def split_long(self, max_len):
        """Uzun kenarları böler (köşe gölgesinin çözünürlüğü için)."""
        bm = bmesh.new()
        vs = [bm.verts.new(p) for p in self.v]
        lay = bm.verts.layers.float_color.new("c")
        for i, bv in enumerate(vs):
            bv[lay] = (*self.c[i], self.a[i])
        for face in self.f:
            try:
                bm.faces.new([vs[i] for i in face])
            except ValueError:
                pass
        for _ in range(6):
            edges = [e for e in bm.edges if e.calc_length() > max_len]
            if not edges:
                break
            bmesh.ops.subdivide_edges(bm, edges=edges, cuts=1, use_grid_fill=True)
        bm.verts.index_update()
        g = Geo([tuple(bv.co) for bv in bm.verts], [[bv.index for bv in fc.verts] for fc in bm.faces])
        cols = np.array([tuple(bv[lay]) for bv in bm.verts])
        g.c, g.a = cols[:, :3], cols[:, 3]
        g.m = [self.m[0]] * len(g.f)
        bm.free()
        return g


def join(geos):
    geos = [g for g in flat(geos) if g is not None and len(g.v)]
    out = Geo(np.concatenate([g.v for g in geos]), [])
    out.c = np.concatenate([g.c for g in geos])
    out.a = np.concatenate([g.a for g in geos])
    out.m = []
    if any(g.uv is not None for g in geos):
        out.uv = np.concatenate([g.uv if g.uv is not None else np.zeros((len(g.v), 2)) for g in geos])
    base = 0
    for g in geos:
        fbase = len(out.f)
        out.f.extend(tuple(i + base for i in face) for face in g.f)
        out.m.extend(g.m)
        for k, val in g.fc.items():
            out.fc[k + fbase] = val
        base += len(g.v)
    return out


def flat(items):
    for it in items:
        if isinstance(it, (list, tuple)):
            yield from flat(it)
        else:
            yield it


def from_object(ob):
    dg = bpy.context.evaluated_depsgraph_get()
    dg.update()
    me = bpy.data.meshes.new_from_object(ob.evaluated_get(dg), depsgraph=dg)
    g = from_mesh(me)
    bpy.data.meshes.remove(me)
    return g


def from_mesh(me):
    v = np.empty(len(me.vertices) * 3)
    me.vertices.foreach_get("co", v)
    g = Geo(v.reshape(-1, 3), [tuple(p.vertices) for p in me.polygons])
    if "c" in me.color_attributes and me.color_attributes["c"].domain == "POINT":
        cols = np.empty(len(me.vertices) * 4, dtype=np.float32)
        me.color_attributes["c"].data.foreach_get("color", cols)
        cols = cols.reshape(-1, 4)
        g.c, g.a = cols[:, :3].astype(float), cols[:, 3].astype(float)
    return g


def boolean(a, b, op="DIFFERENCE"):
    oa, ob = a.to_object("a"), b.to_object("b")
    m = oa.modifiers.new("b", "BOOLEAN")
    m.operation, m.object, m.solver = op, ob, "EXACT"
    g = from_object(oa)
    g.m = [a.m[0]] * len(g.f)
    bpy.data.objects.remove(oa, do_unlink=True)
    bpy.data.objects.remove(ob, do_unlink=True)
    return g


# ---------------------------------------------------------------------------
# İlkel şekiller
# ---------------------------------------------------------------------------


def sphere(r=0.5, seg=24, rings=14, sx=1.0, sy=1.0, sz=1.0):
    pts, faces = [], []
    for i in range(1, rings):
        ph = math.pi * i / rings
        for j in range(seg):
            th = TAU * j / seg
            pts.append((r * sx * math.sin(ph) * math.cos(th), r * sy * math.sin(ph) * math.sin(th), r * sz * math.cos(ph)))
    top, bot = len(pts), len(pts) + 1
    pts += [(0, 0, r * sz), (0, 0, -r * sz)]
    for i in range(rings - 2):
        for j in range(seg):
            a, b = i * seg + j, i * seg + (j + 1) % seg
            faces.append((a, a + seg, b + seg, b))
    for j in range(seg):
        faces.append((top, j, (j + 1) % seg))
        last = (rings - 2) * seg
        faces.append((bot, last + (j + 1) % seg, last + j))
    return Geo(pts, faces)


def ico(r=0.5, sub=3):
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=r)
    bm.verts.index_update()
    g = Geo([tuple(v.co) for v in bm.verts], [[v.index for v in f.verts] for f in bm.faces])
    bm.free()
    return g


def _axis_points(h, r, seg, step):
    r = min(r, h)
    inner = h - r
    left = [-(inner + r * math.tan(math.pi / 4 * k / seg)) for k in range(seg, 0, -1)]
    n = max(1, int(math.ceil(2 * inner / step))) if inner > 1e-6 else 0
    mid = [-inner + 2 * inner * k / n for k in range(n + 1)] if n else [0.0]
    right = [-x for x in reversed(left)]
    return left + mid + right


def rbox(sx=1.0, sy=1.0, sz=1.0, r=0.1, seg=4, step=0.25):
    """Köşeleri küresel yuvarlatılmış kutu (merkezde)."""
    h = np.array([sx, sy, sz]) / 2.0
    r = min(r, h.min())
    ax = [_axis_points(h[i], r, seg, step) for i in range(3)]
    inner = h - r
    index, pts, faces = {}, [], []

    def vid(p):
        key = tuple(int(round(x * 1e5)) for x in p)
        if key not in index:
            q = np.clip(p, -inner, inner)
            d = np.array(p) - q
            ln = np.linalg.norm(d)
            index[key] = len(pts)
            pts.append(q + d / ln * r if ln > 1e-9 else np.array(p, dtype=float))
        return index[key]

    for axis in range(3):
        u, w = (axis + 1) % 3, (axis + 2) % 3
        for sign in (-1, 1):
            for i in range(len(ax[u]) - 1):
                for j in range(len(ax[w]) - 1):
                    quad = []
                    for du, dw in ((0, 0), (1, 0), (1, 1), (0, 1)):
                        p = [0.0, 0.0, 0.0]
                        p[axis] = sign * h[axis]
                        p[u] = ax[u][i + du]
                        p[w] = ax[w][j + dw]
                        quad.append(vid(p))
                    faces.append(tuple(quad) if sign > 0 else tuple(reversed(quad)))
    return Geo(pts, faces)


def profile(points, seg=5, step=None):
    """(r, z[, yuvarlama]) noktalarından yumuşatılmış profil çıkarır."""
    pts = [np.array(p[:2], dtype=float) for p in points]
    rad = [p[2] if len(p) > 2 else 0.0 for p in points]
    out = []
    for i, p in enumerate(pts):
        if rad[i] <= 0 or i == 0 or i == len(pts) - 1:
            out.append(p)
            continue
        a, b = pts[i - 1] - p, pts[i + 1] - p
        la, lb = np.linalg.norm(a), np.linalg.norm(b)
        t = min(rad[i], la * 0.499, lb * 0.499)
        p1, p2 = p + a / la * t, p + b / lb * t
        for k in range(seg + 1):
            s = k / seg
            out.append((1 - s) ** 2 * p1 + 2 * s * (1 - s) * p + s * s * p2)
    if step:
        res = [out[0]]
        for q in out[1:]:
            d = np.linalg.norm(q - res[-1])
            n = max(1, int(math.ceil(d / step)))
            s0 = res[-1]
            for k in range(1, n + 1):
                res.append(s0 + (q - s0) * k / n)
        out = res
    return [tuple(p) for p in out]


def lathe(prof, seg=28, arc=TAU):
    """Profili Z ekseni etrafında döndürür. prof: [(r, z)] aşağıdan yukarıya, dıştan."""
    pts, faces, rows = [], [], []
    closed = abs(arc - TAU) < 1e-6
    n = seg if closed else seg + 1
    for r, z in prof:
        if r < 1e-6:
            rows.append([len(pts)] * n)
            pts.append((0, 0, z))
        else:
            rows.append(list(range(len(pts), len(pts) + n)))
            for j in range(n):
                th = arc * j / seg
                pts.append((r * math.cos(th), r * math.sin(th), z))
    for i in range(len(rows) - 1):
        for j in range(seg):
            k = (j + 1) % n if closed else j + 1
            a, b, c, d = rows[i][j], rows[i][k], rows[i + 1][k], rows[i + 1][j]
            quad = []
            for x in (a, b, c, d):
                if x not in quad:
                    quad.append(x)
            if len(quad) >= 3:
                faces.append(tuple(quad))
    return Geo(pts, faces)


def cyl(r=0.5, h=1.0, r2=None, bev=0.04, seg=28, bseg=3, step=None):
    """Kenarı yuvarlatılmış silindir / koni (tabanı z=0)."""
    r2 = r if r2 is None else r2
    p = [(0, 0), (r, 0, bev), (r2, h, bev), (0, h)] if r2 > 1e-6 else [(0, 0), (r, 0, bev), (0, h)]
    return lathe(profile(p, bseg, step), seg)


def torus(R=0.5, r=0.1, seg=32, sides=12, arc=TAU, sz=1.0):
    pts, faces = [], []
    closed = abs(arc - TAU) < 1e-6
    n = seg if closed else seg + 1
    for i in range(n):
        th = arc * i / seg
        for j in range(sides):
            ph = TAU * j / sides
            rr = R + r * math.cos(ph)
            pts.append((rr * math.cos(th), rr * math.sin(th), r * sz * math.sin(ph)))
    for i in range(seg):
        k = (i + 1) % n if closed else i + 1
        for j in range(sides):
            jj = (j + 1) % sides
            faces.append((i * sides + j, k * sides + j, k * sides + jj, i * sides + jj))
    g = Geo(pts, faces)
    if not closed:
        for i, sgn in ((0, -1), (n - 1, 1)):
            th = arc * i / seg
            cap = sphere(r, sides, max(6, sides // 2)).move(R * math.cos(th), R * math.sin(th), 0)
            g = join([g, cap])
    return g


def catmull(points, per=8, closed=False):
    p = [np.array(q, dtype=float) for q in points]
    n = len(p)
    out = []
    rng = range(n if closed else n - 1)
    for i in rng:
        p0 = p[(i - 1) % n] if closed or i > 0 else 2 * p[0] - p[1]
        p1, p2 = p[i], p[(i + 1) % n]
        p3 = p[(i + 2) % n] if closed or i + 2 < n else 2 * p[-1] - p[-2]
        for k in range(per):
            t = k / per
            out.append(0.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t
                              + (-p0 + 3 * p1 - 3 * p2 + p3) * t ** 3))
    if not closed:
        out.append(p[-1])
    return out


def tube(points, r=0.05, seg=12, per=6, closed=False, smooth=True, cap=True, flat_y=1.0):
    """Yol boyunca süpürülen, uçları yuvarlak boru. r: sayı veya yol boyunca liste."""
    path = catmull(points, per, closed) if smooth and len(points) > 2 else [np.array(q, float) for q in points]
    n = len(path)
    if isinstance(r, (int, float)):
        radii = [float(r)] * n
    else:
        xs = np.linspace(0, 1, len(r))
        radii = list(np.interp(np.linspace(0, 1, n), xs, r))
    tang = []
    for i in range(n):
        a = path[(i - 1) % n] if closed or i > 0 else path[0]
        b = path[(i + 1) % n] if closed or i < n - 1 else path[-1]
        d = b - a
        tang.append(d / max(1e-9, np.linalg.norm(d)))
    up = np.array([0, 0, 1.0]) if abs(tang[0][2]) < 0.9 else np.array([0, 1.0, 0])
    u = np.cross(tang[0], up)
    u /= np.linalg.norm(u)
    rings = []
    for i in range(n):
        if i > 0:
            q = Vector(tang[i - 1]).rotation_difference(Vector(tang[i]))
            u = np.array(q @ Vector(u))
        w = np.cross(tang[i], u)
        rings.append((path[i], u.copy(), w, radii[i], tang[i]))
    if cap and not closed:
        head, tail = [], []
        steps = max(2, seg // 4)
        p, uu, ww, rr, tt = rings[0]
        for k in range(steps, 0, -1):
            a = math.pi / 2 * k / steps
            head.append((p - tt * rr * math.sin(a), uu, ww, max(1e-4, rr * math.cos(a)), tt))
        p, uu, ww, rr, tt = rings[-1]
        for k in range(1, steps + 1):
            a = math.pi / 2 * k / steps
            tail.append((p + tt * rr * math.sin(a), uu, ww, max(1e-4, rr * math.cos(a)), tt))
        rings = head + rings + tail
    pts, faces = [], []
    for p, uu, ww, rr, _t in rings:
        for j in range(seg):
            th = TAU * j / seg
            pts.append(p + uu * rr * math.cos(th) + ww * rr * flat_y * math.sin(th))
    m = len(rings)
    for i in range(m if closed else m - 1):
        k = (i + 1) % m
        for j in range(seg):
            jj = (j + 1) % seg
            faces.append((i * seg + j, i * seg + jj, k * seg + jj, k * seg + j))
    if not closed:
        faces.append(tuple(reversed(range(seg))))
        faces.append(tuple(range((m - 1) * seg, m * seg)))
    return Geo(pts, faces)


def pillow(w, h, depth=0.1, r=0.1, edge=0.03, curve_x=0.0, curve_z=0.0, n=8, rings=5, back=True, bseg=4):
    """Yuvarlak dikdörtgen yastık (ekran, taban, düğme). XZ düzleminde, önü -Y'ye bakar."""
    half = min(w, h) / 2
    edge = min(edge, half * 0.9, depth)
    ins = [half * 0.96 * (1 - k / rings) + edge * (k / rings) for k in range(rings)]
    layers = [(d, 0.0) for d in ins]
    for k in range(bseg + 1):
        a = math.pi / 2 * k / bseg
        layers.append((edge * (1 - math.sin(a)), edge * (1 - math.cos(a))))
    layers.append((0.0, depth))
    pts, faces = [], []
    m = 4 * (n + 1)
    for d, y in layers:
        for x, z in rrect2(w - 2 * d, h - 2 * d, max(1e-3, min(r, half) - d), n):
            pts.append((x, y - depth / 2 + curve_x * x * x + curve_z * z * z, z))
    faces.append(tuple(range(m)))
    for i in range(len(layers) - 1):
        for j in range(m):
            jj = (j + 1) % m
            faces.append((i * m + j, (i + 1) * m + j, (i + 1) * m + jj, i * m + jj))
    if back:
        last = (len(layers) - 1) * m
        faces.append(tuple(reversed(range(last, last + m))))
    uv = [(p[0] / w + 0.5, p[2] / h + 0.5) for p in pts]
    return Geo(pts, faces, uv)


def sheet(fn, nu=12, nv=12, thick=0.0):
    """fn(u, v) -> nokta; isteğe bağlı kalınlık verilen yüzey."""
    pts, faces, uv = [], [], []
    for i in range(nu + 1):
        for j in range(nv + 1):
            pts.append(fn(i / nu, j / nv))
            uv.append((i / nu, j / nv))
    for i in range(nu):
        for j in range(nv):
            a = i * (nv + 1) + j
            faces.append((a, a + nv + 1, a + nv + 2, a + 1))
    g = Geo(pts, faces, uv)
    if thick > 0:
        n = g.normals()
        m = len(g.v)
        back = g.v - n * thick
        v = np.concatenate([g.v, back])
        f = list(g.f) + [tuple(x + m for x in reversed(face)) for face in g.f]
        rim = [i * (nv + 1) for i in range(nu + 1)] + [nu * (nv + 1) + j for j in range(1, nv + 1)] \
            + [i * (nv + 1) + nv for i in range(nu - 1, -1, -1)] + [j for j in range(nv - 1, 0, -1)]
        for k in range(len(rim)):
            a, b = rim[k], rim[(k + 1) % len(rim)]
            f.append((b, a, a + m, b + m))
        g = Geo(v, f, uv + uv)
    return g


def shape(polys, depth=0.2, bev=0.03, bseg=3, inset=True):
    """2B çokgen(ler)i yuvarlak pahlı kalın plakaya çevirir. İç içe çokgenler delik olur.

    Sonuç XZ düzlemindedir ve ön yüzü -Y yönüne bakar.
    """
    if polys and not isinstance(polys[0][0], (tuple, list, np.ndarray)):
        polys = [polys]
    cu = bpy.data.curves.new("s", "CURVE")
    cu.dimensions, cu.fill_mode = "2D", "BOTH"
    cu.extrude = max(0.0, depth / 2 - bev)
    cu.bevel_depth, cu.bevel_resolution = bev, bseg
    if inset:
        cu.offset = -bev
    for poly in _oriented(polys):
        sp = cu.splines.new("POLY")
        sp.points.add(len(poly) - 1)
        for i, p in enumerate(poly):
            sp.points[i].co = (p[0], p[1], 0, 1)
        sp.use_cyclic_u = True
    return _from_curve(cu)


def _area2(poly):
    return sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(poly, list(poly[1:]) + [poly[0]])) / 2


def _inside2(pt, poly):
    x, y, res = pt[0], pt[1], False
    for a, b in zip(poly, list(poly[1:]) + [poly[0]]):
        if (a[1] > y) != (b[1] > y) and x < (b[0] - a[0]) * (y - a[1]) / (b[1] - a[1]) + a[0]:
            res = not res
    return res


def _oriented(polys):
    """Dış çizgiler saat yönünün tersine, delikler saat yönüne çevrilir (pah hep içe bakar)."""
    out = []
    for i, poly in enumerate(polys):
        poly = [p for k, p in enumerate(poly) if k == 0 or math.dist(p, poly[k - 1]) > 1e-6]
        if len(poly) > 1 and math.dist(poly[0], poly[-1]) < 1e-6:
            poly = poly[:-1]
        depth = sum(1 for j, other in enumerate(polys) if j != i and _inside2(poly[0], other))
        want = 1 if depth % 2 == 0 else -1
        out.append(poly if _area2(poly) * want > 0 else list(reversed(poly)))
    return out


def _from_curve(cu):
    ob = bpy.data.objects.new("c", cu)
    bpy.context.scene.collection.objects.link(ob)
    g = from_object(ob)
    bpy.data.objects.remove(ob, do_unlink=True)
    bpy.data.curves.remove(cu)
    g = weld(g, 1e-5)
    return g.rot(90, 0, 0)


_fonts = {}


def text(string, size=1.0, depth=0.2, bev=0.03, bseg=3, align="CENTER", spacing=1.0, font=None, offset=0.0):
    path = font or FONT_PATH
    if path not in _fonts:
        _fonts[path] = bpy.data.fonts.load(path)
    cu = bpy.data.curves.new("t", "FONT")
    cu.body, cu.font, cu.size = string, _fonts[path], size
    cu.align_x, cu.align_y = align, "CENTER"
    cu.space_character = spacing
    cu.extrude = max(0.0, depth / 2 - bev)
    cu.bevel_depth, cu.bevel_resolution, cu.offset = bev, bseg, offset
    cu.resolution_u = 6
    return _from_curve(cu)


def weld(g, dist=1e-4):
    bm = bmesh.new()
    vs = [bm.verts.new(p) for p in g.v]
    for face in g.f:
        if len(set(face)) >= 3:
            try:
                bm.faces.new([vs[i] for i in face])
            except ValueError:
                pass
    bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=dist)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    bm.verts.index_update()
    out = Geo([tuple(v.co) for v in bm.verts], [[v.index for v in f.verts] for f in bm.faces])
    bm.free()
    return out


def clay(geos, voxel=0.04, smooth=6, factor=0.5, ratio=None, target=None):
    """Parçaları tek hamur gibi kaynaştırır (voxel remesh + yumuşatma + sadeleştirme)."""
    g = join(geos) if isinstance(geos, (list, tuple)) else geos
    ob = g.to_object()
    m = ob.modifiers.new("r", "REMESH")
    m.mode, m.voxel_size, m.use_smooth_shade = "VOXEL", voxel, True
    if smooth:
        s = ob.modifiers.new("s", "SMOOTH")
        s.iterations, s.factor = smooth, factor
    out = from_object(ob)
    if target:
        ratio = min(1.0, target / max(1, out.tris()))
    bpy.data.objects.remove(ob, do_unlink=True)
    if ratio and ratio < 1.0:
        out = out.modify(("DECIMATE", {"ratio": ratio}))
    out.c[:] = 1.0
    out.a[:] = 1.0
    return out


# -- 2B yardımcılar ---------------------------------------------------------


def circle2(r, n=32, cx=0.0, cy=0.0, a0=0.0, a1=TAU, sy=1.0):
    full = abs((a1 - a0) - TAU) < 1e-6
    k = n if full else n + 1
    return [(cx + r * math.cos(a0 + (a1 - a0) * i / n), cy + r * sy * math.sin(a0 + (a1 - a0) * i / n)) for i in range(k)]


def rrect2(w, h, r, n=6, cx=0.0, cy=0.0):
    pts = []
    for sx, sy, a in ((1, 1, 0), (-1, 1, 90), (-1, -1, 180), (1, -1, 270)):
        ox, oy = cx + sx * (w / 2 - r), cy + sy * (h / 2 - r)
        for i in range(n + 1):
            t = math.radians(a + 90 * i / n)
            pts.append((ox + r * math.cos(t), oy + r * math.sin(t)))
    return pts


def round_poly(points, r, n=5):
    """Çokgen köşelerini yuvarlar. r sayı ya da köşe başına liste."""
    pts = [np.array(p, dtype=float) for p in points]
    m = len(pts)
    out = []
    for i, p in enumerate(pts):
        rr = r[i] if isinstance(r, (list, tuple)) else r
        a, b = pts[i - 1] - p, pts[(i + 1) % m] - p
        la, lb = np.linalg.norm(a), np.linalg.norm(b)
        t = min(rr, la * 0.49, lb * 0.49)
        if t <= 1e-6:
            out.append(tuple(p))
            continue
        p1, p2 = p + a / la * t, p + b / lb * t
        for k in range(n + 1):
            s = k / n
            out.append(tuple((1 - s) ** 2 * p1 + 2 * s * (1 - s) * p + s * s * p2))
    return out


def star2(r1=0.5, r2=0.25, n=5, rot=90.0, rnd=0.08, soft=5):
    """Yuvarlak uçlu yıldız. soft: köşe başına parça sayısı (küçük süslerde 2 yeter)."""
    pts = []
    for i in range(n * 2):
        a = math.radians(rot) + math.pi * i / n
        r = r1 if i % 2 == 0 else r2
        pts.append((r * math.cos(a), r * math.sin(a)))
    return round_poly(pts, rnd, soft)


def heart2(w=1.0, n=48):
    pts = []
    for i in range(n):
        t = TAU * i / n
        x = 16 * math.sin(t) ** 3
        y = 13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t)
        pts.append((x / 32 * w, (y + 2.5) / 32 * w))
    return pts


def shield2(w=1.0, h=1.15, n=8):
    left = [tuple(p[:2]) for p in catmull([(-w / 2, h * 0.37, 0), (-w * 0.5, h * 0.02, 0), (-w * 0.33, -h * 0.28, 0), (0, -h * 0.5, 0)], n)]
    right = [(-x, y) for x, y in reversed(left)]
    return [(w * 0.27, h * 0.41), (0, h * 0.5), (-w * 0.27, h * 0.41)] + left + right[1:]


def bolt2(s=1.0):
    pts = [(0.10, 0.5), (-0.30, -0.06), (-0.04, -0.06), (-0.12, -0.5), (0.30, 0.10), (0.04, 0.10), (0.20, 0.5)]
    return round_poly([(x * s, y * s) for x, y in pts], 0.04 * s)


def check2(s=1.0):
    pts = [(-0.42, 0.0), (-0.28, 0.14), (-0.12, -0.02), (0.28, 0.38), (0.42, 0.24), (-0.12, -0.32)]
    return round_poly([(x * s, y * s) for x, y in pts], 0.05 * s)


def cross2(s=1.0, w=0.24):
    a, b = 0.5 * s, w * s / 2
    pts = [(-b, a), (b, a), (b, b), (a, b), (a, -b), (b, -b), (b, -a), (-b, -a), (-b, -b), (-a, -b), (-a, b), (-b, b)]
    return round_poly(pts, 0.05 * s)


def arrow2(s=1.0):
    pts = [(-0.5, 0.16), (0.02, 0.16), (0.02, 0.40), (0.5, 0.0), (0.02, -0.40), (0.02, -0.16), (-0.5, -0.16)]
    return round_poly([(x * s, y * s) for x, y in pts], 0.05 * s)


def arcband2(r, w, a0, a1, n=16):
    """Uçları yuvarlak yay bandı (Wi-Fi çizgileri gibi)."""
    a0, a1 = math.radians(a0), math.radians(a1)
    outer = [((r + w / 2) * math.cos(a0 + (a1 - a0) * i / n), (r + w / 2) * math.sin(a0 + (a1 - a0) * i / n)) for i in range(n + 1)]
    inner = [((r - w / 2) * math.cos(a1 - (a1 - a0) * i / n), (r - w / 2) * math.sin(a1 - (a1 - a0) * i / n)) for i in range(n + 1)]

    def cap(a, start):
        cx, cy = r * math.cos(a), r * math.sin(a)
        return [(cx + w / 2 * math.cos(start + math.pi * k / 6), cy + w / 2 * math.sin(start + math.pi * k / 6)) for k in range(1, 6)]

    return outer + cap(a1, a1) + inner + cap(a0, a0 + math.pi)


# ---------------------------------------------------------------------------
# Model: düğümler, AO pişirme, dışa aktarma
# ---------------------------------------------------------------------------


class Model:
    def __init__(self, name):
        self.name = name
        self.nodes = []

    def node(self, name, geos, origin=(0, 0, 0), parent=None):
        """Eklem noktası 'origin' olan parça ekler; geometriler model uzayındadır."""
        g = join(geos if isinstance(geos, (list, tuple)) else [geos]) if geos is not None else None
        self.nodes.append({"name": name, "geo": g, "origin": np.array(origin, dtype=float), "parent": parent})
        return self

    def tris(self):
        return sum(n["geo"].tris() for n in self.nodes if n["geo"] is not None)

    def bounds(self):
        pts = np.concatenate([n["geo"].v for n in self.nodes if n["geo"] is not None])
        return pts.min(axis=0), pts.max(axis=0)

    # -- ortam gölgesi
    def bake(self, rays=40, dist=None, strength=1.0, ground=None, floor=0.42, skip=(), sky=0.10, seed=3):
        nodes = [n for n in self.nodes if n["geo"] is not None]
        lo, hi = self.bounds()
        size = float(np.linalg.norm(hi - lo))
        dist = dist or size * 0.33
        verts, polys = [], []
        for n in nodes:
            if n["name"] in skip:
                continue
            base = len(verts)
            verts.extend(Vector(p) for p in n["geo"].v)
            polys.extend(tuple(i + base for i in f) for f, m in zip(n["geo"].f, n["geo"].m) if m != "glass")
        if ground is not None:
            g = size * 4
            base = len(verts)
            verts += [Vector((-g, -g, ground)), Vector((g, -g, ground)), Vector((g, g, ground)), Vector((-g, g, ground))]
            polys.append((base, base + 1, base + 2, base + 3))
        tree = BVHTree.FromPolygons(verts, polys, epsilon=0.0)
        rng = random.Random(seed)
        dirs = []
        for k in range(rays):
            u1, u2 = (k + 0.5) / rays, (k * 0.61803398875 + rng.random() * 0.05) % 1.0
            rr, th = math.sqrt(u1), TAU * u2
            dirs.append((rr * math.cos(th), rr * math.sin(th), math.sqrt(max(0.0, 1 - u1))))
        for n in nodes:
            geo = n["geo"]
            nor = geo.normals()
            occ = np.zeros(len(geo.v))
            eps = size * 0.0015
            for i, p in enumerate(geo.v):
                nn = Vector(nor[i])
                if nn.length < 0.5:
                    continue
                t = nn.orthogonal().normalized()
                b = nn.cross(t)
                o = Vector(p) + nn * eps
                hit = 0.0
                for dx, dy, dz in dirs:
                    d = t * dx + b * dy + nn * dz
                    loc, hn, _idx, dd = tree.ray_cast(o, d, dist)
                    if loc is not None:
                        k = 1.0 - dd / dist
                        hit += k * k * (3 - 2 * k) if hn.dot(d) < 0 else 0.75
                occ[i] = hit / rays
            # Tek köşelik lekeleri yumuşat.
            occ = _smooth_values(geo, occ, 2)
            ao = np.clip(1.0 - occ * 1.35 * strength, floor, 1.0)
            geo.ao = ao
            geo.sky = sky * nor[:, 2]
        return self

    # -- blender sahnesi
    def build(self):
        reset_scene()
        made = {}
        for n in self.nodes:
            ob = _make_object(n)
            made[n["name"]] = ob
            bpy.context.scene.collection.objects.link(ob)
            org = {m["name"]: m["origin"] for m in self.nodes}
            if n["parent"]:
                ob.parent = made[n["parent"]]
                ob.location = Vector(n["origin"] - org[n["parent"]])
            else:
                ob.location = Vector(n["origin"])
        bpy.context.view_layer.update()
        return made

    def export(self, out_dir=OUT_DIR):
        os.makedirs(out_dir, exist_ok=True)
        path = os.path.join(out_dir, self.name + ".glb")
        self.build()
        bpy.ops.export_scene.gltf(
            filepath=path, export_format="GLB", export_yup=True, export_apply=False,
            export_animations=False, export_skins=False, export_morph=False, export_cameras=False,
            export_lights=False, export_vertex_color="ACTIVE", export_all_vertex_colors=False,
            export_materials="EXPORT", export_image_format="NONE", export_texcoords=True,
            export_normals=True, export_tangents=False, check_existing=False)
        return path


def _smooth_values(geo, val, iters):
    n = len(geo.v)
    ei, ej = [], []
    for f in geo.f:
        for k in range(len(f)):
            ei.append(f[k])
            ej.append(f[(k + 1) % len(f)])
    ei, ej = np.array(ei), np.array(ej)
    cnt = np.zeros(n)
    np.add.at(cnt, ei, 1)
    np.add.at(cnt, ej, 1)
    cnt[cnt == 0] = 1
    for _ in range(iters):
        acc = np.zeros(n)
        np.add.at(acc, ei, val[ej])
        np.add.at(acc, ej, val[ei])
        val = 0.5 * val + 0.5 * acc / cnt
    return val


MAT_LOOK = {
    # ad: (metalik, pürüz, kaplama, parlama gücü, saydamlık)
    "matte": (0.0, 0.85, 0.0, 0.0, 1.0),
    "satin": (0.0, 0.48, 0.1, 0.0, 1.0),
    "gloss": (0.0, 0.16, 0.8, 0.0, 1.0),
    "shine": (0.0, 0.16, 0.8, 0.0, 1.0),
    "metal": (1.0, 0.28, 0.0, 0.0, 1.0),
    "emit": (0.0, 0.4, 0.0, 2.2, 1.0),
    "glass": (0.0, 0.05, 0.0, 0.0, 0.25),
    "leaf": (0.0, 0.7, 0.0, 0.0, 1.0),
    "cloth": (0.0, 0.8, 0.0, 0.0, 1.0),
    "drape": (0.0, 0.8, 0.0, 0.0, 1.0),
    "face": (0.0, 0.12, 0.8, 0.0, 1.0),
}


def material(name):
    key = "m_" + name
    if key in bpy.data.materials:
        return bpy.data.materials[key]
    m = bpy.data.materials.new(key)
    look = MAT_LOOK.get(name, MAT_LOOK["satin"])
    nt = m.node_tree
    b = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    at = nt.nodes.new("ShaderNodeVertexColor")
    at.layer_name = "view"
    nt.links.new(at.outputs["Color"], b.inputs["Base Color"])
    b.inputs["Metallic"].default_value = look[0]
    b.inputs["Roughness"].default_value = look[1]
    b.inputs["Coat Weight"].default_value = look[2]
    if look[3] > 0:
        nt.links.new(at.outputs["Color"], b.inputs["Emission Color"])
        b.inputs["Emission Strength"].default_value = look[3]
    if look[4] < 1:
        b.inputs["Alpha"].default_value = look[4]
    return m


def shaded_colors(geo):
    """Köşe başına son renk (sRGB): AO doygun koyuya çekilir, tepe hafif ısıtılır."""
    lin = to_lin(geo.c)
    ao = getattr(geo, "ao", None)
    return lin, ao


def _apply_shade(lin, ao, sky, emit):
    if ao is not None and not emit:
        dark = (lin ** 1.28) * 0.50
        lin = dark + (lin - dark) * ao[..., None]
        lin = lin * (1.0 + sky[..., None] * np.array([1.0, 0.98, 0.9]))
    return np.clip(lin, 0, 1)


def _make_object(n):
    g = n["geo"]
    if g is None:
        return bpy.data.objects.new(n["name"], None)
    mesh = bpy.data.meshes.new(n["name"])
    mesh.from_pydata([tuple(p - n["origin"]) for p in g.v], [], g.f)
    slots = []
    for m in g.m:
        if m not in slots:
            slots.append(m)
    for s in slots:
        mesh.materials.append(material(s))
    idx = np.array([slots.index(m) for m in g.m], dtype=np.int32)
    mesh.polygons.foreach_set("material_index", idx)
    mesh.polygons.foreach_set("use_smooth", np.ones(len(g.f), dtype=bool))
    corner_v = np.empty(len(mesh.loops), dtype=np.int32)
    mesh.loops.foreach_get("vertex_index", corner_v)
    corner_f = np.repeat(np.arange(len(g.f)), [len(f) for f in g.f])
    c = g.c[corner_v].copy()
    if g.fc:
        for fi, col in g.fc.items():
            c[corner_f == fi] = col
    lin = to_lin(c)
    ao = getattr(g, "ao", None)
    if ao is not None:
        emit = np.array([m in ("emit",) for m in g.m])[corner_f]
        shaded = _apply_shade(lin, ao[corner_v], g.sky[corner_v], False)
        lin = np.where(emit[:, None], lin, shaded)
    alpha = g.a[corner_v][:, None]
    # "view": doğrusal renk (Cycles önizlemesi). "Col": sRGB sayılar, oyunda vertex_color_is_srgb ile okunur.
    for key, arr in (("view", lin), ("Col", to_srgb(lin))):
        layer = mesh.color_attributes.new(key, "FLOAT_COLOR", "CORNER")
        layer.data.foreach_set("color", np.concatenate([arr, alpha], axis=1).astype(np.float32).ravel())
    mesh.color_attributes.active_color = mesh.color_attributes["Col"]
    mesh.color_attributes.render_color_index = mesh.color_attributes.find("Col")
    if g.uv is not None:
        uvl = mesh.uv_layers.new(name="UVMap")
        uvl.data.foreach_set("uv", g.uv[corner_v].astype(np.float32).ravel())
    mesh.set_sharp_from_angle(angle=math.radians(getattr(g, "sharp", 52)))
    mesh.validate(clean_customdata=False)
    mesh.update()
    return bpy.data.objects.new(n["name"], mesh)


def reset_scene():
    for ob in list(bpy.data.objects):
        bpy.data.objects.remove(ob, do_unlink=True)
    for coll in (bpy.data.meshes, bpy.data.curves, bpy.data.lights, bpy.data.cameras, bpy.data.materials):
        for block in list(coll):
            coll.remove(block)


# ---------------------------------------------------------------------------
# Önizleme (Cycles)
# ---------------------------------------------------------------------------


def setup_render(w, h, samples=24, transparent=False, bg="#bfe3f7", bg_strength=0.9):
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = samples
    sc.cycles.use_denoising = True
    sc.cycles.use_adaptive_sampling = True
    sc.cycles.max_bounces = 5
    sc.render.resolution_x, sc.render.resolution_y, sc.render.resolution_percentage = w, h, 100
    sc.render.film_transparent = transparent
    sc.render.image_settings.file_format = "PNG"
    sc.render.image_settings.color_mode = "RGBA" if transparent else "RGB"
    sc.view_settings.view_transform = "Standard"
    world = sc.world or bpy.data.worlds.new("w")
    sc.world = world
    nt = world.node_tree
    node = next((n for n in nt.nodes if n.type == "BACKGROUND"), None)
    node.inputs["Color"].default_value = (*to_lin(hexc(bg)), 1)
    node.inputs["Strength"].default_value = bg_strength
    return sc


def add_sun(rot=(48, 12, -38), energy=3.2, angle=6, color="#fff2dc"):
    li = bpy.data.lights.new("sun", "SUN")
    li.energy, li.angle, li.color = energy, math.radians(angle), tuple(to_lin(hexc(color)))
    ob = bpy.data.objects.new("sun", li)
    ob.rotation_euler = [math.radians(a) for a in rot]
    bpy.context.scene.collection.objects.link(ob)
    return ob


def add_camera(lo, hi, yaw=28, pitch=16, fov=28, margin=1.12, aspect=1.0):
    center = (np.array(lo) + np.array(hi)) / 2
    radius = float(np.linalg.norm(np.array(hi) - np.array(lo)) / 2)
    cam = bpy.data.cameras.new("cam")
    cam.lens_unit = "FOV"
    cam.angle = math.radians(fov)
    dist = radius * margin / math.sin(math.radians(fov) / 2)
    cy, cp = math.radians(yaw), math.radians(pitch)
    d = Vector((math.sin(cy) * math.cos(cp), -math.cos(cy) * math.cos(cp), math.sin(cp)))
    ob = bpy.data.objects.new("cam", cam)
    ob.location = Vector(center) + d * dist
    ob.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler()
    cam.clip_end = dist * 6
    bpy.context.scene.collection.objects.link(ob)
    bpy.context.scene.camera = ob
    return ob


def render_model(model, path, size=360, samples=20, yaw=28, pitch=16, ground=True, transparent=False, margin=1.0):
    model.build()
    lo, hi = model.bounds()
    setup_render(size, size, samples, transparent)
    add_sun()
    add_camera(lo, hi, yaw, pitch, margin=margin)
    if ground:
        g = float(np.linalg.norm(hi - lo)) * 8
        me = bpy.data.meshes.new("ground")
        me.from_pydata([(-g, -g, 0), (g, -g, 0), (g, g, 0), (-g, g, 0)], [], [(0, 1, 2, 3)])
        ob = bpy.data.objects.new("ground", me)
        ob.location = (0, 0, float(lo[2]) - 0.001)
        m = bpy.data.materials.new("ground")
        b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
        b.inputs["Base Color"].default_value = (*to_lin(hexc("#e9f3f8")), 1)
        b.inputs["Roughness"].default_value = 0.9
        me.materials.append(m)
        bpy.context.scene.collection.objects.link(ob)
    bpy.context.scene.render.filepath = path
    bpy.ops.render.render(write_still=True)
    return path


def montage(paths, out, cols=6, label=True):
    from PIL import Image, ImageDraw, ImageFont
    ims = [Image.open(p).convert("RGB") for p in paths if os.path.exists(p)]
    if not ims:
        return
    w, h = ims[0].size
    rows = (len(ims) + cols - 1) // cols
    sheet_im = Image.new("RGB", (w * min(cols, len(ims)), rows * h), (230, 240, 245))
    d = ImageDraw.Draw(sheet_im)
    font = ImageFont.truetype(FONT_PATH, 20)
    for i, im in enumerate(ims):
        x, y = (i % cols) * w, (i // cols) * h
        sheet_im.paste(im, (x, y))
        if label:
            d.text((x + 8, y + 4), os.path.splitext(os.path.basename(paths[i]))[0], font=font, fill=(60, 50, 90))
    sheet_im.save(out)
