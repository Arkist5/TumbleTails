"""Broad hand-rolled locks. The side cascades, chin and off-centre forelock bounce separately."""
from math import cos, sin

import numpy as np

from loom import (CARAMEL, CINNAMON, COCOA, CONKER, FLUFF, Z, ZERO, along, braid, dye, paired, plum,
                  turn, v3)

TOFFEE = "be5121"
SPICE = "9e371d"
ROOT = "72201c"
TIP = "e97831"


def curl(c, scale, spin, base, light, direction=1, length=6.57):
    """A tapered spiral laid over a cushion in front of the undercoat."""
    def pressure(u):
        u[:, 0] += direction*(.161*u[:, 1]**2-.12)
        return u
    q = plum(ZERO, (.95, .90, .827), base, 23, kind=FLUFF, nap=.056, warp=pressure)
    dye(q, COCOA, .12-.28*q.p[:, 1]-.29*q.p[:, 2])
    ribbon = []
    t = np.linspace(0, 1, 33)
    for k in t:
        a = -2.40+k*length
        r = .974-.81*k
        ribbon.append((direction*(r*cos(a)-.03), .933*r*sin(a), .22+.571*np.sin(k*1.483)))
    width = .315+.015*np.sin(t*6.3)-.213*t**3
    strand = braid(ribbon, width, light, FLUFF, n=11, per=1, caps=3, out=Z, nap=.047)
    dye(strand, base, .42-.37*strand.p[:, 1]-.32*strand.p[:, 2])
    return along([q, strand], c, spin, scale)


def wave(c, size, spin, color, direction=1, streak=True):
    """A broad pad drawn into a bent, pointed tip. Local +Y aims toward the point."""
    def shape(p):
        t = p[:, 1]
        p[:, 0] *= 1.-.255*t
        p[:, 2] *= 1.-.24*t
        p[:, 0] += direction*(.313*t*t+.083*t)
        return p
    lock = plum(ZERO, (1., 1., 1.), color, 22, kind=FLUFF, nap=.06, warp=shape)
    dye(lock, ROOT, .16-.37*lock.p[:, 1]-.12*lock.p[:, 2])
    parts = [lock]
    if streak:
        path = []
        for x, y in ((-.44, -.597), (-.431, -.294), (-.26, .12), (.02, .546), (.215, .819)):
            s = (x-.313*y*y-.083*y)/(1.-.255*y)
            z = np.sqrt(1.-s*s-y*y)*(1.-.24*y)
            path.append((x*direction, y, z+.028))
        lock_ = braid(path, (.079, .153, .148, .101, .033), color, FLUFF, n=8, nap=.046, out=Z)
        dye(lock_, TIP, .21+.17*lock_.p[:, 1])
        parts.append(lock_)
    return along(parts, c, spin, size)


def comb(parts):
    # The crown sits on the felt. Press the upper stuffing just below the hinge barrels.
    def flatten(p):
        t = np.maximum(0., p[:, 1]-1.935)
        p[:, 1] -= .532*np.where(t>.16, t-.08, t*t/.32)
        return p
    for q in parts:
        if q.p[:, 1].max() > 1.935:
            q.warp(flatten)
    return parts


def foundation():
    # The scalp sits behind the golden face. Scallop its rim to avoid an even circle.
    def rake(p):
        a = np.arctan2(p[:, 0], p[:, 1])
        p[:, 0] *= 1.+.052*np.cos(a*10.)-.118*p[:, 1]
        p[:, 1] += .045*np.cos(a*9.)*np.linalg.norm(p[:, :2], axis=1)
        return p
    mane = plum((0, .982, -.51), (2.064, 1.494, 1.243), CONKER,
                52, kind=FLUFF, nap=.078, warp=rake)
    dye(mane, ROOT, .31-.32*mane.p[:, 1])
    parts = [mane]
    for sign in (-1, 1):
        # Locks on the back overlap in two courses and turn around toward the ears.
        half = []
        half += wave((.683, .582, -1.343), (.648, .965, .536),
                     turn(x=1, y=148, z=-171), ROOT, -1)
        half += wave((1.422, .666, -.958), (.61, .906, .612),
                     turn(y=125, z=-147), SPICE)
        half += wave((1.32, 1.54, -.749), (.617, .821, .678),
                     turn(y=132, z=-116), CINNAMON, -1)
        half += curl((.807, 1.485, -1.292), (.676, .663, .569),
                     turn(y=152, z=-33), CONKER, CINNAMON, -1)
        half += wave((.593, 2.032, .219), (.554, .714, .617),
                     turn(y=29, z=-75), TOFFEE, 1)
        parts.extend(paired(half, sign))
    parts += wave((0, .595, -1.458), (.636, .957, .516), turn(y=180, z=179), CINNAMON, -1)
    parts += wave((-.048, 1.693, -1.374), (.63, .73, .50), turn(y=182, z=-161), TOFFEE)
    parts += curl((.085, 1.254, -1.679), (.592, .718, .364), turn(y=172, z=37),
                  CONKER, TOFFEE, -1, 6.79)
    return comb(parts)


def sideburn():
    # Three swept outer pads over two warmer cheek rolls.
    locks = wave((1.667, 1.212, -.146), (.584, .864, .652), turn(y=53, z=-68), CINNAMON)
    locks += wave((1.807, .680, -.102), (.613, .816, .689), turn(y=54, z=-88), TOFFEE)
    locks += wave((1.436, .127, .056), (.659, .781, .697), turn(y=25, z=-121), SPICE)
    locks += curl((1.562, 1.107, .530), (.552, .564, .514),
                  turn(x=-7, y=37, z=-38), CINNAMON, CARAMEL)
    locks += curl((1.440, .398, .546), (.597, .642, .53),
                  turn(x=9, y=23, z=-86), CONKER, TOFFEE, -1)
    locks += wave((.838, -.066, .553), (.586, .767, .569),
                  turn(x=6, y=31, z=-143), CINNAMON, -1)
    return locks


def fringe():
    # An unruly forelock peeps out below the crown.
    locks = wave((.735, 2.009, .619), (.373, .716, .406), turn(y=22, z=-65),
                 CINNAMON, -1)
    locks += wave((-.610, 2.021, .496), (.490, .725, .528), turn(y=-20, z=66),
                  TOFFEE)
    locks += curl((-.043, 2.063, .880), (.475, .336, .342), turn(x=-8, z=5),
                  CINNAMON, CARAMEL, 1, 6.83)
    return comb(locks)


def chin():
    parts = wave((-.357, -.361, .596), (.464, .56, .522), turn(y=-21, z=162), ROOT)
    parts += wave((.334, -.324, .581), (.475, .60, .519), turn(y=22, z=-151), CONKER)
    parts += curl((.025, -.372, .834), (.522, .431, .432), turn(x=14, z=-120),
                  CONKER, TOFFEE, 1, 6.30)
    return parts


def coiffure(lion):
    lion.add("mane", "head", ZERO, foundation())
    for s, suffix in ((1, "L"), (-1, "R")):
        pivot = v3(s*1.188, 1.319, .012)
        lion.add("curl_"+suffix, "head", pivot, along(paired(sideburn(), s), -pivot))
    pivot = v3(0, 2.181, .584)
    lion.add("quiff", "head", pivot, along(fringe(), -pivot))
    pivot = v3(0., .009, .421)
    lion.add("beard", "head", pivot, along(chin(), -pivot))
