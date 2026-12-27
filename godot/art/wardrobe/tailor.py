"""Sewing tools: every piece of clothing is a handful of parts, each a mesh with a colour, a trim
colour and a kind of cloth. Positions are in Godot axes, metres, around the piece's own anchor.

What the shader reads per point: COLOR rgb is the cloth and a the sway; UV is (metres into the trim,
kind); UV2 is (contact shade, how far along the grain); CUSTOM0 is the trim colour and,
for striped cloth, how wide a pair of stripes is."""
import math
import os

import bmesh
import bpy
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

from parts import blob, cord, face_normals, frame, lattice
from sdf import spline, turn, unit, v3
from species import srgb

FELT, KNIT, GLOSS, METAL, FLUFF, GLOW = range(6)
TAU = 2 * math.pi


class Part:
    def __init__(self, p, n, faces, color, kind=FELT, trim=None, trim_color=None, grain=None, sway=None, stripe=0.0):
        self.p, self.n, self.faces = np.asarray(p, dtype=np.float64), unit(n), [tuple(int(i) for i in f) for f in faces]
        m = len(self.p)
        self.color = np.broadcast_to(np.asarray(srgb(color) if isinstance(color, str) else color), (m, 3)).copy()
        self.kind = float(kind)
        self.stripe = stripe        # width of a repeat along the grain, in metres
        self.trim = np.full(m, -0.5) if trim is None else np.asarray(trim, dtype=np.float64)
        self.trim_color = srgb(trim_color or "ffffff")
        self.grain = np.zeros(m) if grain is None else np.asarray(grain, dtype=np.float64)
        self.sway = np.zeros(m) if sway is None else np.broadcast_to(np.asarray(sway, dtype=np.float64), m).copy()

    def move(self, at=(0, 0, 0), rot=None, size=1.0):
        rot = np.eye(3) if rot is None else rot
        size = np.broadcast_to(np.asarray(size, dtype=np.float64), 3)
        self.p = (self.p * size) @ rot.T + np.asarray(at)
        self.n = unit(self.n / size) @ rot.T
        return self

    def flip(self):
        """The mirror image, for the animal's other side."""
        other = Part(self.p * (-1, 1, 1), self.n * (-1, 1, 1), [f[::-1] for f in self.faces], self.color, self.kind)
        other.stripe = self.stripe
        other.trim, other.trim_color, other.grain, other.sway = self.trim.copy(), self.trim_color, self.grain.copy(), self.sway.copy()
        return other

    def swaying(self, field):
        self.sway = np.clip(field(self.p), 0, 1)
        return self

    def warp(self, f):
        self.p = f(self.p.copy())
        self.n = out_of(self.p, self.faces, self.n)
        return self


def out_of(p, faces, was):
    n = face_normals(p, [f if len(f) == 4 else (*f, f[2]) for f in faces])
    return np.where((n * was).sum(-1, keepdims=True) < 0, -n, n)


def right_way(p, faces, inside):
    """Normals and winding that face away from inside(p)."""
    n = face_normals(p, [f if len(f) == 4 else (*f, f[2]) for f in faces])
    if ((p - inside) * n).sum() < 0:
        return -n, [f[::-1] for f in faces]
    return n, faces


# --- cloth ---------------------------------------------------------------------------------------

def slab(points, thick, round_=3):
    """A closed outline around a line of (radius, height) points: cloth with a rounded edge."""
    q = np.asarray(points, dtype=np.float64)
    along = unit(np.gradient(q, axis=0))
    side = np.stack([along[:, 1], -along[:, 0]], -1)
    t = np.broadcast_to(np.asarray(thick, dtype=np.float64), len(q))[:, None] * 0.5
    a = np.linspace(0, math.pi, round_ + 2)[1:-1, None]
    end = q[-1] + t[-1] * (np.cos(a) * side[-1] + np.sin(a) * along[-1])
    start = q[0] + t[0] * (-np.cos(a) * side[0] - np.sin(a) * along[0])
    return np.concatenate([q + side * t, end, (q - side * t)[::-1], start])


