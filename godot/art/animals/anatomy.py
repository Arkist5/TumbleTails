"""The body every animal shares: proportions, joints, skin weights and where fur grows.
species.py bends these numbers and adds its own pieces."""
import copy

import numpy as np

from build_rig import BONES
from parts import Mesh
from sdf import Sculpt, ball, smin, step, tube, unit, v3

ARM = unit(v3(0.837, -0.547, 0))
PALM = unit(v3(-0.28, -0.43, 0.86))
HAND = v3(0.628, 0.653, 0.0)


def mirror(p, side):
    return np.asarray(p, dtype=np.float64) * (side, 1, 1)


class Animal:
    def __init__(self, name):
        self.name = name
        self.clay = Sculpt()
        self.bones = copy.deepcopy(BONES)
        self.bits = Mesh()          # nose, beans, brows, stitches
        self.paw = self.foot = 1.0  # sizes of hands and feet
        self.back = 0.0             # how far the rump pushes the tail out
        self.head = 1.11            # the head is sculpted at 1 and grown on export
        self.wear = None            # Sculpt of the accessory
        self.wear_paint = None      # points -> rgb
        self.wear_sway = lambda p: np.zeros(len(p))     # 1 on the parts that may swing
        self.wear_trim = self.wear_spot = lambda p: np.full(len(p), -FAR)   # markings on the cloth
        self.wear_weights = lambda p: (['chest'], np.ones((len(p), 1)))
        self.wear_tris = 8000
        self.light = self.dark = self.third = lambda p: np.full(len(p), -FAR)
        self.seams = []             # fields whose zero line is sewn
        self.fur = 0.026            # pile length in metres
        self.pile = []              # (field, falloff, share): fur shrinks to share near a field
        self.bare = []              # (point, radius) where nothing grows
        self.eye = dict(x=0.162, y=1.288, rx=0.069, ry=0.085, depth=0.042, sink=0.012, tilt=0)
        self.mouth = dict(y=1.150, w=0.085, dip=0.026, kind="w", open=0.085)
        self.brow = dict(y=0.115, w=0.05, r=0.013, lift=0.0)
        self.blush = dict(x=0.27, y=1.185, r=0.07)
        self.nose = None
        self.beans = self.toes = True
        self.extras = []            # functions(animal, bits) for whiskers, bills and the like
        self.palette = {}

    def pose_ear(self, a, b, c):
        for s, side in (("L", 1), ("R", -1)):
            self.bones["ear_%s1" % s] = ("head", tuple(mirror(a, side)), tuple(mirror(b, side)))
            self.bones["ear_%s2" % s] = ("ear_%s1" % s, tuple(mirror(b, side)), tuple(mirror(c, side)))

    def pose_tail(self, a, b, c, d):
        self.bones["tail1"] = ("hips", tuple(a), tuple(b))
        self.bones["tail2"] = ("tail1", tuple(b), tuple(c))
        self.bones["tail3"] = ("tail2", tuple(c), tuple(d))

    # --- skin weights -------------------------------------------------------
    def along(self, p, names):
        """Distance travelled down a chain of bones, and where each joint falls on it."""
        joints = [np.array(self.bones[n][1]) for n in names] + [np.array(self.bones[names[-1]][2])]
        best, along = np.full(len(p), np.inf), np.zeros(len(p))
        sofar, marks = 0.0, []
        for a, b in zip(joints[:-1], joints[1:]):
            ab = b - a
            size = np.linalg.norm(ab)
            t = np.clip((p - a) @ ab / size ** 2, 0, 1)
            d = np.linalg.norm(p - a - t[:, None] * ab, axis=1)
            along = np.where(d < best, sofar + t * size, along)
            best = np.minimum(best, d)
            sofar += size
            marks.append(sofar)
        return along, marks

    def chain(self, p, names, soft):
        along, marks = self.along(p, names)
        past = [np.ones(len(p))] + [step(m - soft, m + soft, along) for m in marks[:-1]] + [np.zeros(len(p))]
        return {n: past[i] - past[i + 1] for i, n in enumerate(names)}

    def weights(self, p):
        parts = self.clay.parts()
        d = np.stack([self.clay(p, [q]) for q in parts], -1)
        near = np.exp(-(d - d.min(-1, keepdims=True)) / 0.017)
        near /= near.sum(-1, keepdims=True)
        out = {}

        def give(share, spread):
            for bone, w in spread.items():
                out[bone] = out.get(bone, 0) + share * w

        for i, part in enumerate(parts):
            kind, _, s = part.partition("_")
            if kind == "trunk":
                chest, hips = step(0.68, 0.88, p[:, 1]), 1 - step(0.52, 0.70, p[:, 1])
                spread = {"hips": hips, "spine": 1 - hips - chest, "chest": chest}
            elif kind == "arm":
                spread = self.chain(p, ["upper_arm_" + s, "forearm_" + s, "hand_" + s], 0.065)
            elif kind == "leg":
                knee, ankle = step(0.34, 0.20, p[:, 1]), step(0.145, 0.07, p[:, 1])
                ankle = np.maximum(ankle, step(0.08, 0.14, p[:, 2]) * step(0.24, 0.18, p[:, 1]))
                spread = {"thigh_" + s: 1 - knee, "shin_" + s: knee * (1 - ankle), "foot_" + s: knee * ankle}
            elif kind == "ear":
                spread = self.chain(p, ["ear_%s1" % s, "ear_%s2" % s], 0.06)
            elif kind == "tail":
                spread = self.chain(p, ["tail1", "tail2", "tail3"], 0.06)
            elif kind == "back":
                spread = {"chest": np.ones(len(p))}
            else:
                spread = {"head": np.ones(len(p))}
            give(near[:, i], spread)
        names = list(out)
        w = np.stack([out[n] for n in names], -1)
        cutoff = np.sort(w, -1)[:, -4][:, None]
        w = np.where(w < np.maximum(cutoff, 0.004), 0, w)
        return names, w / w.sum(-1, keepdims=True)

    # --- final shape --------------------------------------------------------
    def grow(self, p):
        """Swell everything above the neck about its base. Sculpting, markings and clothes all work
        in the plain space, so only finished points pass through here."""
        p = np.asarray(p, dtype=np.float64)
        share = step(0.955, 1.045, p[..., 1])[..., None]
        base = v3(0, 0.985, 0)
        return p + (p - base) * (self.head - 1) * share

    # --- surface data -------------------------------------------------------
    def owned(self, p, parts):
        """Positive where these parts are the nearest clay, in metres to the border."""
        rest = [q for q in self.clay.parts() if q not in parts]
        return (self.clay(p, rest) - self.clay(p, parts)) * 0.5

    def pile_at(self, p):
        share = np.ones(len(p))
        for field, soft, least in self.pile:
            share *= least + (1 - least) * step(0.0, soft, field(p))
        return share

    def shade(self, p, n):
        """Soft contact darkness from the sculpture itself."""
        dark = np.zeros(len(p))
        for i, d in enumerate((0.02, 0.045, 0.08, 0.13)):
            dark += np.clip(d - self.clay(p + n * d), 0, d) / d * (0.8 ** i)
        return np.clip(1 - dark * 0.42, 0.25, 1)


