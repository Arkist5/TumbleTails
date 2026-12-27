"""Painted toys in Godot metres. A local cay has its waterline at y=0,
+Z facing the ship, and +X to the right as seen from the deck.
"""
import math
import sys
from functools import lru_cache
from pathlib import Path

import numpy as np

GODOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(GODOT / "art/arena"))
from kit import Kit, TAU, noise, rng, smooth, triangle_normals, tube, turn, vertex_normals  # noqa: E402

SEA = -3.25
SUN = np.array([-0.58, 0.95, 0.52])
HOT = (0, 1)
STILL = (0, 0)
PITCH = "25324e"
EBONY = "4b3040"
CHESTNUT = "86422d"
HONEY = "d27c40"
BAMBOO = "efac62"
CORD = "f1c679"
GOLD = "ffa93b"
LEMON = "ffdc60"
IVORY = "fff2cd"
CORAL = "f34a4b"
WINE = "a43050"
OCEAN = "197a92"
LAGOON = "28b9b0"


@lru_cache(maxsize=None)
def rgb(s):
    c = np.array(list(bytes.fromhex(s))) / 255
    return np.where(c < 0.04045, c/12.92, ((c+0.055)/1.055)**2.4)


def color(value):
    if isinstance(value, str):
        return rgb(value)
    if isinstance(value, (tuple, list)) and isinstance(value[0], str):
        return np.array([rgb(m) for m in value])
    return np.asarray(value)


def mix(a, b, t):
    a, b = color(a), color(b)
    return a + (b-a)*np.asarray(t)[..., None]


def unit(a):
    return a / np.maximum(np.linalg.norm(a, axis=-1, keepdims=True), 1e-8)


@lru_cache(maxsize=None)
def grid(rows, cols, wrap):
    # Cross the row tangent with the column tangent.
    r, c = np.indices((rows-1, cols-int(not wrap)))
    a, b = r*cols+c, r*cols+(c+1)%cols
    d, e = a+cols, b+cols
    left = np.stack([a, d, e, a, e, b], -1)
    right = np.stack([a, d, b, b, d, e], -1)
    return np.where(((r+c)%2)[..., None], right, left).reshape(-1, 3)


def sheet(k, v, paint, uv=STILL, *, wrap=False, reverse=False, back=False):
    n, m = v.shape[:2]
    c = color(paint)
    if c.ndim == 2:
        c = c[:, None, :]
    c = np.broadcast_to(c, (n, m, 3)).reshape(-1, 3)
    uv = np.broadcast_to(uv, (n, m, 2)).reshape(-1, 2)
    f = grid(n, m, wrap)
    f = f[:, ::-1] if reverse else f
    k.add(v.reshape(-1, 3), f, c, uv)
    if back:
        points = v.reshape(-1, 3)
        k.add(points-vertex_normals(points,f)*.009, f[:, ::-1], c*0.83, uv)


def face(k, points, paint, uv=STILL, back=False):
    f = np.array([(0, i-1, i) for i in range(2, len(points))])
    k.add(points, f, color(paint), uv)
    if back:
        p = np.asarray(points,float)
        k.add(p-vertex_normals(p,f)*.009, f[:, ::-1], color(paint), uv)


def spin(k, at, profile, paint, n=10, scale=(1, 1, 1), basis=None, phase=0, uv=STILL, warp=None):
    """Radius, elevation, optionally X and Z of each centre, bottom to top."""
    a = np.arange(n)*TAU/n + phase
    rows = np.asarray(profile)
    radius, y = rows.T[:2]
    v = np.stack([np.outer(radius, np.cos(a)), np.broadcast_to(y[:, None], (len(rows), n)),
                  np.outer(radius, np.sin(a))], -1)
    if rows.shape[1] == 4:
        v[..., 0] += rows[:, 2:3]
        v[..., 2] += rows[:, 3:4]
    if warp is not None:
        v = warp(v, a)
    v *= scale
    if basis is not None:
        v = v @ basis.T
    sheet(k, v+at, paint, uv, wrap=True)


