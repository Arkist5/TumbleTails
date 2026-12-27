"""Small unlit forms. Author paint in sRGB and store it in linear space.

All positions are Godot metres. UV.x tags illuminated faces. V exports as
zero (glTF measures V from the top, Blender measures from the bottom).
"""
import sys
from functools import lru_cache
from pathlib import Path

import numpy as np

GODOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(GODOT / "art/arena"))
from kit import Kit, TAU, fbm, noise, rng, smooth, triangle_normals, tube, turn  # noqa: E402

COLD = (0, 1)
HOT = (1, 1)


@lru_cache(maxsize=None)
def rgb(hexcode):
    c = np.array(list(bytes.fromhex(hexcode))) / 255
    return np.where(c <= 0.04045, c/12.92, ((c+0.055)/1.055)**2.4)


def mix(a, b, t):
    a = rgb(a) if isinstance(a, str) else a
    b = rgb(b) if isinstance(b, str) else b
    return a + (b - a) * np.asarray(t)[..., None]


def unit(v):
    return v / np.maximum(1e-9, np.linalg.norm(v, axis=-1, keepdims=True))


def clean(kit):
    v, f, c, uv = kit.arrays()
    f = f[np.linalg.norm(triangle_normals(v, f), axis=1) > 1e-7]
    used, compact = np.unique(f.ravel(), return_inverse=True)
    model = Kit()
    model.add(v[used], compact.reshape(-1, 3), np.clip(c[used], 0, 1), uv[used])
    return model


@lru_cache(maxsize=None)
def grid(rows, cols, wrap=False):
    """Row derivative cross column derivative, with alternating diagonals."""
    r, c = np.indices((rows-1, cols-int(not wrap)))
    a = r*cols + c
    b = r*cols + (c+1) % cols
    d, e = a+cols, b+cols
    first = np.stack([a, d, e, a, e, b], -1)
    second = np.stack([a, d, b, b, d, e], -1)
    return np.where(((r+c) % 2)[..., None], first, second).reshape(-1, 3)


def surface(kit, points, paint, wrap=False, reverse=False, uv=COLD):
    v = points.reshape(-1, 3)
    f = grid(*points.shape[:2], wrap)
    kit.add(v, f[:, ::-1] if reverse else f, np.asarray(paint).reshape(-1, 3), uv)


def line(kit, points, radius, paint, sides=4, uv=COLD):
    tube(kit, points, radius, sides, rgb(paint), uv, caps=False)


def tile(kit, points, paint, uv=COLD):
    kit.add(points, [(0, 1, 2), (0, 2, 3)], rgb(paint) if isinstance(paint, str) else paint, uv)


# Split the paint around each arris. A dark face toward the river gives a
# snowy overhang, chimney, or timber wall a silhouette against the snow.
_FACES = np.array([
    [[-1, -1, 1], [1, -1, 1], [1, 1, 1], [-1, 1, 1]],
    [[1, -1, 1], [1, -1, -1], [1, 1, -1], [1, 1, 1]],
    [[1, -1, -1], [-1, -1, -1], [-1, 1, -1], [1, 1, -1]],
    [[-1, -1, -1], [-1, -1, 1], [-1, 1, 1], [-1, 1, -1]],
    [[-1, 1, 1], [1, 1, 1], [1, 1, -1], [-1, 1, -1]],
    [[-1, -1, -1], [1, -1, -1], [1, -1, 1], [-1, -1, 1]],
], float)
_BOX = (4*np.arange(6)[:, None] + np.array([0, 1, 2, 0, 2, 3])).reshape(-1, 3)
_SHADE = np.repeat([1, 0.68, 0.74, 1.13, 1.37, 0.49], 4)[:, None]


def box(kit, at, dims, paint, basis=None, uv=COLD):
    v = (_FACES * (np.asarray(dims)*0.5)).reshape(-1, 3)
    if basis is not None:
        v = v @ basis.T
    kit.add(v + at, _BOX, _SHADE * rgb(paint), uv)


def spin(kit, at, profile, sides, paint, uv=COLD, phase=0.0, basis=None):
    """Bottom to top. A row may carry a separate colour."""
    a = np.arange(sides)*(TAU/sides) + phase
    r, h = np.asarray(profile).T
    x, z = np.cos(a), np.sin(a)
    v = np.stack([r[:, None]*x, np.broadcast_to(h[:, None], (len(r), sides)), r[:, None]*z], -1)
    if basis is not None:
        v = v @ basis.T
    if isinstance(paint, str):
        paint = [paint]*len(r)
    c = np.array([rgb(s) for s in paint])[:, None, :] * (0.96 - 0.27*x + 0.06*z)[None, :, None]
    surface(kit, v + at, c, wrap=True, uv=uv)
