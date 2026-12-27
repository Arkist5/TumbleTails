"""The hamster king and what goes with him: catapult, cake, pumpkin. One GLB, one node per part that moves.
Run: blender -b --factory-startup -P godot/art/castle/build_king.py [-- shots=<folder> [only=king|things]]
The king is modelled with 1 = his radius, standing on y = 0; the game scales him. Fur nodes (Torso, Head, Cheek*, Ear*,
Arm*, Cape*) carry the length of their pile in uv.y; everything else is painted as the README says."""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from sweets import *  # noqa: F403

sys.path.insert(0, os.path.join(HERE, "..", "animals"))
import sdf  # noqa: E402

ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
SHOTS = next((a[6:] for a in ARGS if a.startswith("shots=")), "")
ONLY = next((a[5:] for a in ARGS if a.startswith("only=")), "")

GOLDEN, TAN, SNOW = rgb("f2a03c"), rgb("cb7429"), rgb("ffe2b6")
SKIN, SKIN_DEEP = rgb("ff9fae"), rgb("ee6f88")
INK, BROW, MAW, TONGUE = rgb("2b1510"), rgb("8a4a1e"), rgb("6d1830"), rgb("ff7f93")
IVORY, ERMINE = rgb("fffbee"), rgb("fffaf4")

PARTS = {}  # name: (kit, parent, at)


def part(name, kit, parent=None, at=(0, 0, 0), basis=np.eye(3)):
    PARTS[name] = (kit, parent, np.asarray(at, float), np.asarray(basis, float))
    return kit


def mix(a, b, t):
    return np.asarray(a) + (np.asarray(b) - np.asarray(a)) * np.clip(t, 0, 1)[:, None]


def clay(sculpt, h, colour, pile=1.0):
    """colour(points) gives the paint; pile(points) how long the fur is, 0..1."""
    v, f = sculpt.mesh(h, 3)
    tris = np.vstack([f[:, [0, 1, 2]], f[:, [0, 2, 3]]])
    n = triangle_normals(v, tris)
    if (n[::37] * sdf.gradient(sculpt, v[tris].mean(1)[::37])).sum() < 0:
        tris = tris[:, ::-1]
    kit = Kit()
    kit.add(v, tris)
    kit.c[-1] = np.array(colour(v) if callable(colour) else np.broadcast_to(colour, (len(v), 3)), float)
    kit.uv[-1][:, 0] = 1.0
    kit.uv[-1][:, 1] = pile(v) if callable(pile) else pile
    return kit


def oval(p, at, size):
    """1 in the middle of an egg shape, 0 on its edge, below that outside."""
    return 1 - np.linalg.norm((p - np.asarray(at)) / np.asarray(size), axis=1)


# ---------------------------------------------------------------- the king
NECK = np.array([0, 1.37, 0.07])
EYE_AT, EYE_SIZE, EYE_YAW = (0.315, 0.45, 0.47), (0.185, 0.215, 0.185), 0.30
SHOULDER = (0.78, 0.98, 0.46)


def torso_shape(tail=True):
    s = sdf.Sculpt()
    s.add(sdf.ball((0, 0.78, -0.02), (0.98, 0.79, 0.90)), "torso")
    s.add(sdf.ball((0, 1.18, 0.0), (0.72, 0.50, 0.64)), "torso", 0.35)
    s.add(sdf.ball((0, 0.66, 0.25), (0.86, 0.66, 0.80)), "torso", 0.35)
    if tail:
        s.add(sdf.ball((0, 0.24, -0.93), (0.13, 0.12, 0.15)), "torso", 0.10)
    return s


def torso_reach(sculpt, angle, y):
    """How far out the body reaches at this height. Angle 0 is the back, growing toward his left."""
    way = np.stack([np.sin(angle), np.zeros_like(angle), -np.cos(angle)], -1)
    lo, hi = np.full(len(angle), 0.0), np.full(len(angle), 1.6)
    for _ in range(18):
        mid = (lo + hi) / 2
        p = way * mid[:, None]
        p[:, 1] = y
        out = sculpt(p) > 0
        hi, lo = np.where(out, mid, hi), np.where(out, lo, mid)
    return hi, way


def cape(sculpt, side):
    """A sheet over his back with a collar and an ermine edge: velvet outside, cream inside."""
    kit = Kit()
    wide, tall = 34, 8
    rows = []
    for j in range(tall + 1):
        t = j / tall
        reach = math.radians(142 - 46 * t ** 0.8)
        a = np.linspace(-reach, reach, wide + 1)
        y = 1.36 - 0.98 * t - (1 - t) * 0.10 * (1 - np.cos(a)) + 0.10 * t * (np.abs(a) / reach) ** 3
        r, way = torso_reach(sculpt, a, np.minimum(y, 1.40))
        r = np.maximum(r, 0.5) + 0.055 + 0.26 * t ** 1.6 + 0.045 * t * np.cos(a * 9)
        p = way * r[:, None]
        p[:, 1] = y
        rows.append(p)
    outer = np.vstack(rows)
    n = wide + 1
    faces = []
    for j in range(tall):
        for i in range(wide):
            a, b, c, d = j * n + i, j * n + i + 1, (j + 1) * n + i + 1, (j + 1) * n + i
            faces += [(a, b, c), (a, c, d)]
    faces = np.array(faces)
    if (triangle_normals(outer, faces) * (outer[faces].mean(1) - [0, 0.8, 0])).sum() < 0:
        faces = faces[:, ::-1]
    kit.add(outer, faces)
    fold = np.tile(0.5 + 0.5 * np.cos(np.linspace(-1, 1, n) * math.radians(120) * 9), tall + 1)
    kit.c[-1] = mix(TEAM[side][2], TEAM[side][0], 0.25 + 0.75 * fold)
    kit.uv[-1][:] = (1.0, 0.12)
    kit.add(outer * [0.97, 1, 0.97], faces[:, ::-1])
    paint(kit, CREAM, 0.12)
    edge = np.vstack([np.array(rows)[:, 0], rows[-1][1:-1], np.array(rows)[::-1, -1]])
    edge = np.vstack([edge[0:1], edge[1:-1:2], edge[-1:]])
    rope(kit, edge * [1.01, 1, 1.01], 0.095, ERMINE, 7, 0.9)
    # The collar lies round his neck, thickest behind.
    a = np.linspace(-math.pi * 0.95, math.pi * 0.95, 26)
    r, way = torso_reach(sculpt, a, np.full(26, 1.33) - 0.13 * (1 - np.cos(a)) * 0.5)
    ring = way * (r[:, None] + 0.02)
    ring[:, 1] = 1.38 - 0.20 * (1 - np.cos(a)) * 0.5
    rope(kit, ring, 0.115 + 0.035 * np.cos(a), ERMINE, 8, 0.8)
    for path, space, skip in ((edge, 3, 1), (ring, 3, 1)):
        for k in range(skip, len(path) - 1, space):
            out = path[k] * [1, 0, 1]
            out = out / np.linalg.norm(out)
            yaw = math.atan2(out[0], out[2])
            ball(kit, path[k] * [1.01, 1, 1.01] + out * 0.075 + np.array([0, 0.045, 0]), (0.026, 0.05, 0.03), INK, 0.35, turn(yaw), 6, 5)
    return kit


