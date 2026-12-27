"""The royal rosette. Patches and hand stitches are flush, even at the gilded hem."""
from math import pi

import numpy as np

from inlay import Inlay, disk, heart, rim, spin, twinkle
from velvet import (BRASS, CORD, DEEP, DUSK, ENAMEL, FELT, GOLD, LAMP, METAL, MIDNIGHT, MINT, PALE,
                    PERIMETER, PLUM, PORT, TEAL, VELVET, angles, blend, loop, radial, rgb, soft)

# Chalked velvet. Cool against the gold fleece, quiet enough to see the runners and shadows.
INDIGO, NIGHT, HAZE, CORNFLOWER, SKY = map(rgb, ("222454", "313364", "424382", "4f54a5", "858aca"))
PINE, LAKE, PEACOCK, BLUE, ICE = map(rgb, ("1e3a61", "304e76", "315e88", "416f9d", "78aaca"))
SILK, LINEN, SPANGLE = map(rgb, ("cc8d54", "eab878", "ffe6b2"))
CHALK = rgb("a9bdda")


def paw(m, centre, scale, color):
    palm = soft([(-.491, .356), (-.481, .173), (-.238, -.141), (.0, -.221),
                 (.238, -.141), (.481, .173), (.491, .356), (.327, .448),
                 (0., .351), (-.327, .448)], 2)
    m.paint(palm*scale+centre, color)
    for s in (-1., 1.):
        for x, z, w, h, tilt in ((.198, -.414, .146, .218, .153),
                                (.516, -.196, .142, .202, .544)):
            form = spin(disk(.0, .0, w, h, 14), -s*tilt)+(s*x, z)
            m.paint(form*scale+centre, color)


def lantern(m, pivot, theta, size=.16):
    """A kite-shaped cabochon, inlaid right into a double brass bezel."""
    jewel = np.array(((1., 0.), (0., .804), (-1., 0.), (.0, -.804)))*size
    for scale, color, kind in ((1.46, INDIGO, VELVET), (1.28, GOLD, METAL),
                              (.95, DEEP, ENAMEL), (.77, TEAL, LAMP)):
        m.paint(spin(jewel*scale, theta)+pivot, color, kind, .2)
    m.paint(spin(jewel[[0, 1, 2]]*.76, theta)+pivot, MINT, LAMP, .0)


def hub(section):
    m = Inlay(section)
    cut = section.cut
    for inset, color, kind in ((.0, INDIGO, VELVET), (.032, BRASS, METAL), (.061, GOLD, METAL),
                               (.121, NIGHT, VELVET), (.278, LINEN, CORD), (.315, PINE, VELVET),
                               (.375, LAKE, VELVET)):
        m.paint(cut.boundary(inset), color, kind)
    m.sew(loop(cut.boundary(.193)), .257, .046, SPANGLE)
    # Eight fan-shaped folds continue the pattern on the nearest detachable ring.
    petal = soft([(.0, 3.824), (-.916, 3.474), (-1.063, 3.029), (-.833, 2.503),
                  (.0, 1.519), (.833, 2.503), (1.063, 3.029), (.916, 3.474)], 2)
    for a in angles(8):
        m.paint(spin(petal, a), PEACOCK)
        m.paint(spin((petal-(0., 2.89))*.82+(0., 2.89), a), BLUE)
        m.paint(spin(twinkle(0., 3.064, .218, .379), a), ICE, CORD)
        m.paint(spin(disk(.0, 3.431, .064, steps=10), a), CHALK, CORD)
        lantern(m, radial(a+pi/8, 3.764), a+pi/8, .122)
    for r, color in ((2.607, PINE), (2.523, blend(LINEN, LAKE, .39)), (2.436, PINE),
                     (2.147, PEACOCK), (2.073, LAKE)):
        m.paint(disk(.0, .0, r, steps=88), color)
    m.sew(loop(disk(.0, .0, 2.29, steps=80)), .261, .044, ICE)
    paw(m, (0., .287), 1.83, PEACOCK)
    paw(m, (0., .287), 1.649, BLUE)
    crown = soft([(-.477, -.051), (-.674, -.536), (-.247, -.321), (.0, -.672),
                  (.247, -.321), (.674, -.536), (.477, -.051)], 1, .10)
    m.paint(crown+(.0, -1.032), ICE, CORD)
    for i in range(1, 11):
        m.seed(radial(angles(i*4+4, i*.202), i*.378))
    m.finish()


def pad(m, stain):
    cut = m.cut
    for i, color, kind in ((.0, MIDNIGHT, FELT), (.032, SILK, CORD), (.066, NIGHT, VELVET),
                           (.143, stain, VELVET)):
        m.paint(cut.boundary(i), color, kind)
    for k in range(1, 12):
        fraction = k/12.
        r = (1.-fraction)*cut.start+fraction*cut.end
        m.seed(cut.arc(r, .205, n=14))
    for s in (-1., 1.):
        which = 0 if s < 0 else -1
        span = (cut.start+.336, cut.end-(.74 if cut == PERIMETER else .34))
        m.sew([cut.arc(r, .205)[which] for r in span], .279, .038, CHALK)


