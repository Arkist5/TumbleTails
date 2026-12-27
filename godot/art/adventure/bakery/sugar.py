"""Mesh tools for the bakery. Godot axes and metres until the last step.
Surface colours are part of the mesh. The same small set of opaque finishes is
shared across the eight sculptures so new flavours do not cost another draw.
"""
import math
import sys
from contextlib import contextmanager
from functools import lru_cache
from math import cos, sin, pi, tau, radians
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "arena"))
from kit import ambient, noise, smooth, vertex_normals, turn  # noqa: E402

ZERO = np.zeros(3)
X, Y, Z = np.eye(3)
I = np.eye(3)
FRONT = turn(pitch=pi / 2)  # A vessel turned so its rim faces the visitor.
ACROSS = turn(roll=-pi / 2)

CREAM = "Whipped silk"
CRUMB = "Toasted crumb"
GLAZE = "Fruit glaze"
BRASS = "Burnished brass and copper"
ENAMEL = "Enamel"
GLOW = "Oven glow"
CLOTH = "Canvas"
FINISHES = {
    CREAM: (.44, 0.0), CRUMB: (.68, 0.0), GLAZE: (.245, 0.0), BRASS: (.305, .59),
    ENAMEL: (.315, .085), GLOW: (.54, 0.0), CLOTH: (.83, 0.0),
}

MILK, PEARL, BUTTER = "fff1d3", "fffaf2", "ffda82"
COCOA, GANACHE, CARAMEL, BISCUIT = "4c2430", "7b3529", "c56627", "e8994f"
GOLD, HONEY, COPPER, ROSE_GOLD = "f3ab42", "ffe18a", "bf602e", "ee9054"
MINT, JADE, PINE, ICE = "56d5bf", "109984", "15505a", "b6f8e4"
BERRY, JAM, BLUSH, ROSE = "ef2244", "a30f39", "ffb7bd", "f56880"
LEAF, LIME, OLIVE = "50ac57", "b1d75f", "287754"
NIGHT, INDIGO, SKY = "17203a", "395dae", "7faeee"


@lru_cache(None)
def rgb(hexed):
    c = np.array([int(hexed[i:i + 2], 16) / 255 for i in (0, 2, 4)], float)
    return np.where(c < .04045, c / 12.92, ((c + .055) / 1.055) ** 2.4)


def colour(c):
    return rgb(c) if isinstance(c, str) else np.asarray(c, float)


def mix(a, b, t):
    t = np.asarray(t, float)[..., None]
    return colour(a) * (1 - t) + colour(b) * t


def unit(v):
    v = np.asarray(v, float)
    return v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1.e-10)


def signed_pow(x, power):
    return np.sign(x) * np.abs(x) ** power


def angles(count, offset=0):
    return np.linspace(0, tau, count, endpoint=False) + offset


def radial(angle):
    return np.array([sin(angle), 0., cos(angle)])


def plan(t, r=1.0, y=0.0):
    return np.stack([r * np.sin(t), np.zeros_like(t) + y, r * np.cos(t)], -1)


def curve(points, steps=4, loop=False):
    """Catmull-Rom samples through each control point."""
    p = np.asarray(points, float)
    q = np.vstack([p[-1], p, p[:2]]) if loop else np.vstack([p[0], p, p[-1]])
    a, b, c, d = (q[i:len(q) - 3 + i, None] for i in range(4))
    t = np.linspace(0, 1, steps, endpoint=False)[None, :, None]
    knots = .5 * (2 * b + t * (c - a + t * (2 * a - 5 * b + 4 * c - d + t * (3 * b - a - 3 * c + d))))
    knots = knots.reshape(-1, p.shape[1])
    return knots if loop else np.vstack([knots, p[-1]])


