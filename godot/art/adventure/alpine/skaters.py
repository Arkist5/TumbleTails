"""Frozen pond, skate tracery, and two snowfolk on a winter date."""
import math

import numpy as np

from enamel import TAU, Kit, box, line, mix, rng, smooth, spin, surface, turn
from firs import skating_tree
from gorge import POND, sample, streak
from village import bunting, lantern, medallion


def snowfolk(red):
    doll = Kit()
    scarf = "ee4e46" if red else "29a6c2"
    spin(doll, (0, 0, 0), [(0.47, 0), (0.76, 0.32), (0.83, 0.79), (0.57, 1.28), (0.27, 1.42)], 9,
         ["5274a3", "8aabcf", "bcd6ea", "c2ddec", "8299c6"])
    spin(doll, (0, 0, 0), [(0.32, 1.26), (0.6, 1.61), (0.52, 2.06), (0.28, 2.22)], 9,
         ["95abcd", "cee0ef", "dce9f1", "b6cce8"])
    spin(doll, (0, 0, 0), [(0.54, 1.14), (0.65, 1.24), (0.56, 1.43)], 9, scarf)
    box(doll, (0.24, 1.03, 0.721), (0.235, 0.75, 0.112), scarf, turn(roll=0.3))
    for side in (-1, 1):
        medallion(doll, (side*0.215, 1.84, 0.555), 0.072, 0.13, "253055", sides=6)
        line(doll, [(0.5*side, 0.79, 0), (1.14*side, 1.31, 0.08), (1.23*side, 1.58, 0.1)],
             [0.104, 0.084, 0.049], "5a3b46", 4)
    spin(doll, (0, 1.64, 0.5), [(0.131, 0), (0, 0.61)], 7, "fb7a31",
         basis=turn(pitch=math.pi/2))
    if red:
        spin(doll, (0, 1.99, 0), [(0.75, 0), (0.76, 0.12), (0.46, 0.13), (0.51, 0.77), (0, 0.81)],
             9, "31335c", basis=turn(roll=-0.15))
        spin(doll, (0, 1.99, 0), [(0.52, 0.18), (0.521, 0.34)], 9, scarf, basis=turn(roll=-0.15))
    else:
        spin(doll, (0, 2.04, 0), [(0.53, 0), (0.55, 0.18), (0.26, 0.43), (0, 0.52)],
             9, ["2592b4", "38bbcb", "437dbc", "3566b1"])
        spin(doll, (0, 2.57, 0), [(0, -0.16), (0.226, 0), (0, 0.22)], 7, "e2ebfb")
    return doll


def ice(kit, bank, snow):
    x0, z0, y = POND
    radius = [0, 0.31, 0.62, 0.80, 0.865, 0.90, 0.96, 1.04, 1.17, 1.26]
    a, u = np.meshgrid(np.arange(56)*(TAU/56), radius)
    x = x0 + np.cos(a)*14.3*u
    z = z0 + np.sin(a)*8.05*u
    h = y+np.interp(u, radius, [0, 0, 0, 0, 0.05, 0.18, 0.41, 0.55, 0.39, -0.15])
    h += smooth(0.87, 1.06, u)*(0.14*np.sin(6*a+0.2)+0.13*np.cos(9*a))
    c = mix("3875a0", "6cbace", smooth(0.07, 1, u+0.11*np.sin(x*0.5-z*0.34)))
    c = mix(c, "accde4", smooth(0.86, 0.97, u))
    around = np.stack([sample(bank, snow[..., i], x, z) for i in range(3)], -1)
    c = mix(c, around, smooth(0.84, 1.055, u))
    surface(kit, np.stack([x, h, z], -1), c, wrap=True, reverse=True)
    # A pair of loose figure eights, with a silver flick off the right toe.
    for dx in (0, 0.42):
        t = np.linspace(-0.19, TAU-0.47, 72)
        streak(kit, x0+dx+np.sin(t)*10.56, z0+np.sin(2*t)*3.66+0.4*np.sin(t),
               y+0.043+0.02*dx, 0.073 if dx == 0 else 0.036, "b0dbea")
    rand = rng(729)
    for i in range(17):
        x, z = rand.uniform(-8.6, 8.6), rand.uniform(-5.2, 5.2)
        t = np.linspace(-1, 1, 5)
        streak(kit, x0+x+t*rand.uniform(0.51, 2.36), z0+z+0.07*np.sin(3*t),
               y+0.012+i*0.001, (1-t*t)*rand.uniform(0.04, 0.26),
               rand.choice(["7fbdd7", "82bfd6", "477fb1", "589cb8"]))
    for dx in (-10.3, -4.75, 5.4, 10.6):
        dist = 7.01*(1-(dx/14.3)**2)**0.5
        for i in range(5):
            t = np.linspace(-1, 1, 4)
            streak(kit, x0+dx+t*rand.uniform(0.32, 1.18), z0+dist-i*0.58+t*0.21,
                   y+0.051, (1-t*t)*rand.uniform(0.08, 0.21), ("ffbb73", "e4b49d", "d9b0b4")[i%3])
    for red, x, z, yaw in [(True, -1.99, 0.8, -0.46), (False, 0.44, 0.18, 0.46)]:
        at = (x0+x, y+0.082, z0+z)
        spin(kit, at, [(1.57, -0.02), (0, 0)], 10, ["5695b4", "2d507f"])
        kit.merge(snowfolk(red), turn(math.pi+yaw, roll=0.12 if red else -0.09)*(1.29 if red else 1.06), at)


def gathering(kit, stamps, forbidden):
    forbidden.append(skating_tree(kit, stamps))
    posts = [(5.1, 34), (7.5, 43.1), (16.1, 46.1), (26.7, 46.1), (35.2, 35.96)]
    strand = [lantern(kit, stamps, x, z, pole=3.25) for x, z in posts]
    for i in range(3):
        bunting(kit, strand[i], strand[i+1], 6)
    forbidden.extend((x, z, 2.47) for x, z in posts)
