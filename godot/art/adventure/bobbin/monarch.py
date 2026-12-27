"""King Bobbin's face. Each polished bead turns beneath a separate spherical lid."""
from math import cos, pi, sin, sqrt

import numpy as np

from loom import (BODY, CINNAMON, COCOA, CUSTARD, DATE, ESPRESSO, FACE, GLOSS, HEAD, HONEY, INK,
                  IVORY, KNIT, LION, OAT, OCHRE, PINK, SIDES, TONGUE, WHITE, WINE, Z, ZERO, along,
                  applique, braid, dye, fleece_roll, frame, hand, mould, paired, patch_on, plum,
                  ring, rounded, turn, v3)

FACE_RADII = v3(1.481, 1.298, 1.274)
CENTER = v3(0., 1.116, .047)
EYE = v3(.655, 1.311, 1.125)
BROW = v3(.650, 1.724, 1.078)
CHEEK = v3(.354, .625, 1.298)
JOWL = v3(.562, .411, .552)
NOSE = v3(0., .916, 1.736)
JAW = v3(0., .406, 1.057)
EAR = v3(1.163, 1.690, .065)


def skin():
    def shape(p):
        p[:, 0] *= 1.+.044*np.exp(-((p[:, 1]+.21)*2.61)**2)
        return p

    head = plum(CENTER, FACE_RADII, LION, 64, rows=36, nap=.059, warp=shape)
    d = head.p
    dye(head, HONEY, .50+.35*(d[:, 1]-.5))
    # Pale masks around the brows and cheeks, with a little blush under the outer corner.
    for s in (-1., 1.):
        u = np.sum(((d-hand(EYE, s))/v3(.63, .66, .63))**2, axis=1)
        dye(head, OAT, .83*np.exp(-u*1.55))
        u = np.sum(((d-v3(s*1.062, .824, .97))/v3(.312, .202, .24))**2, axis=1)
        dye(head, "f26541", .89*np.exp(-u*1.24))
    parts = [head]
    for s in (-1, 1):
        at = hand(EYE, s)
        rim = plum(at-v3(.070*s, .040, .057), (.443, .446, .232), "ec9330", 26, nap=.037)
        dye(rim, OAT, np.clip(at[1]+.30-rim.p[:, 1], 0., 1.))
        parts.append(rim)
    return parts


def bead():
    # Keep a sliver of ivory so that even a quick glance can be read in profile.
    white = plum(ZERO, .337, IVORY, 36, kind=GLOSS)
    warm = "49202a"
    outline = [(.277, .142), (.302, .169), (.298, .181), (.279, .206), (.241, .249),
               (.204, .282), (.163, .305), (.112, .332), (.062, .346), (.001, .350)]
    pupil = mould(outline, INK, 32, kind=GLOSS).move(ZERO, FACE)
    band = np.linalg.norm(pupil.p[:, :2], axis=1)
    dye(pupil, warm, np.exp(-((band-.252)/.027)**2)*.75)
    dye(pupil, "ad5822", np.exp(-((band-.249)/.030)**2)*np.clip(-pupil.p[:, 1]*3., 0., 1.))
    parts = [white, pupil]
    for x, y, r in ((-.100, .112, .063), (.097, -.089, .0233)):
        n = v3(x, y, sqrt(.345**2-x*x-y*y))
        parts.append(plum(n, (r, r*1.11, .012), WHITE, 12, frame(n), GLOSS))
    return parts


def eyelid(s, lower=False):
    # Both lids roll over the glass. A little overlap at closure leaves just the stitched lash.
    r = .369 if lower else .381
    rows = [(.329, .017), (r-.022, -.003), (r-.009, -.006), (r, .007)]
    for a in np.linspace(.093, pi*.5, 10):
        rows.append((r*cos(a), r*sin(a)))
    lid = mould(rows, HONEY, 30)
    dye(lid, OCHRE, np.maximum(0., .17-lid.p[:, 1])*2.23)
    if lower:
        return along([lid], ZERO, turn(x=64)@turn(x=4, z=s*7)@turn(x=180))
    edge = ring((0, .011, 0), .378, .021, COCOA, around=36, sides=7)
    return along([lid, edge], ZERO, turn(x=-45)@turn(x=8, z=s*7))


def brow():
    path = [(-.337, -.088, .178), (-.17, -.013, .147), (.009, .095, .051),
            (.196, .136, -.081), (.343, .099, -.198)]
    arch = braid(path, (.082, .126, .149, .131, .066), ESPRESSO, n=14, per=4, caps=4, out=Z,
                 nap=.028)
    dye(arch, COCOA, np.clip((arch.p[:, 1]+.10)*1.91, 0, .52))
    return [arch]


