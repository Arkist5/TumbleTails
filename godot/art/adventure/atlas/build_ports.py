"""Carved souvenirs for the Adventure chart.

Run from the repository root with Blender 5.2.
    blender -b --factory-startup --threads 2 -P godot/art/adventure/atlas/build_ports.py
Append '-- proof=qa/ports.png px=215' for a CPU camera proof instead of exporting.
'source=glb' proofs the exported file. 'spin=0.315' matches a selected stop's turn.
Run with regular Python and --check to check the dimensions and triangle budget.
"""
import math
from pathlib import Path
import sys

import numpy as np

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
from carving import (
    AQUA, BLUE, BUTTER, COCOA, ENAMEL, GILT, GODOT, GOLD, HONEY, I, ICE, INK, JADE,
    LILAC, MILK, MINT, MOSS, NIGHT, OAK, PLUM, RED, ROSE, RUBY, SATIN, TAU,
    TOAST, VERMILION, VIOLET, WHITE, X, Z, Toy, base, circle, clean, make_object,
    proof, rgb, soft_path, stock, turn,
)

OUT = GODOT / "adventure/chart/ports.glb"


def heart(g, at, radius, paint, spin=I):
    t = np.arange(24) * TAU / 24
    xy = np.stack((16 * np.sin(t)**3,
                   13*np.cos(t) - 5*np.cos(2*t) - 2*np.cos(3*t) - np.cos(4*t)), 1)
    g.plaque(at, xy * radius / 16, 0.43 * radius, paint, radius * 0.12, ENAMEL, spin)


def strawberry():
    """Turned fruit with a curved collar of six leaves and little golden pips."""
    b = Toy()
    shape = [(0, 0), (0.093, 0.012), (0.149, 0.058), (0.222, 0.158), (0.25, 0.231),
             (0.255, 0.294), (0.238, 0.36), (0.186, 0.405), (0.089, 0.428), (0, 0.423)]
    b.turned((0, 0, 0), shape, RED, n=24)
    h = b.v[-1][:, 1:2] / 0.43
    b.c[-1] = (0.74 + 0.35 * h) * RED + (1 - h) * 0.085 * ROSE
    for j, (y, r, count, slope) in enumerate([(0.092, 0.176, 7, 0.52), (0.195, 0.237, 9, 0.31),
                                               (0.30, 0.253, 10, -0.09)]):
        for i in range(count):
            a = (i + j * 0.6) * TAU / count
            b.orb(circle(a, r, y), (0.014, 0.025, 0.011), BUTTER, n=6, rows=5, spin=turn(a, slope))
    for i in range(6):
        leaf = Toy()
        leaf.plaque((0, 0, 0), [(0, 0.08), (0.06, 0.04), (0.078, -0.018),
                                (0.057, -0.068), (0, -0.138), (-0.057, -0.068),
                                (-0.078, -0.018), (-0.06, 0.04)], 0.031,
                    JADE if i % 2 else MOSS, 0.01)
        a = TAU * i / 6 + 0.16
        b.place(leaf, circle(a, 0.074, 0.441), turn(a, -1.2 if i % 2 else -1.70))
    b.pipe(soft_path([(0, 0.421, 0), (0, 0.48, -0.015), (0.046, 0.54, -0.023)]),
           np.linspace(0.038, 0.022, 7), MOSS, n=8)
    return b