class Model:
    def start(self):
        self.offset, self.basis = ZERO, I
        self.v, self.f, self.c, self.m = [], [], [], []
        self.slots = {}
        self.count = 0

    def batch(self, points, triangles, colors, finish):
        points = points @ self.basis.T + self.offset
        if np.linalg.det(self.basis) < 0:
            triangles = triangles[:, ::-1]
        self.v.append(points)
        self.f.append(self.count + triangles)
        self.c.append(colors)
        self.m.append(np.full(len(triangles), self.slots.setdefault(finish, len(self.slots)), dtype=np.int32))
        self.count += len(points)

    def pack(self, name, dimensions):
        v, f, c, m = np.vstack(self.v), np.vstack(self.f), np.vstack(self.c), np.concatenate(self.m)
        assert np.isfinite(v).all() and np.isfinite(c).all(), name
        normal = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])
        keep = np.linalg.norm(normal, axis=1) > 1.e-10
        used, indices = np.unique(f[keep], return_inverse=True)
        v, f, c, m = v[used], indices.reshape(-1, 3), c[used], m[keep]
        low, high = v.min(0), v.max(0)
        footprint = high - low
        scale = np.array([dim or size for dim, size in zip(dimensions, footprint)]) / footprint
        offset = (high + low) * .5
        offset[1] = low[1]
        vertices = (v - offset) * scale
        print(f"{name:10s} {len(f):6d} triangles, {len(self.slots)} finishes, "
              f"raw {footprint.round(3)}, final {np.ptp(vertices, axis=0).round(3)}", flush=True)
        return vertices, f, np.clip(c, 0., 1.), m, tuple(self.slots)


model = Model()


@contextmanager
def at(pos=ZERO, rotation=I, scale=1.0):
    offset, basis = model.offset, model.basis
    model.offset = basis @ np.asarray(pos, float) + offset
    model.basis = (basis @ rotation) * np.asarray(scale, float)
    try:
        yield
    finally:
        model.offset, model.basis = offset, basis


@contextmanager
def relief(project):
    """Fit an embossed ornament to a surface in local coordinates."""
    first = len(model.v)
    offset, basis = model.offset, model.basis
    yield
    inverse = np.linalg.inv(basis)
    for index in range(first, len(model.v)):
        local = (model.v[index] - offset) @ inverse.T
        model.v[index] = project(local) @ basis.T + offset


def sheet(points, paint, finish=CREAM, close=True, loop=False, flip=False):
    """Stitch rows of points. Increasing column x increasing row is the exterior."""
    p = np.asarray(points, float)
    h, w = p.shape[:2]
    c = np.broadcast_to(colour(paint), p.shape)
    idx = np.arange(h * w, dtype=np.int32).reshape(h, w)
    # Truly shared poles keep the icing and berries smooth at both ends.
    for end in (0, -1):
        if np.max(np.abs(p[end] - p[end, 0])) < 1.e-9:
            idx[end] = idx[end, 0]
    if close:
        idx = np.column_stack([idx, idx[:, 0]])
    if loop:
        idx = np.vstack([idx, idx[0]])
    a, b = idx[:-1, :-1].ravel(), idx[:-1, 1:].ravel()
    d, e = idx[1:, :-1].ravel(), idx[1:, 1:].ravel()
    faces = np.vstack([np.column_stack([a, b, e]), np.column_stack([a, e, d])])
    if flip:
        faces = faces[:, ::-1]
    model.batch(p.reshape(-1, 3), faces, c.reshape(-1, 3), finish)


def lathe(pos, profile, paint, finish=CREAM, n=28, rotation=I, power=1.0):
    """The profile runs up the outside first and returns down the inside for hollow pieces."""
    a = angles(n)
    r, h = np.array(profile, float).T[:, :, None]
    p = np.stack([r * signed_pow(np.sin(a), power), h + a * 0., r * signed_pow(np.cos(a), power)], axis=-1)
    if isinstance(paint, list) and isinstance(paint[0], str):
        paint = np.array([rgb(c) for c in paint])[:, None]
    sheet(p @ rotation.T + pos, paint, finish)


