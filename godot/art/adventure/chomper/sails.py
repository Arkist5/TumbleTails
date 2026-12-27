"""Padded hydrofoils, a forked tail and a bright pennant tied around the dorsal fin."""
from math import pi

import numpy as np

from cut import BLUE, COVE, DEEP, ICE, MILK, RED, SKY, TAIL, Shell, wash, wave
from loom import (KNIT, SIDES, Y, Z, along, angles, applique, braid, dash, dye, ease, frame, hand,
                  paired, plum, rounded, turn, unit, v3)

DORSAL = v3(0., .685, -.111)
FLIPPER = v3(.850, -.068, .102)
BURGUNDY = "a61243"

# Height, front and rear seam positions and thickness.
BACK_FIN = [
    (.317, -.281, -.281, .0), (.373, .114, -.707, .117), (.450, .302, -.875, .162),
    (.486, .362, -.897, .173), (.563, .425, -.836, .184), (.680, .473, -.767, .195),
    (.788, .49, -.738, .199), (.874, .472, -.711, .195), (.936, .421, -.683, .187),
    (1.081, .287, -.617, .175), (1.233, .135, -.541, .150),
    (1.383, -.034, -.502, .125), (1.510, -.186, -.510, .100),
    (1.591, -.303, -.527, .075), (1.650, -.412, -.520, .044),
    (1.664, -.482, -.482, .0)]

FLUKE = [
    (-.572, -2.185, -2.185, 0.), (-.565, -2.103, -2.234, .039),
    (-.539, -1.996, -2.256, .066), (-.486, -1.909, -2.243, .081),
    (-.433, -1.842, -2.151, .099), (-.352, -1.767, -2.027, .114),
    (-.266, -1.701, -1.952, .129), (-.171, -1.632, -1.906, .141),
    (-.049, -1.489, -1.869, .157), (.044, -1.435, -1.851, .167),
    (.151, -1.466, -1.886, .156), (.235, -1.526, -1.962, .148),
    (.371, -1.650, -2.083, .144), (.524, -1.777, -2.276, .131),
    (.603, -1.846, -2.334, .115), (.655, -1.916, -2.327, .111),
    (.716, -1.998, -2.366, .106), (.785, -2.098, -2.484, .091),
    (.852, -2.247, -2.515, .070), (.887, -2.372, -2.502, .041),
    (.897, -2.451, -2.451, 0.)]

# Spread, high point, leading and trailing edges, radius of the stuffing.
FLIP = [
    (.646, -.052, .041, .041, .0), (.723, -.056, .312, -.119, .099),
    (.866, -.065, .429, -.251, .154), (.986, -.091, .454, -.312, .166),
    (1.090, -.128, .416, -.338, .161), (1.199, -.183, .332, -.394, .148),
    (1.319, -.258, .21, -.485, .122), (1.445, -.323, .064, -.614, .105),
    (1.542, -.375, -.086, -.704, .092), (1.627, -.412, -.249, -.736, .082),
    (1.705, -.414, -.437, -.714, .069), (1.746, -.399, -.563, -.684, .042),
    (1.756, -.390, -.634, -.634, .0)]


def sail(ribs, tint, n=20, nap=.029):
    y, fore, aft, r = np.array(ribs).T[..., None]
    a = angles(n)
    c, s = np.cos(a), np.sin(a)
    p = np.stack((r*s*(1.+.109*c), y+c*0, .5*(fore+aft+c*(fore-aft))), -1)
    shell = Shell()
    shell.sew(p, tint(y, c), nap, lambda pts: pts*(1, 0, 0), loop=True)
    return shell.finish()


def dorsal():
    def dye_fin(y, c):
        shade = wash(DEEP, BLUE, ease(c*.58+.466))
        shade = wash(shade, COVE, .46*ease((c-.67)*3.2))
        return wash(shade, ICE, ease((y-1.51)*12.4))
    fin = sail(BACK_FIN, dye_fin, n=22, nap=.038)
    def floppy(p):
        p[:, 0] += .112*ease((p[:, 1]-1.16)*2.)
        return p
    return [fin.warp(floppy)]


def sleeve(a, y, pad):
    # Interpolate its own rounded section so a sloping ribbon hugs the curved sail.
    h, fore, aft, width = np.array(BACK_FIN).T
    y, a, pad = np.broadcast_arrays(y, a, pad)
    c = np.cos(a)
    y = y+.039*c+.007*np.sin(a*4.)
    lead, lee, r = (np.interp(y, h, column) for column in (fore, aft, width))
    return np.stack(((r+pad)*np.sin(a)*(1.+.109*c), y, .5*(lead+lee+c*(lead-lee+2*pad))), -1)


