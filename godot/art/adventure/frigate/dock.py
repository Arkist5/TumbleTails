"""Lofting and small fittings. Work in Godot axes, metres and linear colour.
The underlying curved mesh strokes are shared with the patisserie props.
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "bakery"))
from sugar import (ACROSS, FRONT, I, X, Y, Z, ZERO, ambient, angles, at, box, colour, cos, curve, drum, egg,
                   hoop, lathe, math, mix, model, noise, np, pi, pipe, plan, radial, radians, relief, rgb,
                   rounded, sheet, sin, smooth, tablet, tau, turn, unit, vertex_normals)  # noqa: E402
from islander import BOW, DECK, KEEL, STERN, height, width  # noqa: E402

OAK = "Islander • varnished walnut"
GILT = "Islander • old gold"
GLASS = "Islander • polished enamel"
LAMP = "Islander • lantern light"
DUCK = "Islander • sailcloth"
FINISHES = {
    OAK: (.473, .012),
    GILT: (.306, .566),
    GLASS: (.231, .124),
    LAMP: (.264, .066),
    DUCK: (.813, .0),
}
# Most of the dark areas are cool, so each gold highlight reads warm at sea.
TAR, IRON, STEEL, MARINE = "201936", "1c2439", "3d4c63", "102f4d"
INK, NAVAL, LAPIS, TURQUOISE = "111d39", "143e66", "235687", "107586"
OCEAN, JADE, SPRAY, MINT = "087877", "08a8a3", "60d7cf", "a5f1db"
GOLD, LIGHT, COPPER, BRASS, SHADOW = "f3a041", "ffdc7e", "b35032", "c87529", "784030"
SEPIA, EBONY, WALNUT, CHESTNUT = "74342a", "452334", "87422a", "a44e2a"
TEAK, MAPLE, OCHRE, PEACH = "c56c34", "e1994e", "df8044", "ffb96a"
HEMP, LINEN, IVORY, MILK = "c99458", "f3cd87", "fff0cf", "fffdf4"
RED, SCARLET, PETAL, WINE = "be2738", "f34542", "ff7952", "7a1d35"
SKY, LEMON, ICE, PEARL = "74d5fb", "fff396", "addfe4", "ece0b3"
PALETTE = (MARINE, OCEAN, GOLD, IVORY, RED)

QUAD = np.array([[0, 1, 2], [0, 2, 3]], dtype=np.int32)


def quad(p, paint, kind=OAK):
    model.batch(np.asarray(p, float), QUAD, np.broadcast_to(colour(paint), (4, 3)), kind)


def face(pos, outline, paint, kind=OAK):
    """Single planar front on +Z. The polygon must see its own centroid."""
    ring = np.asarray(outline, float)
    if np.sum(ring[:, 0] * np.roll(ring[:, 1], -1) - ring[:, 1] * np.roll(ring[:, 0], -1)) < 0:
        ring = ring[::-1]
    p = np.column_stack([np.vstack([ring, ring.mean(0)]), np.zeros(len(ring) + 1)]) + pos
    i = np.arange(len(ring), dtype=np.int32)
    model.batch(p, np.column_stack([i, np.roll(i, -1), 0 * i + len(i)]),
                np.broadcast_to(colour(paint), p.shape), kind)


def rim(pos, r, paint=GOLD, kind=GILT, n=12):
    """Flush nail or enamel dot. Point the local Z axis out of the surface."""
    a = angles(n)
    face(pos, np.column_stack([np.sin(a), np.cos(a)]) * r, paint, kind)


def points(count, radius=1., inner=.452, tilt=.0):
    a = angles(count * 2, tilt)
    r = radius * np.where(np.arange(len(a)) % 2, inner, 1.)
    return np.column_stack([r * np.sin(a), r * np.cos(a)])


def arch(w, h, cap, n=12):
    a = np.linspace(0., pi, n + 1)
    crown = np.column_stack([.5 * w * np.cos(a), h - cap + cap * np.sin(a)])
    return np.vstack([[-.5 * w, .0], [.5 * w, .0], crown])


def cap(pos, r, d, paint=GOLD, kind=GILT, n=14, basis=FRONT, bevel=.016):
    drum(pos, r, d, paint, kind, min(bevel, r * .35, d * .39), n, basis)


def orient(axis, reference=Z):
    """Basis along a member. The local Y points from end to end."""
    y = unit(axis)
    x = unit(np.cross(y, reference if abs(y @ reference) < .999 else X))
    return np.column_stack([x, y, np.cross(x, y)])


def beam(a, b, width, depth, paint, kind=OAK, bevel=.029, reference=Z):
    a, b = np.asarray(a), np.asarray(b)
    basis = orient(b - a, reference)
    box((a + b) * .5, (width, np.linalg.norm(b - a), depth), paint, kind,
        min(bevel, width * .37, depth * .37), n=1, rotation=basis)


def rod(a, b, r, paint, kind=OAK, n=7, bevel=.0):
    a, b = np.asarray(a), np.asarray(b)
    if bevel:
        cap((a + b) * .5, r, np.linalg.norm(b - a), paint, kind, n, orient(b - a), bevel)
    else:
        pipe([a, b], r, paint, kind, n)


def sweep(path, broad, narrow, paint, kind=OAK, corner=.026, reference=Y, loop=False):
    """Bend a moulding around a profile. The second dimension follows the guide normal."""
    path = np.asarray(path)
    axis = unit(np.roll(path, -1, 0) - np.roll(path, 1, 0)) if loop else unit(np.gradient(path, axis=0))
    u = unit(np.cross(reference, axis))
    v = np.cross(axis, u)
    assert np.min(np.linalg.norm(u, axis=1)) > .999
    section = rounded(broad, narrow, corner, 1)[::-1]
    shape = path[:, None] + u[:, None] * section[:, 0, None] + v[:, None] * section[:, 1, None]
    if not loop:
        shape = np.concatenate([np.broadcast_to(path[0], shape[:1].shape), shape,
                                np.broadcast_to(path[-1], shape[:1].shape)])
    sheet(shape, paint, kind, loop=loop)


def soften(path, steps=4):
    return curve(np.asarray(path), steps)


def sample(path, t):
    """Evenly spaced points. Useful for a run of iron nails or a hanging braid."""
    path = np.asarray(path)
    lengths = np.r_[0., np.cumsum(np.linalg.norm(np.diff(path, axis=0), axis=1))]
    return np.stack([np.interp(t, lengths / lengths[-1], col) for col in path.T], -1)


def space(knots, step=.54):
    """Sample a coaming without rounding off the foot or crest of a ramp."""
    knots = np.asarray(knots)
    pts = [np.linspace(a, b, max(1, int(np.ceil(abs(b - a) / step))), endpoint=False)
           for a, b in zip(knots, knots[1:])]
    return np.r_[np.concatenate(pts), knots[-1]]


def stations(a=STERN, b=BOW, step=.54):
    return space(np.r_[a, DECK[(DECK[:, 0] > a) & (DECK[:, 0] < b), 0], b], step)


def edge(x, h=.0, out=.0):
    return np.stack([x, height(x) + h, width(x) + out], -1)


def braid(path, r, paint=HEMP, n=8, pitch=.37, loop=False):
    """One twisted, fluted rope instead of three independently drawn strands."""
    path = np.asarray(path)
    full = np.vstack([path, path[:1]]) if loop else path
    length = np.linalg.norm(np.diff(full, axis=0), axis=1).sum()
    turns = max(1, int(round(length / pitch)))
    path = sample(full, np.linspace(0., 1., max(len(path), 4 * turns + 1), endpoint=not loop))
    pipe(path, r, paint, OAK, n, loop=loop, flutes=3, twist=tau * turns / 3.)


def lash(center, radius, h, turns=4, paint=LINEN, material=OAK, n=14, sides=6):
    """A whipping around a spar on +Y, with the loose ends buried below the turn."""
    u = np.linspace(.0, 1., n * turns + 1)
    r = radius * (.938 + .062 * smooth(.0, .065, np.minimum(u, 1. - u)))
    pipe(plan(-tau * turns * u, r, h * (u - .5)) + center,
         h / (1.986 * turns), paint, material, sides, anchor=Y)


# Only cloth batches get UVs. The remaining meshes use pure vertex colour.
motion = []


def wrap(start, projection):
    """Conform newly drawn patches and piping to the same wind field as the sail."""
    for i in range(start, len(model.v)):
        vertices, uv = projection(model.v[i])
        model.v[i] = vertices
        motion.append((i, uv))