def smooth(points, per=4):
    q, _ = spline(np.asarray([(x, y, 0) for x, y in points], dtype=np.float64), 0.01, per)
    return q[:, :2]


def lathe(outline, color, around=40, arc=(0.0, TAU), closed=True, oval=(1.0, 1.0), warp=None, trim=None, inward=False, grain=None, **more):
    """Spins an outline of (radius, height). trim(angle, radius, height) is metres into the trim colour."""
    q = np.asarray(outline, dtype=np.float64)
    full = abs(arc[1] - arc[0] - TAU) < 1e-6
    turns = np.linspace(arc[0], arc[1], around, endpoint=not full)
    r, y = np.maximum(q[:, 0], 0.0005)[:, None], q[:, 1][:, None]
    p = np.stack([r * np.sin(turns) * oval[0], y * np.ones_like(turns), r * np.cos(turns) * oval[1]], -1).reshape(-1, 3)
    angle = np.broadcast_to(turns, (len(q), around)).ravel()
    radius, height = np.broadcast_to(r, (len(q), around)).ravel(), np.broadcast_to(y, (len(q), around)).ravel()
    faces = lattice(len(q), around, full)
    if closed:
        faces = [tuple(i % len(p) for i in f) for f in lattice(len(q) + 1, around, full)]
    if warp:
        p = warp(p, angle)
    n = face_normals(p, faces)
    # Which way is out comes from the unbent shape's outline.
    area = np.sum(q[:, 0] * np.roll(q[:, 1], -1) - np.roll(q[:, 0], -1) * q[:, 1]) if closed else 0.0
    d = np.roll(q, -1, 0) - np.roll(q, 1, 0)
    if not closed:
        d[0], d[-1] = q[1] - q[0], q[-1] - q[-2]
        # An open sheet looks away from its own middle, or into it.
        faces_out = (np.stack([d[:, 1], -d[:, 0]], -1) * (q - (0, q[:, 1].mean()))).sum()
        area = faces_out * (-1 if inward else 1)
    o = np.stack([d[:, 1], -d[:, 0]], -1) * (1 if area >= 0 else -1)
    o = np.repeat(o, around, 0)
    want = np.stack([o[:, 0] * np.sin(angle), o[:, 1], o[:, 0] * np.cos(angle)], -1)
    if (n * want).sum() < 0:
        n, faces = -n, [f[::-1] for f in faces]
    if not full and closed:
        for ring in (0, around - 1):
            faces.append(tuple(i * around + ring for i in range(len(q))) if ring else tuple(i * around + ring for i in range(len(q)))[::-1])
    t = None if trim is None else trim(angle, radius, height)
    along = None if grain is None else grain(angle, radius, height)
    return Part(p, n, faces, color, trim=t, grain=along, **more)


def sweep(points, radii, color, sides=20, per=5, oval=1.0, caps=4, out=None, trim=None, **more):
    """A tube along a curve. grain runs along it. trim(share, metres, around) as in lathe."""
    pts, rad = spline(points, radii, per)
    p, n, faces = cord(pts, rad, sides, oval, out, caps)
    rows = len(p) // sides
    far = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(pts, axis=0), axis=1))])
    far = np.concatenate([np.full(caps, 0.0), far, np.full(rows - len(far) - caps, far[-1])])
    metres = np.repeat(far, sides)
    turns = np.tile(np.linspace(0, TAU, sides, endpoint=False), rows)
    t = None if trim is None else trim(metres / far[-1], metres, turns)
    more.setdefault("grain", metres)
    return Part(p, n, faces, color, trim=t, **more)


def ball(c, r, color, rot=None, rings=12, around=18, shape=None, trim=None, **more):
    p, n, faces = blob(c, r, rot, shape, rings, around)
    return Part(p, n, faces, color, trim=None if trim is None else trim(p), **more)