def hand():
    kit = Kit()
    ball(kit, (0, -0.63, 0.01), (0.135, 0.125, 0.105), SKIN, ICING, sides=14, rows=9)
    for k, x in enumerate((-0.095, -0.033, 0.033, 0.095)):
        ball(kit, (x * 1.08, -0.735 - 0.018 * (k in (1, 2)), 0.02), (0.046, 0.07, 0.05), SKIN, ICING, sides=7, rows=6)
    return kit


def crown():
    kit = Kit()
    r = 0.335

    def scallop(v, angle, row):
        out = v.copy()
        up = np.abs(np.cos(angle * 2.5)) ** 1.6
        high = np.isin(row, (4, 5, 6))
        out[high, 1] += up[high] * 0.20
        flare = 1 + 0.42 * np.clip(out[:, 1] - 0.05, 0, 1)
        out[:, 0] *= flare
        out[:, 2] *= flare
        return out

    turned(kit, (0, 0, 0), [(r - 0.03, 0.02), (r + 0.02, 0.0), (r + 0.035, 0.05), (r + 0.012, 0.11), (r + 0.012, 0.17), (r - 0.008, 0.20), (r - 0.03, 0.17), (r - 0.03, 0.02)], GOLD, 35, SHINY, shape=scallop)
    # A velvet cap puffs up inside it.
    turned(kit, (0, 0.02, 0), [(r - 0.03, 0.0), (r - 0.02, 0.09), (r * 0.80, 0.19), (r * 0.42, 0.245), (0.001, 0.255)], CHERRY, 26, ICING)
    for k in range(5):
        a = k * TAU / 5 + math.pi / 2
        way = np.array([math.cos(a), 0, math.sin(a)])
        ball(kit, way * r * 1.19 + [0, 0.415, 0], 0.055, GOLD, SHINY, sides=9, rows=7)
        fruit = (CHERRY, TEAM[0][2], TEAM[1][3], CHERRY, TEAM[0][2])[k]
        ball(kit, way * (r * 1.055) + [0, 0.155, 0], (0.062, 0.07, 0.036), fruit, SHINY, turn(math.atan2(way[0], way[2])), 10, 6)
        b = a + math.pi / 5
        way = np.array([math.cos(b), 0, math.sin(b)])
        ball(kit, way * (r * 1.04) + [0, 0.085, 0], (0.034, 0.034, 0.022), IVORY, SHINY, turn(math.atan2(way[0], way[2])), 7, 5)
    ball(kit, (0, 0.30, 0), 0.06, GOLD, SHINY, sides=12, rows=8)
    return kit


