"""A planar embroidery frame. All stitched edges are cut into one continuous play surface."""
from math import pi

import numpy as np

from velvet import (CORD, LAMP, PALE, VELVET, angles, area, cross, norm, radial, radius, smooth,
                    soft, xz)


def spin(p, theta):
    c, s = np.cos(theta), np.sin(theta)
    return np.asarray(p)@np.array(((c, -s), (s, c)))


def disk(x, z, width, height=None, steps=16, yaw=0.):
    return radial(angles(steps)+yaw, 1.)*(width, height or width)+(x, z)


def twinkle(x, z, w, h=None, yaw=.0, inner=.322, arms=4):
    a = angles(arms*2, yaw)
    shape = radial(a, np.where(np.arange(len(a))%2, inner, 1.))
    return shape*(w, h or w)+(x, z)


def heart(x, z, w, h):
    # The point faces the rim when seen from above the front of the theatre.
    profile = [(.0, -.334), (.213, -.586), (.56, -.633), (.846, -.503), (1., -.228),
               (.963, .081), (.768, .358), (.355, .659), (.0, .927)]
    shape = np.array(profile+[(-i, j) for i, j in profile[-2:0:-1]])
    return soft(shape, 1, .181)*(w, h)+(x, z)


def rim(cut, at, width, inset=0., n=None):
    return np.vstack((cut.arc(at-width*.5, inset, n), cut.arc(at+width*.5, inset, n)[::-1]))


class Inlay:
    def __init__(self, section):
        self.section = section
        self.cut = section.cut
        self.outlines = []
        self.inks = []
        self.seeds = []
        self.tucks = []

    def paint(self, poly, color, kind=VELVET, puff=1.):
        p = np.asarray(poly, float)
        if np.linalg.norm(p[0]-p[-1]) < 1.e-7:
            p = p[:-1]
        assert len(p) > 2 and abs(area(p)) > 1.e-8
        self.outlines.append(p if area(p) > 0 else p[::-1])
        self.inks.append((*color, kind, puff))

    def seed(self, xy):
        self.seeds.append(np.array(xy).reshape(-1, 2))

    def tuck(self, shape, origin, width=.63, depth=.217):
        """A seam between lightly filled pads. The cushion stays physically planar."""
        self.tucks.append((np.asarray(shape), width, depth))
        self.seed((shape-origin)*.774+origin)
        self.seed((shape-origin)*1.089+origin)

    def sew(self, path, pitch=.237, width=.037, color=PALE, kind=CORD, fraction=.621):
        """Individual tapered stitches of even arc length."""
        p = np.asarray(path, float)
        lengths = np.r_[0., np.linalg.norm(np.diff(p, axis=0), axis=1).cumsum()]
        count = max(1, round(lengths[-1]/pitch))
        dist = (np.arange(count)[:, None]+.5+np.array((-.5, .5))*fraction)*lengths[-1]/count
        ends = np.stack([np.interp(dist, lengths, col) for col in p.T], axis=-1)
        for start, end in ends:
            d = end-start
            side = norm(d)[::-1]*(-1., 1.)*(width*.5)
            q = np.array([start, start+.124*d+side, end-.124*d+side, end,
                          end-.124*d-side, start+.124*d-side])
            self.paint(q, color, kind, .32)

    def finish(self):
        from mathutils import Vector
        from mathutils.geometry import delaunay_2d_cdt
        coords = np.vstack(self.outlines+self.seeds)
        polygons, start = [], 0
        for shape in self.outlines:
            polygons.append(list(range(start, start+len(shape))))
            start += len(shape)

        # Overlaps are resolved in the workshop. No overlay planes or coincident faces
        # are left for the game to sort when the camera turns or a tile tumbles.
        points, _, triangles, origins, _, coverage = delaunay_2d_cdt(
            [Vector(q) for q in coords], [], polygons, 1, .000018, True)
        shapes = np.array([max(ids) if 0 in ids else -1 for ids in coverage])
        f = np.array(triangles, np.int32)[shapes >= 0]
        layer = shapes[shapes >= 0]
        p = np.asarray(points, float)
        # Restore the exact outline after mathutils' single-precision round trip. Rotation
        # and pivot subtraction must leave the metal below with bit-identical rim vertices.
        outline = self.outlines[0]
        for i, ids in enumerate(origins):
            for source in ids:
                if 0 <= source < len(outline):
                    p[i] = outline[source]
        u = p[f[:, 1]]-p[f[:, 0]]
        v = p[f[:, 2]]-p[f[:, 0]]
        surface = cross(u, v)
        assert np.all(surface > .0) and np.isclose(.5*surface.sum(), area(self.outlines[0]), atol=.0005)
        unique, inv = np.unique((f+len(p)*layer[:, None]).ravel(), return_inverse=True)
        cloth = unique//len(p)
        local = p[unique%len(p)]
        ink = np.asarray(self.inks)[cloth]
        tint, finish, puff = ink[:, :3], ink[:, 3], ink[:, 4]
        data = quilting(local, self.cut, tint, finish, puff, self.tucks)
        paint, normal, seam, thread = data
        self.section.add(xz(local), inv.reshape(-1, 3)[:, ::-1], paint, finish, normal, seam,
                         thread, tag="inlays")


