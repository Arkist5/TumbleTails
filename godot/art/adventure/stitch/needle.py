"""Small reusable forms for the adventure wardrobe. Metres, +Y up, +Z forward."""
import math
from pathlib import Path
import sys

import numpy as np

# Share the wardrobe's cloth, shade and export pipeline. Do not regenerate its import files.
HERE = Path(__file__).resolve().parent
ART = HERE.parents[1]
sys.dont_write_bytecode = True
sys.path[:0] = [str(ART/"wardrobe"), str(ART/"animals"), str(ART)]
import build as wardrobe  # noqa: E402
from parts import face_normals, frame, lattice  # noqa: E402
from sdf import turn, unit, v3  # noqa: E402
from tailor import (Part, TAU, FELT, FLUFF, GLOSS, KNIT, METAL, GLOW,  # noqa: E402
                    ball, egg, fluffy, lathe, pillow, ring, rounded,
                    sewn, star, sweep, turned, write)

Z = v3(0, 0, 1)
Y = v3(0, 1, 0)
X = v3(1, 0, 0)
ZERO = v3(0, 0, 0)
FACE = turn(x=90)
OVAL = (1.056, .944)
TWINS = (-1, 1)

BISQUE = "ffedc3"
MILK = "fff8ec"
PEARL = "fffdf9"
INK = "201a36"
DARK = "112045"
NAVY = "203771"
GOLD = "ffbd32"
LIGHT = "ffde7c"
BRASS = "c87520"
RUBY = "ce1644"
BERRY = "ee2849"
PINK = "ff90a0"
MINT = "84ffe2"
SEA = "0dbcae"


def angles(n, offset=0):
    return np.linspace(0, TAU, n, endpoint=False)+offset


def radial(a, r=1, oval=(1, 1)):
    return v3(math.sin(a)*r*oval[0], 0, math.cos(a)*r*oval[1])


def along(parts, offset, spin=None, size=1):
    return [p.move(offset, spin, size) for p in parts]