def curve(points, count=14):
    return sdf.spline(points, 0.1, max(2, count // max(1, len(points) - 1)))[0]


def king():
    body = torso_shape()

    def coat(p):
        c = mix(GOLDEN, TAN, smooth(0.15, -0.9, p[:, 2]) * 0.75)
        return mix(c, SNOW, smooth(-0.05, 0.08, np.maximum(oval(p, (0, 0.66, 1.0), (0.66, 0.80, 0.85)), oval(p, (0, 1.32, 0.60), (1.05, 0.42, 0.85)))))

    part("Torso", clay(body, 0.108, coat), None)
    for side in (0, 1):
        part("Cape%d" % side, cape(torso_shape(False), side), "Torso")
    for side in (0, 1):
        # A satin bow in the colour of his side: from the front it is what tells the two kings apart.
        bow, front, lean = Kit(), np.array([0, 1.13, 1.02]), -0.30

        def loop(v):
            out = v.copy()
            x = np.abs(v[:, 0]) / 0.19
            out[:, 1] *= 0.55 + 0.75 * x
            out[:, 2] += 0.03 * np.cos(v[:, 1] * 38) * x
            return out

        for s in (1, -1):
            ball(bow, front + [0.20 * s, 0.035, 0.0], (0.21, 0.135, 0.085), TEAM[side][0], 0.5, turn(0.30 * s, lean, 0.22 * s), 16, 9, loop)
            tail = [front + np.array(q) * [s, 1, 1] for q in ((0.03, -0.03, 0.0), (0.09, -0.15, 0.035), (0.17, -0.27, 0.045))]
            rope(bow, curve(tail, 8), np.linspace(0.055, 0.10, len(curve(tail, 8))), TEAM[side][2], 8, 0.5, squash=0.35)
        ball(bow, front + [0, 0.02, 0.05], (0.105, 0.105, 0.065), GOLD, SHINY, turn(0, lean), 16, 7)
        ball(bow, front + [0, 0.035, 0.097], (0.07, 0.07, 0.042), CHERRY, SHINY, turn(0, lean), 12, 7)
        part("Bow%d" % side, bow, "Torso")

    head = sdf.Sculpt()
    head.add(sdf.ball((0, 0.42, 0.0), (0.76, 0.60, 0.62)), "head")
    head.add(sdf.ball((0, 0.26, 0.10), (0.78, 0.40, 0.56)), "head", 0.2)
    head.both(lambda s: sdf.ball((0.105 * s, 0.215, 0.58), (0.165, 0.135, 0.17)), "head", 0.07)
    head.add(sdf.ball((0, 0.30, 0.55), (0.12, 0.12, 0.19)), "head", 0.08)
    head.add(sdf.ball((0, 0.035, 0.46), (0.17, 0.10, 0.17)), "head", 0.10)

    def face(p):
        x = np.abs(p[:, 0])
        c = mix(GOLDEN, TAN, smooth(0.70, 1.05, p[:, 1]) * 0.55 + smooth(-0.1, -0.6, p[:, 2]) * 0.6)
        q = np.stack([x, p[:, 1], p[:, 2]], -1)
        # Cream muzzle that runs up between the eyes, cream dots over them, cream jaw.
        light = np.maximum(oval(p, (0, 0.14, 0.60), (0.60, 0.27, 0.50)), oval(p, (0, 0.42, 0.62), (0.11, 0.36, 0.40)))
        light = np.maximum(light, oval(q, (0.34, 0.72, 0.45), (0.13, 0.075, 0.30)))
        light = np.maximum(light, np.minimum((0.17 - p[:, 1]) * 1.6, (p[:, 2] - 0.05) * 1.2))
        return mix(c, SNOW, smooth(-0.06, 0.10, light))

    def short(p):
        q = np.stack([np.abs(p[:, 0]), p[:, 1], p[:, 2]], -1)
        return np.clip(1 - 0.85 * smooth(-0.6, 0.0, oval(q, (EYE_AT[0], EYE_AT[1], 0.6), (0.24, 0.27, 0.3))) - 0.95 * smooth(-0.6, 0.1, oval(p, (0, 0.12, 0.70), (0.34, 0.32, 0.32))), 0.08, 1)

    part("Head", clay(head, 0.068, face, short), "Torso", NECK)
    for s, letter in ((1, "L"), (-1, "R")):
        pouch = sdf.Sculpt()
        pouch.add(sdf.ball((0.15 * s, 0.0, 0.08), (0.33, 0.29, 0.33)), "cheek")
        pouch.add(sdf.ball((0.19 * s, -0.10, 0.09), (0.29, 0.25, 0.29)), "cheek", 0.15)

        def rosy(p, s=s):
            c = mix(GOLDEN, SNOW, smooth(0.17, 0.02, p[:, 1] - 0.25 * (p[:, 2] - 0.1)))
            return mix(c, rgb("ffab9c"), 0.75 * smooth(0.0, 0.55, oval(p, (0.24 * s, 0.03, 0.40), (0.17, 0.13, 0.22))))

        part("Cheek" + letter, clay(pouch, 0.072, rosy), "Head", (0.36 * s, 0.20, 0.22))

        ear = Kit()

        def dish(v):
            out = v.copy()
            bowl = np.clip(1 - (v[:, 0] / 0.21) ** 2 - ((v[:, 1]) / 0.21) ** 2, 0, 1)
            out[:, 2] -= np.where(v[:, 2] > 0, bowl * 0.085, bowl * 0.02)
            return out

        ball(ear, (0, 0.15, 0), (0.22, 0.215, 0.07), GOLDEN, 0.55, sides=20, rows=13, shape=dish)
        v = ear.v[-1] - [0, 0.15, 0]
        ear.c[-1] = mix(GOLDEN, SKIN, smooth(0.80, 0.68, np.hypot(v[:, 0] / 0.22, v[:, 1] / 0.215)) * (v[:, 2] > -0.03))
        ear.uv[-1][:, 1] = np.where((ear.c[-1][:, 2] > 0.2), 0.12, 0.55)
        part("Ear" + letter, ear, "Head", (0.53 * s, 0.82, -0.02), turn(0.35 * s, 0, -0.55 * s))

        yaw = turn(EYE_YAW * s)
        eye = Kit()
        ball(eye, (0, 0, 0), 1.0, IVORY, SHINY, sides=22, rows=13)
        part("Eye" + letter, eye, "Head", (EYE_AT[0] * s, EYE_AT[1], EYE_AT[2]), yaw @ np.diag(EYE_SIZE))
        lid = Kit()
        up = [(math.cos(a) * 1.13, math.sin(a) * 1.13) for a in np.linspace(0.0, math.pi / 2 - 0.001, 6)]
        turned(lid, (0, 0, 0), [(1.0, 0.0)] + up, GOLDEN, 20, ICING)
        rim = np.array([[math.cos(a) * 1.12, 0.0, math.sin(a) * 1.12] for a in np.linspace(-0.25, math.pi + 0.25, 15)])
        rope(lid, rim, 0.075, INK, 6, ICING)
        part("Lid" + letter, lid, "Eye" + letter, (0, 0, 0), turn(0, -0.75))
        low = Kit()
        turned(low, (0, 0, 0), [(1.0, 0.0)] + [(r * 0.98, y * 0.98) for r, y in up], mix(GOLDEN, SNOW, np.array([0.7]))[0], 20, ICING)
        rope(low, rim, 0.05, BROW, 6, ICING)
        part("Low" + letter, low, "Eye" + letter, (0, 0, 0), turn(0, 0.95, math.pi))

        brow = Kit()
        path = curve([(-0.12, -0.012, 0.0), (0, 0.028, 0.01), (0.12, -0.02, -0.035)])
        rope(brow, path, 0.018 + 0.027 * np.sin(np.linspace(0.35, 2.8, len(path))), BROW, 8, CRUMB)
        part("Brow" + letter, brow, "Head", (0.315 * s, 0.745, 0.545), turn(0.42 * s, -0.35))

        arm = sdf.Sculpt()
        arm.add(sdf.tube([(0, 0.06, -0.02), (0, -0.20, 0.0), (0, -0.52, 0.0)], [0.185, 0.18, 0.135]), "arm")
        part("Arm" + letter, clay(arm, 0.062, lambda p: mix(GOLDEN, SNOW, smooth(-0.32, -0.46, p[:, 1])), lambda p: np.clip(smooth(-0.60, -0.48, p[:, 1]), 0.2, 0.8)), "Torso", np.array(SHOULDER) * [s, 1, 1])
        part("Hand" + letter, hand(), "Arm" + letter)

        foot = Kit()
        # He sits with his soles to the front.
        ball(foot, (0, 0.20, 0.0), (0.185, 0.25, 0.115), SKIN, ICING, sides=16, rows=9)
        ball(foot, (0, 0.145, 0.085), (0.115, 0.095, 0.045), SKIN_DEEP, ICING, sides=12, rows=6)
        for x, y in ((-0.125, 0.355), (-0.045, 0.415), (0.045, 0.415), (0.125, 0.355)):
            ball(foot, (x * 1.12, y + 0.02, 0.055), (0.056, 0.07, 0.065), SKIN, ICING, sides=8, rows=6)
            ball(foot, (x * 1.12, y + 0.01, 0.108), (0.028, 0.034, 0.022), SKIN_DEEP, ICING, sides=6, rows=5)
        part("Foot" + letter, foot, "Torso", (0.45 * s, 0.02, 0.98), turn(0.35 * s, 0.06, -0.18 * s))

    nose = Kit()

    def heart(v):
        out = v.copy()
        out[:, 0] *= 1 + 0.35 * v[:, 1] / 0.05
        return out

    ball(nose, (0, 0, 0), (0.088, 0.06, 0.055), rgb("ff7d95"), SHINY, sides=16, rows=10, shape=heart)
    part("Nose", nose, "Head", (0, 0.345, 0.745))
    teeth = Kit()
    for x in (-0.047, 0.047):
        pillow(teeth, (x, -0.075, 0), (0.088, 0.16, 0.05), IVORY, bevel=0.026, puff=0.012, step=0.09, stuff=SHINY)
    part("Teeth", teeth, "Head", (0, 0.13, 0.715), turn(0, 0.06))
    hairs = Kit()
    for s in (1, -1):
        for k in range(3):
            up = 0.06 - 0.055 * k
            path = curve([(0.17 * s, 0.22 + up * 0.5, 0.69), (0.42 * s, 0.25 + up * 1.6, 0.74), (0.72 * s, 0.22 + up * 3.0, 0.66)], 8)
            rope(hairs, path, np.linspace(0.009, 0.003, len(path)), SNOW, 4, ICING)
    part("Whiskers", hairs, "Head")
    smile = Kit()
    for s in (1, -1):
        rope(smile, curve([(0, 0.125, 0.735), (0.05 * s, 0.082, 0.733), (0.14 * s, 0.078, 0.712), (0.215 * s, 0.125, 0.665), (0.25 * s, 0.175, 0.62)], 16), 0.017, INK, 6, ICING)
    part("Smile", smile, "Head")
    pout = Kit()
    rope(pout, curve([(-0.15, 0.015, 0.655), (-0.08, 0.065, 0.715), (0, 0.080, 0.735), (0.08, 0.065, 0.715), (0.15, 0.015, 0.655)], 16), 0.021, INK, 6, ICING)
    ball(pout, (0, 0.012, 0.665), (0.095, 0.04, 0.05), SKIN_DEEP, ICING, sides=12, rows=7)
    part("Pout", pout, "Head")
    maw = Kit()
    ball(maw, (0, -0.10, 0), (0.165, 0.155, 0.075), MAW, SHINY, sides=16, rows=9)
    ball(maw, (0, -0.10, -0.015), (0.188, 0.178, 0.07), INK, ICING, sides=16, rows=9)
    ball(maw, (0, -0.175, 0.035), (0.105, 0.065, 0.055), TONGUE, ICING, sides=10, rows=7)
    part("Maw", maw, "Head", (0, 0.115, 0.665), turn(0, 0.22))
    part("Crown", crown(), "Head", (0.05, 0.905, -0.03), turn(0, -0.06, -0.17))


# ---------------------------------------------------------------- the catapult
PIVOT = np.array([-1.5, 1.42, 0.0])


def beam(kit, a, b, wide, colour, seed):
    a, b = np.asarray(a, float), np.asarray(b, float)
    along = b - a
    roll = math.atan2(along[1], along[0])
    pillow(kit, (a + b) / 2, (np.linalg.norm(along), wide[0], wide[1]), colour, roll=roll, bevel=0.06, puff=0.02, step=0.4, seed=seed, stuff=CRUMB)


def band(kit, at, way, size):
    """A gold strap round a beam."""
    roll = math.atan2(way[1], way[0])
    pillow(kit, at, (0.09, size[0] + 0.05, size[1] + 0.05), GOLD, roll=roll, bevel=0.03, puff=0.0, step=0.2, stuff=SHINY)


def cookie(side):
    """A ring biscuit iced on its outer face, a peppermint in the middle. Its axle is z."""
    kit, r, mid = Kit(), 0.42, 0.25
    lay = turn(0, math.pi / 2)
    ring = [(mid + 0.17 * math.cos(a), 0.095 * math.sin(a)) for a in np.linspace(0, TAU, 9)]
    turned(kit, (0, 0, 0), ring, WAFER, 22, CRUMB, lay)
    icing = [(mid + 0.142 * math.cos(a), 0.035 + 0.085 * math.sin(a)) for a in np.linspace(-0.3, math.pi + 0.3, 6)]

    def runny(v, angle, row):
        out = v.copy()
        by = 1 + 0.05 * np.cos(angle * 7) * (row < 2)
        out[:, 0] *= by
        out[:, 2] *= by
        return out

    turned(kit, (0, 0, 0), icing, TEAM[side][0], 28, ICING, lay, runny)
    r_ = rng(7)
    for k in range(7):
        a, far = k * TAU / 7 + r_.uniform(-0.1, 0.1), mid + r_.uniform(-0.07, 0.07)
        spin = turn(0, 0, r_.uniform(0, 3))
        ball(kit, (math.cos(a) * far, math.sin(a) * far, 0.118), (0.034, 0.013, 0.013), (IVORY, LEMON, PINK, MINT)[k % 4], SHINY, spin, 5, 4)
    ball(kit, (0, 0, 0.02), (0.125, 0.125, 0.10), IVORY, SHINY, sides=14, rows=6)
    v = kit.v[-1]
    swirl = np.cos(np.arctan2(v[:, 1], v[:, 0]) * 4 + np.hypot(v[:, 0], v[:, 1]) * 9) > 0
    kit.c[-1][swirl] = CHERRY
    return kit


def catapult():
    frame = Kit()
    for z in (-0.98, 0.98):
        k = 3 if z > 0 else 7
        beam(frame, (-2.55, 0.42, z), (1.02, 0.42, z), (0.22, 0.19), MILK, k)
        beam(frame, (-2.28, 0.44, z), (-1.44, 1.52, z), (0.20, 0.16), WAFER_DARK, k + 1)
        beam(frame, (-0.72, 0.44, z), (-1.56, 1.52, z), (0.20, 0.155), WAFER_DARK, k + 2)
        for x in (-1.5, 0.05):
            band(frame, (x, 0.42, z), (1, 0), (0.22, 0.19))
        for s, x in ((1, -2.0), (-1, -1.0)):
            band(frame, (x, 0.80, z), (0.84 * s, 1.08), (0.20, 0.16))
        # A fat gumdrop on each end of the axle.
        way = math.copysign(1, z)
        turned(frame, (-1.5, 1.42, z * 1.02), [(0.20, 0.0), (0.21, 0.07), (0.18, 0.12), (0.17, 0.12), (0.155, 0.2), (0.09, 0.27), (0.001, 0.29)], GOLD, 16, SHINY, turn(0, math.pi / 2 * way))
        frame.c[-1][16 * 3:] = CHERRY
    for x, y in ((-2.42, 0.42), (-0.98, 0.42)):
        pillow(frame, (x, y, 0), (0.17, 0.17, 1.9), MILK, bevel=0.05, puff=0.02, step=0.4, stuff=CRUMB)
    rope(frame, [(-1.5, 1.42, z) for z in np.linspace(-1.02, 1.02, 5)], 0.085, CHOC, 12, SHINY)
    # A row of cream along the front bar.
    for z in np.linspace(-0.68, 0.68, 5):
        ball(frame, (-2.42, 0.53, z), (0.085, 0.075, 0.095), CREAM, ICING, sides=9, rows=6)
    part("Frame", frame)

    drum = Kit()
    rows = [(0.0, -0.72), (0.12, -0.72), (0.12, -0.5)]
    turns = 8
    for k in range(turns * 2 + 1):
        rows.append((0.145 + 0.028 * (k % 2), -0.46 + 0.92 * k / (turns * 2)))
    rows += [(0.12, 0.5), (0.12, 0.72), (0.0, 0.72)]
    turned(drum, (0, 0, 0), rows, rgb("f2d9a6"), 14, CRUMB, turn(0, math.pi / 2))
    for z in (-0.56, 0.56):
        turned(drum, (0, 0, z), [(0.0, -0.04), (0.23, -0.04), (0.26, 0.0), (0.23, 0.04), (0.0, 0.04)], GOLD, 16, SHINY, turn(0, math.pi / 2))
    rope(drum, [(0, 0, 0.7), (0, 0, 1.24)], 0.045, GOLD, 8, SHINY)
    for a in range(4):
        way = np.array([math.cos(a * TAU / 4), math.sin(a * TAU / 4), 0])
        rope(drum, [[0, 0, 1.22], way * 0.24 + [0, 0, 1.22]], 0.03, WAFER, 7, CRUMB)
        ball(drum, way * 0.27 + [0, 0, 1.22], 0.055, CHERRY, SHINY, sides=8, rows=5)
    part("Drum", drum, "Frame", (-2.05, 0.66, 0))

    line = Kit()
    twist = Kit()
    for k in range(2):
        t = np.linspace(0, 1, 13)
        rope(twist, np.stack([0.02 * np.cos(t * 26 + k * math.pi), t, 0.02 * np.sin(t * 26 + k * math.pi)], -1), 0.026, rgb("f2d9a6"), 5, CRUMB)
    line.merge(twist)
    line.uv[-1][:] = (1.0, CRUMB)
    part("Rope", line, "Frame")

    for side in (0, 1):
        part("Wheel%d" % side, cookie(side), "Frame", (0.7, 0.42, 1.2))
        arm = Kit()
        path = curve([(-0.74, 0.70, 0), (-0.35, 0.34, 0), (0, 0, 0), (0.42, -0.50, 0), (0.66, -0.98, 0), (0.84, -1.28, 0), (1.10, -1.375, 0)], 18)
        radii = np.interp(np.linspace(0, 1, len(path)), [0, 0.12, 0.35, 0.6, 0.85, 1], [0.13, 0.105, 0.125, 0.10, 0.115, 0.07])
        rope(arm, path, radii, WAFER, 10, CRUMB)
        for k in (0.10, 0.27, 0.40, 0.62):
            i = int(k * (len(path) - 1))
            way = path[i + 1] - path[i - 1]
            turned(arm, path[i], [(radii[i] - 0.02, -0.05), (radii[i] + 0.025, -0.035), (radii[i] + 0.025, 0.035), (radii[i] - 0.02, 0.05)], GOLD, 14, SHINY, turn(0, 0, math.atan2(way[1], way[0]) - math.pi / 2))
        bowl = [(0.001, -0.035), (0.5, -0.03), (0.70, 0.0), (0.80, 0.07), (0.825, 0.13), (0.79, 0.15), (0.755, 0.12), (0.66, 0.06), (0.45, 0.04), (0.001, 0.035)]
        turned(arm, (1.5, -1.42, 0), bowl, WAFER, 34, CRUMB)
        v = arm.v[-1]
        rings = 0.5 + 0.5 * np.cos(np.hypot((v[:, 0] - 1.5) * 1.0, v[:, 2] * 1.3) * 19)
        arm.c[-1] = mix(WAFER, WAFER_DARK, rings * 0.35)
        turned(arm, (1.5, -1.42, 0), [(0.80 + 0.055 * math.cos(a), 0.135 + 0.05 * math.sin(a)) for a in np.linspace(0, TAU, 8)], TEAM[side][0], 30, ICING)
        for k in range(8):
            a = (k + 0.5) * TAU / 8
            ball(arm, (1.5 + math.cos(a) * 0.815, -1.42 + 0.185, math.sin(a) * 0.815), (0.03, 0.02, 0.03), IVORY, SHINY, sides=6, rows=4)
        part("Arm_%d" % side, arm, "Frame", PIVOT)

        egg = Kit()
        rope(egg, [(0, 0.02, 0), (0, -0.2, 0)], 0.035, rgb("f2d9a6"), 7, CRUMB)
        shape = [(math.cos(a) * 0.33 * (1 - 0.16 * math.sin(a)), -0.60 + math.sin(a) * 0.42) for a in np.linspace(-math.pi / 2, math.pi / 2, 13)]
        shape[0], shape[-1] = (0.001, shape[0][1]), (0.001, shape[-1][1])
        turned(egg, (0, 0, 0), shape, MILK, 22, SHINY)
        for low, colour in ((-0.66, TEAM[side][0]), (-0.52, CREAM)):
            ring = []
            for a in np.linspace(0, TAU, 29):
                y = low + 0.035 * math.sin(a * 7)
                s = (y + 0.60) / 0.42
                r = 0.33 * (1 - 0.16 * s) * math.sqrt(max(0, 1 - s * s)) + 0.005
                ring.append((math.cos(a) * r, y, math.sin(a) * r))
            rope(egg, ring, 0.03 if low == -0.66 else 0.02, colour, 5, ICING, caps=False)
        turned(egg, (0, -0.215, 0), [(0.13, -0.05), (0.145, -0.02), (0.10, 0.03), (0.04, 0.05), (0.001, 0.05)], GOLD, 18, SHINY)
        part("Egg%d" % side, egg, "Frame", PIVOT + [-0.72, 0.68, 0])

        pad = Kit()
        turned(pad, (0, 0, 0), [(0.70, -0.03), (0.725, 0.02), (0.70, 0.055), (0.64, 0.06), (0.60, 0.05), (0.001, 0.05)], TEAM[side][0], 44, ICING)
        v = pad.v[-1]
        turned(pad, (0, 0.052, 0), [(0.50, 0.0), (0.50, 0.008), (0.44, 0.008), (0.44, 0.0)], IVORY, 40, ICING)
        for k in range(4):
            a = k * TAU / 4
            way, by = np.array([math.cos(a), 0, math.sin(a)]), np.array([-math.sin(a), 0, math.cos(a)])
            tri = np.array([way * 0.36, way * 0.20 + by * 0.12, way * 0.20 - by * 0.12]) + [0, 0.062, 0]
            pad.add(np.vstack([tri, tri - [0, 0.02, 0]]), [(0, 2, 1), (0, 1, 4), (0, 4, 3), (0, 3, 5), (0, 5, 2)])
            paint(pad, IVORY, ICING)
        edge = [(math.cos(a) * 0.70, 0.035, math.sin(a) * 0.70) for a in np.linspace(0, TAU, 23)[:-1]]
        for k, at in enumerate(edge):
            ball(pad, at, (0.078, 0.06, 0.078), TEAM[side][1] if k % 2 else CREAM, ICING, sides=8, rows=4)
        part("Pad%d" % side, pad)
    base = Kit()
    turned(base, (0, 0, 0), [(0.22, -0.02), (0.235, 0.05), (0.20, 0.10), (0.15, 0.11), (0.13, 0.17), (0.001, 0.19)], WAFER_DARK, 24, CRUMB)
    turned(base, (0, 0.10, 0), [(0.165, 0.0), (0.175, 0.025), (0.15, 0.05), (0.12, 0.05)], GOLD, 24, SHINY)
    part("Post", base)
    stick = Kit()
    path = [(0, y, 0) for y in np.linspace(-0.05, 0.72, 17)]
    rope(stick, path, 0.05, IVORY, 10, SHINY)
    v = stick.v[-1]
    stick.c[-1][np.cos(np.arctan2(v[:, 2], v[:, 0]) + v[:, 1] * 22) > 0.1] = CHERRY
    ball(stick, (0, 0.80, 0), 0.155, GOLD, SHINY, sides=16, rows=10)
    turned(stick, (0, 0.64, 0), [(0.05, -0.02), (0.09, 0.0), (0.10, 0.03), (0.06, 0.05)], GOLD, 16, SHINY)
    part("Lever", stick, "Post", (0, 0.16, 0))


# ---------------------------------------------------------------- cake and pumpkin
def slice_line(count=50):
    line = [np.array(p, float) for p in [(0, 0.40), (0.33, -0.17)] + [(0.33 * math.sin(a) * 1.02, -0.05 - 0.21 * math.cos(a) * 1.0) for a in np.linspace(1.15, -1.15, 7)] + [(-0.33, -0.17)]]
    for _ in range(3):
        line = [q for a, b in zip(line, line[1:] + line[:1]) for q in (a * 0.78 + b * 0.22, a * 0.22 + b * 0.78)]
    line = np.array(line + line[:1])
    far = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(line, axis=0), axis=1))])
    t = np.linspace(0, far[-1], count, endpoint=False)
    return np.stack([np.interp(t, far, line[:, 0]), np.interp(t, far, line[:, 1])], -1)


