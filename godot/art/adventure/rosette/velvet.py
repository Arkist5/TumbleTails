"""Rosette geometry. Godot metres, Y up, +Z downstage. No image files or texture dependencies."""
from dataclasses import dataclass
from math import pi
from pathlib import Path
import sys

import numpy as np

HERE = Path(__file__).resolve().parent
GODOT = HERE.parents[2]
THRONE = GODOT/"adventure"/"throne"
sys.dont_write_bytecode = True
sys.path.insert(0, str(HERE.parent/"stamps"))
from bench import (Foundry, I, Y, Z, ZERO, angles, around, blend, cross, loop, norm, rgb, rot,
                   smooth, soft, turn, v)  # noqa: E402
from kit import ambient, triangle_normals, vertex_normals  # noqa: E402
from works import clean, grid  # noqa: E402
sys.path.insert(0, str(HERE.parent/"bobbin"))

FELT, VELVET, ENAMEL, METAL, CORD, LAMP = range(6)
NAP = np.array([.007, .013, .0, .0, .004, .0])

# The plinth is a quieter member of the same family as Bobbin's red cloak and gold crown.
MIDNIGHT, NAVY, DUSK, LILAC = map(rgb, ("1b193a", "172f56", "464b86", "947cc2"))
INK, WALNUT, CHESTNUT, CHERRY = map(rgb, ("240f27", "4e182b", "7b2530", "ac3832"))
PORT, CRIMSON, RUBY, ROSE = map(rgb, ("611037", "a71242", "dc2648", "ee4251"))
PLUM, REGAL, PURPLE, IRIS = map(rgb, ("391749", "582476", "7f3796", "ae75ca"))
BRONZE, BRASS, HONEY, GOLD, GILT, PALE = map(rgb, ("78312b", "b76a24", "df8e25", "ffb934", "ffd761", "ffe6a5"))
CREAM = rgb("ffdda1")
DEEP, JADE, TEAL, MINT = map(rgb, ("153359", "168e9d", "39cec5", "a7fff1"))

# Nominal radii and half-clearance on internal joins.
HUB, INNER, OUTER = 4.2, 9.8, 15.75
CLEAR = .012


def radial(angle, radius):
    """Return one point or an arbitrary array of (x, z) points."""
    a, r = np.broadcast_arrays(angle, radius)
    return np.stack((np.sin(a)*r, np.cos(a)*r), axis=-1)


def xz(points, y=.0):
    p = np.asarray(points, float)
    return np.stack((p[..., 0], np.broadcast_to(y, p.shape[:-1]), p[..., 1]), axis=-1)


def radius(p):
    return np.hypot(p[..., 0], p[..., -1])


def area(p):
    return .5*cross(p, np.roll(p, -1, axis=0)).sum()


@dataclass(frozen=True)
class Cut:
    name: str
    inside: float
    outside: float
    count: int
    slices: int

    @property
    def half(self):
        return pi/self.count

    @property
    def centre(self):
        return .5*(self.inside+self.outside) if self.inside else 0.

    @property
    def start(self):
        return self.inside+CLEAR if self.inside else 0.

    @property
    def end(self):
        return self.outside-(CLEAR if self.outside < OUTER else 0.)

    def arc(self, r, d=.0, n=None):
        a = self.half-np.arcsin((CLEAR+d)/r)
        return radial(np.linspace(-a, a, (n or self.slices)+1), r)

    def boundary(self, d=.0, sides=7, n=None):
        """True circular lips. The radial edges use constant-width sewing allowances."""
        if not self.inside:
            return radial(-angles(n or self.slices), self.end-d)
        first = self.arc(self.start+d, d, n)
        last = self.arc(self.end-d, d, n)[::-1]
        right = np.linspace(first[-1], last[0], sides+1)[1:-1]
        left = np.linspace(last[-1], first[0], sides+1)[1:-1]
        return np.vstack((first, right, last, left))

    def distance(self, p):
        r = radius(p)
        d = self.end-r
        if self.inside:
            side = r*np.sin(self.half-np.abs(np.arctan2(p[..., 0], p[..., -1])))
            d = np.minimum(d, np.minimum(r-self.start, side-CLEAR))
        return d

    def pivot(self, index):
        return around(2*index*self.half, self.centre)

    def id(self, index):
        return self.name+"_"+str(index) if self.inside else self.name


CENTRE = Cut("hub", 0., HUB, 1, 132)
MIDDLE = Cut("middle", HUB, INNER, 8, 28)
PERIMETER = Cut("outer", INNER, OUTER, 16, 18)


