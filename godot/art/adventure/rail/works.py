"""Midnight Express coachworks. Metres, Y up, +X down the track, +Z outboard."""
import sys
from pathlib import Path

import numpy as np

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent / "atlas"))
from carving import (  # noqa: E402
    ENAMEL, GILT, GODOT as GODOT, I, SATIN, TAU, X as X, Z, Toy, ambient,
    clean as clean, joins, make_object, rgb, soft_path, stock, tree_of, turn, vertex_normals,
)

UP = np.array(((1., 0, 0), (0, 0, 1), (0, -1, 0)))
BOW = turn(TAU / 4)
TWINS = (-1, 1)
GLASS, LAMP = 3, 4
CAR_AXLES = (-3.72, 0, 3.72)
DRIVERS = (-5.28, -1.76, 1.76, 5.28)

# Dark blue enamel in several values. Almost-black is reserved for recesses.
BLACK, CARBON, IRON, STEEL, PEWTER = map(rgb, ("171733", "252941", "46506c", "8291a4", "b7cccf"))
ABYSS, NIGHT, INK, BLUE, AZURE = map(rgb, ("132242", "193463", "224b7b", "3366a5", "568eb8"))
PORT, RED, CORAL, POPPY, ROSE = map(rgb, ("7c2039", "bc2135", "ef4034", "ff5439", "ff8968"))
COCOA, OAK, CHESTNUT, HONEY, MAPLE = map(rgb, ("572738", "90462e", "b76537", "e39955", "f8bc70"))
BRONZE, COPPER, BRASS, GOLD, PALE = map(rgb, ("895036", "cc7734", "eba03d", "ffc651", "ffe799"))
PARCHMENT, CREAM, MILK = map(rgb, ("ffe0b0", "fff0cc", "fffbea"))
DEEP, TEAL, SEA, AQUA, MINT = map(rgb, ("135168", "207a88", "3da8ad", "7bcdd0", "b2ece1"))


def blend(a, b, t):
    t = np.asarray(t)[..., None]
    return a * (1 - t) + b * t


def corners(w, h, r, steps=3):
    """Rounded rectangle, CCW, with the same vertex order at every inset."""
    assert 0 < r < min(w, h) * 0.5
    arc = np.linspace(0, TAU/4, steps + 1)
    xy = []
    for i, (sx, sy) in enumerate(((1, 1), (-1, 1), (-1, -1), (1, -1))):
        theta = i * TAU/4 + arc
        xy.append(np.stack((sx*(w/2-r) + r*np.cos(theta), sy*(h/2-r) + r*np.sin(theta)), 1))
    return np.vstack(xy)


def grid(count, rows):
    a = np.arange(count * rows).reshape(rows, count)[:-1, :-1].ravel()
    b, c, d = a + 1, a + count + 1, a + count
    return np.vstack((np.stack((a, b, c), 1), np.stack((a, c, d), 1)))


class Rail(Toy):
    def patch(self, positions, paint, finish=SATIN):
        """A rectangular grid of painted points. Winding follows row then column."""
        v = np.asarray(positions)
        c = np.broadcast_to(paint, v.shape)
        self.add(v.reshape(-1, 3), grid(v.shape[1], v.shape[0]), c.reshape(-1, 3), (1, finish))

    def moulding(self, at, rings, paint, finish=ENAMEL, spin=I, steps=3, close=False):
        """Follow a stepped section around a rectangular frame. Each ring is w,h,r,z."""
        rows = []
        for w, h, r, z in rings:
            p = corners(w, h, r, steps)
            rows.append(np.column_stack((p, np.full(len(p), z))))
        n = len(rows[0])
        v = np.vstack(rows)
        f = joins(n, len(rows))
        if close:
            a = np.arange(n)
            b = np.roll(a, -1)
            t = len(v) - n
            f = np.vstack((f, np.stack((b, a, np.full(n, len(v))), 1),
                           np.stack((a+t, b+t, np.full(n, len(v)+1)), 1)))
            v = np.vstack((v, (0, 0, rings[0][3]), (0, 0, rings[-1][3])))
        self.add(v @ spin.T + at, f, paint, (1, finish))

    def lip(self, at, w, h, r, width, height, paint, finish=GILT, spin=I, steps=3):
        """A raised border with sloping inside and outside edges."""
        inset = min(width * 0.23, height*0.45)
        rings = [(w-2*b, h-2*b, max(0.006, r-b), z) for b, z in
                 [(0, 0), (inset, height), (width-inset, height), (width, 0)]]
        self.moulding(at, rings, paint, finish, spin, steps)

    def stud(self, at, radius, paint=GOLD, finish=GILT, spin=I, n=8):
        self.turned(at, [(1, -0.24), (1, 0.12), (0.78, 0.42), (0, 0.5)],
                    paint, finish, n, spin @ Z, radius)

    def board(self, at, size, paint, r=0.089, finish=SATIN, steps=2):
        """A rounded block with the broad face upwards. Size stays in world axes."""
        self.box(at, (size[0], size[2], size[1]), paint, r, finish, UP, steps)

    def bent(self, path, radius, colour=GOLD, finish=GILT, n=8):
        """A handrail or pressure line with elbows formed around a mandrel."""
        self.pipe(soft_path(path, 3), radius, colour, finish, n)


