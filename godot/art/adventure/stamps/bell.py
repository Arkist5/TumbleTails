"""The lifting bell with three jewel lanterns, hinged brackets and a braided cable."""
from math import pi

import numpy as np

from bench import (AMBER, BRONZE, COPPER, ENAMEL, FACE, GILT, GOLD, HONEY, IRON, NIGHT, OCHRE,
                   OXBLOOD, PALE, PETROL, RED, RUBBER, SCARLET, SHINE, SLATE, STEEL, TEAL, WINE,
                   ZERO, Foundry, angles, around, rot, soft, turn, v)
from talon import HINGE, SIDE


def cantilever():
    m = Foundry()
    # Local X is the bearing axis. Work on a single plate, then make a handed pair.
    plate = soft([(-.21, .046), (-.158, .254), (.093, .426), (.339, .356), (.311, .105),
                  (.196, -.053), (.137, -.162), (.0, -.208), (-.129, -.171),
                  (-.192, -.07)], 2)
    m.panel(ZERO, plate, .12, BRONZE, .032, GILT, SIDE)
    m.panel((.053, .014, .0), plate*.827, .085, PETROL, .024, ENAMEL, SIDE)
    m.drum(v(.095, .0, .0), .165, .089, HONEY, .024, GILT, 22, SIDE@FACE)
    m.ridge(v(.127, 0., 0.), .136, .005, .019, PALE, spin=SIDE, n=19)
    m.drum(v(.136, .0, .0), .111, .035, IRON, .013, GILT, 16, SIDE@FACE)
    m.screw(v(.148, .0, .0), .086, SIDE, SHINE, theta=16., cross_slot=True)
    m.stud(v(.093, .215, -.01), .049, PALE, spin=SIDE)
    pair = Foundry()
    pair.twins(m, v(.235, 0., .0))
    return pair


def opal():
    m = Foundry()
    m.rollers(ZERO, [(.0, -.152), (.117, -.152), (.149, -.078), (.161, .006),
                     (.146, .086), (.113, .123), (.0, .123)],
              (BRONZE, GOLD, COPPER, HONEY, GOLD, PALE, GOLD), GILT, 19, FACE)
    m.drum(v(.0, .0, .094), .119, .063, WINE, .012, ENAMEL, 16, FACE)
    m.gem((.0, .0, .132), (.116, .116, .159), AMBER, finish=ENAMEL)
    return m


def drum(m):
    m.rollers(ZERO, [(.0, .154), (.293, .154), (.397, .084), (.546, -.044),
                     (.633, -.077), (.706, -.046), (.728, .024), (.728, .089),
                     (.664, .187), (.536, .307), (.0, .341)],
              (NIGHT, IRON, IRON, NIGHT, COPPER, HONEY, GOLD, PALE, GOLD, HONEY, BRONZE),
              GILT, 42)
    m.hoop((.0, .061, .0), .413, .037, TEAL, ENAMEL, 28)
    m.turned(ZERO, [(.659, -.006), (.749, .017), (.749, .157), (.608, .191)],
             RUBBER, ENAMEL, 48)
    m.warning(.7527, .029, .116, 22, OCHRE)
    m.hoop((.0, .166, .0), .724, .029, HONEY, GILT, 41)
    m.rollers(ZERO, [(.521, .142), (.721, .142), (.706, .223), (.632, .297),
                     (.538, .359), (.366, .431), (.247, .441), (.0, .441)],
              (WINE, OXBLOOD, RED, SCARLET, RED, OXBLOOD, RED, WINE), ENAMEL, 44)
    m.hoop((.0, .365, .0), .509, .022, GOLD, GILT, 34)
    for a in angles(12, pi/12):
        m.stud(around(a, .615, .317), .041, PALE, spin=turn(a)@rot(x=-55), n=8)
    m.rollers(ZERO, [(0., .381), (.326, .381), (.325, .448), (.303, .472), (.22, .481),
                     (.194, .534), (.162, .585), (.107, .610), (.0, .610)],
              (BRONZE, COPPER, HONEY, GOLD, HONEY, IRON, STEEL, SLATE, IRON), GILT, 26)
    m.hoop((0., .599, .0), .132, .028, COPPER, GILT, 23)
    # A recessed, padded dish at the top of the grip leaves room for ears.
    m.turned(ZERO, [(0., .091), (.208, .091), (.281, .065), (.327, .043),
                     (.371, .072), (.352, .165), (.0, .165)], PETROL, ENAMEL, 26)
    m.attach(opal(), v(0., .154, .0), FACE, size=.829)


def claw():
    m = Foundry()
    drum(m)
    bracket = cantilever()
    jewel = opal()
    for a in angles(3):
        m.attach(bracket, turn(a)@HINGE, turn(a))
        t = a+pi/3
        m.attach(jewel, around(t, .719, .093), turn(t)@rot(x=-9))
    return m


def claw_cable():
    """A one-metre sample. Stretch only this cord, keeping the rigid ferrules round."""
    m = Foundry()
    # One fluted surface with a copper tracer. Both ends are buried inside ferrules.
    t, a = np.meshgrid(np.linspace(.0, 1., 64), np.linspace(.0, 2*pi, 19), indexing="ij")
    a += 7*pi*t
    r = np.r_[np.tile([.079, .100, .098], 6), .079]
    bands = [IRON, SLATE, IRON, BRONZE, IRON, SLATE]
    paint = np.vstack([tone for shade in bands for tone in (NIGHT, shade, shade*.795)]+[NIGHT])
    m.patch(np.stack((r*np.sin(a), t, r*np.cos(a)), axis=-1), paint, GILT)
    return m