def crease(p, line, width, depth):
    if area(line) < .0:
        line = line[::-1]
    directions = np.roll(line, -1, axis=0)-line
    unit = norm(directions)
    delta = p[:, None, :]-line
    t = np.sum(delta*directions, axis=2)/np.sum(directions**2, axis=1)
    residual = delta-directions*t.clip(.0, 1.)[:, :, None]
    nearest = np.argmin(np.sum(residual**2, axis=2), axis=1)
    offset = residual[np.arange(len(p)), nearest]
    out = unit[nearest, ::-1]*(1., -1.)
    width_t = np.sum(out*offset, axis=1)/width
    weight = 1.-smooth(np.abs(width_t))
    folds = -depth*weight*np.tanh(width_t*8.)
    shadow = depth*.681*np.exp(-np.square(width_t*5.))
    return folds[:, None]*out, shadow


def quilting(p, cut, color, kind, puff, tucks):
    """A softly padded edge, entirely in vertex dye and vertex normals. Y stays zero."""
    r = radius(p)
    a = np.arctan2(p[:, 0], p[:, 1])
    along = norm(p)
    radial_edge = cut.end-r
    edge = np.maximum(.0, cut.distance(p))
    t = (r-cut.start)/(cut.end-cut.start)
    if cut.inside:
        t2 = a/cut.half
        across = along[:, ::-1]*(1., -1.)
        rumple = np.clip(np.sin(pi*t)*np.cos(.5*pi*t2), .0, 1.)
        outer = np.minimum(radial_edge, r-cut.start)
        lip = np.where((outer < edge+.0001)[:, None], np.sign(t-.5)[:, None]*along,
                       np.sign(t2)[:, None]*across)
        slope = (-.087*np.cos(pi*t))[:, None]*along+(.094*np.sin(pi*t2))[:, None]*across
    else:
        rumple = .15+.85*(1.-t*t)
        lip = along
        slope = .041*t[:, None]*along
    sheen = .872+.184*np.sqrt(rumple)+.048*np.sin(a*17.+r*.84)
    seam = 1.-smooth(edge/.623)
    roll = 1.-smooth(edge/.248)
    strength = np.where(kind == LAMP, .0, puff)
    shade = .163*roll
    bend = slope+.273*roll[:, None]*lip
    for args in tucks:
        adjustment, amount = crease(p, *args)
        bend += adjustment
        shade += amount
    dye = color*(1.+strength*(sheen-1.-shade))[:, None]
    bend *= .24+.76*puff[:, None]
    normal = norm(xz(bend, 1.))
    affinity = np.where(kind == LAMP, 1., .905*seam)
    # Nap fans down each drawer. Cut the single central piece straight across the bolt
    # so there is no interpolation seam where atan2 jumps between -pi and +pi.
    grain = a if cut.inside else .163*p[:, 0]
    return np.clip(dye, .0, 1.), normal, affinity, grain