def stacked(kit, line, rows, colour, stuff, lower=None):
    """rows: (push out, height). lower: how far each point of the first rows hangs down."""
    out = np.roll(line, -1, 0) - np.roll(line, 1, 0)
    out = np.stack([-out[:, 1], out[:, 0]], -1)
    out /= np.linalg.norm(out, axis=1, keepdims=True)
    if (out * line).sum() < 0:
        out = -out
    n, v, faces = len(line), [], []
    for k, (push, y) in enumerate(rows):
        p = line + out * push
        high = np.full(n, y) - (lower if lower is not None and k < 3 else 0)
        v.append(np.stack([p[:, 0], high, p[:, 1]], -1))
    v.append(np.array([[0, rows[0][1], 0], [0, rows[-1][1], 0]]))
    for k in range(len(rows) - 1):
        for i in range(n):
            j = (i + 1) % n
            a, b, c, d = k * n + i, k * n + j, (k + 1) * n + j, (k + 1) * n + i
            faces += [(a, b, c), (a, c, d)]
    last = (len(rows) - 1) * n
    faces += [(last + i, last + (i + 1) % n, len(v) * n - n + 1) for i in range(n)]
    v = np.vstack(v)
    faces = np.array(faces)
    if triangle_normals(v, faces[-3:]).mean(0)[1] < 0:
        faces = faces[:, ::-1]
    kit.add(v, faces)
    paint(kit, colour, stuff)