def egg(pos, size, paint, finish=CREAM, n=14, rows=None, rotation=I, power=1.0):
    """Size is a radius, or one radius per axis."""
    t = np.linspace(0, pi, (rows or max(5, n // 2)) + 1)
    r = signed_pow(np.sin(t), power)
    r[[0, -1]] = 0.
    profile = np.stack([r, -signed_pow(np.cos(t), power)], -1)
    with at(pos, rotation, size):
        lathe(ZERO, profile, paint, finish, n, power=power)


def drum(pos, radius, height, paint, finish=CREAM, bevel=.01, n=24, rotation=I):
    y = height * .5
    b = min(y * .9, radius * .65, bevel)
    profile = [(0, -y), (radius - b, -y), (radius, -y + b), (radius, y - b), (radius - b, y), (0, y)]
    lathe(pos, profile, paint, finish, n, rotation)


def rounded(width, depth, corner, n=3):
    """A rounded outline in the horizontal X,Z plane."""
    r = min(corner, width * .499, depth * .499)
    path = []
    for i, (x, z) in enumerate([(1, 1), (1, -1), (-1, -1), (-1, 1)]):
        t = np.linspace(i, i + 1, n + 1) * pi / 2
        path.append(np.stack([x * (width * .5 - r) + r * np.sin(t), z * (depth * .5 - r) + r * np.cos(t)], -1))
    return np.vstack(path)


def box(pos, size, paint, finish=CREAM, radius=.05, bevel=None, n=3, rotation=I):
    width, height, depth = size
    radius = min(radius, width * .49, depth * .49)
    b = min(radius * .95, height * .48, bevel if bevel is not None else radius * .83)
    rings = []
    half = height * .5
    for amount, y in ((1, -half), (.293, -half + .293 * b), (0, -half + b),
                      (0, half - b), (.293, half - .293 * b), (1, half)):
        ring = rounded(width - 2 * amount * b, depth - 2 * amount * b, radius - amount * b, n)
        rings.append(np.column_stack([ring[:, 0], np.full(len(ring), y), ring[:, 1]]))
    rings = [np.broadcast_to([0, -height * .5, 0], rings[0].shape)] + rings + [
        np.broadcast_to([0, height * .5, 0], rings[-1].shape)]
    sheet(np.array(rings) @ rotation.T + pos, paint, finish)


def tablet(pos, outline, depth, paint, finish=CREAM, bevel=.08, rotation=I):
    """Emboss a star-shaped silhouette on a front face. Bevel is a fraction of its radius."""
    outline = np.asarray(outline, float)
    if np.sum(outline[:, 0] * np.roll(outline[:, 1], -1) - np.roll(outline[:, 0], -1) * outline[:, 1]) < 0:
        outline = outline[::-1]
    h = depth * .5
    profile = [(0, -h), (1 - bevel, -h), (1., -h * .48), (1., h * .46), (1 - bevel, h), (0, h)]
    p = [np.column_stack([outline * r, np.full(len(outline), z)]) for r, z in profile]
    sheet(np.array(p) @ rotation.T + pos, paint, finish)


def pipe(path, radius, paint, finish=CREAM, n=8, loop=False, end=True, narrow=1.0,
         flutes=0, twist=0., anchor=None):
    """Parallel-transported stroke. Radius and narrow can vary along its length."""
    path = np.asarray(path, float)
    tangent = unit(np.roll(path, -1, axis=0) - np.roll(path, 1, axis=0)) if loop else unit(np.gradient(path, axis=0))
    if anchor is not None:
        u = unit(np.cross(tangent, anchor))
    else:
        v = np.eye(3)[np.argmin(np.abs(tangent[0]))]
        vectors = []
        for direction in tangent:
            v = v - direction * (v @ direction)
            v /= max(np.linalg.norm(v), 1.e-10)
            vectors.append(v)
        u = np.asarray(vectors)
    v = np.cross(tangent, u)
    r = np.broadcast_to(np.asarray(radius), (len(path),))[:, None]
    a = angles(n)[None] + np.linspace(0, twist, len(path))[:, None]
    if flutes:
        r = r * (1. + .11 * np.cos(angles(n) * flutes))
    w = np.broadcast_to(np.asarray(narrow), (len(path),))[:, None]
    p = path[:, None, :] + (r * np.cos(a))[..., None] * u[:, None] + (r * w * np.sin(a))[..., None] * v[:, None]
    if end and not loop:
        p = np.concatenate([np.broadcast_to(path[0], (1, n, 3)), p, np.broadcast_to(path[-1], (1, n, 3))])
    sheet(p, paint, finish, loop=loop)


def hoop(pos, radius, thick, paint, finish=BRASS, n=32, sides=7, rotation=I):
    ring = plan(angles(n)) * np.asarray(radius)
    pipe(ring @ rotation.T + pos, thick, paint, finish, sides, loop=True, anchor=rotation @ Y)


def line(pos, size, paint, thickness, finish=BRASS, rotation=I, corner=.1, n=3):
    """Raised trim around a panel viewed from the front."""
    ring = rounded(*size, corner, n)
    p = np.column_stack([ring, np.zeros(len(ring))])
    pipe(p @ rotation.T + pos, thickness, paint, finish, 6, loop=True, anchor=rotation @ Z)


def panel(pos, dims, depth, paint, finish=ENAMEL, corner=.075, n=3):
    tablet(pos, rounded(*dims, corner, n), depth, paint, finish, .045)


def trim(pos, dims, corner=.08, thickness=.017, paint=GOLD, finish=BRASS):
    line(pos, dims, paint, thickness, finish, corner=corner)