def bakery():
    g = base(RUBY, JADE)
    # Biscuit foundations and a little mint door with a heart cut in the glass.
    g.box((0, 0.607, -0.028), (1.20, 0.837, 0.887), MILK, 0.092)
    g.box((0, 0.245, -0.028), (1.28, 0.125, 0.966), OAK, 0.049)
    g.box((0, 1.023, -0.028), (1.29, 0.126, 0.966), COCOA, 0.049)
    for side in (-1, 1):
        for z in (-0.429, 0.373):
            g.box((side*0.564, 0.636, z), (0.116, 0.73, 0.123), TOAST, 0.03)
    g.arch((0, 0.532, 0.444), 0.466, 0.676, 0.085, COCOA)
    g.arch((0, 0.517, 0.484), 0.388, 0.618, 0.055, AQUA)
    g.arch((0, 0.511, 0.506), 0.327, 0.561, 0.033, MOSS)
    g.arch((0, 0.507, 0.522), 0.3, 0.526, 0.026, JADE)
    heart(g, (0, 0.607, 0.544), 0.111, COCOA)
    heart(g, (0, 0.609, 0.557), 0.088, BUTTER)
    g.orb((0.099, 0.421, 0.554), 0.036, GOLD, GILT, n=10)
    for i in range(3):
        g.box((0, 0.217 - i*0.012, 0.566 + 0.12*i),
              (0.494 - i*0.05, 0.076 - 0.014*i, 0.114), MILK, 0.024)
    for side in (-1, 1):
        pane = Toy()
        pane.arch((0, 0, 0), 0.257, 0.422, 0.060, COCOA)
        pane.arch((0, 0, 0.028), 0.203, 0.364, 0.038, BUTTER)
        pane.box((0, 0, 0.052), (0.029, 0.352, 0.018), TOAST, 0.006, steps=1)
        pane.box((0, 0.031, 0.053), (0.204, 0.029, 0.024), TOAST, 0.006, steps=1)
        pane.box((0, -0.21, 0.052), (0.284, 0.045, 0.12), OAK, 0.011, steps=1)
        g.place(pane, (0.383*side, 0.595, 0.421))
        g.place(pane, (0.601*side, 0.621, -0.032), turn(side*TAU/4), (1.91, 1.29, 1))
    # A single run of round scallops under the curved cherry and cream canopy.
    for i in range(-4, 5):
        colour = MILK if i % 2 else RED
        x = i * 0.151
        canopy = [(0.149, 0.009), (0.141, 0.058), (0.106, 0.106), (0.056, 0.135),
                  (-0.059, 0.157), (-0.131, 0.158), (-0.15, 0.115),
                  (-0.058, 0.05), (0.082, -0.014), (0.144, -0.014)]
        g.plaque((x, 0.998, 0.527), np.array(canopy) - (0, 0.08),
                 0.153, colour, 0.005, ENAMEL, turn(-TAU/4))
        g.arch((x, 0.88, 0.654), 0.15, 0.137, 0.057, colour, spin=turn(roll=math.pi))
    # Cutaway sponge, jam, then a thick cap of icing with a soft wavy edge.
    g.drum((0, 1.123, 0), 0.735, 0.136, rgb("e3a158"), 0.03, SATIN, n=40)
    g.drum((0, 1.192, 0), 0.749, 0.068, RUBY, 0.02, n=40)
    g.drum((0, 1.274, 0), 0.738, 0.118, rgb("ffbc6a"), 0.023, SATIN, n=40)

    def drizzle(v, a, row):
        depth = (0.057 + 0.023*np.sin(3*a)) * (np.cos(16*a) + 1)/2
        v[:, 1] -= depth * np.choose(row, [1, 1, 1, 0.52, 0, 0, 0, 0])
        return v

    g.turned((0, 0, 0), [(0.712, 1.322), (0.749, 1.303), (0.773, 1.314), (0.779, 1.379),
                         (0.77, 1.427), (0.73, 1.464), (0.688, 1.473), (0, 1.473)],
             WHITE, n=96, shape=drizzle)

    def rosette(v, a, row):
        v[:, (0, 2)] *= (1 + 0.21 * np.cos(6*a - 0.59*row))[:, None]
        return v

    for i in range(14):
        a = TAU*(i + 0.5)/14
        if i in (4, 5):
            continue
        at = circle(a, 0.595, 1.467)
        g.turned(at, [(0, 0), (0.084, 0), (0.097, 0.042), (0.075, 0.084), (0.01, 0.143), (0, 0.145)],
                 MILK if i % 2 else ROSE, n=18, shape=rosette)
        if i % 2:
            g.orb(at + (0, 0.115, 0), 0.048, RED, n=8, rows=5)
    g.place(strawberry(), (-0.091, 1.45, 0.013), turn(0.47, -0.074, 0.185), 1.12)
    # A flue made of chocolate squares, with the last puff shaped like a heart.
    for i in range(3):
        g.box((0.45, 1.467 + i*0.095, -0.326), (0.228, 0.099, 0.239),
              COCOA if i != 1 else OAK, 0.015, ENAMEL)
    g.box((0.45, 1.748, -0.326), (0.294, 0.094, 0.297), COCOA, 0.02, ENAMEL)
    g.box((0.45, 1.797, -0.326), (0.17, 0.009, 0.174), INK, 0.003)
    g.orb((0.45, 1.836, -0.326), 0.039, WHITE, SATIN, n=8, rows=5)
    heart(g, (0.513, 1.965, -0.34), 0.10, WHITE, turn(0.47, -0.4, -0.19))
    # Sugared shrubs around the doorstep and down the sides.
    for side in (-1, 1):
        for x, z, size in [(0.793, -0.146, 0.157), (0.754, 0.123, 0.193),
                           (0.69, 0.35, 0.116), (0.526, 0.51, 0.12), (0.36, 0.596, 0.093)]:
            g.orb((side*x, 0.20, z), (size, size, size), MINT if z > 0.2 else JADE, n=10, rows=6)
        for x, z, size in [(0.468, 0.587, 0.057), (0.595, 0.477, 0.065), (0.791, 0.21, 0.083)]:
            g.orb((x*side, 0.301, z), size, RED, n=8, rows=6)
    return g


def driving_wheel():
    """Eight-spoke painted wooden wheel, axle along +X."""
    g = Toy()
    g.drum((0, 0, 0), 0.99, 0.45, INK, 0.065, n=24, spin=X)
    g.drum((0.218, 0, 0), 0.882, 0.076, RUBY, 0.028, n=24, spin=X)
    g.hoop((0.248, 0, 0), 0.807, 0.082, VERMILION, ENAMEL, n=24, spin=X)
    for i in range(8):
        end = X @ circle(i * TAU/8, 0.78)
        front = np.array((0.273, 0, 0))
        g.rod(front + 0.26*end, front + end, 0.079, VERMILION, n=6)
    g.drum((0.316, 0, 0), 0.332, 0.203, HONEY, 0.05, GILT, n=12, spin=X)
    g.drum((0.418, 0, 0), 0.234, 0.104, GOLD, 0.04, GILT, n=12, spin=X)
    return g