def stuffed(pos, radii, color, n=12, spin=None, kind=FELT, e=1, **kw):
    """Soft ellipsoid with a superellipse option for padded rectangular forms."""
    shape = (lambda p: np.sign(p)*np.abs(np.where(abs(p)<1e-9, 0, p))**e) if e != 1 else None
    return ball(pos, radii, color, spin, max(5, n//2+1), n, shape, kind=kind, **kw)


def tube(path, width, color, kind=FELT, n=7, per=3, caps=2, oval=1, out=None, **kw):
    """Stable frame for a short cord. Specify out for flat bands."""
    if out is None:
        tangents = unit(np.diff(path, axis=0))
        out = np.eye(3)[np.abs(tangents).max(0).argmin()]
    return sweep(path, width, color, n, per, oval, caps, out, kind=kind, **kw)


def thread(path, outward, color=MILK, length=.023, radius=.004, **kw):
    return sewn(path, np.broadcast_to(outward, np.shape(path)), color, long=length, wide=radius, **kw)


def seam(r, y, oval=(1., 1.), color=MILK, length=.028, radius=.004, start=0., end=TAU):
    angles_ = np.linspace(start, end, 65)
    around = np.stack([np.sin(angles_), np.zeros(len(angles_)), np.cos(angles_)], -1)
    return thread(around*(r*oval[0], 1, r*oval[1])+Y*y, around, color, length, radius)


def mould(profile, color, n=24, **kw):
    """Turn a solid with true poles, even for warped shapes such as a swirl of cream."""
    obj = lathe(profile, color, n, closed=False, **kw)
    for i, cap in ((0, slice(0, n)), (-1, slice(-n, None))):
        if profile[i][0] < .002:
            obj.p[cap] = obj.p[cap].mean(0)
            obj.n[cap] = unit(obj.n[cap].sum(0))
    return obj


def bezel(p, r, depth, color, spin=FACE, kind=METAL, n=18, bevel=.2, **kw):
    """Bevelled disc on a uniform axis, front along +Z by default."""
    h = depth*.5
    b = min(r*bevel, h*.84)
    return mould([(.0005, -h), (r-b, -h), (r, -h+b), (r, h-b), (r-b, h), (.0005, h)],
                 color, n, kind=kind, **kw).move(p, spin)


def applique(p, outline, thick, color, spin=None, kind=FELT, rings=3, **kw):
    return pillow(outline, thick, color, rings=rings, kind=kind, **kw).move(p, spin)


def soft_star(p, r, color, spin=None, kind=METAL, depth=.55, **kw):
    return applique(p, star(r*1.17, .49, soft=1), r*depth, color, spin, kind, **kw)


def box(p, half, color, spin=None, kind=FELT, edge=.024, **kw):
    """Firm, pillowed box with rounded corners, sized by its half extents."""
    x, y, z = half
    b = min(x*.72, y*.72, edge)
    outline = [(x-b, y), (x, y-b), (x, b-y), (x-b, -y), (b-x, -y), (-x, b-y),
               (-x, y-b), (b-x, y)]
    return applique(p, rounded(outline), z*2, color, spin, kind, middle=(0, 0),
                    flat=15, rows=(.60, .84, .945, .986, 1.), **kw)


def stripe_rows(points, around, outward, color, kind, **kw):
    """Open grid with the given front-facing hint, or a wrapped sleeve."""
    h, w = np.shape(points)[:2]
    pts = np.array(points).reshape(-1, 3)
    hint = np.broadcast_to(outward, np.shape(points)).reshape(-1, 3)
    normals, faces = turned(pts, hint, lattice(h, w, around))
    return Part(pts, normals, faces, color, kind, **kw)


def sewn_sheet(outer, inner, hint, color, lining, kind=FELT, shade=None, axis=None, sway=None, **kw):
    """Cloth with a turned hem. The two surfaces use the same optional bend weights."""
    h, w = np.shape(outer)[:2]
    m = w*h
    front = stripe_rows(outer, False, hint, color, kind, sway=sway, grain=axis, trim=shade, **kw)
    edge = [*range(w), *range(2*w-1, m, w), *range(m-2, m-w-1, -1), *range(m-2*w, 0, -w)]
    # Keep a separate set of normals for the turned edge, shared with neither face.
    count = len(edge)
    seam = [(i, (i-1)%count, (i-1)%count+count, i+count) for i in range(count)]
    if front.faces[0][0]:
        seam = [f[::-1] for f in seam]
    back = Part(np.reshape(inner, (-1, 3)), -front.n, [f[::-1] for f in front.faces], lining, kind,
                sway=sway, grain=axis)
    points = np.concatenate([front.p[edge], back.p[edge]])
    hem = Part(points, face_normals(points, seam), seam, lining, kind,
               sway=np.tile(front.sway[edge], 2), grain=np.tile(front.grain[edge], 2))
    return [front, back, hem]


def jewel(p, r, color, spin=None, stretch=1., n=8):
    """A faceted low dome in a rounded gold setting."""
    planes = []
    a = angles(n)
    loop = np.stack([np.sin(a), np.cos(a), np.zeros(n)], -1)
    base = loop*r
    face = base*.57 + Z*(.58*r)
    for i in range(n):
        b, c, d, e = base[i-1], base[i], face[i], face[i-1]
        planes.extend([(b, e, d), (b, d, c), (e, Z*(.65*r), d)])
    pts = np.array(planes)
    normals = unit(np.cross(pts[:, 1]-pts[:, 0], pts[:, 2]-pts[:, 0]))
    jewel_ = Part(pts.reshape(-1, 3), np.repeat(normals, 3, axis=0), np.arange(len(pts)*3).reshape(-1, 3),
                  color, GLOSS)
    return along([bezel(-Z*r*.14, r*1.23, r*.48, LIGHT, n=n*2), jewel_],
                 p, spin, (1, stretch, 1))


def welded(part):
    """Merge coincident poles in the wardrobe ellipsoids, retaining sharp gem facets."""
    if len(part.faces[0]) == 3 and all(len(f) == 3 for f in part.faces):
        return
    _, index, inv = np.unique(part.p.round(8), return_index=True, return_inverse=True, axis=0)
    if len(index) == len(part.p):
        return
    inv = inv.ravel()
    faces = [tuple(dict.fromkeys(int(inv[i]) for i in face)) for face in part.faces]
    part.faces = [f for f in faces if len(f) >= 3]
    normals = np.zeros((len(index), 3))
    np.add.at(normals, inv, part.n)
    part.n = unit(normals)
    for attr in ("p", "color", "trim", "grain", "sway"):
        setattr(part, attr, np.asarray(getattr(part, attr))[index])


def export(name, anchor, parts, dry=False, glass=()):
    """Anything in glass becomes a second node, which the wardrobe draws see-through."""
    for q in [*parts, *glass]:
        welded(q)
        assert np.isfinite(q.p).all() and np.isfinite(q.n).all()
        assert np.linalg.norm(q.n, axis=1).min() > .95, (name, q.kind, q.p.mean(0))
        assert np.isfinite(q.sway).all() and q.sway.min() >= 0 and q.sway.max() <= 1
    count = sum(len(f)-2 for p in [*parts, *glass] for f in p.faces)
    print(f"{name:12} {count:5} triangles, {len(parts):3} sewn forms", flush=True)
    assert 0 < count <= 12000, f"{name} exceeds wardrobe budget"
    if dry:
        return
    body = {"skull": wardrobe.HEAD, "neck": wardrobe.NECK, "back": wardrobe.BACK}[anchor]
    path = str(ART.parent/"animals"/"wardrobe"/(name+".glb"))
    node = "hat" if anchor == "skull" else name+"-at-"+anchor
    nodes = {node: parts}
    if glass:
        nodes["glass-at-"+anchor] = list(glass)
    assert count == write(path, nodes, body)