def kerchief():
    # A folded strip with a turned edge. A bright pennant is easy to pick out in the swell.
    edges = [(1.012, -.031), (1.003, .005), (1.015, .029), (1.043, .037),
             (1.108, .029), (1.178, .039), (1.209, .028), (1.224, .009), (1.215, -.031)]
    rim = edges+[edges[0]]
    y, loft = np.array(rim).T[..., None]
    a = angles(23)
    p = sleeve(a, y, loft)
    shade = wash(BURGUNDY, RED, np.array([.0, .08, .46, .92, .76, 1., .63, .20, .0, .0])[:, None])
    shell = Shell()
    shell.sew(p, shade, .008, lambda q: q*(1., 0., 0.), loop=True)
    parts = [shell.finish(KNIT)]
    # White sailor's dots in the red cloth.
    for angle in np.linspace(0, 2*pi, 16, endpoint=False):
        c = sleeve(angle, 1.106, .026)
        t = unit(sleeve(angle+.012, 1.106, .026)-c)
        up = unit(sleeve(angle, 1.114, .026)-c)
        n = unit(np.cross(t, up))
        parts.append(plum(c, (.027, .027, .019), MILK, 8, frame(n), KNIT))
    knot = v3(.015, 1.06, -.646)
    parts.append(plum(knot, (.141, .117, .138), RED, 14, turn(z=24), KNIT, nap=.011))
    for s in (-1., 1.):
        outline = rounded([(-.072, .0), (-.062, .215), (-.031, .327), (.044, .405),
                           (.073, .262), (.069, .137), (.056, .0)], 1)
        ribbon = applique((0, 0, 0), outline, .074, RED, kind=KNIT, rings=3)
        dye(ribbon, BURGUNDY, .5-np.sin(ribbon.p[:, 1]*6.)*.4)
        def flop(p):
            p[:, 0] += .046*np.sin(10*p[:, 1]) + .14*p[:, 1]
            p[:, 2] += .031*np.sin(8*p[:, 1])
            return p
        ribbon.warp(flop)
        parts.extend(along([ribbon], knot, turn(y=11*s, z=26)@turn(x=-74+26*s), 1.20))
    return parts


def flipper():
    x, y, lead, lee, r = np.array(FLIP).T[..., None]
    a = angles(20)
    c, s = np.cos(a), np.sin(a)
    p = np.stack([x+c*0., y+r*s+.26*r*c, .5*(lead+lee+c*(lead-lee))], -1)
    shade = wash(DEEP, COVE, ease(.39+.63*c))
    shade = wash(shade, ICE, ease((-.18-s)*3.4))
    shade = wash(shade, SKY, .63*ease((x-1.656)*18.))
    shell = Shell()
    shell.sew(p, shade, .035, lambda q: q*(0, 1, 0), loop=True)
    parts = [shell.finish()]
    # Two threads in the leading edge make it read as a folded ribbon.
    edge = p[3:-1, 0]-.006*Z
    parts.append(braid(edge, .027, ICE, KNIT, n=7, per=2, out=Y, caps=2))
    ridge = p[3:-1, 3]+.018*Y+.003*Z
    parts.append(braid(ridge, .012, BLUE, KNIT, n=6, per=2, out=Y))
    parts.append(dash(ridge+.009*Y, Y, ICE, .083, .009))
    return parts


def pelvic():
    # A much smaller second pair tucked just under the stern.
    section = np.array(FLIP)[[0, 2, 4, 6, 8, 10, 11, 12]]
    x, y, lead, lee, r = section.T[..., None]
    a = angles(12)
    c, s = np.cos(a), np.sin(a)
    p = np.stack([.318+.348*(x-.646)+c*0., -.306+.361*y+.525*r*s,
                  -.654+.247*(lead+lee+c*(lead-lee))], -1)
    shade = wash(ICE, COVE, .82*ease(s+.094))
    shell = Shell()
    shell.sew(p, shade, .022, lambda q: q*(0, 1, 0), loop=True)
    flap = shell.finish().swaying(wave)
    return [flap, flap.flip()]


def caudal():
    def tint(y, c):
        base = wash(DEEP, BLUE, .91*ease(c*.5+.6))
        base = wash(base, COVE, ease((c-.69)*3.4)*.60)
        base = wash(base, SKY, ease((-.014-y)*4.5)*ease((c-.51)*1.9))
        return wash(base, ICE, ease((y-.704)*13.0)+ease((-y-.423)*16.))
    return [sail(FLUKE, tint, n=22, nap=.032)]


def steer(toy):
    for s, side in SIDES:
        toy.add("fin_"+side, "body", hand(FLIPPER, s), paired(flipper(), s), whole=True)
    toy.add("dorsal", "body", DORSAL, dorsal()+kerchief(), whole=True)
    toy.add("tail", "body", TAIL, caudal(), whole=True)
