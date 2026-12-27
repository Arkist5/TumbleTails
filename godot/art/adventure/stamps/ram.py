"""The scarlet ram, with a pair of ribbed winding springs and a porcelain wool bib."""
from math import pi

import numpy as np

from bench import (BRONZE, BUFF, CHINA, COPPER, CREAM, PLUM, ENAMEL, FACE, GILT, GLASS, GOLD, HONEY,
                   OXBLOOD, PALE, ROSE, SATIN, TAN, TEAL, UMBER, WINE, Z, ZERO, Foundry, axis,
                   blend, norm, rot, soft, v)
from faces import arches, case, eyes, faceplate, jawplate, parts, smile, stamp_line


def die():
    m = Foundry()
    for side in (-1., 1.):
        angle = np.linspace(.78*pi, -1.67*pi, 26)
        r = np.linspace(.488, .083, len(angle))
        horn = np.stack(((.594+r*np.cos(angle))*side, .12+r*np.sin(angle)), -1)
        stamp_line(m, horn, .079, GOLD)
    plate = soft([(-.334, .433), (.0, .561), (.332, .431), (.258, -.449), (.0, -.795),
                  (-.260, -.449)])
    m.panel(ZERO, plate, .085, HONEY, .019, GILT)
    for s in (-1., 1.):
        m.drum((.139*s, .098, .039), .071, .038, UMBER, .009, GILT, 12, FACE, (1., 1., 1.328))
    m.panel((0., -.382, .034), soft([(-.203, .098), (.20, .094), (0., -.147)]), .039, COPPER, .009, GILT)
    return m


def spring():
    """A continuous conical coil with cast ribs, slender and lighter at the turning end."""
    part = Foundry()
    t = np.linspace(0., 1., 73)
    theta = np.deg2rad(123.-467.*t)
    r = .750-.617*t**1.09
    z = .042+.238*t+.080*np.sin(pi*t)
    pts = np.stack((r*np.cos(theta), r*np.sin(theta), z), -1)
    width = .233-.158*t+.004*np.cos(26.*pi*t)
    n = 16
    part.pipe(pts, width, GOLD, GILT, n)
    near = part.v[-1][:len(t)*n].reshape(len(t), n, 3)-pts[:, None, :]
    height = norm(near)[:, :, 1]
    wash = blend(BRONZE, HONEY, np.clip(.562+.48*height+.146*t[:, None], .0, 1.))
    wash = blend(wash, PALE, np.clip(.34+.54*height, 0., 1.)*t[:, None])
    part.c[-1][:len(t)*n] = wash.reshape(-1, 3)
    tangent = norm(np.gradient(pts, axis=0))
    for i in range(6, 71, 6):
        rad = width[i]
        part.hoop(pts[i], rad*.961, .027-.012*t[i], COPPER if i%18 else PALE,
                  GILT, 15, axis(tangent[i]))
    part.orb(pts[-1], .105, PALE, GILT, 12, 8)
    part.orb(pts[0], .247, COPPER, GILT, 14, 8)
    part.drum(pts[0]-.213*Z, .286, .431, BRONZE, .036, GILT, 18, FACE)
    part.ridge(pts[0], .251, .017, .039, GOLD, n=18)
    return part


def wool():
    m = Foundry()
    for x, y, z, r in ((.763, 2.462, .982, .332), (.452, 2.519, 1.143, .325),
                       (.158, 2.41, 1.319, .249)):
        m.orb((x, y, z), (r*1.28, r, r*1.029), CHINA, SATIN, n=14, rows=8)
        shade = (m.v[-1][:, 1]-y)/r
        m.c[-1] = blend(BUFF, CHINA, np.clip(.784+.40*shade, .0, 1.))
    return m


def earpiece():
    m = Foundry()
    outer = soft([(-.43, .111), (.123, .272), (.387, .149), (.401, -.026), (.267, -.219),
                  (.006, -.229), (-.386, -.097)], 2)
    m.panel(ZERO, outer, .205, CHINA, lip=.049)
    m.panel((0., .0, .096), outer*.71, .074, OXBLOOD, .028)
    m.orb((.043, .016, .121), (.221, .112, .065), ROSE, ENAMEL, 11, 7)
    return m


def muzzle():
    m = Foundry()
    # A seam over each rounded cheek makes the lamb's smile.
    for side in (-1., 1.):
        at = v(side*.296, 1.432, 1.662)
        m.orb(at, (.467, .306, .436), CHINA, SATIN, 25, 13, rot(y=6*side))
        m.c[-1] = blend(BUFF, CHINA, np.clip(.762+(m.v[-1][:, 1]-1.432)*1.15, .0, 1.))
        for x, y, z in ((.414, 1.444, 2.084), (.532, 1.501, 2.033), (.563, 1.417, 2.018)):
            m.orb((x*side, y, z), .022, TAN, SATIN, 8, 5)
    # A velvet triangular button nose, pressed into the centre of the porcelain.
    nose = soft([(-.289, .107), (-.179, .162), (.168, .166), (.288, .118),
                 (.283, .0), (.0, -.204), (-.285, .0)], 2)
    m.panel((0., 1.592, 2.033), nose, .184, PLUM, .049, GLASS, rot(x=-9))
    m.orb((-.084, 1.684, 2.126), (.067, .018, .015), TAN, GLASS, 10, 5)
    smile(m, PLUM, .022)
    return m


def lower():
    m = Foundry()
    jawplate(m, (WINE, GOLD, OXBLOOD))
    m.orb((0., -.162, .328), (.559, .222, .191), CREAM, SATIN, 22, 10)
    m.orb((0., .019, .343), (.515, .113, .133), PLUM, ENAMEL, 21, 10)
    m.orb((0., -.016, .384), (.244, .086, .106), ROSE, SATIN, 17, 8)
    m.panel((0., -.362, .367), soft([(-.129, .114), (.128, .111), (.0, -.099)]),
            .088, HONEY, .019, GILT)
    return m


def ram():
    m = case("ram", die(), TEAL, OXBLOOD)
    face = soft([(-1.261, .669), (-.756, .829), (-.214, .951), (.215, .951), (.784, .837),
                 (1.269, .634), (1.302, -.308), (.644, -.805), (0., -.867),
                 (-.644, -.805), (-1.312, -.326)], 2)
    faceplate(m, face, COPPER, CREAM)
    m.twins(earpiece(), v(1.662, 1.514, .682), rot(x=-15, y=62, z=14))
    m.twins(spring(), v(1.196, 2.039, 1.032), rot(x=-5, y=39))
    m.twins(wool())
    eyes(m, "ram")
    m.attach(muzzle())
    eyebrow = Foundry()
    brow = soft([(-.485, -.034), (-.42, .048), (-.135, .181), (.16, .216),
                 (.345, .163), (.433, .028), (.339, -.013), (.094, .026), (-.372, -.135)], 2)
    arches(eyebrow, brow, WINE)
    return parts("ram", m, eyebrow, lower())
