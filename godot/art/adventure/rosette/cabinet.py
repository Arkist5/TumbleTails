"""Rounded velvet lids and rebated hardwood drawers. Every newly exposed face is closed."""
from math import pi

import numpy as np

from velvet import (BRASS, BRONZE, CENTRE, CHESTNUT, CHERRY, CRIMSON, ENAMEL, GILT, GOLD, HONEY, I,
                    INK, METAL, MIDDLE, MIDNIGHT, NAVY, PALE, PERIMETER, PORT, PURPLE, REGAL, RUBY,
                    VELVET, WALNUT, Y, ZERO, Foundry, around, grid, radial, rot, turn, xz)
from bench import GILT as HARDWARE, ENAMEL as LACQUER, SATIN, LENS, FACE

# Outside the hidden underframes, the side faces sit 31 cm inside the walkable rim.
REBATE = .31


def low(cut):
    return {CENTRE: -2.18, MIDDLE: -1.89, PERIMETER: -1.663}[cut]


def throat(cut):
    return (low(cut)-.606)*.5


def subdivisions(cut):
    if cut == CENTRE:
        return [np.r_[np.arange(cut.slices), 0]]
    count = cut.slices
    # Split the four upright corners. Their two faces retain crisp, independent normals.
    t = np.array([0, count, count+7, 2*count+7, 2*count+14])
    return [np.arange(a, b+1)%t[-1] for a, b in zip(t[:-1], t[1:])]


def mould(section, layers, kind, edge=0.):
    """A turned section around the top of the drawer, following each seam into the corners."""
    cut = section.cut
    loops = np.array([xz(cut.boundary(setback), height) for height, setback, _ in layers])
    colours = np.array([tint for _, _, tint in layers])[:, None, :]
    for j, ids in enumerate(subdivisions(cut)):
        panel = loops[:, ids]
        if kind == ENAMEL:
            # Layers of warm varnish over darker end grain.
            x = np.linspace(.0, pi, len(ids))[None, :, None]
            shade = .878+.074*np.sin(x*4.+j)+.041*np.cos(x*11.)
        else:
            shade = 1.
        section.sheet(panel, colours*shade, kind, edge=edge)


def base(section):
    cut = section.cut
    key = cut == PERIMETER
    edge = .81 if cut != CENTRE else .24
    bottom = low(cut)
    mould(section, [(.0, .0, PALE), (-.043, .0, GOLD), (-.087, .023, BRASS)], METAL, edge)
    mould(section, [(-.087, .023, PORT), (-.162, .004, RUBY if key else PURPLE),
                    (-.293, .018, CRIMSON if key else REGAL), (-.356, .079, PORT)],
          VELVET, edge*.93)
    mould(section, [(-.356, .079, BRONZE), (-.406, .029, HONEY), (-.469, .019, GILT),
                    (-.539, .066, BRASS), (-.606, REBATE, BRONZE)], METAL, edge*.5)
    mould(section, [(-.606, REBATE, INK), (-.725, REBATE, CHESTNUT),
                    (bottom+.158, REBATE, WALNUT), (bottom, REBATE, INK)], ENAMEL)
    mould(section, [(bottom, REBATE, BRONZE), (bottom-.073, .156, BRASS),
                    (bottom-.126, .127, GOLD), (bottom-.197, .16, HONEY),
                    (bottom-.237, .249, BRONZE)], METAL)
    mould(section, [(bottom-.237, .249, WALNUT), (bottom-.31, .294, CHERRY),
                    (bottom-.395, .435, WALNUT), (bottom-.414, .617, INK)], ENAMEL)
    cap(section, bottom-.414, .617)


def cap(section, y, d):
    """The underside is recessed inside the bottom rim."""
    cut = section.cut
    if cut == CENTRE:
        p = xz(np.vstack((cut.boundary(d), [.0, .0])), y)
        f = [(cut.slices, i, (i+1)%cut.slices) for i in range(cut.slices)]
    else:
        start = cut.arc(cut.start+d, d)
        end = cut.arc(cut.end-d, d)
        rim = np.vstack((start, end))
        f = grid(cut.slices+1, 2).tolist()
        # Share even the straight runs of seven edges with the body above.
        for i in (0, cut.slices):
            wall = np.linspace(start[i], end[i], 8)[1:-1]
            boundary = [i]+list(range(len(rim), len(rim)+len(wall)))+[i+len(start)]
            rim = np.vstack((rim, wall))
            face = next(t for t in f if i in t and boundary[-1] in t)
            f.remove(face)
            cap = next(x for x in face if x not in boundary)
            if not i:
                boundary.reverse()
            f.extend([[a, b, cap] for a, b in zip(boundary, boundary[1:])])
        p = xz(rim, y)
    section.add(p, f, WALNUT, ENAMEL, -Y, tag="lining")


