"""A working spindle hung from the fixed centre of the sewing box."""
from math import pi

import numpy as np

from velvet import (BRASS, BRONZE, CENTRE, CHESTNUT, CHERRY, CREAM, CRIMSON, GILT, GOLD, HONEY, INK,
                    IRIS, JADE, MINT, NAVY, PALE, PLUM, PORT, ROSE, RUBY, TEAL, WALNUT, Y, ZERO,
                    Foundry, angles, around, blend, norm, radial, rot, soft, turn, v, xz)
from bench import FACE
from cabinet import HARDWARE, LACQUER, LENS, REBATE, SATIN, rim_piece, throat
from drums import crown


def escutcheon(section):
    """Reveal Bobbin's arms when the last drawers leave the circular centre."""
    middle = throat(CENTRE)
    r = CENTRE.end-REBATE
    arms = Foundry()
    point = soft([(-1.083, .127), (-.874, .55), (-.462, .528), (.0, .774),
                  (.462, .528), (.874, .55), (1.083, .127), (.846, -.413),
                  (.318, -.549), (.0, -.766), (-.318, -.549), (-.846, -.413)], 1, .137)
    arms.panel(ZERO, point, .182, GOLD, .033, HARDWARE)
    arms.panel(v(.0, .0, .072), point*.876, .094, NAVY, .024)
    arms.attach(crown(RUBY), v(.0, -.046, .149), size=(1.71, 1.66, .93))
    for s in (-1., 1.):
        arms.stud(v(.801*s, .008, .123), .089, TEAL, LACQUER)
    # These are flat metal plaques. The ribs in between curve around the drum.
    brace = Foundry()
    brace.rollers(ZERO, [(.11, -.822), (.216, -.771), (.221, -.628), (.162, -.55),
                  (.099, -.243), (.164, -.051), (.164, .051), (.099, .243), (.162, .55),
                  (.221, .628), (.216, .771), (.11, .822)],
                  (BRASS, HONEY, GILT, BRASS, GOLD, HONEY, GILT, BRASS, GOLD, BRASS, HONEY, GOLD),
                  HARDWARE, 10)
    brace.gem((0., .0, .16), (.152, .204, .118), TEAL, finish=LACQUER)
    for a in angles(8):
        section.object(arms, around(a, r-.052, middle), turn(a), tag="escutcheon")
        rim_piece(section, brace, tag="pilaster", arc=a+pi/8)


def cheek(rim):
    """A pair of matched reel ends. The outer lip is gilded walnut."""
    rim.rollers(ZERO, [(1.53, -.359), (2.854, -.336), (3.16, -.302), (3.258, -.219),
                       (3.27, .092), (3.154, .187), (2.873, .234), (2.83, .28), (.0, .29)],
                (INK, CHESTNUT, CHERRY, WALNUT, CHERRY, WALNUT, INK, BRONZE, BRONZE),
                LACQUER, 56)
    rim.rollers(ZERO, [(3.065, -.327), (3.227, -.313), (3.342, -.228), (3.298, -.146),
                       (3.292, .09), (3.352, .151), (3.292, .252), (3.104, .274),
                       (3.043, .197)],
                (BRONZE, HONEY, GILT, HONEY, BRASS, GOLD, GILT, HONEY, BRONZE), HARDWARE, 56)
    rim.rollers(ZERO, [(3.26, -.141), (3.31, -.116), (3.31, .066), (3.27, .084)],
                (PLUM, RUBY, CRIMSON, PORT), LACQUER, 56)
    for a in angles(20):
        rim.stud(around(a, 3.297, -.023), .087, PALE, spin=turn(a), n=6)


def yarn(section):
    """Soft individual winding ridges and the crossing gold threads holding them fast."""
    top, bottom = -3.055, -5.889
    end = Foundry()
    cheek(end)
    seat = Foundry()
    seat.rollers(ZERO, [(2.315, -2.861), (2.937, -2.833), (3.028, -2.74), (3.051, -2.62),
                        (3.182, -2.582), (3.301, -2.452)],
                 (INK, WALNUT, HONEY, GOLD, BRASS, BRONZE), HARDWARE, 56)
    section.object(seat, tag="reel")
    section.object(end, top*Y, rot(z=180.), tag="reel")
    section.object(end, bottom*Y, tag="reel")
    coil = Foundry()
    y = np.linspace(bottom+.12, top-.12, 31)
    rise = np.sin(np.arange(len(y))*pi*.5)**2
    bulge = np.sin(np.linspace(.0, pi, len(y)))
    r = 2.552+.084*rise+.062*bulge
    shades = blend(PLUM, IRIS, .246+.642*rise+.101*bulge)
    # A touch of twist shows where each winding leaves the one below it.
    def coil_turn(p, a, i):
        p[:, 1] += .128*np.sin(a+.072*i)+.023*np.cos(4.*a-.122*i)
        return p
    coil.rollers(ZERO, list(zip(r, y)), shades, SATIN, 56, shape=coil_turn)
    for theta in angles(8):
        for sign in (-1., 1.):
            s = np.linspace(-1., 1., 11)
            band = xz(radial(theta+.391*sign*s, 2.677+.036*np.cos(s*pi*.5)+sign*.033),
                      (top+bottom)*.5+1.241*s)
            coil.pipe(band, .053, GOLD if sign == 1. else CREAM, SATIN, 6)
        m = around(theta, 2.73, (top+bottom)*.5)
        coil.star(m, .287, HONEY, HARDWARE, turn(theta), 4)
        coil.stud(m+.029*around(theta), .142, RUBY, LACQUER, turn(theta))
    section.object(coil, tag="winding")