def middle(section):
    m = Inlay(section)
    cut = m.cut
    pad(m, PEACOCK)
    # The teardrop leaves quiet blue between the medallion and the active edge.
    shape = soft([(.0, 4.593), (-.667, 4.969), (-1.424, 5.556), (-1.956, 6.421),
                  (-2.131, 7.425), (-1.963, 8.414), (-1.044, 9.046),
                  (.0, 9.277), (1.044, 9.046), (1.963, 8.414), (2.131, 7.425),
                  (1.956, 6.421), (1.424, 5.556), (.667, 4.969)], 2)
    origin = np.array([.0, 7.141])
    m.paint(shape, LAKE)
    m.paint((shape-origin)*.966+origin, ICE*.751)
    m.paint((shape-origin)*.923+origin, BLUE)
    m.tuck((shape-origin)*.971+origin, origin, .701, .254)
    sprig = soft([(-.007, 7.758), (-.251, 8.212), (-.803, 8.411), (-.541, 7.922),
                  (-.142, 7.679)], 1)
    for s in (-1., 1.):
        m.paint(sprig*(s, 1.), PEACOCK)
        fan = soft([(1.026, 4.716), (1.455, 4.384), (1.828, 5.284),
                    (1.781, 5.455), (1.411, 4.954)], 1)
        m.paint(fan*(s, 1.), LAKE)
        relief = soft([(1.463, 8.884), (2.329, 8.594), (2.704, 7.636),
                       (3.164, 8.691), (2.741, 8.929)], 2)
        m.paint(relief*(s, 1.), LAKE)
        m.paint(spin(twinkle(.0, .0, .187, .346), s*.247)+(s*2.56, 8.57), ICE)
    m.paint(twinkle(0., 8.417, .265, .391), ICE, CORD)
    # A fresh lip is revealed when the outer drawers fall.
    m.paint(rim(cut, 9.486, .228, .114), PINE)
    m.sew(cut.arc(9.494, .246), .269, .042, LINEN)
    for a in (-.303, .0, .303):
        lantern(m, radial(a, 9.488), a, .148)
    m.sew(cut.arc(4.448, .167), .265, .04, CHALK)
    m.finish()


def outer(section, royal):
    m = Inlay(section)
    cut = m.cut
    pad(m, HAZE if royal else blend(PEACOCK, HAZE, .621))
    primary = CORNFLOWER if royal else blend(CORNFLOWER, BLUE, .557)
    second = blend(SKY, primary, .437)
    shape = soft([(.0, 10.202), (-.604, 10.567), (-1.275, 11.184), (-1.681, 12.368),
                  (-1.872, 14.337), (-.937, 14.696), (.0, 14.803), (.937, 14.696),
                  (1.872, 14.337), (1.681, 12.368), (1.275, 11.184), (.604, 10.567)], 2)
    origin = (.0, 12.61)
    m.paint(shape, DUSK)
    m.paint((shape-origin)*.963+origin, second)
    m.paint((shape-origin)*.922+origin, primary)
    m.tuck((shape-origin)*.971+origin, origin, .725, .248)
    for s in (-1., 1.):
        vine = soft([(.821, 10.312), (1.512, 10.176), (1.896, 11.804),
                     (1.647, 11.833), (1.384, 10.892)], 1)
        m.paint(vine*(s, 1.), DUSK)
        m.paint(twinkle(s*1.52, 10.769, .126, .215, yaw=s*.103), SKY)
    m.sew(cut.arc(10.036, .217), .283, .043, CHALK)
    # The embroidered valance steps down at the front of every drawer.
    a = np.linspace(-cut.half, cut.half, 27)
    crest = 14.63+.303*np.cos(a*pi/cut.half)
    for offset, color, kind in ((.0, NIGHT, VELVET), (.046, SILK, CORD),
                               (.116, PLUM, VELVET), (.179, PORT, VELVET)):
        border = np.vstack((radial(a, crest+offset), cut.arc(15.573, .011, n=26)[::-1]))
        border[[0, 26]] = cut.arc(crest[0]+offset, .102)[[0, -1]]
        m.paint(border, color, kind)
    m.sew(radial(a[1:-1], crest[1:-1]+.257), .257, .045, LINEN)
    for s in (-1., 1.):
        m.paint(twinkle(s*2.226, 14.748, .174, .217, yaw=s*.15), LINEN, CORD)
    if royal:
        m.paint(heart(.0, 14.045, .486, .515), DUSK)
        m.paint(heart(.0, 14.048, .385, .416), SKY)
    else:
        m.paint(twinkle(.0, 14.048, .527, .523), DUSK)
        m.paint(twinkle(.0, 14.048, .405, .407), SKY)
    m.paint(rim(cut, 15.469, .365, .039), NIGHT)
    m.paint(rim(cut, 15.526, .239, .048), GOLD, METAL, .29)
    m.paint(rim(cut, 15.548, .084, .058), PALE, CORD, .23)
    for a in (-.139, .0, .139):
        lantern(m, radial(a, 15.369), a, .226 if a == 0 else .167)
    m.finish()