def cake():
    kit, line = Kit(), slice_line()
    for low, high, colour, stuff, push in ((-0.25, -0.11, SPONGE, CRUMB, 0.0), (-0.115, -0.065, SNOW, ICING, 0.018), (-0.07, 0.06, rgb("f6c98a"), CRUMB, 0.0), (0.055, 0.085, CHERRY, SHINY, 0.014), (0.08, 0.115, SNOW, ICING, 0.02), (0.11, 0.22, SPONGE, CRUMB, 0.0)):
        round_ = min(0.02, (high - low) / 2)
        stacked(kit, line, [(push - 0.02, low), (push, low + round_), (push, high - round_), (push - 0.02, high)], colour, stuff)
    r = rng(5)
    s = np.arange(len(line))
    tongues = 0.03 + 0.12 * np.clip(np.sin(s * TAU / len(line) * 7 + 1.0), 0, 1) ** 0.7 * (0.72 + 0.28 * np.sin(s * TAU / len(line) * 3))
    stacked(kit, line, [(0.0, 0.215), (0.034, 0.205), (0.036, 0.225), (0.03, 0.27), (0.0, 0.295), (-0.06, 0.30)], PINK, ICING, tongues)
    dollop(kit, (0, 0.285, -0.10), (0.145, 0.15), SNOW, 14)
    ball(kit, (0, 0.475, -0.10), 0.10, CHERRY, SHINY, sides=18, rows=12)
    rope(kit, curve([(0, 0.55, -0.10), (0.02, 0.63, -0.10), (0.075, 0.69, -0.11)], 8), 0.011, LEAF, 5, ICING)
    for k in range(9):
        a = r.uniform(0, TAU)
        far = r.uniform(0.02, 0.10)
        at = (math.cos(a) * far * 1.4, 0.302, 0.14 + math.sin(a) * far * 1.3)
        ball(kit, at, (0.026, 0.01, 0.01), (IVORY, LEMON, MINT, TEAM[0][0])[k % 4], SHINY, turn(r.uniform(0, 3)), 6, 5)
    part("Cake", kit)


