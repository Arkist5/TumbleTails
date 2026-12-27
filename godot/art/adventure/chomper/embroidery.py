"""Close stitching, gill seams and two imperfect little badges fitted directly to the hide."""
from math import pi

import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

from cut import COVE, DEEP, GOLD, ICE, MILK, NAVY, SKY, wave
from loom import (FACE, KNIT, X, Y, Z, ZERO, applique, bezel, braid, dash, frame, plum, ring,
                  rounded, turn, v3)


class Hide:
    def __init__(self, part):
        self.surface = BVHTree.FromPolygons(part.p.tolist(), part.faces, all_triangles=True)

    def hit(self, origin, out):
        at, normal, _, _ = self.surface.ray_cast(Vector(origin), Vector(-out))
        assert at is not None
        return np.array(at), np.array(normal)

    def side(self, y, z):
        return self.hit((2., y, z), X)

    def top(self, x, z):
        return self.hit((x, 1.4, z), Y)

    def badge(self, y, z, patch):
        contact, n = self.side(y, z)
        basis = frame(n)
        def tuck(p):
            for v in p:
                seat = contact + basis@v3(v[0], v[1], .326)
                at, _ = self.hit(seat, n)
                v[2] += (at-contact)@n+.019
            return p
        for q in patch:
            q.warp(tuck).move(contact, basis)
        return patch


def anchor():
    parts = [bezel(ZERO, .211, .067, NAVY, n=26, kind=KNIT),
             ring(Z*.03, .191, .016, GOLD, FACE, around=26, sides=6),
             ring((0., .088, .044), .034, .013, MILK, FACE, around=14, sides=6)]
    # Broad embroidered stem with upswept flukes.
    for path, r in [([(0, .057), (0, -.114)], .017),
                    ([(-.061, .029), (.061, .029)], .013),
                    ([(-.126, -.024), (-.087, -.083), (.0, -.120),
                      (.086, -.086), (.126, -.024)], .016)]:
        parts.append(braid([(x, y, .045) for x, y in path], r, MILK, KNIT, n=7, per=3, caps=2))
    point = rounded([(-.035, -.029), (.006, .043), (.029, -.038)], 1)
    for side in (-1., 1.):
        parts.append(applique((side*.121, -.031, .048), point, .025, MILK,
                              turn(z=23*side), KNIT, rings=2))
    return parts


def darn():
    shape = rounded([(-.18, .055), (-.129, .127), (.105, .155), (.159, .081),
                     (.188, -.093), (-.121, -.144)], 2)
    parts = [applique(ZERO, shape, .073, DEEP, kind=KNIT, rings=4, flat=5.)]
    ring_ = np.column_stack((shape*.86, np.full(len(shape), .026)))
    parts.append(dash(np.vstack([ring_, ring_[0]]), Z, ICE, .052, .008))
    for i in (-1., 1.):
        p = v3(i*.07, .022*i, .033)
        for sign in (-1., 1.):
            d = v3(.028+sign*.013, sign*.047, .0)
            parts.append(braid([p-d, p+(.017+i*.007)*Z, p+d], .012, GOLD, KNIT, n=6, per=2))
    return parts


def marks(hide):
    parts = []
    for j in range(3):
        # The shorter rear slit angles forward, as if caught in the current.
        points, edges = [], []
        for t in np.linspace(.0, 1., 9):
            y = .128+.021*j+(.338-.033*j)*t
            z = .754-.138*j-.079*np.sin(pi*t)+.059*t
            p, n = hide.side(y, z)
            points.append(p+n*.017)
            edges.append(p+n*.013+Z*.027)
        width = np.array([.012, .024, .029, .034, .035, .034, .029, .019, .011])*(1.-.068*j)
        parts.append(braid(points, width, "1c3769", KNIT, n=8, per=1, out=X))
        parts.append(braid(edges, width*.75, SKY, KNIT, n=7, per=1, out=X))
    # A short curl at the corner of the grin covers the hinge under the soft cheek.
    dimple = []
    for y, z in ((-.057, .648), (-.043, .582), (-.005, .538), (.037, .551), (.052, .585)):
        p, n = hide.side(y, z)
        dimple.append(p+n*.017)
    parts.append(braid(dimple, (.025, .024, .022, .017, .008), "522439",
                       KNIT, n=7, per=3, out=X))
    # Flecks of pale thread along the brow-line and over the upper back.
    for y, z, radius in ((.146, 1.242, .031), (.157, 1.143, .042), (.236, 1.074, .027)):
        p, n = hide.side(y, z)
        parts.append(plum(p+n*.014, (radius, radius*.88, .031), ICE, 9, frame(n)))
    for x, z, radius in ((.364, .404, .042), (.481, .283, .062), (.550, .103, .038),
                         (.388, -.536, .052), (.363, -.712, .034), (.272, -.886, .046),
                         (.208, -1.037, .033)):
        p, n = hide.top(x, z)
        parts.append(plum(p+n*.015, (radius, radius*.91, .031), SKY, 10, frame(n)))
    return parts


def stitch(part):
    hide = Hide(part)
    pieces = marks(hide)
    pieces += [q.flip() for q in pieces]
    pieces += hide.badge(.329, -.208, anchor())
    pieces += [q.flip() for q in hide.badge(.308, -.203, darn())]
    # A longitudinal hand seam joining the two blue halves of the toy.
    for lo, hi in ((.382, 1.485), (-1.47, -.704)):
        ridge = []
        for z in np.linspace(lo, hi, 23):
            p, n = hide.top(.0, z)
            ridge.append(p+n*.021)
        seam = np.asarray(ridge)
        pieces.append(braid(seam, .012, DEEP, KNIT, n=6, per=1))
        pieces.append(dash(seam+.008*Y, Y, COVE, .071, .0085))
    # A turned cuff where the tail joint begins.
    rim = np.linspace(0, 2*pi, 37)
    radial = np.stack([np.cos(rim), np.sin(rim), np.zeros_like(rim)], -1)
    points = []
    for out in radial:
        p, n = hide.hit(v3(0, .042, -1.354)+out*.745, out)
        points.append(p+n*.010)
    pieces.append(dash(np.asarray(points), radial, ICE, .083, .013))
    return [q.swaying(wave) for q in pieces]
