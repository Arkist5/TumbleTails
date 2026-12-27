"""Shapes and pivoted mesh groups for King Bobbin. Metres, Y up, Z toward the player."""
from dataclasses import dataclass
from pathlib import Path
import sys

import numpy as np

HERE = Path(__file__).resolve().parent
sys.dont_write_bytecode = True
sys.path.insert(0, str(HERE.parent/"stitch"))
from needle import (FELT, FLUFF, GLOSS, GLOW, KNIT, METAL, Part, FACE, X, Y, Z, ZERO, along, angles,
                    applique, ball, bezel, egg, fluffy, frame, lathe, mould, radial, ring, rounded,
                    sewn_sheet, soft_star, star, thread, tube, turn, unit, v3, welded)  # noqa: E402
from species import srgb  # noqa: E402

# Stuffing and fur
OCHRE, LION, HONEY = "c77220", "f6a632", "ffbf52"
OAT, CUSTARD, IVORY = "ffdc94", "ffeab8", "fff5df"
CARAMEL, CINNAMON, CONKER = "d66726", "a7401e", "7c261e"
COCOA, ESPRESSO, DATE = "541d23", "321322", "492039"
BEAN, INK, WHITE = "732d32", "181226", "fffef7"
PINK, TONGUE = "fc6f7d", "d62e4c"

# The palace palette
SCARLET, VELVET, WINE = "e42339", "b40e36", "720d35"
ROYAL, PURPLE, VIOLET = "491884", "7b35b7", "ad5de8"
BRASS, GOLD, GILT, PALE = "bb5f18", "f9ab19", "ffce43", "ffeb9c"
OCEAN, MINT = "008e91", "adfff4"

# Model-space rest landmarks. Every other joint is given in its parent's coordinates.
BODY = v3(0, 1.10, 0)
HEAD = v3(0, 3.43, .12)
CROWN = v3(0, 5.64, 0)
CORE = v3(0, 6.33, 0)
SHOULDER = v3(1.90, 3.08, .12)
PAW = v3(2.82, 1.49, 1.22)
SOLE = v3(1.07, .465, .80)
SIDES = ((1, "L"), (-1, "R"))


def hand(v, side):
    return v*(side, 1, 1)


def dye(q, color, fraction):
    """Soft, linear colour washes survive the game shader and distance filtering."""
    f = np.broadcast_to(fraction, len(q.p)).astype(float).clip(0., 1.)[:, None]
    color = srgb(color) if isinstance(color, str) else np.asarray(color)
    q.color = q.color + f*(color-q.color)
    return q


def pile(q, length):
    """Carry the nap length in the shared wardrobe builder's trim channel."""
    q.trim = np.broadcast_to(length, len(q.p)).copy()
    return q


