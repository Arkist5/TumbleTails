"""Stuffed lion. Arms blend from the shoulders, hands turn independently about their centres."""
from math import cos

import numpy as np

from loom import (BEAN, BODY, CINNAMON, CUSTARD, FELT, GILT, GOLD, HONEY, KNIT, LION, METAL, OAT,
                  OCHRE, PAW, SCARLET, SHOULDER, SIDES, SOLE, VELVET, WINE, Y, Z, ZERO, along,
                  applique, braid, dash, dye, fleece_roll, frame, hand, orient, paired, pile, plum,
                  ring, rounded, turn, unit, v3)

CHEST = v3(0, 1.936, .005)
BELLY = v3(0, 1.79, 1.177)
BELLY_RADII = v3(1.242, 1.243, .563)


def depth(x, y):
    """Front surface of the broad body and the little lighter belly."""
    t = (y-CHEST[1])/1.74
    w = 1.843*(1.-.147*t)
    d = 1.54*(1.-.115*t)
    front = CHEST[2] + d*np.sqrt(np.maximum(.0, 1-t*t-(x/w)**2))
    dome = 1-(x/BELLY_RADII[0])**2-((y-BELLY[1])/BELLY_RADII[1])**2
    return np.maximum(front, np.where(dome>0., BELLY[2]+np.sqrt(np.maximum(.0, dome))*BELLY_RADII[2], 0.))


def belly():
    def waist(p):
        p[:, 0] *= 1.-.147*p[:, 1]
        p[:, 2] *= 1.-.115*p[:, 1]
        return p
    base = plum(CHEST, (1.843, 1.74, 1.54), LION, 52, nap=.069, rows=28, warp=waist)
    dye(base, OCHRE, (1.82-base.p[:, 1])*.37)
    patch = plum(BELLY, BELLY_RADII, OAT, 38, nap=.064)
    dye(patch, CUSTARD, (patch.p[:, 2]-1.15)*1.2)
    parts = [base, patch]
    # The curved centre seam on the toy's lower belly, and a little tied end.
    path = []
    for y in np.linspace(.57, 1.73, 18):
        x = -.045+.08*cos(y*3.)
        path.append((x, y, depth(x, y)+.032))
    parts.append(braid(path, .017, OCHRE, n=6, per=1))
    parts.append(dash(np.asarray(path)+Z*.013, Z, HONEY, .074, .013))
    knot = v3(-.013, 1.692, 1.788)
    for k in (-1., 1.):
        step = v3(k*.073, .063, 0)
        parts.append(braid([knot-step, knot+Z*.013, knot+step], .021, CINNAMON, n=7, per=2))
    return parts


def repair(c, scale, rot):
    """A warm claret felt repair with two conspicuously uneven rows of darning."""
    patch = rounded([(-.27, .173), (.197, .226), (.237, -.123), (.166, -.213),
                     (-.152, -.202), (-.237, -.15)], 2)
    parts = [applique(ZERO, patch, .098, WINE, kind=KNIT)]
    sewn = np.vstack((patch, patch[:1]))*.83
    path = np.column_stack((sewn, np.full(len(sewn), .028)))
    parts.append(dash(path, Z, OAT, .054, .0093))
    for j in range(2):
        mid = v3(-.087+.166*j, .012-j*.032, .047)
        for k in (-1., 1.):
            step = v3(.041, .058*k, 0)
            parts.append(braid([mid-step, mid+Z*(.01+.005*k), mid+step],
                               .013, HONEY, n=6, per=2, caps=1))
    return along(parts, c, rot, scale)


def foot(patched):
    # Leg and foot form one pad, splayed naturally away from the centre line.
    foot_ = plum((0, .14, .156), (.803, .569, .875), LION, 30, nap=.05, e=.854)
    dye(foot_, OCHRE, np.maximum(0., .20-foot_.p[:, 1])*.875)
    thigh = plum((.155, .605, -.179), (.701, .829, .692), LION, 26, nap=.065)
    parts = [foot_, thigh]
    for j in range(3):
        shift = j-1
        c = v3(.427*shift, -.044, .922-.086*abs(shift))
        toe = plum(c, (.325, .356, .409), HONEY, 18, turn(y=shift*11.), nap=.055, e=.902)
        dye(toe, LION, .35+toe.p[:, 1]*.74)
        parts.append(toe)
        parts.append(plum(c+v3(0, -.345, .034), (.202, .062, .207), BEAN, 12, nap=.009))
    parts.append(plum((0, -.399, .285), (.531, .073, .43), BEAN, 18, nap=.009))
    for s in (-1., 1.):
        parts.append(braid([(.236*s, .199, .957), (.227*s, .098, 1.169), (.216*s, -.03, 1.215)],
                           (.012, .029, .02), CINNAMON, n=7, per=4))
    if patched:
        parts.extend(repair((.46, .438, .719), .865, frame((.545, .49, .78))))
    return along(parts, ZERO, turn(y=11))