def drape(r, y, yaw=.0):
    """Wrap a piece made in local x, y, z around a circular drawer front."""
    def wrap(p):
        return xz(radial(yaw+p[:, 0]/r, r+p[:, 2]), p[:, 1]+y)
    return wrap


def rim_piece(section, block, at=ZERO, spin=I, edge=.0, tag="lock", arc=.0):
    r = section.cut.end-REBATE
    section.object(block, at, spin, wrap=drape(r, throat(section.cut), arc), edge=edge, tag=tag)


def sidepiece(section, block, tag="rail"):
    # The two hems have identical bolt positions. +Z of the rail faces the newly opened slot.
    cut = section.cut
    for side in (-1., 1.):
        spin = turn(side*(cut.half+pi/2))
        at = around(side*cut.half, cut.centre, throat(cut))-(REBATE+.012)*spin[:, 2]
        section.object(block, at, spin, tag=tag)


def slide():
    """Waxed drawer runners, with a brass stretch plate and pale stops."""
    m = Foundry()
    m.box((.0, .0, .0), (3.80, .579, .181), BRONZE, .186, HARDWARE, steps=1)
    m.box((.0, .0, .084), (3.616, .451, .109), PORT, .148, LACQUER, steps=1)
    m.box((.0, .0, .116), (2.822, .193, .087), MIDNIGHT, .078, LACQUER, steps=1)
    m.box((.0, .0, .155), (2.576, .077, .069), HONEY, .037, HARDWARE, steps=1)
    for s in (-1., 1.):
        m.screw((1.585*s, .0, .142), .132, paint=GOLD, theta=36*s)
    return m


def star_plate(section):
    """A protective sole on each drawer, with a four-point star pointing to the spindle."""
    m = Foundry()
    scale = (1., .924 if section.cut == MIDDLE else 1.)
    leaf = np.array([(.0, 2.161), (.614, 1.427), (.619, .741), (1.119, .531),
                     (1.768, .0), (1.091, -.492), (.492, -.693), (.392, -1.509),
                     (.0, -2.136), (-.392, -1.509), (-.492, -.693), (-1.091, -.492),
                     (-1.768, .0), (-1.119, .531), (-.619, .741), (-.614, 1.427)])*scale
    m.panel(ZERO, leaf, .130, BRASS, .036, HARDWARE)
    m.panel((.0, .0, .047), leaf*.881, .094, REGAL if section.cut == MIDDLE else NAVY, .024)
    star = np.array([(.0, 1.31), (.287, .315), (1.091, .0), (.287, -.315),
                     (.0, -1.31), (-.287, -.315), (-1.091, .0), (-.287, .315)])
    m.panel((.0, .0, .103), star, .087, HONEY, .026, HARDWARE)
    m.screw((.0, .0, .164), .319, paint=GILT, theta=45.)
    for s in (-1., 1.):
        m.stud((.0, s*1.473, .097), .121, GILT, n=7)
        m.stud((s*1.293, .0, .097), .093, GILT, n=7)
    section.object(m, (.0, low(section.cut)-.415, section.cut.centre), FACE, tag="sole")


def lining(section):
    if section.cut == CENTRE:
        return
    star_plate(section)
    sidepiece(section, slide())
    # A brass pull and a hexagonal escutcheon on the inner face.
    r = section.cut.start+REBATE
    brass = Foundry()
    brass.drum((0., .0, .0), .426, .127, BRONZE, .026, HARDWARE, 8, FACE)
    brass.drum((0., .0, .056), .358, .11, GOLD, .024, HARDWARE, 8, FACE)
    brass.screw((.0, .0, .116), .194, paint=HONEY, theta=-31., cross_slot=True)
    for s in (-1., 1.):
        brass.box((.867*s, .0, .018), (.683, .171, .123), BRASS, .072, HARDWARE, steps=1)
    section.object(brass, (0., throat(section.cut), r), rot(y=180), tag="rail")
