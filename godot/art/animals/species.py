"""The twelve animals. Each function sculpts one individual on the shared body."""
import numpy as np

import face
from anatomy import ARM, HAND, PALM, Animal, body, mirror, tail_of
from parts import blob, cord, frame
from sdf import Sculpt, ball, smin, step, torus, tube, turn, unit, v3

FAR = 0.3


def srgb(text):
    """Hex to linear, which is what vertex colours hold."""
    c = np.array([int(text[i:i + 2], 16) for i in (0, 2, 4)]) / 255
    return tuple(float(x) for x in np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4))


def patch(*shapes, soft=0.04):
    """A marking: positive inside the union of the shapes."""
    def field(p):
        d = np.full(len(p), FAR)
        for shape in shapes:
            d = smin(d, shape[0](p), soft)
        return -d
    return field


def join(*fields):
    return lambda p: np.max([f(p) for f in fields], 0)


def only(field, keep):
    """Limit a marking to where keep(p) is positive."""
    return lambda p: np.minimum(field(p), keep(p))


def paint(nose="2a1a22", brow="5a2c1c", thread="6b3520", bean="f08c86"):
    return dict(nose=srgb(nose), brow=srgb(brow), thread=srgb(thread), bean=srgb(bean))


def pair(make):
    return [make(1), make(-1)]


def head(a, skull=((0, 1.315, -0.01), (0.372, 0.305, 0.335)), jowl=((0, 1.205, 0.01), (0.405, 0.222, 0.325))):
    a.clay.add(ball(*skull), "head", 0.035)
    a.clay.add(ball(*jowl), "head", 0.13)


def snout(a, y=1.165, z=0.315, w=0.066, r=(0.092, 0.070, 0.085), chin=0.052, bridge=0.06):
    c = a.clay
    for s in (1, -1):
        c.add(ball((w * s, y, z), r), "head", 0.05)
    c.add(ball((0, y - 0.055, z - 0.005), (chin * 1.3, chin, chin * 1.25)), "head", 0.045)
    if bridge:
        c.add(ball((0, y + 0.055, z - 0.02), (bridge * 1.1, bridge, 0.085)), "head", 0.06)


def seams_of(a, back=True):
    """Belly panel, and a seam from the crown down the back."""
    a.seams.append((lambda p: a.light(p), lambda p: (p[:, 1] < 0.93) & (p[:, 1] > 0.3) & (np.abs(p[:, 0]) < 0.28) & (p[:, 2] > -0.05)))
    if back:
        a.seams.append((lambda p: p[:, 0], lambda p: (p[:, 2] < 0.02) & (p[:, 1] > 0.62)))


def drape(a, region, lift=0.02, thick=0.010, parts=("trunk",)):
    """Cloth lying on the body wherever region(p) is negative."""
    def field(p):
        shell = np.abs(a.clay(p, list(parts)) - lift) - thick
        k = 0.012
        return -smin(-shell, -region(p), k)
    return field


def boxed(field, lo, hi):
    return field, np.asarray(lo, dtype=np.float64), np.asarray(hi, dtype=np.float64)


def biscuit(name):
    a = Animal(name)
    a.palette = paint()
    body(a)
    head(a)
    snout(a)
    # Drop ears: a soft fold at the crown, then a heavy flap that hangs clear of the cheek.
    a.pose_ear((0.27, 1.50, -0.02), (0.43, 1.45, -0.01), (0.525, 1.17, 0.03))
    a.clay.both(lambda s: tube([mirror(p, s) for p in ((0.24, 1.49, -0.03), (0.34, 1.525, -0.02), (0.43, 1.47, -0.01))],
                               (0.055, 0.060, 0.062), (0.85, 0.75, 1.1)), "ear_*", 0.05)
    a.clay.both(lambda s: tube([mirror(p, s) for p in ((0.41, 1.475, -0.01), (0.475, 1.40, 0.0), (0.512, 1.28, 0.015), (0.52, 1.175, 0.03))],
                               (0.085, 0.112, 0.135, 0.112), (0.36, 1, 1), turn(z=12 * s)), "ear_*", 0.012)
    # A cowlick that sweeps to one side.
    for q, r in (([(-0.02, 1.60, 0.07), (-0.01, 1.645, 0.095), (0.03, 1.665, 0.125), (0.07, 1.65, 0.145)], (0.040, 0.030, 0.018, 0.004)),
                 ([(0.02, 1.61, 0.03), (0.035, 1.665, 0.04), (0.08, 1.695, 0.06), (0.13, 1.68, 0.075)], (0.040, 0.030, 0.018, 0.004)),
                 ([(-0.03, 1.60, -0.02), (-0.025, 1.665, -0.015), (0.01, 1.705, 0.0), (0.055, 1.70, 0.015)], (0.036, 0.028, 0.016, 0.004))):
        a.clay.add(tube(q, r), "head", 0.025)
    tail_of(a, [(0, 0.50, -0.20), (0, 0.565, -0.33), (0, 0.70, -0.42), (0, 0.84, -0.40)], (0.062, 0.075, 0.085, 0.045))
    a.light = join(
        patch(ball((0, 0.56, 0.24), (0.175, 0.235, 0.20))),
        only(patch(ball((0, 1.135, 0.36), (0.205, 0.105, 0.20)), tube([(0, 1.17, 0.38), (0, 1.30, 0.37), (0, 1.42, 0.33), (0, 1.60, 0.20)], (0.085, 0.050, 0.046, 0.030))), lambda p: p[:, 1] - 0.98),
        patch(ball((0, 0.83, -0.40), 0.075)),
        sleeves(a), boots(0.135))
    a.dark = join(lambda p: a.owned(p, ["ear_L", "ear_R"]) - 0.004)
    a.nose = dict(y=1.222, w=0.060, h=0.043, d=0.036)
    a.mouth = dict(y=1.148, w=0.092, dip=0.028, kind="w", open=0.045)
    seams_of(a)
    bandana(a)
    return a


def neck(a, y=0.955, r=(0.225, 0.205), thick=0.050):
    return torus((0, y, 0.0), r, thick, turn(x=6))


def bandana(a):
    w = a.wear = Sculpt()
    w.add(neck(a), "trunk")

    def region(p):
        y = p[:, 1] if p.ndim == 2 else p[..., 1]
        x, z = np.abs(p[..., 0]), p[..., 2]
        return np.maximum(np.maximum((0.72 - y) + x * 1.05, y - 0.96), 0.02 - z) * 0.7
    w.add(boxed(drape(a, region, 0.019, 0.010), (-0.26, 0.70, 0.0), (0.26, 0.98, 0.34)), "trunk", 0.03)
    # Knot and two tails at the nape.
    w.add(ball((0, 0.955, -0.215), (0.05, 0.045, 0.04)), "trunk", 0.015)
    for s in (1, -1):
        w.add(tube([(0.01 * s, 0.95, -0.22), (0.075 * s, 0.90, -0.265), (0.115 * s, 0.80, -0.275)], (0.022, 0.05, 0.03), (1, 1, 0.34), turn(x=8, z=30 * s)), "trunk", 0.012)
    plain(a, "007cd8")
    a.wear_trim = lambda p: np.minimum(((0.72 - p[:, 1]) + np.abs(p[:, 0]) * 1.05) * 0.69 + 0.024, np.minimum(p[:, 2] - 0.04, 0.925 - p[:, 1]))
    a.wear_sway = lambda p: step(0.93, 0.80, p[:, 1]) * (p[:, 2] < -0.1)


def plain(a, hexes):
    c = srgb(hexes)
    a.wear_paint = lambda p: np.broadcast_to(np.array(c), (len(p), 3))


HEAD_ONLY = lambda p: (["head"], np.ones((len(p), 1)))


def wear(a, color, on_head=False, tris=8000):
    a.wear = Sculpt()
    plain(a, color)
    a.wear_tris = tris
    if on_head:
        a.wear_weights = HEAD_ONLY
    return a.wear