def badge(wings=True):
    """The Express crest, an enamel star between pairs of brass speed lines."""
    g = Rail()
    if wings:
        for side in TWINS:
            for y, length in [(0.092, 0.545), (-0.063, 0.39), (-0.2, 0.22)]:
                u = length / 2
                g.plaque(((0.352+u)*side, y, 0),
                         [(side*x, h) for x, h in [(-u, -0.052), (u-0.065, -0.052),
                                                   (u, 0.059), (-u, 0.059)]],
                         0.067, GOLD, 0.016, GILT)
    g.drum((0, 0, 0.011), 0.431, 0.109, BRASS, 0.026, GILT, spin=Z)
    g.drum((0, 0, 0.068), 0.359, 0.071, NIGHT, 0.017, spin=Z)
    g.star((0, 0, 0.127), 0.284, GOLD)
    return g


def wheel():
    """One enamel surface for all rotating wheels. The crank is fitted in game."""
    g = Rail()
    g.turned((0, 0, 0), [(0.786, -0.183), (0.926, -0.22), (0.97, -0.22), (1, -0.19),
                         (1, 0.072), (0.965, 0.118), (0.837, 0.118), (0.786, 0.06),
                         (0.786, -0.183)], CARBON, n=28, spin=Z)
    g.turned((0, 0, 0), [(0.743, -0.09), (0.822, -0.123), (0.888, 0.114), (0.871, 0.144),
                         (0.79, 0.144), (0.752, 0.086), (0.743, -0.09)], CORAL, n=28, spin=Z)
    g.turned((0, 0, 0), [(0.925, 0.114), (0.921, 0.127), (0.891, 0.127), (0.888, 0.115)],
             BRASS, n=28, spin=Z)
    # Flared spoke roots and a deep, shaded inner face.
    for i in range(8):
        rot = turn(roll=TAU*i/8)
        g.plaque(rot @ (0, 0.515, -0.006), [(0.125, 0.294), (0.085, 0.165), (0.077, -0.161),
                                           (0.105, -0.307), (-0.105, -0.307), (-0.077, -0.161),
                                           (-0.085, 0.165), (-0.125, 0.294)],
                 0.197, CORAL, 0.027, ENAMEL, rot)
        g.c[-1] *= np.where(g.v[-1][:, 2:3] < 0, 0.55, 1)
    g.turned((0, 0, 0), [(0, -0.218), (0.265, -0.218), (0.311, -0.17), (0.311, 0.093),
                         (0.278, 0.148), (0, 0.148)], RED, n=16, spin=Z)
    g.turned((0, 0, 0), [(0.245, 0.138), (0.245, 0.181), (0.201, 0.219), (0, 0.219)],
             BRASS, n=16, spin=Z)
    return g


def materials():
    finishes = stock()
    for mat, name, rough, metal in zip(finishes, ("Painted timber", "Enamel", "Rolled brass"),
                                       (0.55, 0.299, 0.294), (0.0, 0.135, 0.55)):
        mat.name = "Express " + name
        node = mat.node_tree.nodes["Principled BSDF"]
        node.inputs["Roughness"].default_value = rough
        node.inputs["Metallic"].default_value = metal
    for name, shade, power in [("Warm windows", "ffab58", 0.68), ("Headlight", "ffdf93", 1.0)]:
        mat = finishes[ENAMEL].copy()
        mat.name = "Express " + name
        node = mat.node_tree.nodes["Principled BSDF"]
        node.inputs["Metallic"].default_value = 0.0
        node.inputs["Roughness"].default_value = 0.4
        node.inputs["Emission Color"].default_value = (*rgb(shade), 1)
        node.inputs["Emission Strength"].default_value = power
        finishes.append(mat)
    return finishes


def finish(title, model, palette, samples):
    """Carry soft contact shadow into the moving scene. Leave glowing glass alone."""
    if samples:
        v, f, _, uv = model.arrays()
        exposure = ambient(v, vertex_normals(v, f), tree_of([model]),
                           rays=samples, reach=0.35 if title == "wheel" else 0.95)
        light = 1 - (1 - exposure[:, None]) * (0.55, 0.61, 0.57)
        light[uv[:, 1] >= GLASS] = 1
        model.c[0] *= light
    return make_object(title, model, palette, 0)