def ring(c, r, tube, color, rot=None, around=36, sides=10, squash=1.0, trim=None, warp=None, **more):
    """A torus lying flat; r is one radius or (x, z)."""
    rx, rz = np.broadcast_to(np.asarray(r, dtype=np.float64), 2)
    a = np.linspace(0, TAU, sides, endpoint=False)
    turns = np.linspace(0, TAU, around, endpoint=False)
    p, n = [], []
    for t in a:
        out = np.stack([np.sin(turns), np.zeros(around), np.cos(turns)], -1)
        n.append(out * math.cos(t) + v3(0, math.sin(t), 0))
        p.append(out * (rx, 1, rz) + n[-1] * (tube, tube * squash, tube))
    p, n = np.concatenate(p), np.concatenate(n)
    angle, roll = np.tile(turns, sides), np.repeat(a, around)
    faces = [tuple(i % (sides * around) for i in f) for f in lattice(sides + 1, around, True)]
    if warp:
        p = warp(p, angle, roll)
    m, faces = turned(p, n, faces)
    part = Part(p, m, faces, color, trim=None if trim is None else trim(angle, roll), **more)
    if "grain" not in more:
        part.grain = angle * (rx + rz) * 0.5
    return part.move(c, rot)


def turned(p, n, faces):
    m = face_normals(p, faces)
    if (m * n).sum() < 0:
        return -m, [f[::-1] for f in faces]
    return m, faces


def pillow(outline, thick, color, rings=5, border=0.0, border_color=None, middle=None, flat=3.0, back=1.0, trim=None, rows=None, **more):
    """A stuffed flat shape from a 2D outline that can be seen whole from its middle."""
    q = np.asarray(outline, dtype=np.float64)
    c = q.mean(0) if middle is None else np.asarray(middle, dtype=np.float64)
    m = len(q)
    shares = np.sin(np.linspace(0, math.pi / 2, rings + 1))[1:] if rows is None else np.asarray(rows)
    height = np.maximum(1 - shares ** flat, 0) ** (1 / 1.6)
    p, edge = [np.array([[*c, thick * 0.5]])], [np.array([1.0])]
    for s, h in zip(shares, height):
        p.append(np.concatenate([c + (q - c) * s, np.full((m, 1), thick * 0.5 * h)], -1))
        edge.append(np.full(m, 1 - s))
    for s, h in list(zip(shares, height))[-2::-1]:
        p.append(np.concatenate([c + (q - c) * s, np.full((m, 1), -thick * 0.5 * h * back)], -1))
        edge.append(np.full(m, 1 - s))
    p.append(np.array([[*c, -thick * 0.5 * back]]))
    edge.append(np.array([1.0]))
    layers = len(p) - 2
    faces = [(0, 1 + j, 1 + (j + 1) % m) for j in range(m)]
    for i in range(layers - 1):
        for j in range(m):
            k = (j + 1) % m
            faces.append((1 + i * m + j, 1 + (i + 1) * m + j, 1 + (i + 1) * m + k, 1 + i * m + k))
    last = 1 + layers * m
    faces += [(last, 1 + (layers - 1) * m + (j + 1) % m, 1 + (layers - 1) * m + j) for j in range(m)]
    p, edge = np.concatenate(p), np.concatenate(edge)
    n, faces = right_way(p, faces, v3(*c, 0))
    size = np.linalg.norm(q - c, axis=1).mean()
    t = border - edge * size if border else (None if trim is None else trim(p, edge * size))
    return Part(p, n, faces, color, trim=t, trim_color=border_color or more.pop("trim_color", None), **more)


def star(r=1.0, inner=0.5, points=5, soft=2, turn_=0.0):
    out = []
    for i in range(points * 2):
        a = turn_ + i * math.pi / points
        k = r if i % 2 == 0 else r * inner
        out.append((math.sin(a) * k, math.cos(a) * k))
    return rounded(out, soft)