def cup(section):
    """Eight petals in wine-red lacquer, folded around the cut glass drop."""
    hood = Foundry()
    y = np.array([-7.799, -7.684, -7.436, -7.021, -6.695, -6.497, -6.39, -6.216, -6.103])
    radii = np.array([.493, .68, .8, 1.352, 2.061, 2.383, 2.587, 2.67, 2.403])
    swell = np.array([.0, .0, .092, .178, .184, .11, .038, .0, .0])
    def flower(p, a, i):
        p[:, (0, 2)] += radial(a, swell[i]*(.5-.5*np.cos(a*8.)))[:, ::-1]
        return p
    hood.rollers(ZERO, list(zip(radii, y)),
                 (PORT, PLUM, CRIMSON, RUBY, CRIMSON, ROSE, RUBY, CRIMSON, PORT), LACQUER,
                 80, shape=flower)
    for a in angles(8):
        curve = xz(radial(a, radii[1:-2]+.041), y[1:-2]-.026)
        hood.pipe(curve, [.083, .104, .111, .113, .126, .147], GOLD, HARDWARE, 7)
        pose = turn(a+pi/8)@rot(x=61)
        setting = around(a+pi/8, 1.683, -6.951)
        hood.drum(setting, .299, .112, GOLD, .032, HARDWARE, 10, pose@FACE, (1., 1., 1.41))
        hood.gem(setting+pose[:, 2]*.068, (.257, .373, .136), TEAL, pose, LACQUER)
    hood.rollers(ZERO, [(2.42, -6.481), (2.64, -6.367), (2.81, -6.336), (2.881, -6.264),
                        (2.871, -6.148), (2.741, -6.084)],
                 (BRONZE, BRASS, HONEY, GOLD, BRASS, BRONZE), HARDWARE, 64)
    hood.rollers(ZERO, [(.0, -7.853), (.656, -7.851), (.82, -7.74), (.788, -7.633),
                        (.659, -7.585)],
                 (BRONZE, BRASS, GILT, GOLD, BRONZE), HARDWARE, 40)
    section.object(hood, tag="flutes")


def sapphire(section):
    """Faceted turquoise plumb bob with a star under the last brass band."""
    block = Foundry()
    a = angles(10, pi/10.)
    pts = []
    for i, (y, r) in enumerate(((-9.839, .031), (-8.833, .653), (-8.403, .819),
                                (-8.321, .819), (-7.972, .549), (-7.669, .405))):
        pts.append(xz(radial(a+(.153 if i in (0, 1) else .0), r), y))
    triangles = []
    for lo, hi in zip(pts[:-1], pts[1:]):
        b = np.roll(lo, -1, axis=0)
        c = np.roll(hi, -1, axis=0)
        triangles.extend([np.stack((lo, b, hi), 1), np.stack((hi, b, c), 1)])
    facets = np.vstack(triangles)
    p = facets.reshape(-1, 3)
    n = norm(np.cross(facets[:, 1]-facets[:, 0], facets[:, 2]-facets[:, 0]))
    white = (n@norm((-.64, -.48, .49)))**4
    sparkle = .45+.55*np.sin(np.arange(len(n))*6.382+2.1)**2
    dye = blend(JADE, MINT, (white*.714+.276)*sparkle)
    block.add(p, np.arange(len(p)).reshape(-1, 3), np.repeat(dye, 3, axis=0), (1, LENS))
    block.rollers(ZERO, [(.0, -9.981), (.121, -9.884), (.207, -9.599), (.138, -9.533)],
                  (BRASS, GOLD, GILT, BRONZE), HARDWARE, 14)
    block.hoop(v(.0, -8.391, .0), .809, .067, GOLD, HARDWARE, n=32)
    for a in angles(5):
        block.star(around(a, .844, -8.394), .256, GILT, HARDWARE, turn(a), points=4, inner=.382)
    section.object(block, tag="pendulum")


def spindle(section):
    escutcheon(section)
    yarn(section)
    cup(section)
    sapphire(section)
