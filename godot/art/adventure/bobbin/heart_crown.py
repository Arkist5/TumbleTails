"""A flower of brass, clasped round the seaglass heart of the palace."""
from math import pi

import numpy as np

from loom import (BRASS, CROWN, CORE, GILT, GLOSS, GLOW, GOLD, HEAD, KNIT, METAL, MINT, OCEAN, PALE,
                  PURPLE, ROYAL, VELVET, WHITE, WINE, X, Y, Z, ZERO, along, angles, applique, bezel,
                  braid, cloth, dye, frame, lathe, mould, plum, radial, ring, rounded, soft_star,
                  star, turn, v3)
from royal_gold import brilliant, gold_swirl, pink_cut, stone

HINGE = 1.023
FOLD = .338


def band():
    # The velvet cap sinks into the mane. The rigid lower band carries the six axles.
    velvet = mould([(.001, -.09), (.645, -.129), (.937, -.088), (1.016, -.022),
                    (1.025, .093), (.964, .168), (.66, .284), (.001, .283)], ROYAL, 58, kind=KNIT)
    dye(velvet, PURPLE, .41+.31*np.sin(np.arctan2(velvet.p[:, 0], velvet.p[:, 2])*12))
    parts = [velvet, ring(Y*.014, 1.002, .055, WINE, around=48, sides=8, kind=KNIT)]
    wall = lathe([(.892, .044), (.981, .039), (1.06, .081), (1.067, .113), (1.063, .253),
                  (1.041, .288), (.920, .299), (.856, .196)], GOLD, 48, kind=METAL)
    dye(wall, BRASS, .15+.72*np.exp(-((wall.p[:, 1]-.239)/.062)**2))
    parts.append(wall)
    for level, r, width, color in ((.080, 1.034, .045, GILT), (.263, 1.049, .037, GILT),
                                    (.178, 1.061, .039, VELVET)):
        parts.append(ring(Y*level, r, width, color, around=52, sides=7, squash=1.46 if level == .178 else 1.,
                          kind=METAL if color != VELVET else GLOSS))
    # Enamel and brass rivets alternate around the edge.
    for j, a in enumerate(angles(18)):
        n = radial(a)
        p = n*1.098+Y*.174
        if not j%3:
            parts.append(soft_star(p, .097, PALE, frame(n), rings=2))
        else:
            parts.append(plum(p, (.048, .045, .032), GILT, 10, frame(n), METAL))
    # Any gap between petals shows just the velvet well and the magic light.
    parts.append(bezel(Y*.273, .923, .101, WINE, None, KNIT, 40))
    parts.append(ring(Y*.304, .735, .036, BRASS, around=38, sides=8, kind=METAL))
    parts.append(ring(Y*.321, .49, .058, OCEAN, around=34, sides=7, kind=GLOW))
    parts.append(plum(Y*.304, (.541, .143, .539), ROYAL, 24, kind=GLOSS))
    return parts


