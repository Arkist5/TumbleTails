"""A small two-sided, embroidered wishing star for the king's shower.
Use Blender from this directory or the project root with -- export.
"""
from pathlib import Path
import sys

import numpy as np

HERE = Path(__file__).resolve().parent
sys.dont_write_bytecode = True
sys.path.insert(0, str(HERE))
from loom import (Lion, Z, ZERO, FACE, GILT, GOLD, IVORY, INK, DATE, WINE, SCARLET, CUSTARD,  # noqa: E402
                  BRASS, HONEY, GLOSS, KNIT, METAL, GLOW, plum, dye, pile, dash, braid, turn,
                  applique, bezel, ring, star, soft_star, angles, along)
from royal_gold import paw_seal  # noqa: E402
from package import export, shade  # noqa: E402


def patch():
    # Five rounded lobes. Both rows of thread follow the same circles
    # of latitude as the pillow, on either side of a velvet piping cord.
    edge = star(1.24, .509, soft=3)
    shares = (.158, .294, .432, .623, .748, .812, .879, .911, .95, .984, .998, 1.)
    face = applique(ZERO, edge, .827, HONEY, kind=KNIT, flat=3.28, middle=(0., 0.), rows=shares)
    dye(face, "ffd755", .53+face.p[:, 1]*.53+face.p[:, 2]*.39)
    dye(face, "fa6238", np.clip(.17-abs(face.p[:, 2]), 0., .17)*3.08)
    dye(face, "cc3d48", np.clip(-face.p[:, 2], 0., .24)*3.91)
    parts = [pile(face, .029)]
    path = np.column_stack((np.vstack((edge, edge[0])), np.zeros(len(edge)+1)))
    parts.append(braid(path, .034, WINE, KNIT, n=7, per=1, caps=1, out=Z))
    for s in (1., -1.):
        h = .4135*(1.-.879**3.28)**.625
        parts.append(dash(path*.879+Z*s*(h+.011), Z*s, CUSTARD, .079, .013, .008))
    return parts


def button(at, spin):
    # Little thread cross in a deep enamel buttonhole.
    parts = [plum(ZERO, (.118, .118, .056), DATE, 16, kind=GLOSS),
             ring(Z*.032, .093, .019, INK, FACE, 18, 8, kind=GLOSS)]
    for s in (-1, 1):
        parts += [braid([(-.046, -.046*s, .052), (0, 0, .076+s*.012), (.046, .046*s, .052)],
                        .0126, IVORY, n=6)]
    parts.append(plum((-.068, .071, .053), .017, IVORY, 7, kind=GLOW))
    return along(parts, at, spin)


def expression():
    parts = []
    for s in (1, -1):
        parts += button((s*.214, .047, .391), turn(y=14.*s, z=-12.*s))
        parts.append(braid([(.119*s, .162, .434), (.199*s, .205, .423), (.311*s, .209, .375)],
                           (.022, .037, .015), WINE, n=8, nap=.006))
        for j in range(2):
            parts.append(plum(((.312+j*.067)*s, -.103+j*.018, .351-j*.033),
                              (.019, .046, .022), "f34c45", 8, turn(y=s*27., z=-26.)))
    parts.append(braid([(-.103, -.073, .419), (-.037, -.114, .421), (.032, -.103, .42),
                        (.112, -.046, .421)], (.018, .025, .026, .015), DATE, n=8, out=Z))
    # One golden bell hangs on a bow made of two little red loops.
    for s in (1, -1):
        parts.append(plum((s*.087, -.283, .406), (.106, .082, .047), SCARLET, 11,
                          turn(x=-12., z=s*14.), KNIT, nap=.009, e=.83))
    parts.append(plum((0., -.306, .468), .077, GOLD, 12, kind=METAL))
    parts.append(plum((0., -.315, .541), .024, WINE, 8))
    return parts


def reverse():
    parts = [bezel(Z*.399, .341, .069, BRASS, n=30),
             ring(Z*.425, .307, .029, GILT, FACE, 32, 7, kind=METAL),
             bezel(Z*.438, .293, .059, WINE, n=30, kind=GLOSS)]
    parts += paw_seal(Z*.475, .203, turn(z=-11.))
    for a in angles(5):
        r = np.array([np.sin(a), np.cos(a), 0.])
        parts.append(soft_star(r*.643+Z*.329, .082, GILT, turn(z=-np.degrees(a)), kind=GLOW))
    return along(parts, ZERO, turn(y=180.))


if __name__ == "__main__":
    starlet = Lion()
    starlet.add("wish", "", ZERO, patch()+expression()+reverse())
    costs, faults = starlet.check(True)
    assert not faults and sum(costs.values()) < 16000
    if "export" in sys.argv:
        shade(starlet, rays=10)
        target = HERE.parents[2]/"adventure"/"throne"/"wish.glb"
        export(starlet, output=target, label="Wish Upon a Stitch")
