"""Hand-sewn gap teeth and a padded tongue, built about the same hinge as the chin."""
from math import radians

import numpy as np

from cut import (CORAL, GOLD, HINGE, LIGHT, MILK, PINK, WHITE, bottom_stitch, mandible,
                 top_stitch)
from loom import FELT, KNIT, METAL, ZERO, along, applique, braid, dye, pile, plum, rounded, turn, v3

TONGUE_ROOT = v3(0., -.283, .887)


def tooth(theta, width, height, tilt=0., upper=True, brass=False):
    # The wide stem tucks inside the gums. The tip is soft and slightly askew.
    outline = rounded([(-.56, .11), (-.44, .35), (.433, .34), (.55, .148), (.46, -.292),
                       (.118, -.937), (-.027, -1.04), (-.19, -.92), (-.496, -.248)], 1)
    outline *= np.array([width, height])
    fang = applique(ZERO, outline, .098 if upper else .087, GOLD if brass else MILK,
                    kind=METAL if brass else FELT, rings=3, middle=(.0, -.182*height))
    dye(fang, LIGHT if brass else WHITE, .17-.67*fang.p[:, 1]/height)
    if not brass:
        pile(fang, .009)
    parts = [fang]
    if brass:
        for skip in (0., .037):
            a = v3(-.032+skip, -.021, .042)
            parts.append(braid([a, a+v3(-.033, -.075, .001)], .008, LIGHT, METAL, n=6, per=1, caps=1))
    rad = radians(theta)
    basis = turn(y=theta)@turn(x=-6, z=tilt+(0 if upper else 180))
    if upper:
        at = top_stitch(rad)+turn(y=theta)@v3(0., .018 if abs(theta) > 60 else .012, .012)
    else:
        at = bottom_stitch(rad)+turn(y=theta)@v3(.0, -.012, -.044)
    return along(parts, at, basis)


def upper_teeth():
    parts = []
    # The missing incisor and one shiny replacement make the grin readable at TV distance.
    for a, w, h, tilt in ((-70, .163, .090, -1), (-56, .210, .170, -6), (-40, .226, .197, -2),
                          (-24, .225, .196, 4), (-8, .237, .229, -5), (17, .243, .204, 8),
                          (34, .232, .211, 0), (51, .228, .157, 9), (66, .189, .107, 6)):
        parts.extend(tooth(a, w, h, tilt, brass=a == -40))
    return parts


def lower_teeth():
    parts = []
    for a, w, h, tilt in ((-59, .15, .074, 3), (-44, .173, .116, 0), (-28, .191, .123, -4),
                          (-12, .196, .134, 2), (5, .218, .152, 1), (23, .211, .137, -4),
                          (40, .191, .134, 7), (56, .174, .095, 5)):
        parts.extend(tooth(a, w, h*1.12, tilt, upper=False))
    return parts


def tongue():
    shape = turn(x=11.)
    def dent(p):
        p[:, 1] -= .211*np.exp(-((p[:, 0]/.133)**2)-((p[:, 2]-.08)/.92)**2)
        p[:, 0] *= 1.02-.13*p[:, 2]
        return p
    pink = plum(ZERO, (.451, .131, .347), CORAL, 26, kind=KNIT, nap=.013, e=.863, warp=dent)
    dye(pink, PINK, .33+pink.p[:, 2]*1.49)
    seam = braid([(.0, .102, -.165), (.0, .134, .068), (.0, .095, .236)],
                 (.009, .014, .006), "ce3c59", n=6, per=3)
    return along([pink, seam], (.0, -.043, .181), shape)


def attach_jaw(toy):
    toy.add("jaw", "body", HINGE, [mandible()]+lower_teeth(), whole=True)
    toy.add("tongue", "jaw", TONGUE_ROOT-HINGE, tongue())