def express():
    g = base(NIGHT, MOSS)
    engine = Toy()
    for z in np.linspace(-0.729, 0.729, 7):
        length = 1.18 - 0.398 * (z / 0.729)**4
        engine.box((0, 0.2, z), (length, 0.061, 0.15), OAK, 0.014, steps=1)
    for side in (-1, 1):
        engine.box((side*0.358, 0.239, 0), (0.085, 0.063, 1.705), ICE, 0.014, GILT)
    engine.box((0, 0.51, 0), (0.676, 0.267, 1.44), NIGHT, 0.06)
    engine.box((0, 0.645, -0.036), (0.924, 0.136, 1.536), VERMILION, 0.04, ENAMEL)
    engine.box((0, 0.704, -0.036), (0.931, 0.031, 1.501), GOLD, 0.009, GILT)
    wheel = driving_wheel()
    for side in (-1, 1):
        centres = []
        for z, r in [(-0.48, 0.249), (0.015, 0.224), (0.463, 0.19)]:
            centre = (side*0.414, 0.27+r, z)
            engine.place(wheel, centre, I if side > 0 else turn(math.pi), r)
            centre = (side*0.531, 0.257 + r, z)
            centres.append(centre)
            engine.drum(centre, 0.046, 0.066, GOLD, 0.009, GILT, n=10, spin=X)
        engine.beam(centres[0], centres[-1], 0.047, 0.045, BUTTER, GILT)
        for z in (0.537, -0.58):
            engine.drum((side*0.32, 0.605, 0.765 if z > 0 else -0.837),
                        0.085, 0.104, INK, 0.021, spin=Z)

    # Front pilot has a projecting central nose and swept-back slats.
    for side in (-1, 1):
        def pilot(t):
            return (side*0.464*t, 0.303, 0.932-0.179*t)

        engine.beam(pilot(0), pilot(1), 0.092, 0.071, VERMILION, ENAMEL, 0.019)
        for j in range(5):
            t = j / 4
            if j or side == 1:
                engine.beam(pilot(t), (side*0.359*t, 0.601, 0.724),
                            0.054, 0.046, HONEY if j in (0, 4) else VERMILION, ENAMEL)

    # Cab with warm light behind the arched windows and a curved metal roof.
    engine.box((0, 1.017, -0.522), (0.833, 0.638, 0.535), NIGHT, 0.054, ENAMEL)
    for side in (-1, 1):
        for z in (-0.754, -0.294):
            engine.box((0.406*side, 1.027, z), (0.07, 0.624, 0.063), VERMILION, 0.017)
        pane = Toy()
        pane.arch((0, 0, 0), 0.352, 0.452, 0.057, GOLD, GILT)
        pane.arch((0, -0.004, 0.03), 0.282, 0.381, 0.046, COCOA)
        pane.arch((0, -0.005, 0.054), 0.233, 0.336, 0.035, BUTTER)
        pane.box((0, -0.006, 0.073), (0.031, 0.322, 0.021), HONEY, 0.006)
        engine.place(pane, (0.41*side, 1.049, -0.521), turn(side*TAU/4))
        engine.place(pane, (0.264*side, 1.07, -0.258), I, (0.75, 0.9, 1))
    # Two concentric curved eaves, with a gilded rim along the underside.
    for y, w, h, d, colour in [(1.279, 0.507, 0.065, 0.636, GOLD),
                               (1.322, 0.525, 0.108, 0.679, VERMILION)]:
        xs = np.linspace(-w, w, 11)
        roof = [(x, h/2 + 0.069*(1 - (x/w)**2)) for x in xs]
        roof.extend([(w, -h/2+0.011), (w-0.015, -h/2), (0, -h/2),
                     (-w+0.015, -h/2), (-w, -h/2+0.011)])
        engine.plaque((0, y + h/2, -0.525), roof, d, colour, 0.015)
    # Boiler and bands. The large star on the smokebox is the Express badge.
    engine.drum((0, 0.975, 0.178), 0.35, 0.912, NIGHT, 0.034, n=32, spin=Z)
    for z in (-0.151, 0.139, 0.438):
        engine.drum((0, 0.975, z), 0.36, 0.054, GOLD, 0.012, GILT, n=28, spin=Z)
    for side in (-1, 1):
        engine.rod((0.348*side, 0.943, -0.253), (0.348*side, 0.943, 0.537), 0.023, HONEY, GILT)
        engine.rod((0.312*side, 0.787, -0.253), (0.312*side, 0.787, 0.537), 0.043, GOLD, GILT)
    engine.drum((0, 0.975, 0.607), 0.37, 0.135, GOLD, 0.026, GILT, n=32, spin=Z)
    engine.drum((0, 0.975, 0.683), 0.315, 0.081, INK, 0.03, n=32, spin=Z)
    engine.hoop((0, 0.975, 0.72), 0.236, 0.019, HONEY, n=28, spin=Z)
    engine.star((0, 0.975, 0.744), 0.19, GOLD)
    for i in range(12):
        a = TAU * i / 12
        engine.orb((0.271*math.cos(a), 0.975 + 0.271*math.sin(a), 0.723),
                   0.017, BUTTER, GILT, n=6, rows=5)
    # Bell, headlamp and the flared funnel.
    engine.turned((0, 1.282, -0.044), [(0, 0), (0.118, 0), (0.137, 0.06), (0.118, 0.084),
                                      (0.08, 0.149), (0.074, 0.178), (0, 0.192)], GOLD, GILT)
    engine.orb((0, 1.477, -0.044), 0.043, HONEY, GILT, n=10, rows=5)
    engine.drum((0, 1.357, 0.591), 0.112, 0.161, VERMILION, 0.031, spin=Z)
    engine.hoop((0, 1.357, 0.668), 0.098, 0.02, GOLD, n=18, spin=Z)
    engine.orb((0, 1.357, 0.679), (0.089, 0.089, 0.048), MILK, n=16)
    engine.turned((0, 1.279, 0.322), [(0, 0), (0.156, 0), (0.164, 0.058), (0.113, 0.093),
                                      (0.111, 0.198), (0.191, 0.308), (0.197, 0.347),
                                      (0.137, 0.351), (0.127, 0.304), (0, 0.304)], NIGHT)
    engine.drum((0, 1.334, 0.322), 0.157, 0.052, HONEY, 0.012, GILT, n=24)
    engine.drum((0, 1.468, 0.322), 0.131, 0.045, GOLD, 0.012, GILT, n=24)
    engine.hoop((0, 1.613, 0.322), 0.177, 0.042, GOLD, n=24, sides=8)
    for x, y, z, radius in [(-0.028, 1.692, 0.333, 0.071), (-0.109, 1.792, 0.31, 0.082),
                            (-0.179, 1.889, 0.21, 0.113), (-0.206, 1.935, 0.019, 0.159),
                            (-0.173, 1.957, -0.214, 0.135), (-0.127, 1.955, -0.434, 0.105),
                            (-0.053, 1.929, -0.646, 0.056)]:
        engine.orb((x, y, z), (radius, radius, 1.11*radius), WHITE, SATIN, n=14, rows=9)
    g.place(engine, spin=turn(-0.37))
    return g


def jolly_bear():
    """Raised ivory inlay. The crossed bones are tucked under a teddy-bear skull."""
    g = Toy()
    for side in (-1, 1):
        ends = [np.array((t*0.237, -0.191 + side*t*0.105, 0.019)) for t in (-1, 1)]
        g.rod(*ends, 0.032, WHITE, n=8)
        for p in ends:
            for t in (-1, 1):
                g.orb(p + (-side*t*0.013, t*0.027, 0), (0.039, 0.036, 0.032), WHITE, n=8, rows=6)
        g.drum((0.169*side, 0.174, 0.024), 0.079, 0.064, WHITE, 0.019, n=16, spin=Z)
        g.drum((0.169*side, 0.174, 0.058), 0.047, 0.03, INK, n=14, spin=Z)
    g.orb((0, 0.082, 0.052), (0.207, 0.192, 0.066), WHITE, n=20, rows=11)
    for i in (-1, 0, 1):
        g.box((i*0.062, -0.089, 0.073), (0.054, 0.091, 0.053), MILK, 0.013, ENAMEL)
    for side in (-1, 1):
        g.orb((0.086*side, 0.069, 0.108), (0.059, 0.068, 0.024), INK,
              n=16, rows=8, spin=turn(0.19*side, roll=0.25*side))
    heart(g, (0, -0.009, 0.114), 0.031, INK)
    g.hoop((0.181, -0.042, 0.062), 0.052, 0.016, GOLD, n=16, spin=Z)
    return g