def pumpkin():
    ribs = 10

    def reach(angle, y):
        s = np.clip(y / 0.33, -1, 1)
        base = 0.40 * np.sqrt(np.clip(1 - np.abs(s) ** 2.5, 0, 1)) ** 0.95
        return base * (1 - 0.13 * (1 - np.abs(np.sin(angle * ribs / 2))) ** 1.6)

    kit = Kit()
    rows = 15
    profile = []
    for a in np.linspace(-math.pi / 2, math.pi / 2, rows):
        profile.append((1.0, 0.33 * math.sin(a)))

    def ribbed(v, angle, row):
        y = v[:, 1]
        r = np.maximum(reach(angle, y), 0.002)
        dip = 0.055 * np.exp(-(r / 0.10) ** 2)
        return np.stack([np.cos(angle) * r, y - np.sign(y) * dip, np.sin(angle) * r], -1)

    turned(kit, (0, 0, 0), profile, rgb("ff8420"), 60, SHINY, shape=ribbed)
    v = kit.v[-1]
    valley = (1 - np.abs(np.sin(np.arctan2(v[:, 2], v[:, 0]) * ribs / 2))) ** 1.5
    kit.c[-1] = mix(mix(rgb("ff8a22"), rgb("d9540e"), valley), rgb("ffb04a"), smooth(0.1, 0.33, v[:, 1]) * 0.5)

    def on(a, y, out=0.01):
        angle = math.pi / 2 - a
        r = float(reach(np.array([angle]), np.array([y]))[0]) + out
        return np.array([math.cos(angle) * r, y, math.sin(angle) * r])

    grin = np.array([on(a, -0.02 - 0.115 * math.cos(a * 1.75) ** 1.0 + 0.0, 0.006) for a in np.linspace(-0.80, 0.80, 23)])
    rope(kit, grin, 0.02, CHOC_DEEP, 6, ICING)
    for k in range(2, 22, 3):
        a = math.atan2(grin[k][0], grin[k][2])
        rope(kit, [on(a, grin[k][1] + up, 0.02 if up else 0.03) for up in (-0.048, 0.0, 0.048)], 0.013, SNOW, 5, ICING)
    for s in (1, -1):
        at = on(0.36 * s, 0.085, 0.0)
        ball(kit, at, (0.055, 0.072, 0.028), CHOC_DEEP, SHINY, turn(0.36 * s), 14, 9)
        ball(kit, at + [-0.016, 0.026, 0.028], (0.018, 0.02, 0.008), IVORY, LIT, turn(0.36 * s), 8, 6)
        rope(kit, [on(0.17 * s, 0.150, 0.012), on(0.36 * s, 0.185, 0.012), on(0.54 * s, 0.215, 0.012)], 0.016, CHOC_DEEP, 6, ICING)
    part("Pumpkin", kit)
    stem = Kit()
    path = curve([(0, 0.24, 0), (0.0, 0.36, 0.0), (0.05, 0.45, 0.01), (0.15, 0.47, 0.03), (0.17, 0.39, 0.05), (0.10, 0.375, 0.07), (0.09, 0.45, 0.09), (0.15, 0.53, 0.09)], 28)
    rope(stem, path, np.interp(np.linspace(0, 1, len(path)), [0, 0.2, 0.5, 1], [0.075, 0.05, 0.028, 0.017]), LEAF, 8, ICING)

    def leaf(v):
        out = v.copy()
        out[:, 1] += 0.05 * np.sin(v[:, 0] * 22) * np.abs(v[:, 2]) / 0.09 - 0.5 * (v[:, 0]) ** 2
        return out

    ball(stem, (-0.13, 0.315, 0.03), (0.13, 0.014, 0.085), LEAF, ICING, turn(0.4, 0, 0.1), 14, 7, leaf)
    part("Stem", stem, "Pumpkin")
    spark = Kit()
    core = Kit()
    r = rng(2)
    for k in range(9):
        way = r.normal(size=3)
        way /= np.linalg.norm(way)
        way[1] = abs(way[1]) * 0.8
        rope(core, [way * 0.02, way * r.uniform(0.08, 0.13)], [0.022, 0.003], LEMON, 4, LIT)
    spark.merge(core)
    spark.uv[-1][:] = (1.0, LIT)
    paint(spark, LEMON, LIT)
    ball(spark, (0, 0, 0), 0.045, IVORY, LIT, sides=8, rows=6)
    part("Spark", spark, "Pumpkin", (0.15, 0.53, 0.09))