def leaf():
    """One cupped shield. Its bottom hinge points along the node's own X axis."""
    u, v = np.meshgrid(np.linspace(-1., 1., 13), np.linspace(0., 1., 14))
    half = .477*(1.-.886*v**1.51)+.018*np.sin(v*3.*pi)
    a = u*half
    r = HINGE+.012+.164*v*v+.013*np.sin(v*4.41)
    y = .775*v+.066*v*(1.-v)*(1.-u*u)
    outer = np.stack([r*np.sin(a), y, r*np.cos(a)-HINGE], -1)
    direction = np.stack([np.sin(a), 0.*a, np.cos(a)], -1)
    parts = cloth(outer, direction, .096, GOLD, BRASS, METAL)
    dye(parts[0], PALE, .04+.48*v.ravel()**1.4)
    # Edge piping from the hinge to the ball at the tip.
    for j in (0, -1):
        line = outer[:, j]-.018*direction[:, j]
        parts.append(braid(line, .033, GILT, METAL, n=7, per=1, out=Z))
    # A ruby in its high setting, between two curling rays.
    main = brilliant((0, .333, .052), .137, .207, pink_cut(), turn(x=9), n=9)
    parts += main
    for s in (-1., 1.):
        wisp = gold_swirl((.115, .265, .057), turn(x=9, y=13, z=20), .83, PALE)
        parts.append(wisp if s > 0 else wisp.flip())
    parts.append(plum((0, .653, .125), .044, PALE, 10, kind=GLOSS))
    parts.append(plum((0, .801, .164), .094, GILT, 15, kind=METAL))
    # Polished interior inset and a sunburst, visible as the crown unfolds.
    inset = [(0, .698), (.095, .531), (.206, .386), (.392, .132), (.258, .084),
             (0., .073), (-.256, .084), (-.393, .132), (-.206, .386), (-.095, .531)]
    back = applique(ZERO, rounded(inset), .079, GOLD, kind=METAL, rings=3, middle=(0., .297))
    def follow(p):
        p[:, 2] += -.093+.162*(p[:, 1]/.773)**2 - .466*p[:, 0]**2
        return p
    parts.append(back.warp(follow))
    ray = applique((0, .271, -.116), star(.157, .44, points=4, soft=1), .043,
                   PALE, turn(y=180), METAL, rings=2)
    parts.append(ray)
    for s in (1., -1.):
        parts.append(braid([(.073*s, .256, -.109), (.163*s, .204, -.115),
                            (.287*s, .163, -.134)], (.012, .018, .009), GILT,
                           METAL, n=6, per=2))
    # A turned hinge and two separate sleeve bearings.
    parts.append(bezel(ZERO, .073, .764, BRASS, turn(z=-90), n=14))
    for s in (-1, 1):
        parts.append(bezel(X*(s*.228), .087, .144, GILT, turn(z=-90), n=14))
        parts.append(plum((.229*s, -.003, .083), .034, BRASS, 8, kind=METAL))
    return parts


def heart():
    # Faceted on both sides. During the bow the player sees the reverse of the stone.
    profile = [(0., .266), (.129, .419), (.346, .438), (.513, .351), (.599, .196), (.597, .091),
               (.528, -.068), (.374, -.249), (.182, -.413), (0., -.535)]
    profile += [(-x, y) for x, y in profile[-2:0:-1]]
    outline = np.asarray(profile)
    layers = ((.0, -.471, 2), (.50, -.427, 2), (.78, -.300, 3), (1., -.033, 0),
              (1., .033, 1), (.78, .300, 5), (.50, .427, 3), (.0, .471, 2))
    heart_ = stone(outline, layers, ("049f9e", "0eb2ba", "43ffed", "70ffe9", "10e1d0", "39fff4"), GLOW)
    # Darker facet tips frame the luminous centre.
    dye(heart_, OCEAN, .7*np.maximum(0., 1.-np.abs(heart_.p[:, 2])*4.5))
    parts = [heart_]
    path = [v3(x, y, 0) for x, y in [*outline, outline[0]]]
    parts.append(braid(path, .027, PALE, METAL, n=7, per=1, caps=1, out=Z))
    for side in (0., 180.):
        flash = [applique(ZERO, star(.13, .365, 4, soft=1), .054, WHITE, kind=GLOW, rings=2)]
        flash.append(plum((.125, .045, -.014), .029, MINT, 9, kind=GLOW))
        flash = along(flash, (-.261, .214, .397), turn(x=-28, y=-12), (1., 1.32, 1.))
        parts += along(flash, ZERO, turn(y=side))
    return parts


def coronation(lion):
    lion.add("crown", "head", CROWN-HEAD, band())
    for i, a in enumerate(angles(6)):
        pivot = radial(a, HINGE)+Y*FOLD
        lion.add("petal_"+str(i), "crown", pivot, leaf(), yaw=i*60.)
    lion.add("gem", "crown", CORE-CROWN, heart())