def topsail():
    g = Toy()

    def z(x, y):
        return (0.248 - 0.33*(x/0.99)**2 - 0.44*(y-1.354)**2)

    def cloth(u, v):
        s = 2*u - 1
        x = s * (0.591 - 0.096*math.sin(math.pi*v))
        y = 0.853 + 0.918*v + (0.099 - 0.079*v)*(1 - s*s)
        return x, y, z(x, y)

    border = g.cloth(cloth, 17, 14, rgb("1a234a"))
    for curve in border:
        g.pipe(curve, 0.014, GOLD, GILT)
    g.rod((-0.685, 1.778, 0.046), (0.685, 1.778, 0.046), 0.035, OAK)
    for side in (-1, 1):
        g.orb((side*0.672, 1.778, 0.046), 0.048, GOLD, GILT, n=10, rows=6)
        g.rod((side*0.61, 1.774, 0.046), (side*0.84, 0.819, 0.01), 0.011, COCOA)
        for v in (0.16, 0.83):
            x, y, _ = cloth(0.5 + 0.413*side, v)
            g.star((x, y, z(x, y) + 0.014), 0.051, GOLD, points=4)
    emblem = jolly_bear()
    for part in emblem.v:
        part[:, 1] += 1.387
        part[:, 2] += z(part[:, 0], part[:, 1]) + 0.014
    g.place(emblem)
    return g


def bay():
    g = base(BLUE, rgb("1bcadc"))
    ship = Toy()

    def keel(v, _, row):
        q = v[:, 0]
        v[:, 1] += 0.204*q*q + 0.053*q**3
        v[:, 2] *= 0.423 - 0.088*q
        return v

    # Three carved strakes wrap around the deck, rising up to the bowsprit.
    for paint, finish, profile in (
        (COCOA, SATIN, [(0, 0.105), (0.51, 0.137), (0.711, 0.261), (0.771, 0.37), (0, 0.37)]),
        (HONEY, GILT, [(0.728, 0.314), (0.779, 0.331), (0.791, 0.379), (0.779, 0.387)]),
        (OAK, SATIN, [(0.743, 0.357), (0.79, 0.371), (0.848, 0.53), (0.865, 0.604), (0, 0.604)]),
        (RUBY, ENAMEL, [(0.834, 0.551), (0.876, 0.568), (0.871, 0.64), (0.807, 0.64)]),
        (GOLD, GILT, [(0.863, 0.606), (0.896, 0.617), (0.898, 0.661), (0.86, 0.681), (0.828, 0.653)]),
        (TOAST, SATIN, [(0.835, 0.642), (0.842, 0.662), (0.765, 0.663), (0.506, 0.663),
                       (0.28, 0.663), (0, 0.663)])):
        ship.turned((0, 0, 0), profile, paint, finish, n=36, shape=keel)
    for x in (-0.549, -0.211, 0.155, 0.491):
        y = 0.473 + 0.204*x*x + 0.053*x**3
        z = math.sqrt(0.824**2 - x*x) * (0.423 - 0.088*x)
        for side in (-1, 1):
            rotation = turn((0 if side > 0 else math.pi) + side * (0.6*x + 0.065), 0.148) @ Z
            ship.drum((x, y, side*z), 0.085, 0.056, INK, 0.005, spin=rotation, n=16)
            ship.hoop((x, y, side*(z+0.026)), 0.079, 0.017, GOLD, spin=rotation, n=16)
    # The aft cabin and the gold flash on the prow flank the dark sail.
    ship.box((-0.663, 0.809, 0), (0.301, 0.208, 0.47), COCOA, 0.029)
    ship.box((-0.667, 0.926, 0), (0.355, 0.061, 0.51), GOLD, 0.018, GILT)
    ship.box((-0.669, 0.964, 0), (0.363, 0.045, 0.528), RUBY, 0.014, ENAMEL)
    for x in (-0.725, -0.604):
        ship.arch((x, 0.819, 0.236), 0.081, 0.118, 0.027, BUTTER)
    ship.rod((0.664, 0.754, 0), (1.016, 1.038, 0), 0.034, OAK)
    ship.orb((1.032, 1.057, 0), 0.056, GOLD, GILT, n=10)
    ship.rod((0.972, 1.003, 0), (-0.05, 1.866, -0.024), 0.011, COCOA)
    ship.rod((-0.05, 0.651, -0.024), (-0.05, 2.036, -0.024), 0.041, TOAST)
    ship.drum((-0.05, 0.693, -0.024), 0.081, 0.073, OAK)
    ship.hoop((-0.05, 0.722, -0.024), 0.061, 0.014, GOLD, n=16)
    for z in (-0.202, -0.089, 0.089, 0.202):
        xs = np.linspace(-0.563, 0.582 if abs(z) > 0.13 else 0.758, 11)
        ship.pipe([(x, 0.665+0.204*x*x+0.053*x**3, z) for x in xs], 0.0055, OAK, SATIN, n=5)
    for x in (-0.423, 0.423, 0.596):
        z = math.sqrt(0.865**2 - x*x) * (0.423 - 0.088*x)
        y = 0.654 + 0.204*x*x + 0.053*x**3
        for side in (-1, 1):
            ship.drum((x, y+0.025, side*z), 0.028, 0.069, COCOA, n=10)
            ship.orb((x, y+0.061, side*z), 0.033, GOLD, GILT, n=10, rows=6)
    ship.orb((-0.05, 2.044, -0.024), 0.053, GOLD, GILT, n=12)
    ship.place(topsail(), (-0.05, 0, -0.024), turn(0.064))
    ship.plaque((-0.316, 1.937, -0.024), [(-0.25, 0.041), (-0.11, 0.107), (0.241, 0.074),
                                           (0.241, -0.063), (-0.08, -0.048), (-0.27, -0.109),
                                           (-0.168, -0.003)], 0.042, RED, 0.011)
    g.place(ship, (0, 0, -0.083), turn(0.146))

    # Cut-water, bow wave and a shark's fin leaving two ripples.
    for side in (-1, 1):
        for x, z, size in [(-0.705, 0.185, 0.14), (-0.467, 0.284, 0.128), (-0.228, 0.302, 0.098),
                           (0.028, 0.302, 0.107), (0.233, 0.246, 0.108), (0.497, 0.23, 0.142),
                           (0.731, 0.116, 0.176), (0.837, 0.058, 0.093)]:
            g.orb((x, 0.187, side*z - 0.106*x-0.043), (size, size*0.65, size*0.72),
                  ICE if x < 0.7 else WHITE, n=10, rows=5)
    g.drum((0.449, 0.19, 0.529), 0.269, 0.033, WHITE, 0.009, scale=(1, 1, 0.406))
    g.drum((0.448, 0.208, 0.529), 0.196, 0.027, AQUA, 0.008, scale=(1, 1, 0.387))
    g.plaque((0.449, 0.328, 0.529),
             [(-0.184, -0.134), (-0.109, 0.028), (-0.022, 0.129), (0.116, 0.204),
              (0.147, 0.186), (0.116, 0.064), (0.127, -0.047), (0.176, -0.134)],
             0.103, NIGHT, 0.019, ENAMEL, turn(0.184))
    for i, (x, z) in enumerate([(-0.693, 0.451), (-0.423, 0.569), (-0.041, 0.734), (0.158, 0.476)]):
        g.orb((x, 0.193, z), (0.111 - i*.009, 0.011, 0.028), WHITE, n=8, rows=5)
    return g


