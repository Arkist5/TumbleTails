"""Faceted stones, little crown coronets and the lion's paw seal."""

import numpy as np

from loom import (GILT, GLOSS, METAL, PALE, Part, Z, ZERO, along, applique, braid, egg, plum,
                  rounded, srgb, turn, unit)


def stone(contour, tiers, tones, shine=GLOSS):
    """Cut a stone with an open table and hard facets. Keep every face's own normal."""
    outline = np.asarray(contour)
    count = len(outline)
    triangles, colors = [], []
    def add(a, b, c, tone):
        if np.cross(b-a, c-a)@a < 0:
            b, c = c, b
        triangles.append((a, b, c))
        colors.extend([srgb(tone)]*3)
    for j, (scale, z, tint) in enumerate(tiers):
        now = np.column_stack((outline*scale, np.full(count, z)))
        if j:
            for i in range(count):
                k = (i+1)%count
                if last_scale:
                    add(last[i], last[k], now[i], tones[(tint+i)%len(tones)])
                if scale:
                    add(now[i], now[k], last[k], tones[(tint+i+2)%len(tones)])
        last, last_scale = now, scale
    pts = np.asarray(triangles)
    n = unit(np.cross(pts[:, 1]-pts[:, 0], pts[:, 2]-pts[:, 0]))
    return Part(pts.reshape(-1, 3), np.repeat(n, 3, axis=0),
                np.arange(len(pts)*3).reshape(-1, 3), np.array(colors), shine)


def brilliant(c, rx, ry, tones, spin=None, n=10):
    r = min(rx, ry)
    setting = applique(ZERO, egg(rx*1.226, ry*1.164, n*2), r*1.06, GILT,
                        rings=3, kind=METAL, flat=6.)
    cut = stone(egg(rx, ry, n), ((.0, .19*r, 0), (1., .466*r, 0),
                                (.62, .921*r, 2), (0., 1.04*r, 1)), tones)
    return along([setting, cut], c, spin)


def paw_seal(c, r, spin=None):
    # The paw stamped on Bobbin's cloak is repeated on the smaller player's crown.
    pad = [(-.081, .281), (.121, .298), (.316, .153), (.524, -.06), (.798, -.317),
           (.75, -.555), (.603, -.772), (.342, -.783), (.0, -.645), (-.336, -.785),
           (-.661, -.751), (-.804, -.52), (-.743, -.281), (-.486, -.038), (-.27, .216)]
    parts = [applique(ZERO, rounded(pad), .257, GILT, kind=METAL, middle=(0, -.339))]
    for s in (-1., 1.):
        parts += [plum((.323*s, .651, 0), (.268, .378, .145), PALE, 12, turn(z=-11*s), METAL),
                  plum((.827*s, .209, 0), (.229, .338, .153), PALE, 12, turn(z=-29*s), METAL)]
    return along(parts, c, spin, r)


def pink_cut():
    return ("aa1740", "ff3959", "d6093d", "ff8f83", "ed1f38")


def gold_swirl(c, spin, size=1., color=GILT):
    path = [(0., 0., .0), (.109, -.022, .0), (.196, .05, .0),
            (.154, .14, .0), (.087, .125, .0), (.073, .085, .0)]
    trail = braid(path, (.025, .020, .013, .016, .012, .010), color, METAL,
                  n=6, per=3, out=Z)
    return trail.move(c, spin, size)
