"""The sea-green boar. Brass tusk sockets hinge open with his broad lower jaw."""
import numpy as np

from bench import (BRONZE, BUFF, CHINA, COPPER, CORAL, DEEP, ENAMEL, FACE, GILT, GOLD, HONEY, INK,
                   MINT, NIGHT, OXBLOOD, PALE, PETROL, PLUM, ROSE, SATIN, SCARLET, TEAL, UMBER,
                   VERDIGRIS, WINE, ZERO, Foundry, around, axis, blend, loop, rot, soft, turn, v)
from faces import arches, case, eyes, faceplate, jawplate, parts, stamp_line


def snout_shape():
    return soft([(-.703, -.128), (-.652, .141), (-.378, .349), (0., .336),
                 (.378, .349), (.652, .141), (.703, -.128), (.540, -.307),
                 (.206, -.338), (.0, -.295), (-.206, -.338), (-.540, -.307)], 2)


def die():
    m = Foundry()
    m.panel(ZERO, snout_shape()*1.05, .084, GOLD, .022, GILT)
    for side in (-1., 1.):
        m.drum((.288*side, .011, .029), .187, .058, UMBER, .011, GILT, 18,
               rot(z=side*11)@FACE, (.71, 1., 1.))
        tusk = soft([(.447, -.495), (.822, -.434), (1.057, -.181), (1.046, .380),
                     (.888, .199), (.771, -.164), (.344, -.198)], 1)
        m.panel(ZERO, tusk*(side, 1.), .099, PALE, .021, GILT)
        ear = soft([(.298, .418), (.823, .826), (.782, .539), (.568, .320)])
        m.panel(ZERO, ear*(side, 1.), .087, HONEY, .011, GILT)
        m.drum((.216*side, .513, .0), .089, .107, PALE, .019, GILT, 13, FACE)
    stamp_line(m, [(-.579, -.622), (-.307, -.735), (.0, -.756),
                   (.307, -.735), (.579, -.622)], .072, COPPER)
    return m


def ear():
    m = Foundry()
    outline = soft([(-.481, -.242), (-.389, .163), (-.111, .424), (.352, .632),
                    (.477, .555), (.468, .181), (.312, -.235), (.042, -.371)], 2)
    m.panel(ZERO, outline, .336, GOLD, .054, GILT)
    m.panel((0, .017, -.078), outline*.844, .263, DEEP, .044)
    m.panel((0, .018, .149), outline*.883, .122, TEAL, .032)
    m.panel((.018, .061, .184), outline*.658, .103, WINE, .028)
    # The same folded, contrast-stitched ear as the little plushies, at factory scale.
    m.panel((.034, .052, .219), outline*.547, .070, CORAL, .024, SATIN)
    thread = loop(outline)*.762
    m.sew([(x+.003, y+.037, .213) for x, y in thread], CHINA, .054, .0115)
    m.screw((.299, -.017, .208), .060, paint=PALE, theta=67.)
    return m


def nose():
    b = Foundry()
    outline = snout_shape()
    b.panel((0., .0, -.248), outline*1.079, .482, WINE, .075)
    b.panel((0., .0, -.094), outline*1.085, .163, HONEY, .045, GILT)
    b.panel((0., .0, -.027), outline, .176, CORAL, .060)
    b.panel((0., .018, .018), outline*.943, .138, ROSE, .059)
    nostril = Foundry()
    profile = [(.0, .061), (.169, .061), (.189, .083), (.186, .120),
               (.156, .151), (.117, .145), (.107, .128), (.092, .093), (.0, .093)]
    nostril.rollers(ZERO, profile, (WINE, WINE, OXBLOOD, WINE, PLUM, NIGHT, INK, INK, INK),
                     ENAMEL, 23, FACE, (1., 1., 1.241))
    nostril.orb((-.061, .077, .119), (.026, .061, .010), PLUM, ENAMEL, 10, 5, rot(z=-9))
    b.twins(nostril, v(.296, .012, .0), rot(z=-12))
    for s in (-1., 1.):
        b.screw((.538*s, -.079, .085), .061, paint=PALE, theta=29*s)
    # The casing follows the round plunger, even at the very end of the snout.
    for p in b.v:
        p[:, 2] -= .206*p[:, 0]**2
    return b