def cog():
    """The maker's mark above the factory door."""
    face = Toy()
    angles = np.arange(40) * TAU/40
    radii = np.where(np.isin(np.arange(40) % 4, (0, 1)), 0.245, 0.203)
    outline = np.stack((np.sin(angles)*radii, np.cos(angles)*radii), 1)
    face.plaque((0, 0, 0), outline, 0.078, GOLD, 0.013, GILT)
    face.drum((0, 0, 0.043), 0.167, 0.04, HONEY, 0.012, GILT, spin=Z)
    face.drum((0, 0, 0.064), 0.142, 0.035, NIGHT, 0.012, spin=Z)
    face.star((0, 0, 0.09), 0.111, BUTTER)
    return face


def chimney():
    g = Toy()
    for i in range(5):
        t = 0.195*i
        g.turned((0, t, 0), [(0, 0), (0.175-0.042*t, 0), (0.168-0.042*t, 0.196),
                             (0.152-0.042*t, 0.2), (0, 0.2)], RED if i % 2 == 0 else MILK)
    g.drum((0, 0.033, 0), 0.203, 0.115, HONEY, 0.014, GILT)
    g.drum((0, 0.967, 0), 0.163, 0.085, NIGHT, 0.014)
    g.hoop((0, 1.007, 0), 0.145, 0.031, GOLD, n=20, sides=8)
    g.drum((0, 1.004, 0), 0.117, 0.025, INK)
    return g


def claw():
    """Opposed brass jaws carry the star block out over the loading dock."""
    g = Toy()
    g.box((0, 0, 0), (0.455, 0.455, 0.455), VERMILION, 0.051, ENAMEL, steps=3)
    for side in range(4):
        g.star(circle(side*TAU/4, 0.232), 0.171, MILK, ENAMEL, turn(side*TAU/4))
    g.turned((0, 0.451, 0), [(0, 0), (0.157, 0), (0.188, 0.063), (0.196, 0.116),
                            (0.177, 0.153), (0.11, 0.2), (0, 0.2)], RED)
    g.drum((0, 0.47, 0), 0.187, 0.066, NIGHT)
    g.drum((0, 0.502, 0), 0.2, 0.036, GOLD, 0.011, GILT, n=24)
    g.drum((0, 0.654, 0), 0.088, 0.082, HONEY, 0.012, GILT)
    for side in (-1, 1):
        pivot = np.array((0.119*side, 0.468, 0.057))
        elbow = np.array((0.329*side, 0.285, 0.057))
        tip = np.array((0.325*side, 0.045, 0.057))
        tooth = np.array((0.242*side, -0.029, 0.057))
        g.beam(pivot, elbow, 0.103, 0.106, GOLD, GILT, 0.023)
        g.beam(elbow, tip, 0.084, 0.096, GOLD, GILT, 0.019)
        g.beam(tip, tooth, 0.079, 0.091, GOLD, GILT, 0.016)
        g.drum(elbow, 0.067, 0.125, NIGHT, 0.012, spin=Z)
        g.drum(elbow + (0, 0, 0.064), 0.036, 0.023, BUTTER, 0.006, GILT, n=12, spin=Z)
        g.drum(tooth, 0.046, 0.115, NIGHT, 0.011, n=12, spin=Z)
    return g