# ---------------------------------------------------------------- shading, writing, looking
def place(name):
    """Where a part is when everything stands still: (basis, at)."""
    _, parent, at, basis = PARTS[name]
    if parent is None:
        return basis, at
    b, a = place(parent)
    return b @ basis, b @ at + a


def bake(names, solids, rays=12, reach=0.6, least=0.35):
    def world(name):
        b, a = place(name)
        out = Kit()
        out.merge(PARTS[name][0], b, a)
        return out

    tree = tree_of([world(name) for name in solids])
    for name in names:
        kit = PARTS[name][0]
        v, f, _, _ = world(name).arrays()
        _, _, c, uv = kit.arrays()
        light = ambient(v, vertex_normals(v, f), tree, rays, reach)
        v, f, _, _ = kit.arrays()
        uv[:, 0] = least + (1 - least) * light
        kit.v, kit.f, kit.c, kit.uv, kit.n = [v], [f], [c], [uv], len(v)


def objects():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    made = {}
    for name, (kit, parent, at, basis) in PARTS.items():
        obj = to_object(name, kit, 180 if name[:3] in ("Tor", "Hea", "Che") else 60, False)
        turned_ = np.array([[1, 0, 0], [0, 0, -1], [0, 1, 0]]) @ basis @ np.array([[1, 0, 0], [0, 0, 1], [0, -1, 0]])
        size = np.linalg.norm(turned_, axis=0)
        obj.rotation_mode = "QUATERNION"
        from mathutils import Matrix
        obj.rotation_quaternion = Matrix((turned_ / size).tolist()).to_quaternion()
        obj.scale = size
        obj.location = (at[0], -at[2], at[1])
        if parent:
            obj.parent = made[parent]
        made[name] = obj
    return made