def cheeks():
    m = Foundry()
    m.orb((.0, .0, -.127), (.493, .335, .304), TEAL, ENAMEL, 21, 10)
    for i in range(3):
        x = -.053+i*.139
        y = -.006+i*.008
        z = .188-.73*x*x
        m.orb((x, y, z), (.039, .107, .029), MINT, SATIN, 10, 6, rot(y=x*74, z=-23))
    return m


def shoulder():
    """A scalloped nickel register with three brass reeds."""
    m = Foundry()
    plaque = soft([(-.302, .365), (.0, .478), (.291, .364), (.253, -.263),
                   (.0, -.491), (-.258, -.24)], 2)
    m.panel((0., 0., -.053), plaque, .146, GOLD, .028, GILT)
    m.panel((0., 0., .017), plaque*.871, .074, DEEP, .021)
    for y, w in ((.164, .181), (-.007, .167), (-.183, .13)):
        reed = soft([(-w, .089), (.0, .021), (w, .089), (.91*w, -.025),
                     (.0, -.098), (-.96*w, -.025)])
        m.panel((0., y, .069), reed, .072, HONEY, .015, GILT, rot(x=-16))
    return m


def tusk():
    tooth = Foundry()
    path = [(.590, -.222, .238), (.764, -.190, .265), (.933, -.091, .278),
            (1.056, .095, .235), (1.124, .314, .151), (1.113, .497, .067)]
    radii = [.195, .194, .164, .118, .079, .029]
    tooth.smooth_cord(path, radii, CHINA, ENAMEL, n=17)
    for p, c in zip(tooth.v, tooth.c):
        c[:] = blend(BUFF, CHINA, np.clip(.531+1.794*p[:, 1], .0, 1.))
    tooth.orb(path[-1], .029, CHINA, ENAMEL, 10, 5)
    spin = axis(v(.85, .358, .174))
    tooth.rollers((.694, -.202, .253), [(.0, -.136), (.203, -.136), (.246, -.102),
                  (.246, .055), (.237, .101), (.224, .119), (.0, .119)],
                  (BRONZE, COPPER, HONEY, GOLD, PALE, GOLD, BRONZE), GILT, 16, spin)
    tooth.hoop((.690, -.203, .255), .246, .016, COPPER, GILT, 16, spin)
    return tooth


def lower():
    m = Foundry()
    jawplate(m, (VERDIGRIS, HONEY, PETROL), .848)
    m.twins(tusk())
    m.orb((0., -.298, .320), (.607, .158, .155), DEEP, ENAMEL, 21, 9)
    m.orb((0., -.190, .365), (.591, .131, .141), PLUM, ENAMEL, 20, 9)
    m.orb((0., -.218, .398), (.287, .090, .111), ROSE, SATIN, 16, 7)
    m.orb((0., -.314, .413), (.48, .099, .094), TEAL, ENAMEL, 19, 8)
    return m


def boar():
    m = case("boar", die(), SCARLET, DEEP)
    face = soft([(-1.309, .791), (-.748, .921), (.0, .697), (.748, .921),
                 (1.309, .791), (1.419, .018), (1.153, -.298), (.514, -.764),
                 (.0, -.859), (-.514, -.764), (-1.153, -.298), (-1.419, .018)], 2)
    faceplate(m, face, GOLD, PETROL)
    m.twins(shoulder(), around(1.205, 1.756, 1.581), turn(1.205)@rot(x=-5))
    m.twins(ear(), v(1.204, 2.416, .954), rot(x=-10, y=26, z=1))
    m.twins(cheeks(), v(1.094, 1.426, 1.485), rot(x=-12, y=31))
    eyes(m, "boar", .679, 1.966, 1.428, .945)
    m.attach(nose(), v(0., 1.347, 1.99), rot(x=-12.))
    eyebrow = Foundry()
    brow = soft([(-.494, .059), (-.320, .083), (.159, .213), (.443, .181),
                 (.502, .044), (.441, -.055), (.212, -.011), (-.258, -.119),
                 (-.418, -.104)], 2)
    arches(eyebrow, brow, VERDIGRIS)
    eyebrow.screw((.376, .071, .102), .054, paint=PALE, theta=39.)
    return parts("boar", m, eyebrow, lower())