def factory():
    teal = rgb("0ca59f")
    deep = rgb("005868")
    trim = rgb("5fe8d2")
    g = base(deep, rgb("34729a"), n=36)
    hall = Toy()
    # The stepped workshop. The loading bay is surrounded by copper pipes.
    hall.box((0, 0.643, 0), (0.963, 0.944, 0.791), teal, 0.077)
    hall.box((0, 0.274, 0), (0.996, 0.153, 0.842), deep, 0.033, ENAMEL)
    hall.box((0, 1.06, 0), (1.036, 0.141, 0.885), deep, 0.051)
    hall.box((0, 1.108, 0), (1.072, 0.054, 0.911), GOLD, 0.016, GILT)
    hall.box((0, 1.144, 0), (1.026, 0.054, 0.873), trim, 0.017)
    hall.arch((0, 0.514, 0.421), 0.512, 0.617, 0.075, GOLD, GILT)
    hall.arch((0, 0.503, 0.46), 0.412, 0.542, 0.061, deep)
    hall.arch((0, 0.485, 0.492), 0.364, 0.503, 0.041, NIGHT)
    for side in (-1, 1):
        x = 0.441*side
        hall.drum((x, 0.683, 0.371), 0.05, 0.756, HONEY, 0.008, GILT, n=12)
        for y in (0.362, 0.967):
            hall.drum((x, y, 0.371), 0.061, 0.063, GOLD, 0.008, GILT, n=12)
        window = Toy()
        window.arch((0, 0, 0), 0.189, 0.394, 0.059, deep)
        window.arch((0, 0, 0.028), 0.135, 0.343, 0.031, BUTTER)
        window.box((0, -0.013, 0.046), (0.136, 0.024, 0.025), HONEY, 0.006, steps=1)
        window.box((0, -0.192, 0.033), (0.201, 0.033, 0.094), GOLD, 0.01, GILT, steps=1)
        hall.place(window, (0.332*side, 0.743, 0.402), scale=(0.75, 1, 1))
        for z in (-0.211, 0, 0.211):
            hall.place(window, (0.482*side, 0.744, z), turn(side*TAU/4))
        hall.rod((0.511*side, 0.415, -0.389), (0.511*side, 0.415, 0.387), 0.039, HONEY, GILT)
    hall.drum((0, 1.083, 0.456), 0.264, 0.185, deep, 0.023, spin=Z, n=30)
    hall.place(cog(), (0, 1.083, 0.573))
    stack = chimney()
    hall.place(stack, (-0.248, 1.133, 0.069), scale=(0.995, 0.818, 0.995))
    hall.place(stack, (0.046, 1.133, -0.189), scale=(0.776, 0.582, 0.776))
    g.place(hall, (-0.401, 0, -0.115), turn(0.186), scale=(0.974, 1, 1))

    # Articulated jib, rope and swinging load. Leave sky between it and the factory.
    foot = np.array((0.010, 1.18, 0.058))
    shoulder = np.array((0.025, 1.712, 0.058))
    tip = np.array((0.725, 1.925, -0.048))
    g.drum(foot, 0.143, 0.136, NIGHT, 0.021)
    g.drum(foot + (0, 0.057, 0), 0.16, 0.059, GOLD, 0.017, GILT)
    g.beam(foot, shoulder, 0.157, 0.146, HONEY, GILT, 0.025)
    g.beam(shoulder, tip, 0.154, 0.147, GOLD, GILT, 0.024)
    g.beam(foot + (0, 0.157, 0), shoulder*0.5 + tip*0.5, 0.066, 0.084, HONEY, GILT)
    for place in (shoulder, tip):
        g.drum(place, 0.117, 0.196, NIGHT, 0.024, spin=Z)
        g.drum(place + (0, 0, 0.092), 0.088, 0.039, RED, 0.011, spin=Z)
        g.drum(place + (0, 0, 0.115), 0.051, 0.032, BUTTER, 0.007, GILT, n=10, spin=Z)
    for x in (-0.031, 0.031):
        g.rod(tip + (x, -0.052, 0), tip + (x, -0.379, 0), 0.016, NIGHT)
    rotation = turn(0.224, roll=-0.101)
    g.place(claw(), tip - rotation @ (0, 0.644, 0) - (0, 0.322, 0), rotation)
    # A miniature conveyor carrying more play blocks into the light.
    g.box((-0.086, 0.29, 0.531), (1.19, 0.203, 0.381), deep, 0.066, ENAMEL)
    g.box((-0.086, 0.302, 0.718), (1.169, 0.13, 0.034), HONEY, 0.06, GILT)
    for x in np.linspace(-0.587, 0.411, 9):
        g.drum((x, 0.353, 0.541), 0.059, 0.391, ICE, 0.012, GILT, n=10, spin=Z)
        g.drum((x, 0.319, 0.744), 0.031, 0.028, NIGHT, 0.007, n=8, spin=Z)
    for x, paint in [(-0.388, VIOLET), (-0.112, AQUA)]:
        g.box((x, 0.521, 0.552), (0.23, 0.237, 0.23), paint, 0.024, ENAMEL)
        g.star((x, 0.521, 0.673), 0.082, MILK, ENAMEL)
    g.drum((0.627, 0.215, 0.016), 0.305, 0.099, NIGHT, 0.02, n=24)
    g.drum((0.627, 0.267, 0.016), 0.284, 0.037, teal, 0.009, n=24)
    g.hoop((0.627, 0.286, 0.016), 0.218, 0.019, GOLD, n=24)
    g.drum((0.627, 0.286, 0.016), 0.133, 0.018, trim, 0.009, n=20)
    return g


def banner():
    g = Toy()
    g.drum((0, 0.276, -0.064), 0.123, 0.147, PLUM, 0.027, n=12)
    g.drum((0, 0.35, -0.064), 0.117, 0.043, GOLD, 0.01, GILT, n=12)
    g.rod((0, 0.31, -0.064), (0, 1.344, -0.064), 0.04, HONEY, GILT)
    g.rod((-0.208, 1.258, 0), (0.208, 1.258, 0), 0.027, GOLD, GILT)
    for side in (-1, 1):
        g.orb((0.212*side, 1.258, 0), 0.042, GOLD, GILT, n=10, rows=6)
    g.turned((0, 1.309, -0.064), [(0, 0), (0.074, 0.075), (0, 0.175)], GOLD, GILT, n=6)

    def fabric(u, t):
        x = (u - 0.5) * 0.338
        y = 0.54 + 0.718*t + 0.137*(1-t)**3 * (1 - abs(2*u - 1))
        z = 0.011 + (0.124+0.034*math.cos(2*TAU*u)) * math.sin(math.pi*t)
        return x, y, z

    edge = g.cloth(fabric, 9, 9, RED)
    for i in (0, 1, 3):
        g.pipe(edge[i], 0.012, GOLD, GILT, n=6)
    g.star((0, 0.935, 0.17), 0.123, BUTTER, GILT, points=4, inner=0.412)
    return g