FAR = 0.3


def body(a, hips=(0.300, 0.250, 0.268), belly=(0.255, 0.215, 0.215), chest=(0.238, 0.235, 0.205), arm=0.104, leg=0.124,
         paw=1.16, foot=1.10, toes=True, fingers=True):
    """Species give the sizes of a lean toy; the stuffing goes in here."""
    c = a.clay
    a.paw, a.foot, a.back = paw, foot, hips[2] * 0.18
    arm, leg = arm * 1.22, leg * 1.13
    c.add(ball((0, 0.50, -0.01), v3(*hips) * (1.21, 1.04, 1.18)), "trunk")
    c.add(ball((0, 0.545, 0.070), v3(*belly) * (1.29, 1.10, 1.30)), "trunk", 0.09)
    c.add(ball((0, 0.785, -0.005), v3(*chest) * (1.15, 1.0, 1.14)), "trunk", 0.14)
    spread = np.cross(ARM, PALM)
    c.both(lambda s: tube([mirror(q, s) for q in ((0.17, 0.895, 0), (0.30, 0.850, 0), (0.45, 0.765, 0), (0.58, 0.683, 0))],
                          (arm * 1.06, arm * 1.05, arm, arm * 0.95)), "arm_*", 0.075)
    if fingers:
        c.both(lambda s: ball(mirror(HAND, s), 0.114 * paw), "arm_*", 0.05)
    for i in (-1, 0, 1) if fingers else ():
        at = HAND + ARM * (0.074 - abs(i) * 0.012) * paw + spread * i * 0.057 * paw + PALM * 0.006
        c.both(lambda s: ball(mirror(at, s), 0.049 * paw), "arm_*", 0.022)
    thumb = HAND - ARM * 0.012 + spread * -0.098 * paw + PALM * 0.03
    if fingers:
        c.both(lambda s: ball(mirror(thumb, s), 0.042 * paw), "arm_*", 0.03)
    c.both(lambda s: tube([mirror(q, s) for q in ((0.140, 0.46, 0), (0.165, 0.30, 0.008), (0.168, 0.15, 0.0))],
                          (leg * 1.08, leg, leg * 0.92)), "leg_*", 0.05)
    c.both(lambda s: ball((0.168 * s, 0.085, 0.05), (0.112 * foot, 0.090, 0.150 * foot)), "leg_*", 0.05)
    if toes:
        for i in (-1, 0, 1):
            c.both(lambda s: ball((0.168 * s + i * 0.058 * foot, 0.076, 0.05 + (0.122 - abs(i) * 0.018) * foot), (0.046 * foot, 0.055, 0.05)), "leg_*", 0.02)
    flat = (lambda p: p[..., 1] - 0.004, v3(-0.4, -0.1, -0.4), v3(0.4, 0.02, 0.4))
    c.cut(flat, 0.035)


def tail_of(a, points, radii, bones=None, k=0.05):
    points = [(x, y, z - a.back) for x, y, z in points]
    a.clay.add(tube(points, radii), "tail", k)
    q = [np.asarray(p, dtype=np.float64) for p in points]
    if bones is None:
        far = np.concatenate([[0], np.cumsum([np.linalg.norm(y - x) for x, y in zip(q, q[1:])])])
        at = [np.array([np.interp(far[-1] * f, far, [p[i] for p in q]) for i in range(3)]) for f in (0, 0.33, 0.66, 1)]
        at[0] = q[0]
    else:
        at = bones
    a.pose_tail(*at)