def paw(patched):
    """Three soft fingers and the opposing thumb. The sole faces local +Z."""
    base = plum((0, -.135, -.090), (.873, .761, .787), LION, 32, nap=.064, e=.89)
    dye(base, OCHRE, (-base.p[:, 1]-.13)*.42)
    parts = [base]
    # The recessed bean is a broad heart with a ridge of darker piping.
    bean = rounded([(-.52, -.065), (-.407, .201), (-.225, .327), (0, .277), (.212, .322),
                    (.421, .213), (.522, -.052), (.414, -.293), (.22, -.339), (0, -.278),
                    (-.23, -.337), (-.399, -.26)], 2)
    heart = applique((0, -.228, .668), bean, .235, "97403b", kind=FELT, rings=4,
                     border=.06, border_color=BEAN)
    dye(heart, "c1654e", .42*(heart.p[:, 1]+.6))
    rim = heart.trim.copy()
    heart.color[rim > 0] *= .586
    parts.append(pile(heart, .014))
    for i in range(3):
        k = i-1
        p = v3(.527*k, .592-.123*abs(k), .021-.092*abs(k))
        spin = turn(z=-k*23., y=6*k)
        toe = plum(p, (.396, .449, .564), HONEY, 22, spin, nap=.062)
        dye(toe, LION, .82-toe.p[:, 1]*.73)
        parts.append(toe)
        small = plum(p+spin@v3(.006*k, .035, .509), (.224, .226, .103),
                     BEAN, 16, spin, nap=.013)
        dye(small, "bc5a49", .44+.3*small.p[:, 1])
        parts.append(small)
    thumb = plum((-.755, -.185, .105), (.35, .437, .439), LION, 20, turn(z=24), nap=.052)
    parts.append(thumb)
    parts.append(plum((-.781, -.134, .492), (.167, .237, .102), BEAN, 14,
                      turn(y=-12, z=24), nap=.014))
    for s in (-1., 1.):
        parts.append(braid([(.199*s, .196, -.733), (.234*s, .334, -.628),
                            (.27*s, .56, -.41)], (.019, .032, .012), CINNAMON, n=7))
    if patched:
        parts.extend(repair((.342, -.24, -.846), 1.12, frame((.453, -.164, -.875))))
    return parts


def arm():
    """A seamless shoulder-to-wrist sleeve, with ring-constant weights at each end."""
    end = PAW-SHOULDER
    def rigid_pin(parts, weight):
        for q in parts:
            q.sway[:] = weight
        return parts

    path = [(-.412, .213, -.124), (-.109, .03, -.043), (.169, -.294, .091), (.446, -.727, .322),
            (.706, -1.157, .672), end]
    girth = (.506, .666, .68, .627, .49, .416)
    sleeve = braid(path, girth, LION, n=31, per=4, caps=5, out=Z, nap=.064)
    dye(sleeve, OCHRE, (.6-sleeve.p[:, 2])*.35)
    sleeve.sway = np.clip((sleeve.grain-.53)/(sleeve.grain.max()-.53), 0., 1.)
    top = plum((-.143, .068, -.04), (.807, .748, .726), VELVET, 24, nap=.022, e=.925, kind=KNIT)
    dye(top, SCARLET, .31+.48*top.p[:, 1])
    parts = [sleeve, top]
    # The folded sleeves leave the paws free to rotate. Each welt rides a single arm section.
    p = v3(.237, -.415, .126)
    axis = unit(v3(.446, -.83, .43))
    spin = orient(Y, axis)
    for y, r, tube, tone in ((-.192, .713, .047, GOLD), (.11, .677, .040, GILT)):
        edge = ring(p+y*axis, r, tube, tone, spin, 32, 7, kind=METAL)
        parts += rigid_pin([edge], .251+y*.42)
    wide = fleece_roll(p, (.674, .654), .111, spin=spin, n=38, squash=1.18, nap=.042)
    parts += rigid_pin([wide], .251)
    return parts


def tailor_body(lion):
    lion.add("body", "", BODY, belly(), whole=True)
    for side, suffix in SIDES:
        lion.add("foot_"+suffix, "", hand(SOLE, side), paired(foot(side < 0), side))
        lion.add("arm_"+suffix, "body", hand(SHOULDER, side)-BODY, paired(arm(), side))
        lion.add("paw_"+suffix, "", hand(PAW, side), paired(paw(side > 0), side))