def rounded(outline, times=1):
    q = np.asarray(outline, dtype=np.float64)
    for _ in range(times):
        a, b = q * 0.78 + np.roll(q, -1, 0) * 0.22, q * 0.22 + np.roll(q, -1, 0) * 0.78
        q = np.stack([a, b], 1).reshape(-1, 2)
    return q


def egg(rx, ry, count=20, c=(0, 0), pull=0.0):
    a = np.linspace(0, TAU, count, endpoint=False)
    y = np.cos(a)
    return np.stack([c[0] + np.sin(a) * rx * (1 - pull * y), c[1] + y * ry], -1)


def closed_spline(points, per=5):
    q = np.asarray(points, dtype=np.float64)
    full = np.concatenate([q[-2:], q, q[:3]])
    out = []
    for i in range(2, len(q) + 2):
        a, b, c, d = full[i - 1:i + 3]
        for t in np.linspace(0, 1, per, endpoint=False):
            out.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return np.array(out)


def sewn(points, normals, color, long=0.022, wide=0.0045, lift=0.002, sway=None):
    """Thread along a closed or open line of points, one part for the whole row."""
    p, n = np.asarray(points, dtype=np.float64), unit(normals)
    size = np.linalg.norm(np.diff(p, axis=0), axis=1)
    far = np.concatenate([[0], np.cumsum(size)])
    spots = np.arange(0, far[-1] - long * 0.5, long * 1.7)
    at = lambda s, q: np.stack([np.interp(s, far, q[:, i]) for i in range(3)], -1)
    P, N, F, count = [], [], [], 0
    for s in spots:
        a, b, m = at(s, p), at(s + long, p), unit(at(s + long * 0.5, n))
        mid = (a + b) * 0.5 + m * (lift + wide * 0.5)
        q, k, f = cord(np.stack([a + m * lift * 0.2, mid, b + m * lift * 0.2]), wide, 5, 1.0, m, 1)
        P.append(q), N.append(k), F.extend([tuple(i + count for i in g) for g in f])
        count += len(q)
    part = Part(np.concatenate(P), np.concatenate(N), F, color, FELT)
    if sway is not None:
        part.sway = np.clip(sway(part.p), 0, 1)
    return part


def around_ring(r, y, oval=(1, 1), count=60, start=0.0, end=TAU):
    t = np.linspace(start, end, count)
    p = np.stack([np.sin(t) * r * oval[0], np.full(count, y), np.cos(t) * r * oval[1]], -1)
    return p, np.stack([np.sin(t), np.zeros(count), np.cos(t)], -1)


def pompom(c, r, color, sway=None, lumps=0.10, seed=1):
    dice = np.random.default_rng(seed)
    waves = dice.normal(size=(7, 3)) * 7

    def lumpy(p):
        return p * (1 + lumps * sum(np.sin(p @ w + i) for i, w in enumerate(waves))[:, None] / 3)
    part = ball(c, r, color, None, 14, 20, lumpy, kind=FLUFF)
    if sway is not None:
        part.sway[:] = sway
    return part


def fluffy(c, r, tube, color, rot=None, seed=2, lumps=0.14, squash=1.0, around=54, **more):
    dice = np.random.default_rng(seed)
    a = dice.uniform(0, TAU, 6)

    def lumpy(p, angle, roll):
        size = 1 + lumps * (np.sin(angle * 11 + a[0] + np.sin(roll * 2)) + np.sin(angle * 17 + roll * 2 + a[1]) + np.sin(roll * 3 + angle * 5 + a[2])) / 2.2
        middle = np.stack([np.sin(angle) * np.broadcast_to(r, 2)[0], np.zeros(len(p)), np.cos(angle) * np.broadcast_to(r, 2)[1]], -1)
        return middle + (p - middle) * size[:, None]
    return ring(c, r, tube, color, rot, around, 10, squash, warp=lumpy, kind=FLUFF, **more)


# --- writing -------------------------------------------------------------------------------------