def reach(p):
    """How far down the arm, 0 near the wrist crease."""
    return np.abs(p[:, 0]) * 0.837 - 0.547 * p[:, 1] - 0.088


def ragged(p, size=0.010):
    return size * np.sin(p[:, 0] * 47 + p[:, 2] * 39) * np.cos(p[:, 1] * 31 + p[:, 2] * 23)


def sleeves(a, up=0.0):
    """Marked paws; a larger up climbs the arm."""
    return lambda p: np.minimum(reach(p) + up + ragged(p), a.owned(p, ["arm_L", "arm_R"]) + 0.03)


def boots(h):
    return lambda p: h - p[:, 1] + ragged(p)


def rings(a, names, parts, gap, start=0.0, share=0.5):
    """Bands across a tail or ear."""
    def field(p):
        s, _ = a.along(p, names)
        wave = np.abs(np.mod((s - start) / gap, 1.0) - 0.5) * gap
        return np.minimum(np.minimum(gap * share * 0.5 - wave, s - start), a.owned(p, parts))
    return field


TAIL = ["tail1", "tail2", "tail3"]
EARS = ["ear_L", "ear_R"]


def past(a, parts, names, at):
    """Everything beyond this distance down a chain."""
    return lambda p: np.minimum(a.along(p, names)[0] - at + ragged(p, 0.006), a.owned(p, parts))


def whiskers(color, y=1.165, count=2, long=0.19):
    def grow(a, mesh):
        for s in (1, -1):
            for i in range(count):
                k = i - (count - 1) / 2
                root = np.array([[s * 0.125, y - k * 0.030, 0.6]])
                root = face.cast(face.head_of(a), root[:, 0], root[:, 1]).reshape(3)
                t = np.linspace(0, 1, 7)[:, None]
                p = root + t * v3(s * long, -k * 0.055, -0.03) + (t * t) * v3(0, -0.028, -0.06)
                mesh.put(*cord(p, np.linspace(0.0045, 0.0018, 7), 6), srgb(color) + (0.3,), follow=root)
    return grow