def orb(k, at, dims, paint, n=9, rows=5, basis=None, uv=STILL):
    a = np.linspace(-math.pi/2, math.pi/2, rows+1)
    spin(k, at, np.stack([np.cos(a), np.sin(a)], -1), paint, n, dims, basis, uv=uv)


def drum(k, at, radius, length, paint, n=10, basis=None, uv=STILL, bevel=0.0):
    h, r = length/2, radius
    b = min(h*0.91, r*0.73, bevel)
    profile = [(0, -h), (r-b, -h)]
    if b:
        profile.extend([(r, -h+b), (r, h-b)])
    profile.extend([(r-b, h), (0, h)])
    spin(k, at, profile, paint, n, basis=basis, uv=uv)


def cord(k, path, radius, paint, n=6, caps=True, uv=STILL):
    tube(k, path, radius, n, color(paint), uv, caps=caps)


def hoop(k, at, r, thickness, paint, n=16, basis=None, sides=6, uv=STILL):
    a = np.arange(n+1)*TAU/n
    v = np.stack([r*np.cos(a), np.zeros_like(a), r*np.sin(a)], -1)
    if basis is not None:
        v = v @ basis.T
    cord(k, v+at, thickness, paint, sides, False, uv)


# The wide faces share an arris only on the chamfered version.
_CUBE = np.array([[-1,-1,-1], [1,-1,-1], [1,-1,1], [-1,-1,1],
                  [-1,1,-1], [1,1,-1], [1,1,1], [-1,1,1]], float)
_QUADS = np.array([[0,1,2,3], [7,6,5,4], [3,2,6,7], [1,0,4,5], [0,3,7,4], [2,1,5,6]])
_BRICK = (4*np.arange(6)[:, None]+[0,1,2,0,2,3]).reshape(-1, 3)


def block(k, at, dims, paint, basis=None, bevel=0, uv=STILL):
    hx, hy, hz = np.asarray(dims)*0.5
    b = min(hx*0.8, hy*0.8, hz*0.8, bevel)
    if b <= 0:
        v = _CUBE[_QUADS].reshape(-1, 3)*[hx, hy, hz]
        if basis is not None:
            v = v @ basis.T
        k.add(v+at, _BRICK, color(paint), uv)
        return
    xz = np.array([[-hx+b,-hz], [hx-b,-hz], [hx,-hz+b], [hx,hz-b],
                   [hx-b,hz], [-hx+b,hz], [-hx,hz-b], [-hx,-hz+b]])
    rim = xz - (np.abs(xz)>[hx-b*0.5, hz-b*0.5])*np.sign(xz)*b*0.8
    v = np.stack([np.insert(points, 1, y, axis=1) for points, y in
                  ((rim,-hy), (xz,-hy+b), (xz,hy-b), (rim,hy))])
    if basis is not None:
        v = v @ basis.T
    v += at
    end = np.array([(0, i-1, i) for i in range(2, 8)])
    tris = np.vstack([grid(4, 8, True), end, 24+end[:, ::-1]])
    k.add(v.reshape(-1,3), tris, color(paint), uv)


def joist(k, a, b, width, depth, paint, bevel=0):
    a, b = np.asarray(a), np.asarray(b)
    x = unit(b-a)
    hint = [0, 1, 0] if abs(x[1]) < 0.96 else [1, 0, 0]
    z = unit(np.cross(x, hint))
    basis = np.stack([x, np.cross(z, x), z], -1)
    block(k, (a+b)/2, (np.linalg.norm(b-a), width, depth), paint, basis, bevel)


class Bay:
    """Join each group after posing. Only surf and plume need separate motion."""
    def __init__(self):
        self.parts = {name: Kit() for name in ("islets", "harbor", "horizon", "surf", "plume")}

    def add(self, name, bearing, reach, model):
        a = math.radians(bearing)
        self.parts[name].merge(model, turn(a+math.pi), (reach*math.sin(a), SEA, reach*math.cos(a)))


def clean(model):
    v, f, c, uv = model.arrays()
    f = f[np.linalg.norm(triangle_normals(v, f), axis=1)>1e-7]
    used, index = np.unique(f.ravel(), return_inverse=True)
    k = Kit()
    k.add(v[used], index.reshape(-1, 3), c[used], uv[used])
    return k