def ear(repaired):
    shell = plum(ZERO, (.507, .524, .269), LION, 28, nap=.061)
    parts = [shell, fleece_roll(Z*.118, (.375, .394), .116, HONEY, FACE, 36, .86, nap=.044)]
    fabric = plum((0, .017, .199), (.347, .362, .127), "e97652", 22, nap=.022)
    dye(fabric, CINNAMON, .02+.82*(fabric.p[:, 1]+.19))
    parts.append(fabric)
    path = [(-.185, -.169, .264), (-.103, -.079, .316), (.064, -.10, .311),
            (.194, -.181, .248)]
    parts.append(braid(path, (.033, .06, .054, .023), OCHRE, n=10, nap=.017))
    if repaired:
        # A contrasting darning patch folds over the ear. The crosses continue around the edge.
        for i, t in enumerate((.62, .916, 1.192)):
            c = v3(.384*sin(t), .40*cos(t), .201)
            for k in (-1., 1.):
                start = c+v3(-.097*sin(t+.17*k), -.11*cos(t+.17*k), .025)
                end = c+v3(.100*sin(t+.13*k), .094*cos(t+.13*k), -.12)
                yarn = braid([start, c+Z*(.081+k*.01), end], .021,
                             WINE if i != 1 else IVORY, n=6, per=4)
                parts.append(yarn)
    return along(parts, (.348, .317, .00), turn(x=5, y=22, z=-21))


def cheek():
    cheek_ = plum(ZERO, JOWL, CUSTARD, 32, nap=.055)
    dye(cheek_, OAT, .15-.64*cheek_.p[:, 1])
    parts = [cheek_]
    # Arcing mouth stitches hug the muzzle. The outer end curls up in a smug little dimple.
    path = [(-.36, -.119), (-.257, -.20), (-.086, -.271),
            (.083, -.278), (.238, -.217), (.290, -.158)]
    mouth = braid([(x, y, .038) for x, y in path], (.028, .032, .032, .03, .027, .014),
                  COCOA, n=7, per=4, out=Z)
    parts.append(patch_on(mouth, ZERO, *JOWL))
    # Three little seed stitches, two bent whiskers in waxed cotton.
    for x, y, r in ((.058, .054, .024), (.201, .087, .025), (.143, -.033, .021)):
        q = plum((x, y, .021), (r, r, .044), "aa6040", 9, kind=KNIT)
        parts.append(patch_on(q, ZERO, *JOWL))
    for path in (((.332, .078, .384), (.551, .136, .366), (.766, .164, .306), (.93, .153, .232)),
                 ((.339, -.041, .412), (.55, -.055, .344), (.742, -.085, .311), (.858, -.149, .249))):
        parts.append(braid(path, (.026, .021, .014, .007), CUSTARD, n=7, per=4, out=Z))
    return parts


def nose():
    outline = rounded([(-.378, .078), (-.339, .158), (-.204, .185), (.20, .185),
                       (.334, .151), (.377, .069), (.305, -.058), (.134, -.202),
                       (0, -.252), (-.151, -.196), (-.319, -.032)], 2)
    leather = applique(ZERO, outline, .365, COCOA, rings=6, flat=2.3, kind=GLOSS, middle=(0, .029))
    dye(leather, ESPRESSO, .68-leather.p[:, 1])
    parts = [leather]
    for s in (-1., 1.):
        parts.append(plum((s*.202, -.021, .129), (.062, .029, .022),
                          INK, 12, turn(y=29*s, z=-s*14), GLOSS))
    parts.append(plum((-.105, .116, .158), (.082, .023, .009), "ad6961", 12,
                      turn(x=-28, y=-18, z=2), GLOSS))
    line = [(0, -.113, -.031), (0, -.229, -.006), (0, -.39, .009)]
    parts.append(braid(line, (.045, .037, .027), COCOA, n=9))
    return parts


def palate():
    # The fangs are rounded toys stitched into the upper lip.
    parts = [plum((0., .175, 1.327), (.617, .296, .173), DATE, 22, nap=.012)]
    for s in (-1., 1.):
        h = .173 if s > 0 else .124
        tooth = rounded([(-.084, .08), (.091, .08), (.064, -.013),
                         (-.012, -h), (-.044, -h*.84), (-.074, -.012)], 2)
        parts.append(applique((s*.480, .304, 1.564), tooth, .164, IVORY, rings=4,
                               middle=(0., .015), spin=turn(y=s*11., z=-s*8.)))
    return parts


def jaw():
    chin = plum((0., -.293, .327), (.624, .280, .359), OAT, 24, nap=.046)
    dye(chin, CUSTARD, .52+chin.p[:, 2]*.4)
    lip = plum((0., -.136, .344), (.572, .162, .334), DATE, 24)
    tongue = plum((0., -.097, .475), (.357, .095, .223), PINK, 22, nap=.012)
    dye(tongue, TONGUE, .87-.78*tongue.p[:, 2])
    crease = braid([(0, -.034, .599), (0, -.044, .662)], (.011, .008), TONGUE, n=6, per=2)
    return [chin, lip, tongue, crease]


def make_face(lion):
    lion.add("head", "body", HEAD-BODY, skin()+palate())
    for s, suffix in SIDES:
        lion.add("ear_"+suffix, "head", hand(EAR, s), paired(ear(s > 0), s))
        lion.add("eye_"+suffix, "head", hand(EYE, s), bead())
        lion.add("lid_"+suffix, "head", hand(EYE, s), eyelid(s))
        lion.add("lower_"+suffix, "head", hand(EYE, s), eyelid(s, True))
        lion.add("brow_"+suffix, "head", hand(BROW, s), paired(brow(), s))
        lion.add("cheek_"+suffix, "head", hand(CHEEK, s), paired(cheek(), s))
    lion.add("nose", "head", NOSE, nose())
    lion.add("jaw", "head", JAW, jaw())