def crown():
    g = Toy()
    # A low dome of velvet makes the points read against each other from above.
    g.orb((0, 1.508, 0), (0.519, 0.247, 0.519), PLUM, SATIN, n=36, rows=13)
    g.hoop((0, 1.747, 0), 0.106, 0.024, GOLD)
    g.orb((0, 1.773, 0), (0.074, 0.081, 0.074), RED, n=12, rows=7)
    for i in range(8):
        a = TAU*(i + 0.5)/8
        g.pipe([circle(a, 0.516*math.sin(t), 1.508+0.248*math.cos(t))
                for t in np.linspace(0.18, math.pi/2, 10)], 0.014, VIOLET, n=6)
    g.drum((0, 1.292, 0), 0.643, 0.144, HONEY, 0.036, GILT, n=40)
    g.drum((0, 1.375, 0), 0.648, 0.079, PLUM, 0.02, ENAMEL, n=40)
    g.hoop((0, 1.341, 0), 0.641, 0.034, GOLD, n=40)

    def lobes(v, angle, row):
        # The eight raised tips flare outwards. A deep chamfer catches the key light.
        high = ((np.cos(8*angle) + 1)*0.5)**1.85
        warp = high * np.choose(row, [0, 0, 0, 0.28, 0.93, 1, 1, 0.94, 0, 0])
        v[:, 1] += 0.387*warp
        v[:, (0, 2)] *= 1 + 0.166*warp[:, None]
        return v

    g.turned((0, 0, 0), [(0.528, 1.376), (0.633, 1.376), (0.652, 1.403), (0.655, 1.467),
                         (0.662, 1.554), (0.646, 1.592), (0.568, 1.592), (0.548, 1.565),
                         (0.538, 1.407), (0.528, 1.376)], GOLD, GILT, n=96, shape=lobes)
    for i in range(8):
        a = TAU*i/8
        g.orb(circle(a, 0.711, 1.973), 0.066, GOLD, GILT, n=12, rows=7)
        mount = Toy()
        mount.plaque((0, 0, 0), [(0, 0.216), (0.175, 0), (0, -0.211), (-0.175, 0)],
                     0.079, HONEY, 0.023, GILT)
        mount.plaque((0, 0, 0.031), [(0, 0.192), (0.149, 0), (0, -0.189), (-0.149, 0)],
                     0.066, BUTTER, 0.02, GILT)
        mount.turned((0, 0, 0.051), [(0, 0), (0.123, 0), (0.124, 0.032), (0.06, 0.081), (0, 0.081)],
                     RED if i%2 == 0 else AQUA, ENAMEL, n=4, spin=Z, scale=(1, 1, 1.29))
        # Light enters the upper facets and falls away toward the lower corner.
        mount.c[-1] *= (0.77 + 0.42 * mount.v[-1][:, 1:2] / 0.16)
        g.place(mount, circle(a, 0.651, 1.562), turn(a), 1 if i%2 == 0 else 0.711)
        g.orb(circle(a+TAU/16, 0.655, 1.45), 0.035, MILK, n=8, rows=6)
    return g


def throne():
    g = base(PLUM, VIOLET, n=28)
    palace = Toy()
    # Concentric tiers recall the crumbling arena. Stairs lead to the king's gate.
    palace.hoop((0, 0.182, 0), 0.846, 0.021, GOLD, n=40)
    palace.drum((0, 0.212, 0), 0.737, 0.088, PLUM, 0.027, n=24)
    palace.drum((0, 0.25, 0), 0.683, 0.071, GOLD, 0.018, GILT, n=24)
    palace.turned((0, 0, 0), [(0, 0.272), (0.648, 0.272), (0.63, 0.357), (0.552, 0.413),
                             (0.504, 1.09), (0.593, 1.209), (0, 1.209)], VIOLET, SATIN, n=32)
    palace.hoop((0, 0.359, 0), 0.607, 0.037, LILAC, ENAMEL, n=32)
    palace.drum((0, 1.12, 0), 0.573, 0.099, PLUM, 0.021, n=32)
    palace.drum((0, 1.198, 0), 0.617, 0.094, LILAC, 0.019, n=32)
    for i in range(1, 8):
        a = TAU*i/8
        palace.drum(circle(a, 0.539, 0.719), 0.079, 0.725, PLUM, 0.014, n=10)
        for y in (0.436, 1.027):
            palace.drum(circle(a, 0.539, y), 0.096, 0.067, GOLD, 0.017, GILT, n=10)
        if 1 <= i <= 6:
            window = Toy()
            window.arch((0, 0, 0), 0.174, 0.426, 0.059, PLUM)
            window.arch((0, 0, 0.035), 0.095, 0.349, 0.053, BUTTER)
            palace.place(window, circle(a+TAU/16, 0.527, 0.753), turn(a+TAU/16))
    for z, width, top in [(0.744, 0.576, 0.231), (0.663, 0.518, 0.283), (0.584, 0.459, 0.343)]:
        palace.box((0, top-0.043, z+0.049), (width, 0.086, 0.128), GOLD, 0.021, GILT)
        palace.box((0, top-0.029, z+0.052), (width*0.26+0.166, 0.081, 0.132), RED, 0.012, SATIN)
    palace.arch((0, 0.674, 0.531), 0.594, 0.765, 0.196, PLUM)
    palace.arch((0, 0.673, 0.599), 0.536, 0.733, 0.119, GOLD, GILT)
    palace.arch((0, 0.638, 0.642), 0.437, 0.644, 0.074, INK)
    palace.arch((0, 0.631, 0.667), 0.375, 0.583, 0.048, RUBY)
    palace.box((0, 0.631, 0.692), (0.017, 0.567, 0.016), PLUM, 0.004, steps=1)
    palace.hoop((0, 0.64, 0.709), 0.099, 0.017, GOLD, n=16, spin=Z)
    palace.star((0, 0.64, 0.733), 0.064, BUTTER, GILT, points=4)
    for side in (-1, 1):
        for y in (0.413, 0.782):
            palace.orb((0.123*side, y, 0.698), 0.021, GOLD, GILT, n=8, rows=5)
        palace.place(banner(), (side*0.823, 0, 0.013), turn(side*0.098))
    palace.place(crown())
    g.place(palace, (0, 0, -0.051), turn(0.222))
    return g