def plum(c, r, color, n=18, spin=None, kind=FELT, nap=0., e=1., rows=0, warp=None):
    """A stuffed form with pressure in each of the three directions."""
    def shape(points):
        u = np.sign(points)*np.power(np.where(np.abs(points) < 1.e-9, 0., np.abs(points)), e)
        return warp(u) if warp else u
    obj = ball(c, r, color, spin, rows or max(6, n//2+1), n, shape, kind=kind)
    return pile(obj, nap)


def braid(path, width, color, kind=FELT, n=8, per=3, caps=2, oval=1., out=None, nap=0.):
    q = tube(path, width, color, kind, n, per, caps, oval, out)
    return pile(q, nap)


def dash(path, out, color, length=.060, radius=.012, lift=.004):
    return thread(path, out, color, length, radius, lift=lift)


def cloth(outer, direction, thick, color, lining, kind=KNIT, weight=None, grain=None):
    """A lined, closed strip. The surface normal is also the thickness direction."""
    outward = unit(np.broadcast_to(direction, outer.shape))
    side = outer - outward*thick
    parts = sewn_sheet(outer, side, outward, color, lining, kind=kind, sway=weight, axis=grain)
    return parts


def place(parts, position=ZERO, spin=None, size=1.0):
    return along(parts, position, spin, size)


def paired(parts, side):
    return parts if side > 0 else [q.flip() for q in parts]


def orient(a, b):
    """Shortest rotation from one unit vector to another."""
    a, b = unit(np.asarray(a)), unit(np.asarray(b))
    cosine = a@b
    if cosine < -.9999:
        q = unit(np.cross(a, Z if abs(a[2]) < .95 else X))
        return 2*np.outer(q, q)-np.eye(3)
    x, y, z = np.cross(a, b)
    cross = np.array([[0, -z, y], [z, 0, -x], [-y, x, 0]])
    return np.eye(3)+cross+cross@cross/(1.+cosine)


def ease(v):
    v = np.clip(v, 0., 1.)
    return v*v*(3.-2.*v)


def fleece_roll(center, radii, size, color=IVORY, spin=None, n=62, squash=1., nap=.065, seed=2):
    return pile(fluffy(center, radii, size, color, spin, seed, lumps=.142, squash=squash, around=n), nap)


def patch_on(q, center, rx, ry, depth, basis=None):
    """Press a flat local design onto the front of an ellipsoid, maintaining raised relief."""
    def press(p):
        high = np.maximum(.003, 1.-(p[:, 0]/rx)**2-(p[:, 1]/ry)**2)
        p[:, 2] += depth*np.sqrt(high)
        return p
    return q.warp(press).move(center, basis)


def triangulate(part):
    return np.array([(face[0], face[k], face[k+1]) for face in part.faces for k in range(1, len(face)-1)],
                    dtype=np.int32)


@dataclass
class Node:
    name: str
    parent: str
    at: np.ndarray
    yaw: float
    parts: list
    pos: np.ndarray
    axes: np.ndarray

    def has_pile(self):
        return any(q.trim.max() > 0.0 for q in self.parts)

    def arrays(self):
        first = 0
        tri = []
        for q in self.parts:
            tri.append(first+triangulate(q))
            first += len(q.p)
        def joined(attr):
            return np.concatenate([getattr(q, attr) for q in self.parts])
        color = np.column_stack((joined("color"), joined("sway")))
        uv = np.column_stack((np.maximum(0., joined("trim")),
                              np.concatenate([np.full(len(q.p), q.kind) for q in self.parts])))
        uv2 = np.column_stack((joined("dark"), joined("grain")))
        return joined("p"), joined("n"), color, uv, uv2, np.concatenate(tri)


class Lion:
    def __init__(self):
        self.nodes = {}

    def add(self, name, parent, at, parts, yaw=0., whole=False):
        """Default: coordinates are local to the new pivot. whole: model-space coordinates."""
        assert name not in self.nodes and parts
        at = np.asarray(at, float)
        boss = self.nodes[parent] if parent else None
        pos = boss.pos+boss.axes@at if boss else at
        axes = (boss.axes if boss else np.eye(3))@turn(y=yaw)
        if whole:
            place(parts, -pos)
            place(parts, ZERO, axes.T)
        for q in parts:
            welded(q)
            q.dark = np.ones(len(q.p))
        self.nodes[name] = Node(name, parent, at, yaw, parts, pos, axes)
        return self.nodes[name]

    def check(self, details=False):
        """Catch degenerate or backwards cloth before it can disappear in a game camera."""
        counts, invalid = {}, []
        low, high = np.full(3, np.inf), np.full(3, -np.inf)
        for node in self.nodes.values():
            tri = 0
            for j, q in enumerate(node.parts):
                points = q.p@node.axes.T+node.pos
                low = np.minimum(low, points.min(0))
                high = np.maximum(high, points.max(0))
                f = triangulate(q)
                tri += len(f)
                norm = np.cross(points[f[:, 1]]-points[f[:, 0]], points[f[:, 2]]-points[f[:, 0]])
                areas = np.linalg.norm(norm, axis=1)
                direction = (unit(norm)*(q.n[f].mean(1)@node.axes.T)).sum(1)
                bad = (direction < -.085) | (areas < 1.e-10)
                if bad.any():
                    invalid.append((node.name, j, len(f), int(bad.sum()), points.mean(0).round(3)))
                assert np.linalg.norm(q.n, axis=1).min() > .94, (node.name, j)
                assert np.isfinite(points).all() and np.isfinite(q.color).all()
                assert np.isfinite(q.sway).all() and 0. <= q.sway.min() <= q.sway.max() <= 1.
            counts[node.name] = tri
            if details:
                print(f" {node.name:16s} {tri:6} tris at {node.pos.round(3)}")
        print(f"{sum(counts.values()):,} tris across {len(counts)} nodes, "
              f"rest {low.round(3)} to {high.round(3)}", flush=True)
        print("Fleece nodes", ", ".join(n.name for n in self.nodes.values() if n.has_pile()))
        for issue in invalid:
            print(" FOLD", *issue)
        return counts, invalid
