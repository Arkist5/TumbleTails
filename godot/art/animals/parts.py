"""Small helpers for hand made mesh pieces: noses, beans, brows, stitches, eyes, mouths."""
import math

import numpy as np

from sdf import unit


class Mesh:
    """Points, faces and per point data, merged piece by piece."""

    def __init__(self):
        self.p, self.n, self.uv, self.uv2, self.color, self.faces, self.follow = [], [], [], [], [], [], []
        self.keys = {}
        self.count = 0

    def put(self, p, n, faces, color=(1, 1, 1, 1), uv=None, uv2=None, keys=None, follow=None):
        """follow: point whose skin weights the whole piece uses, so hard pieces stay rigid."""
        m = len(p)
        self.p.append(np.asarray(p, dtype=np.float64))
        self.n.append(unit(n))
        self.color.append(np.broadcast_to(np.asarray(color, dtype=np.float64), (m, 4)))
        self.uv.append(np.zeros((m, 2)) if uv is None else np.asarray(uv))
        self.uv2.append(np.zeros((m, 2)) if uv2 is None else np.broadcast_to(np.asarray(uv2, dtype=np.float64), (m, 2)))
        self.follow.append(np.asarray(p) if follow is None else np.broadcast_to(np.asarray(follow, dtype=np.float64), (m, 3)))
        self.faces += [tuple(int(i) + self.count for i in f) for f in faces]
        for name, moved in (keys or {}).items():
            self.keys.setdefault(name, []).append((self.count, np.asarray(moved)))
        self.count += m

    def key_points(self, name):
        out = self.points().copy()
        for start, moved in self.keys[name]:
            out[start:start + len(moved)] = moved
        return out

    points = lambda self: np.concatenate(self.p)
    normals = lambda self: np.concatenate(self.n)


def lattice(rows, cols, wrap=False):
    faces = []
    for i in range(rows - 1):
        for j in range(cols if wrap else cols - 1):
            k = (j + 1) % cols
            faces.append((i * cols + j, i * cols + k, (i + 1) * cols + k, (i + 1) * cols + j)[::-1 if wrap else 1])
    return faces


def frame(n, up=(0, 1, 0)):
    """Matrix whose columns are right, up, out for a surface normal."""
    z = unit(n)
    x = unit(np.cross(np.asarray(up, dtype=np.float64), z))
    return np.stack([x, np.cross(z, x), z], -1)


def blob(c, r, rot=None, shape=None, rings=12, around=20):
    """Ellipsoid mesh, optionally bent by shape(unit points) first."""
    a = np.linspace(0, math.pi, rings)[:, None]
    b = np.linspace(0, 2 * math.pi, around, endpoint=False)[None]
    p = np.stack([np.sin(a) * np.cos(b), np.sin(a) * np.sin(b), np.cos(a) * np.ones_like(b)], -1).reshape(-1, 3)
    q = p if shape is None else shape(p.copy())
    r = np.broadcast_to(np.asarray(r, dtype=np.float64), 3)
    rot = np.eye(3) if rot is None else rot
    faces = lattice(rings, around, True)
    q = q * r
    n = face_normals(q, faces) if shape is not None else p / r
    return q @ rot.T + np.asarray(c), unit(n) @ rot.T, faces


def face_normals(p, faces):
    f = np.asarray(faces)
    flat = np.cross(p[f[:, 2]] - p[f[:, 0]], p[f[:, 3]] - p[f[:, 1]])
    n = np.zeros_like(p)
    for i in range(4):
        np.add.at(n, f[:, i], flat)
    return unit(n)


def cord(points, radii, sides=8, squash=1.0, out=None, caps=3):
    """Round tube mesh along points with soft ends. out gives the surface normal to squash along."""
    pts = np.asarray(points, dtype=np.float64)
    rad = np.broadcast_to(np.asarray(radii, dtype=np.float64), len(pts)).copy()
    along = unit(np.gradient(pts, axis=0))
    head, tail = [], []
    for i in range(caps):
        a = i / caps * math.pi / 2
        head.append((pts[0] - along[0] * rad[0] * math.cos(a), max(rad[0] * math.sin(a), 1e-4), along[0]))
        tail.append((pts[-1] + along[-1] * rad[-1] * math.cos(a), max(rad[-1] * math.sin(a), 1e-4), along[-1]))
    rows = head + [(p, r, t) for p, r, t in zip(pts, rad, along)] + tail[::-1]
    side = np.array([0.0, 0.0, 1.0]) if out is None else np.asarray(out, dtype=np.float64)
    verts, normals = [], []
    turn = np.linspace(0, 2 * math.pi, sides, endpoint=False)
    for i, (p, r, t) in enumerate(rows):
        s = side if side.ndim == 1 else side[min(max(i - caps, 0), len(pts) - 1)]
        x = unit(np.cross(t, s))
        y = np.cross(x, t)
        ring = np.cos(turn)[:, None] * x + np.sin(turn)[:, None] * y * squash
        verts.append(p + ring * r)
        normals.append(ring)
    p = np.concatenate(verts)
    faces = lattice(len(rows), sides, True)
    n = face_normals(p, faces)
    if ((p - np.repeat([r[0] for r in rows], sides, 0)) * n).sum() < 0:
        n, faces = -n, [f[::-1] for f in faces]
    return p, n, faces


def contour(points, faces, value, keep=None):
    """Chains of points where value crosses zero on the mesh."""
    tris = np.concatenate([faces[:, [0, 1, 2]], faces[:, [0, 2, 3]]]) if faces.shape[1] == 4 else faces
    v = value[tris]
    hit = (v.min(1) < 0) & (v.max(1) >= 0)
    links = {}
    spots = {}
    for tri in tris[hit]:
        ends = []
        for i in range(3):
            a, b = sorted((int(tri[i]), int(tri[(i + 1) % 3])))
            if (value[a] < 0) != (value[b] < 0):
                t = value[a] / (value[a] - value[b])
                spots[(a, b)] = points[a] + t * (points[b] - points[a])
                ends.append((a, b))
        if len(ends) == 2:
            links.setdefault(ends[0], []).append(ends[1])
            links.setdefault(ends[1], []).append(ends[0])
    chains, seen = [], set()
    for start in sorted(links, key=lambda k: len(links[k])):
        if start in seen:
            continue
        chain, now = [], start
        while now is not None:
            seen.add(now)
            chain.append(spots[now])
            now = next((n for n in links[now] if n not in seen), None)
        if len(chain) > 4:
            chains.append(np.array(chain))
    return chains


def beads(chain, gap):
    """Evenly spaced points and directions along a chain."""
    for _ in range(4):
        chain[1:-1] = chain[1:-1] * 0.5 + (chain[:-2] + chain[2:]) * 0.25
    size = np.linalg.norm(np.diff(chain, axis=0), axis=1)
    far = np.concatenate([[0], np.cumsum(size)])
    spots = np.arange(gap / 2, far[-1], gap)
    p = np.stack([np.interp(spots, far, chain[:, i]) for i in range(3)], -1)
    q = np.stack([np.interp(spots + gap * 0.2, far, chain[:, i]) for i in range(3)], -1)
    return p, unit(q - p)
