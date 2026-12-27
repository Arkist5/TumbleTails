"""Folded brocade and weighted drops. A complete skirt travels with each drawer."""
from math import pi

import numpy as np

from cabinet import low, SATIN, HARDWARE, LACQUER
from bench import fill
from velvet import (BRASS, BRONZE, CRIMSON, GILT, GOLD, HONEY, IRIS, JADE, LILAC, MIDDLE, PALE,
                    PLUM, PORT, REGAL, ROSE, TEAL, VELVET, Z, ZERO, Foundry, area, blend, radial,
                    radius, xz)


def tassel():
    m = Foundry()
    def ribs(p, a, row):
        ruffle = 1.+.083*np.cos(a*11.)
        p[:, (0, 2)] *= ruffle[:, None]
        p[:, 1] += .013*np.cos(3*a)
        return p
    m.rollers(ZERO, [(.0, -.849), (.157, -.879), (.206, -.822), (.182, -.596),
                     (.124, -.363), (.0, -.351)],
              [BRONZE, HONEY, GOLD, BRASS, HONEY, BRONZE], SATIN, n=22, shape=ribs)
    m.rollers(ZERO, [(.0, -.429), (.146, -.429), (.183, -.371), (.129, -.309),
                     (.193, -.185), (.16, -.106), (.097, -.068), (.084, .096), (.0, .096)],
              (BRONZE, BRASS, GILT, HONEY, GOLD, HONEY, BRASS, HONEY, GOLD), HARDWARE, n=14)
    m.turned(ZERO, [(.124, -.268), (.193, -.216), (.193, -.155), (.144, -.124)],
             JADE, LACQUER, 14)
    return m


def drop():
    m = Foundry()
    m.rollers(ZERO, [(.0, -.624), (.095, -.546), (.231, -.281),
                     (.167, -.17), (.092, -.076), (.069, .09), (.0, .09)],
              [PALE, GOLD, BRASS, GILT, BRASS, HONEY, GOLD], HARDWARE, 10)
    m.turned(ZERO, [(.09, -.517), (.226, -.339), (.235, -.274),
                    (.124, -.156)], TEAL, LACQUER, 10)
    return m


def skirt(section, style):
    cut = section.cut
    royal = not style
    large = cut == MIDDLE
    deep, hot, base = (PORT, ROSE, CRIMSON) if royal else (PLUM, IRIS, REGAL)
    if large:
        deep, hot, base = PLUM, LILAC, REGAL
    n = 32 if large else 28
    u = np.linspace(-1., 1., n+1)
    r = cut.end-.517
    a = u*(cut.half-.336/r)
    y = low(cut)-.178
    sag = np.maximum(.0, 1.-abs(u)**1.823)**.774
    width = .418+sag*(1.074 if royal else .681)
    if large:
        width = .408+.937*sag
    ripple = np.cos(3*pi*u+.131)+.252*np.cos(6*pi*u+.392)
    wash = np.clip(.651+.292*ripple, .066, 1.)
    # The shell wraps all the way around the hem so the falling skirt has a lining.
    profile = [(0., .008, deep), (.179, .026, base), (.544, .009, hot), (.764, .019, base),
               (.867, .027, deep), (.899, .034, GOLD), (.948, .039, GILT),
               (.976, .027, BRASS), (1., .0, deep), (1., -.082, deep), (.947, -.094, base),
               (.58, -.097, base), (.0, -.071, deep), (.0, .008, deep)]
    def surface(t, offset):
        radial_fold = (.079+.041*t)*ripple+.064*np.sin(t*pi)
        return xz(radial(a, r+radial_fold+offset), y-width*t)
    panels = [surface(t, d) for t, d, color in profile]
    colors = [blend(color*.41, color, .394+.606*wash) for t, d, color in profile]
    section.sheet(panels, np.asarray(colors), VELVET, flip=True, tag="swags")
    # Close each of the narrow ends with a strip between the two sides.
    for j in (0, -1):
        edge = np.array(panels)[:-1, j]
        poly = np.column_stack((radius(edge), edge[:, 1]))
        if area(poly) < .0:
            poly, edge = poly[::-1], edge[::-1]
        triangles = fill(poly)
        section.add(edge, triangles if j == 0 else triangles[:, ::-1], deep, VELVET, tag="swags")
    stitch = Foundry()
    stitch.sew(panels[3], PALE, length=.142, radius=.024)
    section.object(stitch, tag="thread")
    centre = panels[8][n//2]
    section.object(tassel() if royal else drop(), centre-Z*.054, scale=.905 if large else 1., tag="pendant")