def to_blender(p):
    p = np.asarray(p)
    return np.stack([p[:, 0], -p[:, 2], p[:, 1]], -1)


def shade(parts, body):
    """Contact darkness: how much of the sky each point sees past the clothes and the animal."""
    points, faces, count = [], [], 0
    for part in [*parts, *body]:
        points += part.p.tolist()
        faces += [tuple(i + count for i in f) for f in part.faces]
        count += len(part.p)
    tree = BVHTree.FromPolygons(points, faces)
    dice = np.random.default_rng(4)
    rays = unit(dice.normal(size=(22, 3)))
    for part in parts:
        dark = np.zeros(len(part.p))
        for i, (p, n) in enumerate(zip(part.p, part.n)):
            way = np.where((rays @ n)[:, None] < 0, -rays, rays) + n * 0.25
            start = Vector(p + n * 0.006)
            for d in way:
                hit = tree.ray_cast(start, Vector(d), 0.16)
                if hit[0] is not None:
                    dark[i] += 1 - hit[3] / 0.16
        part.dark = np.clip(1 - dark / len(rays) * 1.15, 0.3, 1)


def make(name, parts, pivot=(0, 0, 0)):
    p = np.concatenate([q.p for q in parts]) - np.asarray(pivot)
    n = np.concatenate([q.n for q in parts])
    faces, count = [], 0
    for q in parts:
        faces += [tuple(i + count for i in f) for f in q.faces]
        count += len(q.p)
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(to_blender(p).tolist(), [], faces)
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    mesh.polygons.foreach_set("use_smooth", np.ones(len(mesh.polygons), dtype=bool))
    loops = np.empty(len(mesh.loops), dtype=np.int32)
    mesh.loops.foreach_get("vertex_index", loops)
    each = lambda f: np.concatenate([np.broadcast_to(np.asarray(f(q), dtype=np.float64).reshape(-1, 1), (len(q.p), 1)) for q in parts])[:, 0]
    tint = np.concatenate([np.broadcast_to(q.trim_color, (len(q.p), 3)) for q in parts])
    uvs = [np.stack([each(lambda q: np.clip(q.trim, -0.5, 0.5)), each(lambda q: q.kind)], -1), np.stack([each(lambda q: q.dark), each(lambda q: q.grain)], -1),
           tint[:, :2], np.stack([tint[:, 2], each(lambda q: q.stripe)], -1)]
    for i, uv in enumerate(uvs):
        layer = mesh.uv_layers.new(name="uv%d" % i)
        layer.data.foreach_set("uv", np.stack([uv[loops, 0], 1 - uv[loops, 1]], -1).astype(np.float32).ravel())
    layer = mesh.color_attributes.new("tint", "FLOAT_COLOR", "POINT")
    layer.data.foreach_set("color", np.concatenate([np.concatenate([q.color, q.sway[:, None]], 1) for q in parts]).astype(np.float32).ravel())
    mesh.color_attributes.active_color = layer
    mesh.color_attributes.render_color_index = 0
    mesh.normals_split_custom_set_from_vertices(to_blender(n).tolist())
    mesh.materials.append(bpy.data.materials.get("cloth") or bpy.data.materials.new("cloth"))
    obj.location = to_blender(np.asarray(pivot, dtype=np.float64).reshape(1, 3))[0]
    return obj


def write(path, nodes, body=()):
    """nodes: {name: parts} or {name: (parts, pivot)}."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    nodes = {k: v if isinstance(v, tuple) else (v, (0, 0, 0)) for k, v in nodes.items()}
    shade([q for parts, _ in nodes.values() for q in parts], body)
    tris = 0
    for name, (parts, pivot) in nodes.items():
        obj = make(name, parts, pivot)
        tris += sum(len(f.vertices) - 2 for f in obj.data.polygons)
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_yup=True, export_animations=False, export_apply=False,
                              export_skins=False, export_morph=False, export_tangents=False, export_vertex_color="ACTIVE",
                              export_all_vertex_colors=False)
    return tris