def globe():
    """The last present: a snow globe with a yeti in it, half out of its wrapping."""
    g = base(BLUE, WHITE, n=28)
    toy = Toy()
    # Turned stand with brass bands and a name plate.
    toy.turned((0, 0, 0), [(0, 0.17), (0.655, 0.17), (0.69, 0.205), (0.672, 0.30), (0.585, 0.375),
                           (0.604, 0.45), (0.56, 0.50), (0, 0.50)], RUBY, ENAMEL, n=36)
    toy.hoop((0, 0.215, 0), 0.69, 0.031, GOLD, n=36)
    toy.hoop((0, 0.468, 0), 0.60, 0.029, GOLD, n=36)
    toy.plaque((0, 0.315, 0.668), [(-.2, -.062), (.2, -.062), (.235, 0), (.2, .062), (-.2, .062), (-.235, 0)],
               0.055, GOLD, 0.012, GILT, turn(pitch=-0.32))
    toy.star((0, 0.32, 0.705), 0.054, BUTTER, GILT, spin=turn(pitch=-0.32))
    # An open cage of glass: brass meridians with a pale back half, so the scene still reads.
    c = 1.115
    rim = [(0.655*math.sin(t), c-0.655*math.cos(t)) for t in np.linspace(0.36, 1.30, 7)]
    toy.turned((0, 0, 0), [(0, rim[0][1]), *rim, (0.60, rim[-1][1]+.004), (0, rim[-1][1]-.05)], ICE, ENAMEL, n=36)
    for side in (-1, 1):
        arc = [(side*0.672*math.sin(t), c-0.672*math.cos(t), 0) for t in np.linspace(0.36, math.pi, 15)]
        toy.pipe(soft_path(arc, 2), 0.026, ICE, ENAMEL, 8, caps=False)
    arc = [(0, c-0.672*math.cos(t), -0.672*math.sin(t)) for t in np.linspace(0.36, math.pi, 15)]
    toy.pipe(soft_path(arc, 2), 0.026, ICE, ENAMEL, 8, caps=False)
    toy.drum((0, c+0.692, 0), 0.105, 0.06, GOLD, 0.015, GILT, n=16)
    toy.orb((0, c+0.795, 0), 0.085, RED, ENAMEL, n=16, rows=10)
    # Snow and the pond.
    toy.orb((0, 0.92, 0), (0.60, 0.115, 0.60), WHITE, SATIN, n=28, rows=8)
    toy.drum((0.03, 1.025, 0.13), 0.35, 0.03, AQUA, 0.008, ENAMEL, n=28)
    for x, z, k in [(-0.38, -0.19, 1.0), (0.41, -0.22, 0.78)]:
        for j in range(3):
            w = (0.185-0.042*j)*k
            toy.turned((x, 0.985+0.125*j*k, z), [(0, 0), (w, 0), (w*0.93, 0.03), (w*0.35, 0.175*k), (0, 0.20*k)], JADE, SATIN, n=14)
        toy.orb((x, 1.445 if k == 1 else 1.355, z), 0.034, GOLD, GILT, n=8, rows=5)
    # Flurry, both paws up.
    toy.orb((0.0, 1.185, -0.02), (0.205, 0.215, 0.18), WHITE, SATIN, n=20, rows=12)
    toy.orb((0.0, 1.43, 0.01), (0.175, 0.155, 0.155), WHITE, SATIN, n=20, rows=12)
    toy.orb((0.0, 1.415, 0.105), (0.122, 0.098, 0.075), BLUE, SATIN, n=16, rows=9)
    toy.orb((0.0, 1.40, 0.18), (0.035, 0.027, 0.024), ROSE, ENAMEL, n=10, rows=6)
    toy.hoop((0, 1.305, 0.0), 0.14, 0.045, RED, SATIN, n=20)
    for side in (-1, 1):
        toy.orb((0.05*side, 1.452, 0.165), (0.024, 0.029, 0.018), WHITE, ENAMEL, n=10, rows=6)
        toy.orb((0.048*side, 1.449, 0.18), (0.012, 0.015, 0.010), INK, ENAMEL, n=8, rows=5)
        toy.beam((0.02*side, 1.485, 0.172), (0.088*side, 1.507, 0.158), 0.028, 0.03, NIGHT, SATIN)
        arm = [(0.15*side, 1.25, 0.02), (0.285*side, 1.36, 0.04), (0.315*side, 1.52, 0.06)]
        toy.pipe(soft_path(arm, 4), 0.058, WHITE, SATIN, 10)
        toy.orb((0.318*side, 1.545, 0.065), (0.075, 0.072, 0.066), ICE, SATIN, n=12, rows=8)
        toy.pipe(soft_path([(0.11*side, 1.54, -0.01), (0.19*side, 1.59, -0.01), (0.20*side, 1.675, 0)], 4), 0.030, COCOA, ENAMEL, 9)
        toy.orb((0.093*side, 1.012+.03, 0.115), (0.078, 0.05, 0.10), ICE, SATIN, n=12, rows=7)
    for i in range(13):
        a = i*2.4
        p = circle(a, 0.24+0.24*((i*5) % 7)/7, 1.20+0.38*((i*3) % 8)/8)
        toy.orb(p, 0.018+0.006*(i % 3), WHITE, ENAMEL, n=6, rows=4)
    g.place(toy, (0, 0, -0.03), turn(0.222))
    # Torn paper and a ribbon round the foot, and a stack of snowballs.
    for a, w, paint in [(-1.15, 0.30, RED), (-0.62, 0.24, VERMILION), (1.02, 0.29, RED)]:
        g.box(circle(a, 0.80, 0.232), (w, 0.05, 0.17), paint, 0.02, SATIN, turn(a)@turn(pitch=0.28))
    for p, r in [((0.60, 0.275, 0.55), 0.105), ((0.755, 0.262, 0.40), 0.090), ((0.665, 0.405, 0.475), 0.080)]:
        g.orb(p, r, WHITE, SATIN, n=16, rows=10)
    return g


PORTS = (bakery, express, bay, factory, throne, globe)


def main():
    args = dict(item.split("=", 1) for item in sys.argv[1:] if "=" in item)
    only = args.get("only")
    fixtures = [fn for fn in PORTS if not only or fn.__name__ in only.split(",")]
    assert fixtures, only
    check = "--check" in sys.argv
    if not check:
        import bpy
        bpy.ops.wm.read_factory_settings(use_empty=True)
        if args.get("source") == "glb":
            assert "proof" in args and not only
            bpy.ops.import_scene.gltf(filepath=str(OUT))
            proof([bpy.data.objects[fn.__name__] for fn in PORTS], args)
            return
        materials = stock()
    objects = []
    for fn in fixtures:
        model = clean(fn())
        v, f, _, uv = model.arrays()
        print(f"{fn.__name__:9s} {len(f):5d} tris   min {v.min(0).round(4)}   max {v.max(0).round(4)}")
        assert np.all(uv[f, 1] == uv[f[:, :1], 1]), "A triangle straddles different finishes"
        assert len(f) <= 32000
        assert np.all(np.abs(v[:, (0, 2)]) <= (1.1, 1))
        assert abs(v[:, 1].min()) < 1e-6 and 1.95 <= v[:, 1].max() <= 2.10
        if not check:
            objects.append(make_object(fn.__name__, model, materials, int(args.get("rays", 32))))
    if check:
        return
    if "proof" in args:
        proof(objects, args)
        return
    assert len(objects) == 6
    OUT.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=str(OUT), export_format="GLB", export_yup=True,
                              export_materials="EXPORT", export_animations=False, export_cameras=False,
                              export_lights=False, export_texcoords=False, export_tangents=False,
                              export_apply=False, export_extras=False, export_vertex_color="ACTIVE",
                              export_all_vertex_colors=False)


if __name__ == "__main__":
    main()
