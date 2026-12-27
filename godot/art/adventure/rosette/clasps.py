"""Cast hardware for the three classes of drawer front."""
from math import pi

import numpy as np

from cabinet import HARDWARE, LACQUER, SATIN, REBATE, rim_piece
from inlay import heart
from velvet import (BRASS, BRONZE, CRIMSON, DEEP, GILT, GOLD, HONEY, INK, IRIS, JADE, MIDDLE, MINT,
                    PALE, PLUM, ROSE, TEAL, ZERO, Foundry, area, blend, rot, soft, v)
from bench import FACE


def cabochon(m, outline):
    """A little faceted counterpart to the king's heart, backed in burnished gold."""
    if area(outline) < 0.:
        outline = outline[::-1]
    m.panel(v(.0, .0, .163), outline*1.184, .137, GILT, .017, HARDWARE)
    m.panel(v(.0, .0, .198), outline*1.022, .091, DEEP, .012)
    n = len(outline)
    point = np.arange(n)
    after = (point+1)%n
    bottom = np.column_stack((outline*.958, np.full(n, .217)))
    centre = np.column_stack((outline*.733, np.full(n, .286)))
    p = np.vstack((bottom, centre, v(.0, -.041, .301)))
    f = np.vstack((np.column_stack((point, after, n+after)), np.column_stack((point, n+after, n+point)),
                   np.column_stack((n+point, n+after, np.full(n, 2*n)))))
    # Split at each cut, so the stone turns with the light.
    q = p[f].reshape(-1, 3)
    flash = (np.cos(np.arange(len(f))*7.634)+1.)*.5
    paint = blend(JADE, MINT, .10+.71*flash**2)
    m.add(q, np.arange(len(q)).reshape(-1, 3), np.repeat(paint, 3, axis=0), (.0, LACQUER))


def heart_lock():
    m = Foundry()
    frame = soft([(-.741, .126), (-.763, .535), (-.302, .407), (.0, .617),
                  (.302, .407), (.763, .535), (.741, .126), (.535, -.289),
                  (.0, -.678), (-.535, -.289)], 1, .149)
    m.panel(ZERO, frame, .186, GOLD, .027, HARDWARE)
    m.panel(v(.0, .0, .065), frame*.849, .149, CRIMSON, .031)
    cabochon(m, heart(.0, .012, .403, .435)*(1., -1.))
    for side in (-1., 1.):
        m.stud(v(.597*side, .363, .133), .059, PALE, n=7)
    return m


def spool():
    """A row of individually turned flutes reads as the binding on a wooden bobbin."""
    m = Foundry()
    along = rot(z=-90.)
    m.drum(v(.0, .0, .0), .215, 1.875, BRASS, .039, HARDWARE, 12, along)
    x = np.linspace(-.603, .603, 19)
    ribs = np.maximum(.0, np.sin(np.arange(len(x))*pi*.5)**2)
    cols = blend(PLUM, IRIS, .136+.844*ribs)
    m.rollers((.0, .0, .036), list(zip(.218+.029*ribs, x)), cols, SATIN, 13, along)
    end = Foundry()
    end.rollers((.638, .0, -.015), [(.12, -.067), (.282, -.067), (.319, -.026),
                (.319, .084), (.278, .139), (.154, .139)],
                (BRONZE, HONEY, GILT, HONEY, BRASS, BRONZE), HARDWARE, 14, along)
    end.box(v(.885, .0, .024), (.225, .601, .231), HONEY, .084, HARDWARE, steps=1)
    end.screw(v(.885, .0, .14), .086, paint=PALE, theta=-40)
    m.twins(end)
    return m


def button():
    m = Foundry()
    m.rollers(ZERO, [(.0, -.056), (.562, -.056), (.646, -.019), (.651, .045),
                     (.622, .106), (.567, .145), (.478, .134), (.0, .126)],
              (BRONZE, BRASS, GOLD, HONEY, GOLD, GILT, BRONZE, BRASS), HARDWARE, 26, FACE)
    m.drum(v(.0, .0, .128), .503, .075, CRIMSON, .022, LACQUER, 21, FACE)
    m.ridge(ZERO, .408, .163, .022, ROSE, finish=LACQUER, n=22)
    for x in (-.166, .166):
        for y in (-.166, .166):
            m.drum(v(x, y, .152), .09, .043, INK, .011, LACQUER, 9, FACE)
    for s in (-1., 1.):
        m.smooth_cord([(-.166, s*.166, .157), (-.091, s*.091, .215+s*.028),
                       (.091, -s*.091, .215+s*.028), (.166, -s*.166, .157)],
                      .038, PALE, SATIN, n=7, per=2)
    return m


def chase(w, accent):
    """Mirrored gold leaves, stamped into the walnut either side of the lock."""
    m = Foundry()
    bloom = soft([(-.535, -.021), (-.291, .219), (-.094, .238), (.488, .046),
                  (.313, -.121), (.021, -.183), (-.304, -.108)], 1)
    m.panel(v(.0, .0, .008), bloom*(w*.922, 1.292), .121, BRASS, .023, HARDWARE)
    m.panel(v(.0, .0, .047), bloom*(w*.796, 1.), .114, accent, .017)
    m.panel(v(.0, .0, .098), [(-w*.232, .016), (-w*.089, .084),
            (w*.256, .025), (-w*.084, -.023)], .054, GILT, .009, HARDWARE)
    m.star(v(w*.44, .031, .065), .182, GOLD, HARDWARE, points=4)
    return m


def shackle(long):
    m = Foundry()
    tall = .675 if long else .548
    shape = [(-.149, tall), (.149, tall), (.122, .217), (.196, .035), (.196, -.035),
             (.122, -.217), (.149, -tall), (-.149, -tall), (-.122, -.217),
             (-.196, -.035), (-.196, .035), (-.122, .217)]
    m.panel((.0, .0, .072), shape, .192, HONEY, .018, HARDWARE)
    m.screw((.0, .0, .163), .126, paint=GILT, theta=-14.)
    return m


def hardware(section, style):
    cut = section.cut
    wide = cut == MIDDLE
    central = button() if wide else (spool() if style else heart_lock())
    rim_piece(section, central)
    extent = cut.half*(cut.end-REBATE)-.348
    wing = Foundry()
    start = 1.05 if style else .854
    span = extent-start-.391
    wing.twins(chase(span, TEAL if wide or not style else ROSE), v(start+span*.5, .0, .0))
    wing.twins(shackle(wide), v(extent-.167, 0., .0))
    rim_piece(section, wing)
