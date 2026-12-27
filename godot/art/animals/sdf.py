"""Signed distance sculpting. A Sculpt is an ordered list of soft clay pieces, each tagged with the
body part it belongs to. It can be sampled anywhere, meshed, and asked how near each part is.
Positions are in Godot axes: +Y up, +Z forward, +X the animal's own left. Metres."""
import math

import numpy as np
import openvdb

FAR = 0.4


def v3(*p):
    return np.array(p, dtype=np.float64)


def unit(v):
    v = np.asarray(v, dtype=np.float64)
    return v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-9)


def turn(x=0.0, y=0.0, z=0.0):
    """Rotation matrix from degrees, applied x then y then z."""
    x, y, z = (math.radians(a) for a in (x, y, z))
    cx, sx, cy, sy, cz, sz = math.cos(x), math.sin(x), math.cos(y), math.sin(y), math.cos(z), math.sin(z)
    rx = np.array([[1, 0, 0], [0, cx, -sx], [0, sx, cx]])
    ry = np.array([[cy, 0, sy], [0, 1, 0], [-sy, 0, cy]])
    rz = np.array([[cz, -sz, 0], [sz, cz, 0], [0, 0, 1]])
    return rz @ ry @ rx


def step(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def smin(a, b, k):
    if k <= 0:
        return np.minimum(a, b)
    h = np.maximum(k - np.abs(a - b), 0) / k
    return np.minimum(a, b) - h * h * k * 0.25


def ball(c, r, rot=None):
    """Ellipsoid. r is a number or three half sizes, rot a matrix from turn()."""
    c = np.asarray(c, dtype=np.float64)
    r = np.broadcast_to(np.asarray(r, dtype=np.float64), 3)

    def field(p):
        q = p - c
        if rot is not None:
            q = q @ rot
        k0 = np.linalg.norm(q / r, axis=-1)
        k1 = np.linalg.norm(q / (r * r), axis=-1)
        return np.where(k0 < 1e-4, -r.min(), k0 * (k0 - 1) / np.maximum(k1, 1e-9))

    reach = float(r.max())
    return field, c - reach, c + reach


def tube(points, radii, flat=None, rot=None):
    """A smooth tapering tube through the points. flat squashes it: (sx, sy, sz) in the frame rot."""
    pts, rad = spline(points, radii)
    frame = np.eye(3) if rot is None else rot
    scale = np.ones(3) if flat is None else np.asarray(flat, dtype=np.float64)
    origin = pts[0].copy()
    local = ((pts - origin) @ frame) / scale

    def field(p):
        q = ((p - origin) @ frame) / scale
        best = None
        for i in range(len(local) - 1):
            a, b = local[i], local[i + 1]
            ab = b - a
            t = np.clip((q - a) @ ab / max(ab @ ab, 1e-12), 0, 1)
            d = np.linalg.norm(q - a - t[..., None] * ab, axis=-1) - (rad[i] + t * (rad[i + 1] - rad[i]))
            best = d if best is None else np.minimum(best, d)
        return best * scale.min()

    reach = rad.max() * max(1.0, scale.max())
    return field, pts.min(0) - reach, pts.max(0) + reach


def torus(c, r, thick, rot=None):
    """Ring lying flat (axis +Y) with radii r = (x, z)."""
    c = np.asarray(c, dtype=np.float64)
    rx, rz = r

    def field(p):
        q = p - c
        if rot is not None:
            q = q @ rot
        a = np.arctan2(q[..., 2] / rz, q[..., 0] / rx)
        near = np.stack([np.cos(a) * rx, np.zeros_like(a), np.sin(a) * rz], -1)
        return np.linalg.norm(q - near, axis=-1) - thick

    reach = max(rx, rz) + thick
    return field, c - reach, c + reach


def spline(points, radii, per=4):
    pts = np.asarray(points, dtype=np.float64)
    rad = np.broadcast_to(np.asarray(radii, dtype=np.float64), len(pts)).copy()
    if len(pts) < 3:
        return pts, rad
    full = np.concatenate([pts, rad[:, None]], 1)
    full = np.vstack([2 * full[0] - full[1], full, 2 * full[-1] - full[-2]])
    out = []
    for i in range(1, len(full) - 2):
        a, b, c, d = full[i - 1:i + 3]
        for t in np.linspace(0, 1, per, endpoint=False):
            out.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    out.append(full[-2])
    out = np.array(out)
    return out[:, :3], np.maximum(out[:, 3], 0.002)


class Sculpt:
    def __init__(self):
        self.pieces = []

    def add(self, shape, part, k=0.04):
        self.pieces.append((shape, part, k, False))
        return self

    def both(self, make, part, k=0.04):
        """make(side) for the animal's left (+1) and right (-1). part may contain a * for L or R."""
        for side, letter in ((1, "L"), (-1, "R")):
            self.add(make(side), part.replace("*", letter), k)
        return self

    def cut(self, shape, k=0.02):
        self.pieces.append((shape, None, k, True))
        return self

    def __call__(self, p, parts=None):
        shape = p.shape[:-1]
        p = p.reshape(-1, 3)
        d = np.full(len(p), FAR)
        for (field, lo, hi), part, k, cut in self.pieces:
            if not cut and parts is not None and part not in parts:
                continue
            # Far from a piece its box is a good enough distance, and much quicker.
            e = np.linalg.norm(np.maximum(np.maximum(lo - p, p - hi), 0), axis=-1)
            near = e < k + 0.07
            e[near] = field(p[near])
            d = -smin(-d, e, k) if cut else smin(d, e, k)
        return d.reshape(shape)

    def parts(self):
        return list(dict.fromkeys(part for _, part, _, cut in self.pieces if not cut))

    def bounds(self):
        lo = np.min([s[1] for s, _, _, cut in self.pieces if not cut], 0)
        hi = np.max([s[2] for s, _, _, cut in self.pieces if not cut], 0)
        return lo - 0.05, hi + 0.05

    def grid(self, h):
        lo, hi = self.bounds()
        n = np.ceil((hi - lo) / h).astype(int) + 1
        axes = [lo[i] + h * np.arange(n[i]) for i in range(3)]
        d = np.full(n, FAR)
        for (field, a, b), _, k, cut in self.pieces:
            pad = k + 0.07
            s = tuple(slice(max(0, int((a[i] - pad - lo[i]) / h)), max(0, int((b[i] + pad - lo[i]) / h) + 2)) for i in range(3))
            if d[s].size == 0:
                continue
            p = np.stack(np.meshgrid(*(axes[i][s[i]] for i in range(3)), indexing="ij"), -1)
            d[s] = -smin(-d[s], field(p), k) if cut else smin(d[s], field(p), k)
        return d, lo

    def mesh(self, h, relax=4):
        d, lo = self.grid(h)
        return polish(self, *quads(d, lo, h), relax=relax)


def quads(d, lo, h):
    grid = openvdb.FloatGrid(FAR)
    grid.copyFromArray(d.astype(np.float32))
    points, faces = grid.convertToQuads(isovalue=0.0)
    return np.asarray(points, dtype=np.float64) * h + lo, np.asarray(faces, dtype=np.int64)


def gradient(field, p, e=0.004):
    g = np.stack([field(p + o) - field(p - o) for o in np.eye(3) * e], -1)
    return unit(g)


def slope(field, p, e=0.003):
    return np.stack([field(p + o) - field(p - o) for o in np.eye(3) * e], -1) / (2 * e)


def snap(field, p, times=3):
    for _ in range(times):
        g = slope(field, p)
        size = np.maximum((g * g).sum(-1, keepdims=True), 0.05)
        p = p - np.clip(field(p), -0.02, 0.02)[:, None] * g / size
    return p


def polish(field, points, faces, relax=4):
    """Even out the voxel steps, then put every point back on the true surface."""
    edges = np.concatenate([faces[:, [i, (i + 1) % faces.shape[1]]] for i in range(faces.shape[1])])
    edges = np.concatenate([edges, edges[:, ::-1]])
    count = np.maximum(np.bincount(edges[:, 0], minlength=len(points)), 1)[:, None]
    for _ in range(relax):
        near = np.stack([np.bincount(edges[:, 0], points[edges[:, 1], i], len(points)) for i in range(3)], -1) / count
        points = snap(field, points * 0.4 + near * 0.6, 1)
    return snap(field, points, 3), faces


def cast(field, x, y, start=0.75, away=(0, 0, -1)):
    """Where rays from in front of the face, at (x, y), first touch the field."""
    x, y = np.broadcast_arrays(np.asarray(x, dtype=np.float64), np.asarray(y, dtype=np.float64))
    p = np.stack([x, y, np.full(x.shape, start)], -1)
    shape = p.shape
    p = p.reshape(-1, 3)
    away = np.asarray(away, dtype=np.float64)
    for _ in range(60):
        p = p + np.clip(field(p), -0.02, 0.2)[:, None] * 0.7 * away
    return p.reshape(shape)