king()
catapult()
cake()
pumpkin()
say("made", len(PARTS), "parts")
THINGS = {"Frame", "Drum", "Rope", "Wheel0", "Wheel1", "Arm_0", "Arm_1", "Egg0", "Egg1", "Pad0", "Pad1", "Post", "Lever", "Cake", "Pumpkin", "Stem", "Spark"}
KING = [n for n in PARTS if n not in THINGS]
if ONLY != "things":
    bake([n for n in KING if n[:3] not in ("Eye", "Lid", "Low")], ["Torso", "Head", "Cape0", "CheekL", "CheekR", "Crown", "EarL", "EarR", "FootL", "FootR"])
if ONLY != "king":
    bake(["Frame", "Drum", "Arm_0", "Arm_1", "Egg0", "Egg1"], ["Frame", "Drum", "Arm_0"], reach=0.8)
    for n in ("Wheel0", "Wheel1", "Pad0", "Pad1", "Post", "Lever", "Cake"):
        bake([n], [n], reach=0.3)
    bake(["Pumpkin", "Stem"], ["Pumpkin", "Stem"], reach=0.3)
say("shaded")
MADE = objects()
COUNT = {n: len(o.data.polygons) for n, o in MADE.items()}
say("king", sum(c for n, c in COUNT.items() if n in KING) - COUNT["Cape1"] - COUNT["Bow1"], {n: c for n, c in COUNT.items() if n in KING})
say("catapult", sum(COUNT[n] for n in ("Frame", "Drum", "Rope", "Arm_0", "Egg0", "Pad0", "Post", "Lever")) + 4 * COUNT["Wheel0"], {n: c for n, c in COUNT.items() if n in THINGS})
os.makedirs(MESHES, exist_ok=True)
export(os.path.join(MESHES, "king.glb"), list(MADE.values()))
say("written")
if SHOTS:
    exec(open(os.path.join(SHOTS, "shots.py"), encoding="utf8").read())