def tipping(rest, angle, roll=-.18, drift=3.2):
    """Suggested drop pose. The radial separation keeps adjacent tumbling drawers clear."""
    yaw = turn(np.arctan2(rest[0], rest[2]))
    spin = yaw@turn(pitch=angle, roll=roll*angle)@yaw.T
    return spin, yaw[:, 2]*drift*angle


def bevel_normals(p, f):
    """Angle weighting keeps the narrow bevels round when a big panel meets a tiny face."""
    normal = norm(triangle_normals(p, f))
    result = np.zeros_like(p)
    for j in range(3):
        left = norm(p[f[:, j-1]]-p[f[:, j]])
        right = norm(p[f[:, (j+1)%3]]-p[f[:, j]])
        angle = np.arccos(np.sum(left*right, axis=1).clip(-1., 1.))
        np.add.at(result, f[:, j], normal*angle[:, None])
    return norm(result)


class Piece:
    """One canonical piece centred on +Z. A single surface holds all of its finishes."""
    def __init__(self, cut):
        self.cut = cut
        self.chunks = []
        self.cost = {}

    def add(self, p, f, colour, kind=VELVET, normals=None, edge=0., grain=.0, tag="trim"):
        p = np.asarray(p, float).reshape(-1, 3)
        f = np.asarray(f, np.int32).reshape(-1, 3)
        normal = vertex_normals(p, f) if normals is None else np.broadcast_to(normals, p.shape)
        finish = np.broadcast_to(kind, len(p)).astype(np.int32)
        c = np.column_stack((np.broadcast_to(colour, p.shape), np.broadcast_to(edge, len(p))))
        uv = np.column_stack((NAP[finish], finish))
        uv2 = np.column_stack((np.ones(len(p)), np.broadcast_to(grain, len(p))))
        self.chunks.append((p, normal, c, uv, uv2, f))
        self.cost[tag] = self.cost.get(tag, 0)+len(f)

    def sheet(self, rows, colours, kind=ENAMEL, flip=False, edge=.0, tag="moulding"):
        pts = np.array(rows)
        faces = grid(pts.shape[1], pts.shape[0])
        paint = np.broadcast_to(colours, pts.shape)
        self.add(pts, faces[:, ::-1] if flip else faces, paint.reshape(-1, 3), kind,
                 edge=edge, tag=tag)

    def object(self, block, at=ZERO, spin=I, scale=1., wrap=None, edge=0., tag="hardware"):
        points, f, c, uv = clean(block).arrays()
        basis = spin*np.array(scale)
        p = points@basis.T+at
        if np.linalg.det(basis) < .0:
            f = f[:, ::-1]
        if wrap:
            p = wrap(p)
        kind = np.array((FELT, ENAMEL, METAL, ENAMEL, LAMP))[uv[:, 1].astype(int)]
        self.add(p, f, c, kind, normals=bevel_normals(p, f),
                 edge=np.where(kind == LAMP, 1., edge), tag=tag)

    def arrays(self, rays=0):
        tri, start = [], 0
        for p, *_, f in self.chunks:
            tri.append(f+start)
            start += len(p)
        p, normal, c, uv, uv2 = [np.vstack(rows) for rows in list(zip(*self.chunks))[:-1]]
        f = np.vstack(tri)
        if rays:
            from mathutils.bvhtree import BVHTree
            # Each drawer keeps its own shade when its neighbours fall away.
            body = p[:, 1] < -.00002
            if body.any():
                tree = BVHTree.FromPolygons(p.tolist(), f.tolist(), all_triangles=True)
                uv2[body, 0] = ambient(p[body], normal[body], tree, rays, reach=.34)
        return p, normal, c, uv, uv2, f


class Tile:
    parent = None
    yaw = 0.
    axes = I

    def __init__(self, cut, index, geometry):
        self.name = cut.id(index)
        self.at = self.pos = cut.pivot(index)
        p, normal, c, uv, uv2, f = geometry
        spin = turn(index*2*cut.half)
        self.data = (p@spin.T-self.at, normal@spin.T, c, uv, uv2, f)

    def arrays(self):
        return self.data


class Box:
    def __init__(self):
        self.nodes = {}

    def repeat(self, section, indices, rays=0, details=False):
        data = section.arrays(rays)
        if details:
            print(section.cut.name, len(data[0]), "vertices,", len(data[-1]), "triangles.",
                  section.cost, flush=True)
        for i in indices:
            node = Tile(section.cut, i, data)
            assert node.name not in self.nodes
            self.nodes[node.name] = node