def upright(a, points, radii, flat=(1, 1, 0.5), rot=None, joint=0.5, k=0.04):
    """A pair of standing ears with bones up their middle."""
    q = [v3(*p) for p in points]
    mid = q[0] + (q[-1] - q[0]) * joint if len(q) < 3 else q[len(q) // 2]
    a.pose_ear(q[0], mid, q[-1])
    a.clay.both(lambda s: tube([mirror(p, s) for p in points], radii, flat, None if rot is None else turn(rot[0], rot[1] * s, rot[2] * s)), "ear_*", k)


def inner(a, shape_at, r, tilt=0.0):
    """The lining of an ear, short piled."""
    lining = only(patch(*pair(lambda s: ball(mirror(shape_at, s), r, turn(z=-tilt * s)))), lambda p: a.owned(p, EARS) + 0.005)
    a.pile.append((lambda p: -lining(p) + 0.004, 0.02, 0.3))
    return lining


def tuft(a, points, radii, part="head", k=0.025):
    a.clay.add(tube(points, radii), part, k)


def ruffs(a, at, tip, r, part="head", count=3, fall=0.075):
    """Cheek fur that ends in points."""
    for i in range(count):
        d = v3(-0.012 * i, -fall * i, 0.012 * i)
        a.clay.both(lambda s: tube([mirror(v3(*at) + d, s), mirror(v3(*tip) + d * 1.15, s)], (r, 0.012)), part, 0.03)


def mochi(name):
    a = Animal(name)
    a.palette = paint(nose="e0557a", brow="7a4f9c", thread="7b3f86", bean="ff93ad")
    body(a, hips=(0.315, 0.262, 0.282), belly=(0.262, 0.225, 0.222), foot=1.24)
    head(a, ((0, 1.305, -0.01), (0.365, 0.30, 0.33)), ((0, 1.20, 0.015), (0.425, 0.228, 0.335)))
    snout(a, 1.168, 0.312, 0.048, (0.066, 0.055, 0.062), 0.040, 0.0)
    upright(a, [(0.135, 1.54, -0.03), (0.165, 1.74, -0.035), (0.215, 1.93, -0.02), (0.255, 2.05, 0.01)], (0.066, 0.092, 0.084, 0.034), (1, 1, 0.52), (0, 0, -9))
    a.clay.add(ball((0, 0.505, -0.305 - a.back), 0.112), "tail", 0.03)
    a.pose_tail((0, 0.50, -0.22 - a.back), (0, 0.503, -0.28 - a.back), (0, 0.507, -0.34 - a.back), (0, 0.51, -0.40 - a.back))
    tuft(a, [(-0.02, 1.59, 0.06), (-0.015, 1.65, 0.09), (0.02, 1.675, 0.125)], (0.045, 0.032, 0.005))
    tuft(a, [(0.025, 1.59, 0.05), (0.05, 1.64, 0.075), (0.085, 1.65, 0.10)], (0.038, 0.026, 0.004))
    a.light = join(patch(ball((0, 0.57, 0.24), (0.185, 0.235, 0.20))), patch(ball((0, 1.150, 0.40), (0.128, 0.088, 0.13))),
                   lambda p: a.owned(p, ["tail"]), boots(0.115))
    a.dark = inner(a, (0.182, 1.80, 0.035), (0.052, 0.195, 0.06), 11)
    a.eye.update(x=0.172, y=1.275, rx=0.072, ry=0.092)
    a.blush.update(x=0.285, y=1.165, r=0.085)
    a.nose = dict(y=1.205, w=0.034, h=0.025, d=0.022, out=0.008)
    a.mouth = dict(y=1.158, w=0.062, dip=0.022, kind="w", open=0.040, drop=0.045)
    seams_of(a)
    w = wear(a, "ff425f", True)
    c, r = v3(0.155, 1.625, 0.075), turn(x=-18, y=12, z=-14)
    for s in (1, -1):
        w.add(tube([c + r @ v3(0.01 * s, 0, 0), c + r @ v3(0.07 * s, 0.018, 0.0), c + r @ v3(0.125 * s, 0.02, -0.012)], (0.022, 0.052, 0.064), (1, 1, 0.55), r), "head", 0.012)
        w.add(tube([c + r @ v3(0.01 * s, -0.01, 0), c + r @ v3(0.05 * s, -0.07, 0.012), c + r @ v3(0.075 * s, -0.125, 0.01)], (0.014, 0.030, 0.026), (1, 1, 0.4), r), "head", 0.01)
    w.add(ball(c + r @ v3(0, 0, 0.012), (0.034, 0.040, 0.034), r), "head", 0.008)
    a.wear_trim = lambda p: 0.034 - np.linalg.norm((p - c) @ r - v3(0, 0, 0.02), axis=1)
    return a


def peaches(name):
    a = Animal(name)
    a.palette = paint(nose="c2455a", brow="a4474e", thread="9c3c48", bean="ff8f94")
    body(a, hips=(0.33, 0.265, 0.29), belly=(0.28, 0.23, 0.235), chest=(0.245, 0.235, 0.21), arm=0.108, foot=1.22)
    head(a, ((0, 1.295, -0.01), (0.385, 0.295, 0.335)), ((0, 1.20, 0.01), (0.428, 0.232, 0.335)))
    snout(a, 1.160, 0.318, 0.052, (0.072, 0.058, 0.062), 0.042, 0.0)
    # Lop ears that fall right past the cheeks.
    a.pose_ear((0.20, 1.55, -0.03), (0.47, 1.47, 0.03), (0.60, 1.02, 0.11))
    a.clay.both(lambda s: tube([mirror(p, s) for p in ((0.17, 1.54, -0.02), (0.30, 1.605, 0.0), (0.43, 1.54, 0.02), (0.49, 1.44, 0.035))],
                               (0.060, 0.066, 0.068, 0.066), (0.9, 0.9, 1.1)), "ear_*", 0.045)
    a.clay.both(lambda s: tube([mirror(p, s) for p in ((0.480, 1.46, 0.03), (0.555, 1.32, 0.05), (0.592, 1.16, 0.075), (0.600, 1.00, 0.10))],
                               (0.080, 0.112, 0.132, 0.100), (0.40, 1, 1), turn(z=9 * s)), "ear_*", 0.02)
    a.clay.add(ball((0, 0.515, -0.32 - a.back), 0.122), "tail", 0.03)
    a.pose_tail((0, 0.50, -0.22 - a.back), (0, 0.507, -0.29 - a.back), (0, 0.515, -0.36 - a.back), (0, 0.52, -0.43 - a.back))
    a.light = join(patch(ball((0, 0.55, 0.27), (0.205, 0.245, 0.21))),
                   patch(ball((0, 1.142, 0.40), (0.140, 0.090, 0.14))), lambda p: a.owned(p, ["tail"]), sleeves(a, 0.0), boots(0.13))
    a.dark = lambda p: np.minimum(1.27 - p[:, 1] + ragged(p, 0.012), a.owned(p, EARS))
    a.eye.update(x=0.176, y=1.268, rx=0.073, ry=0.086)
    a.blush.update(x=0.29, y=1.160, r=0.09)
    a.brow.update(w=0.036, r=0.014)
    a.nose = dict(y=1.198, w=0.036, h=0.026, d=0.022, out=0.008)
    a.mouth = dict(y=1.150, w=0.064, dip=0.022, kind="w", open=0.040, drop=0.045)
    a.extras.append(freckles("d9606a", [(0.225, 1.182), (0.262, 1.196), (0.246, 1.158)]))
    seams_of(a)
    w = wear(a, "00bdaf", True)
    c = v3(0.215, 1.565, 0.145)
    m = frame(unit(v3(0.45, 0.62, 0.70)))
    for i in range(5):
        t = i / 5 * 6.2832 + 0.3
        d = m @ v3(np.cos(t), np.sin(t), 0.18)
        w.add(tube([c + d * 0.02, c + d * 0.062, c + d * 0.092], (0.020, 0.040, 0.030), (1, 1, 0.5), m), "head", 0.010)
    w.add(ball(c + m @ v3(0, 0, 0.022), (0.036, 0.036, 0.026), m), "head", 0.004)
    a.wear_spot = lambda p: np.minimum(0.035 - np.linalg.norm((p - c) @ m * v3(1, 1, 0), axis=1), ((p - c) @ m)[:, 2] - 0.012)
    return a


def freckles(color, spots, r=0.0085):
    def grow(a, mesh):
        for s in (1, -1):
            for x, y in spots:
                p = face.cast(face.head_of(a), s * x, y).reshape(1, 3)
                n = face.gradient(face.head_of(a), p, 0.02)[0]
                a.bare.append((p[0], r * 0.6))
                mesh.put(*blob(p[0] + n * 0.007, (r, r, 0.004), frame(n), None, 6, 10), srgb(color) + (0.0,), follow=p[0])
    return grow


def sprout(name):
    a = Animal(name)
    a.palette = paint(nose="13262e", brow="0f4a58", thread="0f4a58", bean="ffb08a")
    body(a, hips=(0.292, 0.246, 0.262), belly=(0.248, 0.21, 0.21))
    head(a, ((0, 1.31, -0.01), (0.368, 0.300, 0.33)), ((0, 1.205, 0.01), (0.415, 0.215, 0.32)))
    snout(a, 1.158, 0.325, 0.056, (0.080, 0.062, 0.090), 0.046, 0.055)
    ruffs(a, (0.32, 1.225, 0.07), (0.515, 1.190, 0.05), 0.088)
    upright(a, [(0.235, 1.50, -0.03), (0.305, 1.61, -0.035), (0.345, 1.69, -0.03)], (0.085, 0.108, 0.062), (1, 1, 0.55), (0, 0, -30))
    tail_of(a, [(0, 0.50, -0.20), (0, 0.51, -0.36), (0, 0.61, -0.52), (0, 0.80, -0.60), (0, 0.97, -0.56)], (0.070, 0.115, 0.142, 0.130, 0.035))
    a.light = join(patch(ball((0, 0.55, 0.23), (0.178, 0.22, 0.19))),
                   only(patch(ball((0, 1.120, 0.36), (0.175, 0.098, 0.20)), tube([(0, 1.16, 0.40), (0, 1.33, 0.36), (0, 1.47, 0.28)], (0.050, 0.030, 0.018))), lambda p: p[:, 1] - 0.98),
                   patch(*pair(lambda s: tube([(0.085 * s, 1.405, 0.33), (0.20 * s, 1.43, 0.27), (0.34 * s, 1.33, 0.16), (0.46 * s, 1.17, 0.08)], (0.028, 0.034, 0.038, 0.055)))))
    mask = patch(*pair(lambda s: ball((0.185 * s, 1.262, 0.27), (0.170, 0.098, 0.17), turn(z=-22 * s))))
    a.dark = join(only(mask, lambda p: p[:, 2] - 0.05), rings(a, TAIL, ["tail"], 0.155, 0.10, 0.52), sleeves(a, 0.03), boots(0.15),
                  lambda p: np.minimum(a.owned(p, EARS) - 0.004, p[:, 1] - 1.655))
    a.third = inner(a, (0.300, 1.600, 0.045), (0.062, 0.070, 0.07), 30)
    a.eye.update(x=0.165, y=1.270, rx=0.066, ry=0.078)
    a.blush = dict(x=0.27, y=1.150, r=0.05)
    a.brow.update(y=0.138, w=0.032, r=0.012)
    a.nose = dict(y=1.205, w=0.050, h=0.036, d=0.032)
    a.mouth = dict(y=1.140, w=0.080, dip=0.024, kind="w", open=0.042)
    seams_of(a)
    w = wear(a, "ffab13", True, 10000)
    tilt = turn(x=-24)

    def band(p):
        q = p @ tilt
        return np.abs(q[..., 1] - 1.325) - 0.026
    w.add(boxed(lambda p: -smin(-(np.abs(a.clay(p, ["head"]) - 0.014) - 0.010), -band(p), 0.01), (-0.45, 1.25, -0.42), (0.45, 1.72, 0.42)), "head", 0)
    lenses = []
    for s in (1, -1):
        hit = face.cast(face.head_of(a), 0.088 * s, 1.490).reshape(1, 3)
        n = unit(face.gradient(face.head_of(a), hit, 0.03)[0] + v3(0.1 * s, 0, 0.5))
        m = frame(n)
        c = hit[0] + n * 0.022
        w.add(torus(c, (0.066, 0.060), 0.021, m @ turn(x=90)), "head", 0.012)
        w.add(ball(c, (0.062, 0.057, 0.022), m), "head", 0.0)
        lenses.append((c, m))
    a.wear_spot = lambda p: np.max([0.047 - np.linalg.norm(((p - c) @ m) * v3(0.94, 1, 0), axis=1) - 3 * np.maximum(-((p - c) @ m)[:, 2], 0) for c, m in lenses], 0)
    return a


def maple(name):
    a = Animal(name)
    a.palette = paint(nose="24121b", brow="4a2230", thread="5a1f2c", bean="ff9d8a")
    body(a, hips=(0.252, 0.236, 0.236), belly=(0.212, 0.205, 0.192), chest=(0.228, 0.24, 0.198), arm=0.091, leg=0.108)
    head(a, ((0, 1.315, -0.015), (0.362, 0.295, 0.325)), ((0, 1.215, 0.0), (0.405, 0.205, 0.31)))
    snout(a, 1.158, 0.345, 0.044, (0.066, 0.056, 0.118), 0.040, 0.058)
    ruffs(a, (0.31, 1.215, 0.06), (0.560, 1.120, 0.05), 0.098, count=2, fall=0.085)
    upright(a, [(0.220, 1.49, -0.03), (0.290, 1.66, -0.04), (0.350, 1.86, -0.03)], (0.118, 0.092, 0.012), (1, 1, 0.45), (0, 0, -19), k=0.05)
    tuft(a, [(0.0, 1.59, 0.07), (0.01, 1.65, 0.10), (0.05, 1.68, 0.13)], (0.045, 0.030, 0.004))
    tuft(a, [(-0.03, 1.59, 0.03), (-0.04, 1.66, 0.05), (-0.01, 1.71, 0.08)], (0.040, 0.028, 0.004))
    tail_of(a, [(0, 0.49, -0.20), (0, 0.48, -0.36), (0.02, 0.60, -0.54), (0.03, 0.82, -0.62), (0.0, 1.06, -0.54)], (0.060, 0.120, 0.168, 0.142, 0.012))
    a.light = join(patch(ball((0, 0.58, 0.23), (0.150, 0.23, 0.18))), patch(ball((0, 0.86, 0.22), (0.13, 0.13, 0.12))),
                   only(patch(ball((0, 1.105, 0.36), (0.150, 0.095, 0.26)), *pair(lambda s: ball((0.30 * s, 1.120, 0.12), (0.245, 0.095, 0.22), turn(z=-14 * s)))), lambda p: p[:, 1] - 0.98 + 0.2 * np.abs(p[:, 0])),
                   past(a, ["tail"], TAIL, 0.56))
    a.dark = join(sleeves(a, 0.10), boots(0.235), lambda p: np.minimum(p[:, 1] - 1.735 + ragged(p), a.owned(p, EARS)))
    a.third = inner(a, (0.286, 1.625, 0.045), (0.060, 0.120, 0.06), 19)
    a.eye.update(x=0.158, y=1.290, rx=0.066, ry=0.079, tilt=9)
    a.blush.update(x=0.27, y=1.20, r=0.06)
    a.brow.update(lift=0.003)
    a.nose = dict(y=1.196, w=0.044, h=0.034, d=0.034)
    a.mouth = dict(y=1.138, w=0.074, dip=0.022, kind="w", open=0.040)
    seams_of(a)
    w = wear(a, "03bcaa", tris=9000)
    w.add(torus((0, 0.955, 0.0), (0.232, 0.212), 0.060, turn(x=7)), "trunk", 0)
    w.add(tube([(0.09, 0.945, 0.21), (0.125, 0.86, 0.265), (0.135, 0.72, 0.300), (0.130, 0.60, 0.305)], (0.045, 0.062, 0.064, 0.060), (1, 1, 0.30), turn(x=-10)), "trunk", 0.015)
    w.add(tube([(0.06, 0.945, -0.21), (0.10, 0.84, -0.275), (0.13, 0.68, -0.315)], (0.040, 0.060, 0.058), (1, 1, 0.30), turn(x=16)), "trunk", 0.015)
    w.add(ball((0.095, 0.940, 0.245), (0.052, 0.048, 0.036)), "trunk", 0.01)
    a.wear_trim = lambda p: 0.022 - np.abs(np.mod(p[:, 1], 0.11) - 0.055) - np.where(p[:, 1] < 0.87, 0, 0.3)
    a.wear_sway = lambda p: step(0.93, 0.62, p[:, 1])
    return a


def boba(name):
    a = Animal(name)
    a.palette = paint(nose="231a2a", brow="463954", thread="463954", bean="f58aa6")
    body(a, hips=(0.372, 0.282, 0.325), belly=(0.325, 0.250, 0.262), chest=(0.275, 0.245, 0.238), arm=0.124, leg=0.138, paw=1.24, foot=1.16)
    head(a, ((0, 1.30, -0.01), (0.395, 0.305, 0.345)), ((0, 1.205, 0.01), (0.435, 0.230, 0.335)))
    snout(a, 1.150, 0.330, 0.044, (0.078, 0.062, 0.066), 0.045, 0.045)
    upright(a, [(0.285, 1.49, -0.07), (0.345, 1.585, -0.075), (0.375, 1.64, -0.075)], (0.085, 0.112, 0.085), (1, 1, 0.62), (0, 0, -35))
    a.clay.add(ball((0, 0.46, -0.325 - a.back), 0.095), "tail", 0.03)
    a.pose_tail((0, 0.47, -0.22 - a.back), (0, 0.465, -0.28 - a.back), (0, 0.46, -0.34 - a.back), (0, 0.455, -0.39 - a.back))
    a.light = patch(ball((0, 1.140, 0.41), (0.128, 0.085, 0.12)))
    a.light = only(a.light, lambda p: p[:, 1] - 1.0)
    a.dark = join(lambda p: a.owned(p, EARS) - 0.004, sleeves(a, 0.62), lambda p: a.owned(p, ["leg_L", "leg_R"]) + 0.004 + ragged(p, 0.006),
                  lambda p: a.owned(p, ["tail"]),
                  only(patch(*pair(lambda s: ball((0.190 * s, 1.252, 0.27), (0.098, 0.135, 0.17), turn(z=-32 * s)))), lambda p: p[:, 2] - 0.05),
                  lambda p: 0.062 - np.abs(p[:, 1] - 0.885 - 0.10 * np.abs(p[:, 0])) - np.where(p[:, 1] > 0.97, 0.1, 0))
    a.eye.update(x=0.172, y=1.268, rx=0.065, ry=0.076)
    a.blush.update(x=0.30, y=1.135, r=0.07)
    a.brow.update(y=0.145, w=0.034, r=0.014)
    a.nose = dict(y=1.192, w=0.046, h=0.031, d=0.028)
    a.mouth = dict(y=1.135, w=0.070, dip=0.022, kind="w", open=0.042)
    a.seams.append((lambda p: p[:, 0], lambda p: (p[:, 2] < 0.02) & (p[:, 1] > 0.3)))
    a.seams.append((lambda p: p[:, 0], lambda p: (p[:, 2] > 0.1) & (p[:, 1] < 0.80) & (p[:, 1] > 0.34)))
    w = wear(a, "f44576", True)
    arc = np.linspace(-1.50, 1.50, 9)
    w.add(tube([(np.sin(t) * 0.452, 1.262 + np.cos(t) * 0.405, 0.03) for t in arc], 0.028, (1, 1, 1.5)), "head", 0)
    for s in (1, -1):
        w.add(ball((0.452 * s, 1.250, 0.03), (0.050, 0.108, 0.108)), "head", 0.02)
        w.add(ball((0.492 * s, 1.250, 0.03), (0.030, 0.070, 0.070)), "head", 0.008)
    a.wear_trim = lambda p: np.minimum(np.abs(p[:, 0]) - 0.506, 0.2)
    a.wear_spot = lambda p: 0.024 - np.linalg.norm(p[:, 1:] - v3(1.250, 0.03), axis=1) - np.where(np.abs(p[:, 0]) > 0.45, 0, 0.3)
    return a


def bill(a, mesh):
    """Two soft halves on a hinge, with a tongue between."""
    orange, deep, pink = srgb("fe922a") + (0.35,), srgb("8c2a22") + (0.2,), srgb("ff7d86") + (0.4,)
    hinge = v3(0, 1.165, 0.27)
    low = turn(x=30)

    def moved(p, lower):
        x = p[:, 0] / 0.13
        front = step(0.30, 0.42, p[:, 2])[:, None]
        drop = (p - hinge) @ low.T + hinge if lower else p + front * v3(0, 0.014, 0)
        return dict(jaw=drop, cheeks=p + front * (x * x)[:, None] * v3(0, 0.030, 0), m_frown=p - front * (x * x)[:, None] * v3(0, 0.040, 0),
                    m_wave=p + front * (np.sin(p[:, 0] * 48) * 0.010)[:, None] * v3(0, 1, 0), m_smirk=p + front * x[:, None] * v3(0, 0.022, 0))

    def upper(p):
        p[:, 1] = np.where(p[:, 1] < 0, p[:, 1] * 0.35, p[:, 1] * (1.0 - 0.45 * step(-0.2, 0.9, p[:, 2]))) + 0.32 * step(0.1, 1.0, p[:, 2]) * p[:, 2]
        p[:, 0] *= 1 + 0.12 * step(0, 0.8, p[:, 2])
        return p
    for r, c, shape, color, lower in (((0.142, 0.068, 0.165), (0, 1.172, 0.378), upper, orange, False), ((0.120, 0.034, 0.140), (0, 1.144, 0.368), None, orange, True),
                                      ((0.092, 0.012, 0.108), (0, 1.170, 0.360), None, deep, True), ((0.050, 0.013, 0.070), (0, 1.176, 0.385), None, pink, True)):
        p, n, faces = blob(c, r, None, shape, 18, 28)
        mesh.put(p, n, faces, color, keys=moved(p, lower), follow=hinge)
    for s in (1, -1):
        mesh.put(*blob((0.036 * s, 1.222, 0.445), (0.008, 0.006, 0.011), turn(x=30), None, 6, 10), srgb("9c4a10") + (0.1,), follow=hinge)
    a.bare += [(v3(x, 1.165, 0.33), 0.055) for x in (-0.07, 0, 0.07)]


def pip(name):
    a = Animal(name)
    a.palette = paint(nose="fe922a", brow="b5701a", thread="b5701a", bean="ffb35c")
    a.beans = a.toes = False
    body(a, hips=(0.360, 0.270, 0.325), belly=(0.305, 0.235, 0.255), chest=(0.222, 0.235, 0.195), arm=0.094, leg=0.088, foot=1.18, toes=False, fingers=False)
    head(a, ((0, 1.305, -0.01), (0.385, 0.315, 0.350)), ((0, 1.215, 0.0), (0.405, 0.225, 0.325)))
    # Webbed feet and feathered wing tips.
    for i in (-1, 0, 1):
        a.clay.both(lambda s: tube([(0.168 * s, 0.05, 0.06), (0.168 * s + i * 0.090, 0.042, 0.235 - abs(i) * 0.02)], (0.058, 0.045), (1, 0.75, 1)), "leg_*", 0.045)
    broad = np.cross(ARM, PALM)
    for sx in (1, -1):
        blade = np.stack([mirror(ARM, sx), mirror(broad, sx), mirror(PALM, sx)], -1)
        a.clay.add(ball(mirror(HAND - ARM * 0.045, sx), (0.170, 0.142, 0.075), blade), "arm_L" if sx > 0 else "arm_R", 0.05)
        for i in (-1, 0, 1, 2):
            tip = HAND + ARM * (0.120 - 0.035 * abs(i)) + broad * (i * 0.064)
            a.clay.add(ball(mirror(tip, sx), (0.085, 0.046, 0.042), blade), "arm_L" if sx > 0 else "arm_R", 0.016)
    tail_of(a, [(0, 0.50, -0.22), (0, 0.55, -0.36), (0, 0.66, -0.46), (0, 0.76, -0.47)], (0.110, 0.090, 0.052, 0.012), k=0.07)
    a.pose_ear((0.26, 1.50, -0.04), (0.40, 1.555, -0.06), (0.50, 1.62, -0.10))
    for lift, size in ((0.0, 1.0), (-0.065, 0.82)):
        a.clay.both(lambda s: tube([mirror(p, s) for p in ((0.27, 1.485 + lift, -0.04), (0.38, 1.535 + lift * 1.2, -0.06), (0.47 * (0.94 + 0.06 * size), 1.60 + lift * 1.4, -0.09))],
                                   (0.052 * size, 0.040 * size, 0.005)), "ear_*", 0.03)
    a.light = patch(ball((0, 0.56, 0.27), (0.205, 0.235, 0.21)))
    a.dark = boots(0.165)
    a.pile.append((lambda p: p[:, 1] - 0.165, 0.03, 0.0))
    a.eye.update(x=0.178, y=1.300, rx=0.066, ry=0.082)
    a.blush.update(x=0.285, y=1.185, r=0.075)
    a.brow.update(w=0.034, r=0.012)
    a.mouth = dict(y=1.120, w=0.09, dip=0.02, kind="none", open=0.03, drop=0.03)
    a.extras.append(bill)
    seams_of(a)
    w = wear(a, "7b55ed", True, 9000)
    tilt = turn(x=-7, z=-5)
    cap = lambda p: 1.485 - (p @ tilt)[..., 1]
    w.add(boxed(lambda p: -smin(-(np.abs(a.clay(p, ["head"]) - 0.022) - 0.012), -cap(p), 0.01), (-0.45, 1.36, -0.45), (0.45, 1.72, 0.45)), "head", 0)
    w.add(boxed(lambda p: -smin(-(np.abs(a.clay(p, ["head"]) - 0.030) - 0.020), -(np.abs(cap(p) + 0.012) - 0.024), 0.02), (-0.47, 1.34, -0.47), (0.47, 1.72, 0.47)), "head", 0.006)
    top = v3(-0.135, 1.655, 0.0) * v3(0.2, 1, 1)
    w.add(tube([top, top + v3(-0.01, 0.075, 0)], (0.020, 0.013)), "head", 0.02)
    hub = top + v3(-0.01, 0.085, 0)
    for s in (1, -1):
        w.add(tube([hub, hub + v3(0.075 * s, 0.006, 0.03 * s), hub + v3(0.155 * s, 0.0, 0.055 * s)], (0.014, 0.036, 0.034), (1, 0.32, 1), turn(x=22 * s)), "head", 0.008)
    w.add(ball(hub + v3(0, 0.012, 0), 0.023), "head", 0.004)
    a.wear_spot = lambda p: p[:, 1] - hub[1] + 0.030
    a.wear_trim = lambda p: np.minimum(0.030 - np.abs(np.mod(np.arctan2(p[:, 0], p[:, 2]) / 1.0472, 1) - 0.5) * 0.12, np.minimum(-cap(p) - 0.03, hub[1] - 0.05 - p[:, 1]))
    return a


def pebble(name):
    a = Animal(name)
    a.palette = paint(nose="1c2233", brow="f6fbff", thread="3c4f7c", bean="8f9cc4")
    body(a, hips=(0.290, 0.246, 0.262), belly=(0.240, 0.21, 0.205), chest=(0.258, 0.245, 0.222), arm=0.108, leg=0.126)
    head(a, ((0, 1.31, -0.015), (0.368, 0.302, 0.335)), ((0, 1.205, 0.0), (0.402, 0.215, 0.315)))
    snout(a, 1.160, 0.350, 0.056, (0.080, 0.066, 0.110), 0.052, 0.068)
    ruffs(a, (0.32, 1.200, 0.06), (0.490, 1.120, 0.06), 0.085, count=2, fall=0.075)
    # Ears stand up, then tip over at the ends.
    a.pose_ear((0.215, 1.50, -0.04), (0.305, 1.70, -0.04), (0.375, 1.70, 0.09))
    a.clay.both(lambda s: tube([mirror(p, s) for p in ((0.215, 1.50, -0.04), (0.265, 1.62, -0.045), (0.300, 1.705, -0.035))], (0.105, 0.088, 0.060), (1, 1, 0.5), turn(z=-20 * s)), "ear_*", 0.05)
    a.clay.both(lambda s: tube([mirror(p, s) for p in ((0.300, 1.700, -0.035), (0.335, 1.735, 0.015), (0.365, 1.690, 0.075), (0.375, 1.62, 0.095))], (0.056, 0.058, 0.048, 0.012), (1, 0.8, 0.8)), "ear_*", 0.03)
    tail_of(a, [(0, 0.52, -0.20), (0.0, 0.66, -0.34), (0.02, 0.83, -0.40), (0.05, 0.95, -0.32), (0.07, 0.90, -0.22)], (0.066, 0.098, 0.112, 0.092, 0.03))
    for x, h in ((-0.04, 0.05), (0.02, 0.075), (0.07, 0.045)):
        tuft(a, [(x * 0.8, 1.59, 0.02), (x, 1.61 + h, 0.00), (x * 1.3, 1.62 + h * 1.4, -0.045)], (0.040, 0.028, 0.004))
    a.light = join(patch(ball((0, 0.60, 0.24), (0.165, 0.27, 0.19))), patch(ball((0, 0.86, 0.23), (0.155, 0.13, 0.14))),
                   only(patch(ball((0, 1.130, 0.33), (0.190, 0.110, 0.29)), *pair(lambda s: ball((0.215 * s, 1.215, 0.24), (0.165, 0.150, 0.20), turn(z=-30 * s)))), lambda p: p[:, 1] - 0.98),
                   past(a, ["tail"], TAIL, 0.47), sleeves(a, 0.0), boots(0.14))
    a.dark = join(only(patch(ball((0, 1.55, 0.05), (0.42, 0.190, 0.36)), tube([(0, 1.50, 0.33), (0, 1.33, 0.37), (0, 1.22, 0.42)], (0.080, 0.036, 0.022))), lambda p: p[:, 1] - 1.0),
                  lambda p: a.owned(p, EARS) - 0.004)
    a.third = inner(a, (0.255, 1.600, 0.030), (0.050, 0.085, 0.05), 20)
    a.eye.update(x=0.158, y=1.282, rx=0.066, ry=0.077, tilt=5)
    a.blush = dict(x=0.28, y=1.165, r=0.05)
    a.brow.update(y=0.120, w=0.030, r=0.017)
    a.nose = dict(y=1.216, w=0.056, h=0.040, d=0.036)
    a.mouth = dict(y=1.145, w=0.090, dip=0.026, kind="w", open=0.045)
    seams_of(a)
    w = wear(a, "ff9444")
    w.add(torus((0, 0.950, 0.0), (0.240, 0.220), 0.043, turn(x=9)), "trunk", 0)
    c = v3(0, 0.880, 0.262)
    w.add(ball(c, 0.050), "trunk", 0.006)
    w.add(torus(c + v3(0, 0.0, 0), (0.049, 0.049), 0.008), "trunk", 0.004)
    a.wear_spot = lambda p: 0.062 - np.linalg.norm(p - c, axis=1)
    return a


def mango(name):
    a = Animal(name)
    a.palette = paint(nose="e8637a", brow="8c3a16", thread="8c3a16", bean="ff8f8f")
    body(a, hips=(0.258, 0.238, 0.240), belly=(0.218, 0.21, 0.195), chest=(0.215, 0.235, 0.186), arm=0.092, leg=0.106)
    head(a, ((0, 1.295, -0.01), (0.385, 0.285, 0.325)), ((0, 1.205, 0.01), (0.430, 0.215, 0.325)))
    snout(a, 1.158, 0.318, 0.050, (0.070, 0.054, 0.064), 0.040, 0.0)
    ruffs(a, (0.34, 1.190, 0.06), (0.505, 1.135, 0.06), 0.075, count=2, fall=0.065)
    upright(a, [(0.250, 1.47, -0.02), (0.315, 1.60, -0.03), (0.365, 1.725, -0.025)], (0.120, 0.082, 0.014), (1, 1, 0.45), (0, 0, -24), k=0.045)
    tail_of(a, [(0, 0.48, -0.20), (0.03, 0.46, -0.40), (0.12, 0.60, -0.56), (0.20, 0.82, -0.56), (0.20, 1.02, -0.46), (0.13, 1.10, -0.40)], (0.058, 0.064, 0.066, 0.066, 0.064, 0.050))
    a.light = join(patch(ball((0, 0.55, 0.23), (0.160, 0.225, 0.18))), patch(ball((0, 1.128, 0.37), (0.165, 0.092, 0.16))), sleeves(a, 0.0), boots(0.125))
    x, y, z = (lambda p: np.abs(p[:, 0])), (lambda p: p[:, 1]), (lambda p: p[:, 2])

    def wedge(mid, wide, near):
        """A stripe that thins to a point as near runs out."""
        return lambda p: wide * np.clip(near(p), -0.5, 1) - np.abs(mid(p)) * (near(p) > -0.4)
    crown = [wedge(lambda p: x(p), 0.034, lambda p: (y(p) - 1.385) / 0.11), wedge(lambda p: x(p) - 0.105, 0.028, lambda p: (y(p) - 1.420) / 0.10)]
    face_side = [wedge(lambda p, h=h: y(p) - h - 0.12 * (x(p) - 0.35), 0.028, lambda p: np.minimum((x(p) - 0.325) / 0.08, (0.24 - z(p)) / 0.05)) for h in (1.300, 1.215)]
    back = [only(wedge(lambda p, h=h: y(p) - h - 0.16 * x(p), 0.036, lambda p: (0.02 - z(p)) / 0.16), lambda p: a.owned(p, ["trunk"]) + 0.01) for h in (0.86, 0.71, 0.56)]
    cuffs = [lambda p, u=u: np.minimum(0.030 - np.abs(reach(p) + u), a.owned(p, ["arm_L", "arm_R"])) for u in (0.080, 0.185)]
    heads = only(join(*crown, *face_side), lambda p: a.owned(p, ["head"]) + 0.004)
    heads = only(heads, lambda p: np.where(y(p) > 1.35, z(p) + 0.22, 1.0))
    a.dark = join(heads, *back, *cuffs, rings(a, TAIL, ["tail"], 0.135, 0.14, 0.48), past(a, ["tail"], TAIL, 0.80))
    a.third = inner(a, (0.312, 1.585, 0.040), (0.058, 0.088, 0.055), 24)
    a.eye.update(x=0.176, y=1.272, rx=0.072, ry=0.080, tilt=8)
    a.blush.update(x=0.295, y=1.165, r=0.065)
    a.brow.update(w=0.036, r=0.010, y=0.108)
    a.nose = dict(y=1.194, w=0.034, h=0.024, d=0.022, out=0.008)
    a.mouth = dict(y=1.152, w=0.070, dip=0.024, kind="w", open=0.040, drop=0.048)
    a.extras.append(whiskers("fff6e4", 1.165, 3))
    seams_of(a)
    w = wear(a, "147ca0")
    w.add(torus((0, 0.955, 0.0), (0.222, 0.204), 0.028, turn(x=8)), "trunk", 0)
    c = v3(0, 0.915, 0.235)
    for s in (1, -1):
        w.add(tube([c + v3(0.01 * s, 0, 0), c + v3(0.075 * s, 0.0, 0.004), c + v3(0.140 * s, 0.0, -0.018)], (0.022, 0.056, 0.076), (1, 1, 0.45)), "trunk", 0.012)
    w.add(ball(c + v3(0, 0, 0.014), (0.032, 0.038, 0.032)), "trunk", 0.006)
    dots = [(x * s, y) for s in (1, -1) for x, y in ((0.075, 0.022), (0.075, -0.024), (0.120, 0.0), (0.150, 0.042), (0.150, -0.042))]
    a.wear_trim = lambda p: np.max([0.011 - np.hypot(p[:, 0] - x, p[:, 1] - c[1] - y) for x, y in dots], 0) - np.where(p[:, 2] > 0.18, 0, 0.3)
    a.wear_tris = 20000
    return a


def jelly(name):
    a = Animal(name)
    a.palette = paint(nose="d6447a", brow="d6447a", thread="c23a70", bean="ff7fa6")
    body(a, hips=(0.300, 0.250, 0.262), belly=(0.255, 0.215, 0.215), chest=(0.228, 0.235, 0.19), arm=0.096, leg=0.116, paw=1.12)
    head(a, ((0, 1.285, -0.01), (0.405, 0.270, 0.325)), ((0, 1.205, 0.01), (0.450, 0.205, 0.330)))
    a.clay.add(ball((0, 1.150, 0.17), (0.250, 0.125, 0.185)), "head", 0.06)
    # Three feathery gills a side, riding the ear bones.
    a.pose_ear((0.385, 1.30, -0.04), (0.545, 1.375, -0.06), (0.700, 1.45, -0.08))
    for up, out, size in ((0.235, 0.215, 1.0), (0.075, 0.300, 1.08), (-0.095, 0.235, 0.92)):
        base, tip = v3(0.375, 1.285 + up * 0.40, -0.04), v3(0.415 + out, 1.300 + up * 1.35, -0.09)
        mid = (base + tip) / 2 + v3(0, 0.022, 0.015)
        a.clay.both(lambda s: tube([mirror(base, s), mirror(mid, s), mirror(tip, s)], (0.044 * size, 0.036 * size, 0.020)), "ear_*", 0.03)
        d = unit(tip - base)
        side = unit(np.cross(d, v3(0, 0, 1)))
        for t in (0.42, 0.66, 0.88):
            root = base + (tip - base) * t + v3(0, 0.018, 0.010)
            for k in (1, -1):
                a.clay.both(lambda s: tube([mirror(root, s), mirror(root + (side * k + d * 0.7) * 0.062 * size, s)], (0.022, 0.013), (1, 1, 0.8)), "ear_*", 0.018)
    tail_of(a, [(0, 0.50, -0.20), (0, 0.46, -0.38), (0, 0.50, -0.58), (0, 0.62, -0.72)], (0.100, 0.080, 0.052, 0.016), k=0.07)
    a.clay.add(tube([(0, y, z - a.back) for y, z in ((0.60, -0.26), (0.60, -0.42), (0.64, -0.58), (0.72, -0.72))], (0.050, 0.110, 0.120, 0.045), (0.26, 1, 1)), "tail", 0.03)
    a.clay.add(tube([(0, 1.50, 0.12), (0, 1.565, -0.02), (0, 1.52, -0.20)], (0.025, 0.055, 0.025), (0.5, 1, 1)), "head", 0.04)
    a.light = join(patch(ball((0, 0.55, 0.24), (0.178, 0.225, 0.19))), only(patch(ball((0, 1.085, 0.27), (0.255, 0.095, 0.19))), lambda p: p[:, 1] - 0.98))
    a.dark = join(lambda p: a.owned(p, EARS) - 0.006, lambda p: np.minimum(p[:, 1] - 0.610 + np.minimum(p[:, 2] + 0.45, 0) * 0.30, a.owned(p, ["tail"])), lambda p: np.where(np.abs(p[:, 0]) < 0.03, p[:, 1] - 1.565, -0.1))
    a.eye.update(x=0.215, y=1.250, rx=0.062, ry=0.074)
    a.blush.update(x=0.31, y=1.155, r=0.085)
    a.brow.update(w=0.030, r=0.011, y=0.108)
    a.mouth = dict(y=1.172, w=0.098, dip=0.024, kind="u", open=0.048)
    a.extras.append(freckles("ee4678", [(0.10, 1.40), (0.155, 1.425), (0.125, 1.45), (0.33, 1.235), (0.355, 1.205)], 0.0095))
    seams_of(a)
    w = wear(a, "6150d7", tris=12000)

    def ruff(p):
        r = np.hypot(p[..., 0], p[..., 2] * 1.06)
        t = np.arctan2(p[..., 2], p[..., 0])
        out = np.clip((r - 0.15) / 0.17, 0, 1.2)
        y = p[..., 1] - 0.950 + 0.050 * out - 0.030 * out * np.sin(t * 11)
        return -smin(-(np.abs(y) - 0.012), -np.maximum(r - 0.325, 0.13 - r), 0.012) * 0.62
    w.add(boxed(ruff, (-0.36, 0.84, -0.36), (0.36, 1.02, 0.36)), "trunk", 0)
    w.add(torus((0, 0.955, 0.0), (0.205, 0.190), 0.032), "trunk", 0.01)
    a.wear_trim = lambda p: np.hypot(p[:, 0], p[:, 2] * 1.06) - 0.298
    a.wear_sway = lambda p: 0.35 * step(0.2, 0.32, np.hypot(p[:, 0], p[:, 2]))
    return a


def waffles(name):
    a = Animal(name)
    a.palette = paint(nose="2a161c", brow="4a2430", thread="4a2430", bean="e59a86")
    body(a, hips=(0.282, 0.265, 0.258), belly=(0.242, 0.240, 0.215), chest=(0.270, 0.265, 0.232), arm=0.100, leg=0.118, foot=1.18)
    head(a, ((0, 1.295, -0.01), (0.375, 0.290, 0.330)), ((0, 1.195, 0.01), (0.420, 0.215, 0.325)))
    snout(a, 1.160, 0.325, 0.074, (0.102, 0.076, 0.080), 0.055, 0.055)
    upright(a, [(0.365, 1.375, -0.06), (0.425, 1.415, -0.065), (0.460, 1.435, -0.065)], (0.055, 0.070, 0.052), (1, 1, 0.6), (0, 0, -50), k=0.03)
    tail_of(a, [(0, 0.46, -0.18), (0, 0.34, -0.38), (0, 0.27, -0.60), (0.02, 0.32, -0.82), (0.03, 0.42, -0.94)], (0.130, 0.112, 0.092, 0.064, 0.024), k=0.08)
    a.light = join(patch(ball((0, 0.60, 0.25), (0.180, 0.31, 0.20))), patch(ball((0, 0.90, 0.20), (0.18, 0.12, 0.14))),
                   only(patch(ball((0, 1.110, 0.30), (0.300, 0.130, 0.26)), ball((0, 1.18, 0.38), (0.165, 0.085, 0.12))), lambda p: p[:, 1] - 0.95))
    a.dark = join(sleeves(a, -0.01), boots(0.13), past(a, ["tail"], TAIL, 0.58))
    a.third = inner(a, (0.428, 1.412, -0.015), (0.036, 0.036, 0.035))
    a.eye.update(x=0.168, y=1.285, rx=0.063, ry=0.076)
    a.blush.update(x=0.285, y=1.190, r=0.065)
    a.brow.update(y=0.105, w=0.040, r=0.012)
    a.nose = dict(y=1.212, w=0.064, h=0.040, d=0.036)
    a.mouth = dict(y=1.138, w=0.092, dip=0.028, kind="w", open=0.045)
    a.extras.append(whiskers("fff1da", 1.158, 3, 0.17))
    a.extras.append(freckles("603242", [(0.085, 1.165), (0.112, 1.178), (0.108, 1.150)], 0.0065))
    seams_of(a)
    w = wear(a, "00bdaa", True, 9000)
    tilt = turn(x=-9, z=4)
    level = lambda p: (p @ tilt)[..., 1] - 1.470
    w.add(boxed(lambda p: -smin(-(np.abs(a.clay(p, ["head"]) - 0.030) - 0.012), level(p), 0.012), (-0.45, 1.36, -0.45), (0.45, 1.75, 0.45)), "head", 0)

    def brim(p):
        q = p @ tilt
        r = np.hypot(q[..., 0], (q[..., 2] - 0.23) * 1.10)
        y = q[..., 1] - 1.482 + 0.42 * (r - 0.33)
        return -smin(-(np.abs(y) - 0.013), -np.maximum(r - 0.475, 0.30 - r), 0.014) * 0.85
    w.add(boxed(brim, (-0.52, 1.28, -0.75), (0.52, 1.66, 0.45)), "head", 0.02)
    a.wear_trim = lambda p: 0.020 - np.abs(level(p) - 0.052)
    return a


def kiwi(name):
    a = Animal(name)
    a.palette = paint(nose="157d78", brow="157d78", thread="0f5f5c", bean="ffb79a")
    body(a, hips=(0.318, 0.258, 0.282), belly=(0.275, 0.225, 0.230), chest=(0.240, 0.235, 0.205), arm=0.106, leg=0.130, foot=1.16)
    head(a, ((0, 1.315, -0.02), (0.365, 0.295, 0.330)), ((0, 1.205, 0.0), (0.398, 0.212, 0.315)))
    a.clay.add(ball((0, 1.165, 0.285), (0.190, 0.105, 0.150)), "head", 0.075)
    for s in (1, -1):
        a.clay.add(ball((0.075 * s, 1.238, 0.375), (0.040, 0.032, 0.040)), "head", 0.035)
    # Leaf shaped ears, horns, back plates and stub wings.
    a.pose_ear((0.335, 1.36, -0.05), (0.475, 1.415, -0.08), (0.610, 1.49, -0.11))
    a.clay.both(lambda s: tube([mirror(p, s) for p in ((0.335, 1.355, -0.05), (0.450, 1.405, -0.075), (0.545, 1.450, -0.095), (0.635, 1.51, -0.115))], (0.045, 0.082, 0.066, 0.008), (1, 1, 0.42), turn(z=26 * s)), "ear_*", 0.035)
    a.clay.both(lambda s: tube([mirror(p, s) for p in ((0.175, 1.53, -0.03), (0.220, 1.65, -0.055), (0.225, 1.77, -0.035))], (0.056, 0.042, 0.014)), "head", 0.018)
    plates = [((0, 1.625, -0.07), 0.060), ((0, 1.545, -0.235), 0.066), ((0, 1.37, -0.345), 0.062), ((0, 0.86, -0.230), 0.062), ((0, 0.70, -0.305), 0.070)]
    for (x, y, z), r in plates:
        out = unit(v3(0, y - (1.30 if y > 1.1 else 0.62), z + 0.02))
        c = v3(x, y, z)
        a.clay.add(tube([c - out * 0.02, c + out * r * 1.15], (r, 0.010), (0.42, 1, 1)), "head" if y > 1.1 else "trunk", 0.012)
    tail_of(a, [(0, 0.48, -0.18), (0, 0.38, -0.38), (0, 0.36, -0.60), (0, 0.48, -0.78), (0, 0.62, -0.84)], (0.145, 0.120, 0.088, 0.056, 0.030), k=0.08)
    a.clay.add(tube([(0, 0.58, -0.83 - a.back), (0, 0.68, -0.86 - a.back), (0, 0.79, -0.85 - a.back)], (0.030, 0.082, 0.008), (0.45, 1, 1)), "tail", 0.02)
    for z, y in ((-0.40 - a.back, 0.515), (-0.58 - a.back, 0.465)):
        a.clay.add(tube([(0, y - 0.03, z), (0, y + 0.055, z - 0.03)], (0.052, 0.008), (0.42, 1, 1)), "tail", 0.012)
    for i, (dx, dy) in enumerate(((0.215, 0.205), (0.270, 0.085), (0.215, -0.030))):
        a.clay.both(lambda s: tube([(0.085 * s, 0.86 - i * 0.015, -0.195), ((0.085 + dx * 0.6) * s, 0.87 + dy * 0.75, -0.315), ((0.085 + dx) * s, 0.86 + dy, -0.360)], (0.036, 0.052, 0.014), (1, 1, 0.5)), "back", 0.030)
    plate_mark = patch(*[ball(v3(x, y, z) + unit(v3(0, y - (1.30 if y > 1.1 else 0.62), z + 0.02)) * 0.055, (0.042, 0.085, 0.085)) for (x, y, z), r in plates], ball((0, 0.70, -0.855 - a.back), (0.06, 0.11, 0.085)), soft=0.0)
    tail_plates = patch(ball((0, 0.545, -0.415 - a.back), (0.04, 0.05, 0.06)), ball((0, 0.495, -0.595 - a.back), (0.04, 0.05, 0.06)), soft=0.0)
    horns = only(patch(*pair(lambda s: tube([(0.195 * s, 1.60, -0.045), (0.225 * s, 1.78, -0.035)], (0.060, 0.045)))), lambda p: p[:, 1] - 1.595)
    a.third = join(plate_mark, tail_plates, horns)
    a.pile.append((lambda p: -a.third(p) + 0.002, 0.015, 0.12))
    belly = patch(ball((0, 0.57, 0.27), (0.190, 0.30, 0.215)))
    a.light = join(belly, only(patch(ball((0, 1.110, 0.30), (0.225, 0.098, 0.22))), lambda p: p[:, 1] - 0.98))
    a.dark = join(lambda p: a.owned(p, EARS) - 0.02, lambda p: np.minimum(a.owned(p, ["back"]) - 0.01, 0.1),
                  only(patch(*pair(lambda s: ball((0.32 * s, 1.44, 0.10), (0.055, 0.045, 0.10))), *pair(lambda s: ball((0.25 * s, 1.53, 0.08), (0.038, 0.035, 0.10))),
                             *pair(lambda s: ball((0.29 * s, 0.66, -0.06), (0.10, 0.045, 0.045))), *pair(lambda s: ball((0.30 * s, 0.55, -0.03), (0.10, 0.034, 0.034)))), lambda p: np.full(len(p), 1.0)))
    a.eye.update(x=0.172, y=1.308, rx=0.066, ry=0.080)
    a.blush.update(x=0.285, y=1.205, r=0.06)
    a.brow.update(w=0.042, r=0.015, y=0.112)
    a.mouth = dict(y=1.148, w=0.112, dip=0.024, kind="u", open=0.046)

    def nostrils(a, mesh):
        for s in (1, -1):
            p = face.cast(face.head_of(a), 0.072 * s, 1.250).reshape(1, 3)
            n = face.gradient(face.head_of(a), p, 0.02)[0]
            a.bare.append((p[0], 0.012))
            mesh.put(*blob(p[0] + n * 0.001, (0.012, 0.015, 0.006), frame(n), None, 6, 12), srgb("0f5f5c") + (0.2,), follow=p[0])
        for s in (1, -1):
            p = face.cast(face.head_of(a), 0.062 * s, a.mouth["y"] - 0.030).reshape(3)
            mesh.put(*blob(p + v3(0, 0.004, 0.006), (0.012, 0.022, 0.009), None, None, 8, 12), srgb("fffaf0") + (0.6,), follow=p)
    a.extras.append(nostrils)
    a.seams.append((lambda p: a.light(p), lambda p: (p[:, 1] < 0.93) & (p[:, 1] > 0.3) & (np.abs(p[:, 0]) < 0.28) & (p[:, 2] > -0.05)))
    for y in (0.72, 0.62, 0.52, 0.42):
        a.seams.append((lambda p, y=y: p[:, 1] - y - 0.25 * p[:, 0] ** 2, lambda p: (p[:, 2] > 0.1) & (belly(p) > 0.004)))
    w = wear(a, "f56340", True, 7000)
    c = v3(0, 1.625, 0.035)
    m = turn(x=8)

    def crown(p):
        q = (p - c) @ m
        r = np.hypot(q[..., 0], q[..., 2])
        t = np.arctan2(q[..., 0], q[..., 2])
        spike = 0.055 + 0.075 * np.abs(np.mod(t / 6.2832 * 6 + 0.5, 1) - 0.5) * -2 + 0.075
        wall = np.abs(r - 0.125 - 0.18 * q[..., 1]) - 0.013
        return -smin(-wall, -np.maximum(q[..., 1] - spike, -0.05 - q[..., 1]), 0.012) * 0.7
    w.add(boxed(crown, c - 0.22, c + 0.22), "head", 0)
    tips = [c + m @ v3(np.sin(t) * 0.150, 0.132, np.cos(t) * 0.150) for t in np.arange(6) / 6 * 6.2832]
    for q in tips:
        w.add(ball(q, 0.020), "head", 0.004)
    a.wear_spot = lambda p: np.max([0.024 - np.linalg.norm(p - q, axis=1) for q in tips], 0)
    a.wear_trim = lambda p: -0.018 - ((p - c) @ m)[:, 1]
    return a


ALL = dict(biscuit=biscuit, mochi=mochi, sprout=sprout, maple=maple, boba=boba, pip=pip, pebble=pebble, peaches=peaches, mango=mango, jelly=jelly,
           waffles=waffles, kiwi=kiwi)
