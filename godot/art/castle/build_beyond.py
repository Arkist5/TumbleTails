"""Models the world behind and around Crumblecake Castles: the chocolate fountain, the village in the cream, the
giant cakes on the horizon, and small sweets the game places many times.
Run: blender -b --factory-startup -P godot/art/castle/build_beyond.py [-- <folder for pictures> [view ...]]
Writes modes/castle/meshes/beyond.glb and modes/castle/villagers.json (x, y, z, yaw of places to cheer from)."""
import json
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from sweets import *  # noqa: F403

SEA = -3.6
HAZE = np.array(rgb("f6d9e6"))
WHITE, GLOW, INK, MILKY = rgb("fffaf2"), rgb("ffd27a"), rgb("3a2030"), rgb("fff0e6")
LILAC, SKY, STEEL, MARZIPAN = rgb("c9a7f0"), rgb("a9ccff"), rgb("dfe8f2"), rgb("ffd84f")
(BLUEBERRY, STRAWBERRY), CLEMENTINE = TEAM, APRICOT
CANDY = [PINK, MINT, LEMON, SKY, LILAC, CLEMENTINE[1]]


# How finely round things are cut: 1 close by, less far away.
DETAIL = [1.0]
COUNTS = []
# On the horizon icing gets by with fewer rows.
FAR = [False]
_ball, _turned, _rope = ball, turned, rope


def cut(n, least=4):
    return max(least, int(round(n * DETAIL[0])))


def ball(kit, at, size, colour, stuff=ICING, basis=np.eye(3), sides=18, rows=11, shape=None):
    _ball(kit, at, size, colour, stuff, basis, cut(sides, 5), cut(rows, 4), shape)


def turned(kit, at, profile, colour, sides=32, stuff=ICING, basis=np.eye(3), shape=None):
    _turned(kit, at, profile, colour, sides if shape else cut(sides, 7), stuff, basis, shape)


def rope(kit, path, radius, colour, sides=8, stuff=ICING, **more):
    _rope(kit, path, radius, colour, cut(sides, 3), stuff, **more)


class Model(Kit):
    """A kit with places where a villager can stand: x, y, z, yaw."""

    def __init__(self):
        super().__init__()
        self.spots = []

    def spot(self, x, y, z, yaw=0.0):
        self.spots.append((x, y, z, yaw))


def keep(kit, wanted):
    """Only these triangles, and only the corners they use."""
    v, f, c, uv = kit.arrays()
    f = f[wanted]
    used, f = np.unique(f, return_inverse=True)
    kit.v, kit.f, kit.c, kit.uv, kit.n = [v[used]], [f.reshape(-1, 3)], [c[used]], [uv[used]], len(used)


def trim(kit, low=None, seen_from=None, buried=None, small=0.8, shadow=False):
    """Throws away what nobody can see: slivers at the poles, what lies under the cream (`low`), and what looks
    away from every place in the box `seen_from` = (low corner, high corner) where a camera can be.
    `buried`: a tree of solids; also what sits inside one of them, with no way out from anywhere on it.
    Only triangles under `small` metres: of a big one too much could show between the places that are tried."""
    v, f, _, uv = kit.arrays()
    a, b, c = v[f[:, 0]], v[f[:, 1]], v[f[:, 2]]
    edges = np.stack([np.linalg.norm(p - q, axis=1) for p, q in ((a, b), (b, c), (c, a))])
    good = edges.min(0) > edges.max(0) * 0.004
    if low is not None:
        good &= np.maximum(np.maximum(a[:, 1], b[:, 1]), c[:, 1]) > low
    if buried is not None:
        dirs = hemisphere(9)
        for i in np.nonzero(good & (uv[f, 0].max(1) < 0.3) & (edges.max(0) < small))[0]:
            p, q, w = a[i], b[i], c[i]
            n = np.cross(q - p, w - p)
            n /= np.linalg.norm(n)
            side = (q - p) / np.linalg.norm(q - p)
            ways = [Vector(d) for d in dirs[:, :1] * side + dirs[:, 1:2] * n + dirs[:, 2:] * np.cross(n, side)]
            mid = (p + q + w) / 3
            starts = [Vector(x + n * 0.004) for x in (mid, mid * 0.3 + p * 0.7, mid * 0.3 + q * 0.7, mid * 0.3 + w * 0.7)]
            good[i] = any(buried.ray_cast(x, d, 12.0)[3] is None for x in starts for d in ways)
    if seen_from is not None:
        n = np.cross(b - a, c - a)
        lo, hi = np.array(seen_from[0], float), np.array(seen_from[1], float)
        nearest = np.where(n > 0, hi, lo)
        # A little mercy, because the shading rounds the edges.
        long = np.linalg.norm(n, axis=1)
        # With `shadow` what looks at the sun stays too.
        good &= (((nearest - a) * n).sum(1) > -0.1 * long) | (shadow & (n @ SUN > 0.3 * long))
    keep(kit, good)


# Where the game's cameras can be: over the land, never behind the back edge or outside the sides.
SUN = np.array([-0.55, 0.92, 0.48]) / 1.175
CAMERAS = ((-31, 1.0, -16), (31, 28, 45))


def put(into, model, at, yaw=0.0, scale=1.0):
    into.merge(model, turn(yaw) * scale, at)
    if isinstance(into, Model):
        for x, y, z, w in getattr(model, "spots", []):
            p = turn(yaw) @ np.array([x, y, z]) * scale + np.asarray(at)
            into.spot(*p, w + yaw)


# ---------------------------------------------------------------- shapes
def sheet(kit, grid, colour, stuff=ICING, closed=False, flip=False):
    """A surface through rows of points: grid[row, column] = (x, y, z)."""
    grid = np.asarray(grid, float)
    rows, cols = grid.shape[:2]
    k, i = np.meshgrid(np.arange(rows - 1), np.arange(cols if closed else cols - 1), indexing="ij")
    j = (i + 1) % cols
    a, b, c, d = (x.ravel() for x in (k * cols + i, k * cols + j, (k + 1) * cols + j, (k + 1) * cols + i))
    faces = np.vstack([np.stack([a, b, c], -1), np.stack([a, c, d], -1)])
    kit.add(grid.reshape(-1, 3), faces[:, ::-1] if flip else faces)
    paint(kit, colour, stuff)


def hem(kit, line, outs, colour, long, wide, thick, seed=1, closed=False, middle=None, dome=0.0, lean=0.0, stuff=ICING):
    """Icing over an edge: a fat lip and tongues. `middle`: also covers the top up to that point.
    lean: how far the wall comes out per metre down."""
    line, outs = np.asarray(line, float), np.asarray(outs, float)
    n = len(line)
    r = rng(seed)
    ends = np.vstack([line, line[:1]]) if closed else line
    s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(ends, axis=0), axis=1))])
    total = s[-1]
    s = s[:n]
    low = np.full(n, long[0] * 0.6)
    at = r.uniform(0, wide)
    while at < total + (0 if closed else wide * 0.2):
        w, deep = wide * r.uniform(0.7, 1.2), r.uniform(*long)
        far = np.abs(s - at)
        if closed:
            far = np.minimum(far, total - far)
        low = np.maximum(low, deep * np.sqrt(np.clip(1 - (far / (w * 0.62)) ** 2, 0, 1)))
        at += w * r.uniform(1.0, 1.6)
    rows = []
    if middle is not None:
        middle = np.asarray(middle, float)
        rows += [np.tile(middle + [0, dome, 0], (n, 1)), middle + (line - middle) * 0.62 + [0, dome * 0.62, 0]]
    profile = [(-0.6, 0.45, 0.0), (0.5, 0.25, 0.0), (1.0, -0.35, 0.0), (0.85, 0.0, 0.5), (1.15, 0.0, 0.88), (0.6, 0.0, 1.0), (-0.3, 0.0, 0.96)]
    if FAR[0]:
        profile = [profile[k] for k in (1, 2, 4, 6)]
    for push, up, share in profile:
        drop = low[:, None] * share - up * thick
        rows.append(line + outs * (push * thick + lean * np.maximum(drop, 0)) - np.array([0, 1.0, 0]) * drop)
    grid = np.array(rows)
    probe = np.cross(line[1] - line[0], [0, -1.0, 0])
    sheet(kit, grid, colour, stuff, closed, probe @ outs[0] < 0)


def cap(kit, at, radius, colour, long=(0.2, 0.6), wide=0.6, thick=0.12, seed=1, n=None, dome=0.08, lean=0.0, stuff=ICING):
    """Icing on a round cake."""
    n = cut(n or int(np.clip(TAU * radius / (wide * 0.24), 24, 84)), 20)
    a = np.linspace(0, TAU, n, endpoint=False)
    outs = np.stack([np.cos(a), 0 * a, np.sin(a)], -1)
    hem(kit, np.asarray(at) + outs * radius, outs, colour, long, wide, thick, seed, True, at, dome, lean, stuff)


def ring(kit, at, radius, thick, colour, stuff=ICING, basis=np.eye(3), n=28, sides=7, beads=0, squash=1.0, wobble=0.0):
    """A torus round the upright axis; `beads` makes it a row of piped blobs."""
    n, sides = max(cut(n, 9), beads * 2), cut(sides, 4)
    a, b = np.linspace(0, TAU, n, endpoint=False), np.linspace(0, TAU, sides, endpoint=False)
    t = thick * (1 + (0.26 * np.cos(a * beads) if beads else 0) + wobble * np.sin(a * 5 + 1) * np.cos(a * 3))
    grid = np.array([[((radius + t[i] * math.cos(q)) * math.cos(p), t[i] * math.sin(q) * squash, (radius + t[i] * math.cos(q)) * math.sin(p)) for i, p in enumerate(a)] for q in b] )
    grid = np.concatenate([grid, grid[:1]])
    part = Kit()
    sheet(part, grid, colour, stuff, True, True)
    kit.merge(part, basis, at)


def plate(kit, at, outline, thick, colour, stuff=ICING, basis=np.eye(3), round_=0.3, dome=0.0, back=False, flat=False):
    """A flat shape (x, y) with soft edges, looking to +z. The outline runs against the clock."""
    p = ccw(np.asarray(outline, float))
    mid = p.mean(0)
    size = np.abs(p - mid).max()
    r = min(round_ * thick, size * 0.4)

    def row(inset, z):
        q = mid + (p - mid) * (1 - inset / size)
        return np.stack([q[:, 0], q[:, 1], np.full(len(q), z)], -1)

    front = [row(0, thick / 2 - r), row(r * 0.35, thick / 2 - r * 0.3), row(r * 1.1, thick / 2), row(size * 0.55, thick / 2 + dome * 0.8), row(size * 0.9999, thick / 2 + dome)]
    rows = [np.array(x) for x in front]
    if flat:
        rows = [row(0, 0), row(0, thick / 2), row(size * 0.9999, thick / 2 + dome)]
    elif back:
        rows = [x * [1, 1, -1] for x in front[::-1]] + rows
    else:
        rows = [row(0, -thick / 2)] + rows
    part = Kit()
    sheet(part, rows, colour, stuff, True)
    kit.merge(part, basis, at)


def circle(r, n=18):
    a = np.linspace(0, TAU, n, endpoint=False)
    return np.stack([np.cos(a) * r, np.sin(a) * r], -1)


def heart(r, n=26):
    t = np.linspace(0, TAU, n, endpoint=False)
    return np.stack([16 * np.sin(t) ** 3, 13 * np.cos(t) - 5 * np.cos(2 * t) - 2 * np.cos(3 * t) - np.cos(4 * t) + 2], -1)[::-1] * r / 16


def star(r, tips=5, deep=0.5):
    a = np.linspace(0, TAU, tips * 2, endpoint=False) + math.pi / 2
    by = np.where(np.arange(tips * 2) % 2 == 0, r, r * deep)
    return np.stack([np.cos(a) * by, np.sin(a) * by], -1)


def arch(w, h, n=9):
    a = np.linspace(0, math.pi, n)
    return np.array([(-w / 2, 0), (w / 2, 0)] + [(math.cos(t) * w / 2, h - w / 2 + math.sin(t) * w / 2) for t in a])


def twist(kit, at, profile, colours, strips=6, turns=1.0, bulge=0.06, stuff=SHINY, basis=np.eye(3), cols=3):
    """A round stick of candy with stripes that wind up it. profile: (radius, height) from the bottom up."""
    profile = np.asarray(profile, float)
    if profile[0, 0] > 0.01 and profile[-1, 0] > 0.01:
        # Enough rows, or the stripes cut through the stick.
        fine = np.linspace(profile[0, 1], profile[-1, 1], max(len(profile), int(abs(turns) * 11) + 2))
        profile = np.stack([np.interp(fine, profile[:, 1], profile[:, 0]), fine], -1)
        if profile[:, 0].max() < 0.2:
            cols, strips = 2, min(strips, 6)
    high = profile[:, 1] - profile[0, 1]
    part = Kit()
    for k in range(strips):
        a = (k + np.linspace(0, 1, cols)[None] + turns * strips * (high / high[-1])[:, None]) * TAU / strips
        r = profile[:, :1] * (1 + bulge * np.sin(np.linspace(0, 1, cols) * math.pi)[None])
        sheet(part, np.stack([np.cos(a) * r, np.repeat(profile[:, 1:], cols, 1), np.sin(a) * r], -1), colours[k % len(colours)], stuff, False, True)
    kit.merge(part, basis, at)


def striped(kit, path, radius, colours, sides=7, bands=9, stuff=SHINY):
    """A bent candy cane."""
    path = np.asarray(path, float)
    s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(path, axis=0), axis=1))])
    for k in range(bands):
        t = np.linspace(s[-1] * k / bands, s[-1] * (k + 1) / bands, 3)
        rope(kit, np.stack([np.interp(t, s, path[:, a]) for a in range(3)], -1), radius, colours[k % len(colours)], sides, stuff, caps=k in (0, bands - 1))


def hook(high, wide, lean=1.0, n=9):
    """The line of a candy cane."""
    a = np.linspace(math.pi, 0.0, n)
    return [(0, 0, 0), (0, high * 0.5, 0)] + [(lean * wide * (1 + math.cos(t)), high + wide * math.sin(t), 0) for t in a] + [(lean * wide * 2, high - wide * 0.5, 0)]


def swirl(kit, at, radius, high, colour, turns=3.0, fat=0.3, sides=9, steps=12, start=-1.4, tip=True, second=None):
    """Icing from a piping bag, wound up to a point."""
    count = int(turns * max(9, cut(steps)))
    t = np.linspace(0, 1, count)
    a = start + t * turns * TAU
    r = (radius * (1 - fat)) * (1 - t) ** 0.85
    y = high * (0.10 + 0.86 * t ** 0.93)
    thick = radius * fat * (1.12 - 0.92 * t) * np.clip(t * 14 + 0.35, 0, 1)
    path = np.stack([np.cos(a) * r, y, np.sin(a) * r], -1)
    if tip:
        path[-1] += [radius * 0.06, high * 0.06, 0]
    _rope(kit, path + np.asarray(at), thick, colour, max(7, cut(sides)))
    if second is not None:
        # The dip between the windings carries the second colour.
        ring_ = np.linspace(0, 1, 7)
        turned(kit, at, [(max(0.001, radius * (1 - fat * 0.72) * (1 - q) ** 0.85), high * (0.06 + 0.8 * q)) for q in ring_], second, 18)
    else:
        turned(kit, at, [(radius * 0.9, 0.0), (radius * 0.62, high * 0.25), (radius * 0.3, high * 0.6), (0.001, high * 0.85)], colour, 14)
    return path + np.asarray(at), thick


def sprinkle(kit, path, thick, count, size, seed, colours=CANDY, low=0.0, high=0.85):
    """Hundreds and thousands on the outside of a swirl."""
    r = rng(seed)
    path = np.asarray(path)
    middle = path.mean(0)
    for k in range(count):
        t = low + (high - low) * (k + r.uniform()) / count
        i = t * (len(path) - 1)
        p = np.array([np.interp(i, np.arange(len(path)), path[:, a]) for a in range(3)])
        w = np.interp(i, np.arange(len(path)), thick)
        out = (p - middle) * [1, 0, 1]
        out /= max(np.linalg.norm(out), 1e-6)
        up = r.uniform(0.1, 1.1)
        n = out * math.cos(up) + np.array([0, math.sin(up), 0])
        side = np.cross(n, r.normal(size=3))
        side /= np.linalg.norm(side)
        c = p + n * w
        rope(kit, [c - side * size, c + side * size], size * 0.42, colours[int(r.integers(len(colours)))], 3, SHINY)


def cream_foot(kit, radius, seed=1, tall=0.3, n=26):
    n = cut(n, 12)
    """Whipped cream that has crept up round something that stands in it."""
    r = rng(seed)
    a = np.linspace(0, TAU, n, endpoint=False)
    by = 1 + 0.05 * np.sin(a * 3 + r.uniform(0, 6)) + 0.035 * np.sin(a * 7 + r.uniform(0, 6))
    rows = []
    for push, y in [(-0.12, tall * 0.7), (0.1, tall), (0.42, tall * 0.62), (0.75, tall * 0.12), (1.3, -0.12)]:
        q = (radius + push * (0.5 + tall)) * by
        rows.append(np.stack([np.cos(a) * q, np.full(n, y) * (0.8 + 0.35 * np.sin(a * 5 + seed)), np.sin(a) * q], -1))
    sheet(kit, rows, WHITE, ICING, True)


# ---------------------------------------------------------------- house parts
def door(kit, at, w, h, colour, yaw=0.0, pitch=0.0, frame=WHITE):
    b = turn(yaw, pitch)
    at = np.asarray(at, float)
    plate(kit, at, arch(w, h, 7), 0.16, colour, CRUMB, b, flat=True)
    edge = arch(w * 1.08, h * 1.04, 7)
    line = np.vstack([edge[1:], edge[:1]])
    rope(kit, np.stack([line[:, 0], line[:, 1], np.full(len(line), 0.07)], -1) @ b.T + at, 0.085 * h / 1.2, frame, 6)
    ball(kit, at + b @ [w * 0.27, h * 0.42, 0.12], (0.06, 0.06, 0.06), GOLD, SHINY, sides=6, rows=5)
    plate(kit, at + b @ [0, h * 0.7, 0.09], heart(w * 0.19, 12), 0.06, GLOW, LIT, b, flat=True)


def window(kit, at, r, yaw=0.0, pitch=0.0, frame=WHITE, box=None):
    b = turn(yaw, pitch)
    at = np.asarray(at, float)
    plate(kit, at, circle(r, 10), 0.08, GLOW, LIT, b, flat=True)
    ring(kit, at + b @ [0, 0, 0.04], r * 1.05, r * 0.2, frame, ICING, b @ turn(0, math.pi / 2), 17, 6)
    for way in ([r, 0, 0], [0, r, 0]):
        way = np.array(way)
        rope(kit, [at + b @ (way + [0, 0, 0.06]), at + b @ (-way + [0, 0, 0.06])], r * 0.1, frame, 3, caps=False)
    if box is not None:
        c = at + b @ [0, -r * 1.35, 0.14]
        rope(kit, [c - b @ [r * 1.15, 0, 0], c + b @ [r * 1.15, 0, 0]], r * 0.36, WAFER, 7, CRUMB)
        for k in range(3):
            ball(kit, c + b @ [(k - 1) * r * 0.7, r * 0.36, 0.02], (r * 0.34,) * 3, box[k % len(box)], SHINY, sides=6, rows=5)


def cherry(kit, at, r, colour=CHERRY):
    ball(kit, at, (r, r * 0.95, r), colour, SHINY, sides=12, rows=8)
    x, y, z = at
    rope(kit, [(x, y + r * 0.8, z), (x + r * 0.15, y + r * 1.6, z), (x + r * 0.6, y + r * 2.3, z)], r * 0.09, LEAF, 5)


def gumdrop(kit, at, r, h, colour, sides=11):
    turned(kit, at, [(r * 0.9, 0), (r, h * 0.12), (r * 0.93, h * 0.45), (r * 0.72, h * 0.78), (r * 0.36, h * 0.96), (0.001, h)], colour, sides, SHINY)


def mallow_shape(kit, at, r, h, colour, basis=np.eye(3), sides=18):
    turned(kit, at, [(0.001, 0), (r * 0.7, 0), (r * 0.94, h * 0.07), (r * 1.02, h * 0.25), (r * 1.03, h * 0.6), (r * 0.98, h * 0.86), (r * 0.78, h * 0.98), (0.001, h * 1.02)], colour, sides, ICING, basis)


def bunting(kit, a, b, flags=9, sag=0.7, size=0.36, colours=(PINK, WHITE, MINT, LEMON), lights=False):
    a, b = np.asarray(a, float), np.asarray(b, float)
    t = np.linspace(0, 1, flags + 1)
    line = a + (b - a) * t[:, None] - np.array([0, 1, 0]) * (sag * 4 * t * (1 - t))[:, None]
    rope(kit, line, 0.03, WHITE, 3, caps=False)
    for k in range(flags):
        p, q = line[k] * 0.85 + line[k + 1] * 0.15, line[k] * 0.15 + line[k + 1] * 0.85
        m = (p + q) / 2 - [0, size * 1.2, 0]
        if lights:
            ball(kit, (p + q) / 2 - [0, 0.12, 0], (0.1, 0.13, 0.1), [GLOW, PINK, MINT][k % 3], LIT, sides=6, rows=5)
        else:
            kit.add([p, q, m, p, q, m], [(0, 2, 1), (3, 4, 5)])
            paint(kit, colours[k % len(colours)])


def pennant(kit, at, high, colour, size=0.9):
    x, y, z = at
    rope(kit, [(x, y, z), (x, y + high, z)], 0.045, WHITE, 5)
    ball(kit, (x, y + high, z), (0.09, 0.09, 0.09), GOLD, SHINY, sides=7, rows=5)
    wave = [[(x + t * size, y + high - 0.08 - 0.5 * size * (0.35 * t + s * (1 - 0.7 * t)), z + 0.1 * math.sin(t * 5)) for t in np.linspace(0, 1, 6)] for s in (0, 1)]
    sheet(kit, wave, colour, flip=True)
    sheet(kit, wave, colour)


# ---------------------------------------------------------------- the village
def cupcake(wrap, icing, second=None, r=2.1, seed=1, top="cherry", chimney=True, tall=1.0, windows=2):
    m = Model()
    h = 2.5 * tall
    low = r * 0.78
    lean = math.atan2(r - low, h)
    flutes = 19

    def pleats(v, a, row):
        by = 1 + 0.035 * np.sign(np.cos(a * flutes)) * np.abs(np.cos(a * flutes)) ** 0.5
        return v * np.stack([by, np.ones(len(v)), by], -1)

    turned(m, (0, 0, 0), [(low * 0.97, -0.3), (r, h * 0.97), (r * 1.03, h)], wrap, flutes * 2, ICING, shape=pleats)
    for high in (0.16, 0.9):
        ring(m, (0, h * high, 0), low + (r - low) * high + 0.03, 0.07, WHITE, ICING, n=32, sides=5)
    # The sponge has risen over the paper.
    ring(m, (0, h + 0.08, 0), r * 0.93, r * 0.17, SPONGE, CRUMB, n=30, sides=7, wobble=0.16)
    path, thick = swirl(m, (0, h + 0.12, 0), r * 1.04, r * 1.42, icing, 3.0, second=second)
    sprinkle(m, path, thick, 18, 0.095 * r / 2, seed)
    y = h + 0.12 + r * 1.42
    if top == "cherry":
        cherry(m, (0, y + r * 0.06, 0), r * 0.23)
    elif top == "berry":
        berry(m, (0, y - r * 0.06, 0), (r * 0.25, r * 0.5), seeds=False, sides=12)
    elif top == "star":
        plate(m, (0, y + r * 0.2, 0), star(r * 0.3), 0.14, GOLD, SHINY, turn(0.2), back=True)
    door(m, (0, 0.34, low + 0.06), 0.86, 1.35, [WAFER_DARK, MILK][seed % 2], pitch=lean)
    for k in range(windows):
        a = [-0.85, 0.85, 0.0][k]
        high = [1.35, 1.35, 2.0][k] * tall
        q = low + (r - low) * high / h + 0.05
        window(m, (math.sin(a) * q, high, math.cos(a) * q), 0.32, a, lean, box=[PINK, CHERRY, LEMON] if k < 2 else None)
    # A dormer in the icing.
    a = 0.12
    q = r * 0.83
    ball(m, (math.sin(a) * q * 0.86, h + 0.62 * r, math.cos(a) * q * 0.86), (0.42, 0.46, 0.4), icing, sides=12, rows=8)
    window(m, (math.sin(a) * (q + 0.14), h + 0.6 * r, math.cos(a) * (q + 0.14)), 0.24, a, -0.1)
    if chimney:
        c = (-r * 0.62, h + r * 0.62, -r * 0.1)
        twist(m, c, [(0.17, -0.3), (0.17, 0.5), (0.17, 1.0)], [CHOC, WAFER], 4, 0.8, stuff=CRUMB)
        for k in range(3):
            ball(m, (c[0] - 0.1 * k * k, c[1] + 1.15 + 0.36 * k, c[2]), (0.17 + 0.07 * k,) * 3, WHITE, sides=12, rows=8)
    # A biscuit for a doorstep.
    cookie(m, (0, 0.16, low + 0.95), 1.0, seed)
    m.spot(-0.45, 0.31, low + 1.05, -0.1)
    m.spot(0.5, 0.31, low + 1.15, 0.15)
    cream_foot(m, low + 0.05, seed)
    return m


def cookie(kit, at, r, seed=1, thick=0.3):
    rr = rng(seed)
    x, y, z = at
    turned(kit, at, [(r * 0.9, -thick * 0.5), (r, -thick * 0.2), (r * 0.98, thick * 0.2), (r * 0.85, thick * 0.46), (0.001, thick * 0.5)], WAFER, 18, CRUMB)
    for k in range(6):
        a, q = k * 2.4 + rr.uniform(0, 0.6), r * math.sqrt((k + 0.7) / 6.5) * 0.86
        ball(kit, (x + math.cos(a) * q, y + thick * 0.46, z + math.sin(a) * q), (0.11, 0.07, 0.11), CHOC, SHINY, sides=6, rows=4)


def pancakes(icing=PINK, seed=1):
    """A stack of pancakes, and a doughnut that leans on it."""
    m = Model()
    r = rng(seed)
    y = 0.0
    for k in range(6):
        w = 2.15 - 0.05 * k + r.uniform(-0.08, 0.08)
        x, z = r.uniform(-0.12, 0.12, 2)
        turned(m, (x, y, z), [(w * 0.93, 0.0), (w * 1.01, 0.17), (w * 0.94, 0.37)], SPONGE, 28, CRUMB)
        turned(m, (x, y, z), [(w * 0.945, 0.355), (w * 0.8, 0.41), (0.001, 0.42)], CRUST, 28, CRUMB)
        y += 0.4
    cap(m, (0, y + 0.03, 0), 1.72, rgb("d8862a"), (0.3, 1.5), 0.62, 0.13, seed + 2, stuff=SHINY, dome=0.03, lean=0.2)
    pillow(m, (0.15, y + 0.24, -0.5), (0.95, 0.34, 0.85), LEMON, 0.4, bevel=0.1, step=0.4, stuff=ICING)
    m.spot(-1.0, y + 0.1, 0.65, -0.2)
    m.spot(-0.25, y + 0.1, 0.95, 0.0)
    m.spot(0.75, y + 0.1, 0.75, 0.3)
    m.spot(0.15, y + 0.41, -0.5, 0.0)
    # The doughnut.
    big, fat = 1.42, 0.68
    b = turn(0.35, 0, 0) @ turn(0, math.pi / 2 - 0.32, 0)
    at = np.array([2.75, 1.75, 1.15])
    part = Kit()
    ring(part, (0, 0, 0), big, fat, SPONGE, CRUMB, n=34, sides=12)
    a = np.linspace(0, TAU, 32, endpoint=False)
    rows = []
    for q in np.linspace(-0.12, math.pi + 0.12, 7):
        edge = 0.2 * np.sin(a * 5 + seed) * abs(math.cos(q)) ** 3 * np.sign(math.cos(q)) + 0.1 * np.sin(a * 8) * abs(math.cos(q)) ** 3
        t = fat * 1.07
        rows.append(np.stack([(big + t * np.cos(q + edge * -1)) * np.cos(a), t * np.sin(q + edge * -1), (big + t * np.cos(q + edge * -1)) * np.sin(a)], -1))
    sheet(part, rows, icing, SHINY, True, True)
    for k in range(34):
        p, q = r.uniform(0, TAU), r.uniform(0.5, 2.6)
        t = fat * 1.09
        c = np.array([(big + t * math.cos(q)) * math.cos(p), t * math.sin(q), (big + t * math.cos(q)) * math.sin(p)])
        n = np.array([math.cos(q) * math.cos(p), math.sin(q), math.cos(q) * math.sin(p)])
        side = np.cross(n, r.normal(size=3))
        side *= 0.12 / np.linalg.norm(side)
        rope(part, [c - side, c + side], 0.055, [WHITE, LEMON, MINT, SKY, CHERRY][k % 5], 4, SHINY)
    m.merge(part, b, at)
    ring(m, (at[0], 0.03, at[2] + 0.4), 1.05, 0.26, WHITE, n=22, sides=6, wobble=0.3)
    door(m, (-0.35, 0.28, 2.12), 0.8, 1.2, MILK)
    window(m, (-1.38, 1.3, 1.66), 0.28, -0.7)
    cream_foot(m, 2.1, seed)
    return m


def cone(scoop=MINT, flag=CHERRY, seed=1):
    """Somebody dropped an ice cream. Now it is a tower."""
    m = Model()
    ball(m, (0, 0.95, 0), (2.05, 1.5, 2.05), scoop, sides=26, rows=12, shape=lambda p: p * (1 + 0.035 * noise(p, 1.6, seed))[:, None])
    ring(m, (0, 0.18, 0), 2.0, 0.36, scoop, n=34, sides=7, wobble=0.42)
    for k in range(9):
        a = k * 2.39 + 0.3
        q = 1.75 + 0.1 * (k % 3)
        ball(m, (math.cos(a) * q, 0.75 + 0.13 * (k % 5), math.sin(a) * q), (0.14, 0.1, 0.14), CHOC, SHINY, sides=6, rows=4)
    low, high, w = 1.95, 5.9, 1.62
    turned(m, (0, 0, 0), [(w, low), (w * 0.66, low + (high - low) * 0.34), (w * 0.33, low + (high - low) * 0.67), (0.07, high)], WAFER, 22, CRUMB)
    t = np.linspace(0, 0.94, 7)
    for way in (-1, 1):
        for k in range(8):
            a = k / 8 * TAU + way * t * 2.6
            r = w * (1 - t) + 0.02
            rope(m, np.stack([np.cos(a) * r, low + (high - low) * t, np.sin(a) * r], -1), 0.055 * (1.1 - 0.5 * t), WAFER_DARK, 3, CRUMB, caps=False)
    ring(m, (0, low + 0.05, 0), w + 0.03, 0.2, WAFER, CRUMB, n=26, sides=7)
    ring(m, (0, low + 0.24, 0), w - 0.02, 0.08, WAFER_DARK, CRUMB, n=26, sides=5)
    door(m, (0, 0.3, 2.02), 0.85, 1.3, MILK, pitch=-0.12)
    lean = -math.atan2(w, high - low)
    window(m, (0.1, 3.2, 1.15), 0.32, 0.1, lean)
    window(m, (-0.55, 4.2, 0.48), 0.2, -0.85, lean)
    # A balcony of wafer half way up.
    turned(m, (0, 2.35, 0), [(1.4, -0.1), (2.05, -0.03), (2.05, 0.07), (1.4, 0.09)], WAFER_DARK, 24, CRUMB)
    ring(m, (0, 2.42, 0), 2.03, 0.09, WHITE, n=26, sides=5)
    for a in (-0.75, 0.0, 0.8):
        m.spot(math.sin(a) * 1.75, 2.44, math.cos(a) * 1.75, a * 0.6)
    pennant(m, (0, high - 0.1, 0), 1.0, flag)
    cream_foot(m, 2.15, seed)
    return m


def teapot(glaze, trim, seed=1):
    m = Model()
    turned(m, (0, 0.1, 0), [(1.2, -0.1), (1.6, 0.0), (2.5, 0.2), (3.05, 0.42), (3.1, 0.5), (3.0, 0.52), (2.4, 0.34), (1.4, 0.28), (0.001, 0.28)], WHITE, 34, SHINY)
    ring(m, (0, 0.6, 0), 3.05, 0.07, GOLD, SHINY, n=34, sides=5)
    ball(m, (0, 1.95, 0), (1.95, 1.62, 1.95), glaze, SHINY, sides=28, rows=14)
    turned(m, (0, 0.35, 0), [(1.3, 0), (1.15, 0.12), (1.1, 0.35)], GOLD, 24, SHINY)
    turned(m, (0, 3.2, 0), [(1.12, 0), (1.18, 0.1), (1.05, 0.26), (0.72, 0.5), (0.3, 0.62), (0.001, 0.64)], trim, 24, SHINY)
    ring(m, (0, 3.25, 0), 1.12, 0.1, GOLD, SHINY, n=26, sides=6)
    ball(m, (0, 4.05, 0), (0.27, 0.27, 0.27), CHERRY, SHINY, sides=12, rows=8)
    rope(m, [(1.6, 1.4, 0), (2.25, 1.55, 0), (2.7, 2.1, 0), (2.95, 2.8, 0), (3.35, 3.2, 0)], [0.55, 0.45, 0.34, 0.26, 0.25], glaze, 12, SHINY)
    ring(m, (3.35, 3.2, 0), 0.24, 0.07, GOLD, SHINY, turn(0, 0, -0.7), 14, 5)
    t = np.linspace(-1.25, 1.25, 11)
    rope(m, [(-1.75 - 1.15 * math.cos(q), 2.05 + 1.0 * math.sin(q), 0) for q in t], 0.19, trim, 9, SHINY)
    for a, high in ((-0.95, 2.1), (0.95, 2.1), (0.0, 2.65)):
        q = 1.95 * math.sqrt(max(0, 1 - ((high - 1.95) / 1.62) ** 2))
        if a:
            window(m, (math.sin(a) * q, high, math.cos(a) * q), 0.33, a)
        else:
            plate(m, (0, high, q - 0.02), heart(0.27, 18), 0.12, trim, SHINY, turn(0, -0.45))
    door(m, (0, 0.5, 1.72), 0.85, 1.35, WAFER_DARK, pitch=0.05)
    for a in (-0.55, 0.45, 1.0, -1.1):
        m.spot(math.sin(a) * 2.55, 0.46, math.cos(a) * 2.55, a * 0.5)
    m.spot(0.75, 3.62, 0.3, 0.1)
    cream_foot(m, 2.7, seed, 0.22)
    return m


def teacup(glaze, trim, seed=1):
    m = Model()
    turned(m, (0, 0, 0), [(0.75, -0.2), (0.8, 0.1), (1.15, 0.45), (1.35, 1.0), (1.42, 1.45), (1.34, 1.47), (1.22, 1.1), (1.2, 1.05)], glaze, 26, SHINY)
    ring(m, (0, 1.46, 0), 1.38, 0.06, GOLD, SHINY, n=26, sides=5)
    turned(m, (0, 0, 0), [(1.27, 1.13), (0.6, 1.16), (0.001, 1.16)], MILK, 22, SHINY)
    ring(m, (1.6, 0.85, 0), 0.4, 0.12, trim, SHINY, turn(0, math.pi / 2), 16, 7)
    for k in range(5):
        a = -1.0 + k * 0.5
        ball(m, (math.sin(a) * 1.33, 0.9, math.cos(a) * 1.33), (0.13, 0.13, 0.05), trim, SHINY, turn(a), 8, 5)
    mallow_shape(m, (-0.5, 1.06, -0.3), 0.36, 0.4, WHITE, turn(0.2, 0.15), 12)
    m.spot(0.3, 0.98, 0.35, 0.15)
    cream_foot(m, 0.9, seed)
    return m


def macaron(kit, at, r, colour, fill=CREAM, basis=np.eye(3), sides=25):
    part = Kit()
    h = r * 0.62
    for s in (-1, 1):
        shell = [(1.0, 0.1), (1.03, 0.16), (0.98, 0.22), (1.0, 0.28), (0.96, 0.38), (0.78, 0.47), (0.42, 0.5), (0.001, 0.5)]
        p = [(a * r, 0.5 * h + s * b * h) for a, b in (shell if s > 0 else shell[::-1])]
        turned(part, (0, 0, 0), p, colour, sides, ICING)
    turned(part, (0, 0, 0), [(0.94 * r, 0.36 * h), (0.99 * r, 0.5 * h), (0.94 * r, 0.64 * h)], fill, sides, ICING)
    kit.merge(part, basis, at)


def macarons(seed=1, colours=(PINK, MINT, LEMON, LILAC)):
    """A stack that will hold. Probably."""
    m = Model()
    y = -0.1
    x = 0.0
    r = rng(seed)
    for k, c in enumerate(colours):
        w = 1.75 - 0.22 * k
        x += (0.24, -0.38, 0.34, -0.2)[k % 4]
        macaron(m, (x, y, 0), w, c, [CREAM, CHOC, ROSE, WHITE][k % 4], turn(k, 0.05 * (-1) ** k, 0.04))
        if k < 3:
            window(m, (x + 0.35 * (-1) ** k, y + w * 0.31, w * 0.99), 0.2, 0.3 * (-1) ** k)
        y += w * 0.62
    m.spot(x - 0.35, y - 0.03, 0.25, -0.2)
    m.spot(x + 0.4, y - 0.03, 0.2, 0.25)
    m.spot(-1.1, 0.99, 0.95, -0.4)
    for s in (-1, 1):
        rope(m, [(1.25 + s * 0.2, -0.3, 2.05), (0.7 + s * 0.2, 2.95, 1.3)], 0.055, WAFER_DARK, 5, CRUMB)
    for k in range(8):
        t = (k + 0.8) / 8.4
        c = np.array([1.25, -0.3, 2.05]) * (1 - t) + np.array([0.7, 2.95, 1.3]) * t
        rope(m, [c - [0.22, 0, 0], c + [0.22, 0, 0]], 0.045, WAFER, 4, CRUMB)
    cream_foot(m, 1.72, seed)
    return m


def stand(icing, second, seed=1, seats=5, steps=3, post=CHERRY):
    """A slice of layer cake cut into benches, for people with good manners and bad seats."""
    m = Model()
    wide = seats * 1.02 + 0.5
    r = rng(seed)
    for k in range(steps):
        top = 0.95 + 0.85 * k
        z = 1.1 - 1.15 * k
        pillow(m, (0, top / 2 - 0.35, z - 0.05), (wide, top + 0.5, 1.2), SPONGE if k % 2 == 0 else MILKY, bevel=0.14, step=9, puff=0.0, seed=k, stuff=CRUMB)
        rope(m, [(-wide / 2 - 0.02, top - 0.56, z + 0.52), (wide / 2 + 0.02, top - 0.56, z + 0.52)], 0.1, ROSE if k % 2 == 0 else CHOC, 7)
        colour = icing if k % 2 == 0 else second
        pillow(m, (0, top - 0.04, z), (wide + 0.1, 0.24, 1.26), colour, bevel=0.11, step=2, puff=0.02, seed=k + 9)
        n = int(wide / 0.17)
        line = np.stack([np.linspace(-wide / 2 + 0.08, wide / 2 - 0.08, n), np.full(n, top - 0.02), np.full(n, z + 0.6)], -1)
        hem(m, line, np.tile([0, 0, 1.0], (n, 1)), colour, (0.12, 0.44), 0.42, 0.075, seed * 7 + k)
        for i in range(seats):
            if (i * 2 + k) % 3 == seed % 3 and seats > 1:
                continue
            m.spot((i - (seats - 1) / 2) * 1.02 + (0.2 if k % 2 else -0.12) + r.uniform(-0.12, 0.12), top + 0.09, z + r.uniform(0.0, 0.2), 0.0)
    back = 0.95 + 0.85 * (steps - 1)
    for s in (-1, 1):
        twist(m, (s * (wide / 2 + 0.22), 0, -0.5), [(0.16, 0), (0.16, back + 1.5)], [WHITE, post], 6, 0.9)
        ball(m, (s * (wide / 2 + 0.22), back + 1.62, -0.5), (0.24, 0.24, 0.24), GOLD, SHINY, sides=10, rows=7)
    bunting(m, (-wide / 2 - 0.2, back + 1.45, -0.5), (wide / 2 + 0.2, back + 1.45, -0.5), 9, 0.45, 0.36, (icing, WHITE, second, LEMON))
    for x in np.linspace(-wide / 2, wide / 2, 5):
        ball(m, (x, 0.05, 1.78), (0.75, 0.26, 0.36), WHITE, sides=9, rows=6)
    return m


def lighthouse(stripe=CHERRY, seed=1):
    m = Model()
    turned(m, (0, 0, 0), [(2.2, -0.4), (2.3, 0.2), (2.15, 0.6), (1.6, 0.75), (0.001, 0.8)], SPONGE, 28, CRUMB)
    cap(m, (0, 0.8, 0), 2.02, MINT, (0.15, 0.6), 0.6, 0.14, seed, dome=0.04)
    twist(m, (0, 0.8, 0), [(1.2, 0), (1.05, 1.0), (0.93, 2.1), (0.86, 3.3), (0.84, 4.0)], [WHITE, stripe], 8, 0.8, 0.045)
    turned(m, (0, 4.75, 0), [(0.85, -0.1), (1.3, 0.05), (1.34, 0.16), (0.7, 0.2)], WAFER, 24, CRUMB)
    ring(m, (0, 5.2, 0), 1.24, 0.05, GOLD, SHINY, n=24, sides=5)
    for k in range(10):
        a = k / 10 * TAU
        rope(m, [(math.cos(a) * 1.24, 4.9, math.sin(a) * 1.24), (math.cos(a) * 1.24, 5.2, math.sin(a) * 1.24)], 0.035, GOLD, 4, SHINY)
    turned(m, (0, 4.95, 0), [(0.58, 0), (0.62, 0.35), (0.58, 0.78)], GLOW, 14, LIT)
    path, thick = swirl(m, (0, 5.68, 0), 0.95, 1.05, PINK, 2.4, 0.33, 7, 12)
    cherry(m, (0, 6.85, 0), 0.2)
    door(m, (0, 0.82, 1.12), 0.72, 1.15, WAFER_DARK, pitch=-0.14)
    window(m, (0.25, 2.9, 0.98), 0.24, 0.25, -0.08)
    window(m, (-0.35, 3.9, 0.83), 0.2, -0.4, -0.05)
    m.spot(-0.55, 4.93, 0.85, -0.4)
    m.spot(0.5, 4.93, 0.88, 0.4)
    m.spot(-1.1, 0.95, 1.2, -0.3)
    m.spot(1.15, 0.95, 1.15, 0.3)
    cream_foot(m, 2.25, seed)
    return m


def jelly_bear(colour, seed=1, party=True):
    """Sits in the cream up to the tummy and is happy."""
    m = Model()
    dark = tuple(np.asarray(colour) * 0.55)

    def lump(at, size, c=colour, **more):
        ball(m, at, size, c, SHINY, sides=more.get("sides", 14), rows=more.get("rows", 9), basis=more.get("basis", np.eye(3)))
    lump((0, 1.0, 0), (1.25, 1.4, 1.05), sides=18, rows=11)
    lump((0, 1.0, 0.45), (0.8, 0.85, 0.72))
    lump((0, 2.95, 0.05), (1.02, 0.92, 0.9), sides=18, rows=11)
    lump((0, 2.72, 0.75), (0.42, 0.32, 0.34))
    for s in (-1, 1):
        lump((s * 0.76, 3.68, 0), (0.36, 0.36, 0.24))
        lump((s * 0.76, 3.68, 0.17), (0.2, 0.2, 0.12), dark, sides=9, rows=6)
        lump((s * 0.7, 0.25, 0.95), (0.42, 0.42, 0.72))
        lump((s * 0.7, 0.32, 1.58), (0.24, 0.24, 0.1), dark, sides=9, rows=6)
        lump((s * 0.36, 3.12, 0.84), (0.12, 0.15, 0.08), INK, sides=8, rows=6)
        lump((s * 0.33, 3.18, 0.91), (0.04, 0.05, 0.03), WHITE, sides=5, rows=4)
        lump((s * 1.12, 1.55, 0.45), (0.32, 0.3, 0.72), basis=turn(s * 0.45, -0.75))
    lump((0, 2.84, 1.06), (0.15, 0.1, 0.08), INK, sides=8, rows=6)
    if party:
        twist(m, (0.1, 3.72, 0), [(0.5, 0), (0.25, 0.55), (0.02, 1.1)], [WHITE, LEMON, PINK], 6, 0.5, 0.03, ICING, turn(0, 0, -0.12))
        ball(m, (0.24, 4.84, 0), (0.17, 0.17, 0.17), WHITE, sides=8, rows=6)
    else:
        m.spot(0, 3.8, 0.1)
    ring(m, (0, 0.02, 0.2), 1.45, 0.34, WHITE, n=26, sides=6, wobble=0.25)
    return m


def duck(hat=True):
    m = Model()

    def tail(p):
        q = p.copy()
        q[:, 1] += np.clip(-p[:, 2] - 0.5, 0, 2) ** 1.6 * 0.62
        return q
    ball(m, (0, 0.42, 0), (1.05, 0.82, 1.3), MARZIPAN, ICING, sides=18, rows=11, shape=tail)
    ball(m, (0, 1.6, 0.62), (0.72, 0.68, 0.7), MARZIPAN, ICING, sides=16, rows=10)
    ball(m, (0, 1.5, 1.34), (0.34, 0.1, 0.3), CLEMENTINE[0], SHINY, sides=10, rows=6)
    ball(m, (0, 1.4, 1.28), (0.27, 0.08, 0.24), CLEMENTINE[2], SHINY, sides=10, rows=5)
    for s in (-1, 1):
        ball(m, (s * 0.36, 1.78, 1.14), (0.11, 0.14, 0.08), INK, SHINY, sides=8, rows=6)
        ball(m, (s * 0.35, 1.83, 1.21), (0.04, 0.045, 0.03), WHITE, SHINY, sides=5, rows=4)
        ball(m, (s * 0.52, 1.5, 1.05), (0.13, 0.09, 0.07), PINK, sides=7, rows=5)
        ball(m, (s * 0.98, 0.62, -0.15), (0.22, 0.45, 0.78), rgb("ffca3a"), ICING, turn(0, -0.25, 0), 10, 7)
    if hat:
        berry(m, (0.05, 2.2, 0.55), (0.32, 0.42), turn(0, 0, -0.15), 10, seeds=False)
    ring(m, (0, 0.0, 0), 1.12, 0.26, WHITE, n=22, sides=6, wobble=0.3)
    return m


def raft(sail=PINK, seed=1):
    """A biscuit with a sail. The crew is not worried."""
    m = Model()
    cookie(m, (0, 0.22, 0), 1.6, seed, 0.42)
    striped(m, np.array([(0, 0.3, -0.35), (0, 1.4, -0.35), (0, 2.9, -0.35)]), 0.09, [WHITE, CHERRY], bands=9)
    ball(m, (0, 2.95, -0.35), (0.14, 0.14, 0.14), GOLD, SHINY, sides=8, rows=6)
    u, w = np.meshgrid(np.linspace(0, 1, 6), np.linspace(0, 1, 6))
    belly = 0.55 * np.sin(u * math.pi) * np.sin(np.clip(w, 0.02, 1) * math.pi * 0.9)
    for side in (0, 1):
        grid = np.stack([-1.05 + 2.1 * u + 0.0 * w, 2.7 - 1.65 * w, -0.35 + belly + side * 0.02], -1)
        sheet(m, grid, sail, flip=side == 1)
    plate(m, (0, 1.95, 0.22), heart(0.3, 18), 0.06, WHITE)
    m.spot(-0.75, 0.42, 0.55, -0.2)
    m.spot(0.1, 0.42, 0.95, 0.05)
    m.spot(0.85, 0.42, 0.4, 0.3)
    ring(m, (0, 0.0, 0), 1.6, 0.2, WHITE, n=26, sides=6, wobble=0.35)
    return m


def whisk(seed=1):
    """Whoever whipped all this cream left the whisk in it."""
    m = Model()
    part = Kit()
    twist(part, (0, 0, 0), [(0.3, -1.2), (0.34, 0.2), (0.3, 1.3), (0.36, 1.55)], [CHERRY, WHITE], 8, 0.5, 0.04)
    turned(part, (0, 1.5, 0), [(0.36, 0), (0.4, 0.1), (0.34, 0.3), (0.2, 0.42)], GOLD, 14, SHINY)
    t = np.linspace(0, math.pi, 17)
    for k in range(5):
        b = turn(k * math.pi / 5)
        path = np.stack([-np.cos(t) * (0.16 + 1.0 * np.sin(t) ** 1.2), 1.8 + 3.0 * np.sin(t) ** 0.8, 0 * t], -1)
        rope(part, path @ b.T, 0.055, STEEL, 5, SHINY)
    ball(part, (0, 4.35, 0), (0.85, 0.62, 0.85), WHITE, sides=16, rows=9, shape=lambda p: p * (1 + 0.16 * noise(p, 2.2, seed))[:, None])
    swirl(part, (0, 4.62, 0), 0.72, 1.0, WHITE, 2.0, 0.36)
    m.merge(part, turn(0.4, 0.12, 0.3), (0, 0, 0))
    cream_foot(m, 0.45, seed, 0.6, 18)
    return m


def cane(high=3.2, wide=0.55, r=0.17, colours=(WHITE, CHERRY), lean=1.0):
    m = Model()
    striped(m, hook(high, wide, lean), r, colours, 8, 12)
    cream_foot(m, r + 0.05, 2, 0.25, 12)
    return m


def island(kind=0, seed=1):
    """Little things between the houses."""
    m = Model()
    if kind == 0:
        for k, (x, z, r) in enumerate([(0, 0, 0.75), (1.0, 0.5, 0.5), (-0.8, 0.6, 0.42), (0.3, 1.1, 0.34)]):
            gumdrop(m, (x, -0.15, z), r, r * 1.5, CANDY[(seed + k) % 6], 14)
            ring(m, (x, 0, z), r * 1.02, 0.12, WHITE, n=14, sides=5)
    elif kind == 1:
        berry(m, (0, -0.3, 0), (0.8, 1.7), turn(0.3, 0.15, 0.2), 16, seeds=seed == 1)
        berry(m, (1.35, -0.25, 0.5), (0.5, 1.05), turn(0, 0, -0.3), 12, seeds=False)
        ring(m, (0, 0, 0), 0.8, 0.2, WHITE, n=16, sides=5, wobble=0.3)
    else:
        mallow_shape(m, (0, -0.4, 0), 0.8, 1.15, WHITE, turn(0, 0.1, 0.12))
        mallow_shape(m, (1.2, -0.35, 0.55), 0.62, 0.9, PINK, turn(0, 0.2, -0.2))
        mallow_shape(m, (0.35, 0.62, 0.1), 0.55, 0.72, PINK, turn(0.3, 0, -0.1))
        m.spot(0.35, 1.36, 0.15)
        ring(m, (0, 0, 0), 0.8, 0.16, WHITE, n=16, sides=5, wobble=0.3)
    return m


def near():
    m = Model()
    floor = Kit()
    floor.add([(-9, 0, -9), (-9, 0, 9), (9, 0, 9), (9, 0, -9)], [(0, 1, 2), (0, 2, 3)])

    def here(make, x, z, yaw=0.0, scale=1.0, y=0.0):
        DETAIL[0] = 0.5 if z < -25 else 0.6
        model = make()
        shade([model], [model, floor], 8, 1.4)
        trim(model, -0.1, buried=tree_of([model]))
        COUNTS.append((sum(len(f) for f in model.f), "%d,%d" % (x, z)))
        put(m, model, (x, SEA + y, z), yaw, scale)

    blue, red = BLUEBERRY, STRAWBERRY
    # Behind the land, from the fountain to the left.
    here(lambda: stand(PINK, MINT, 1), -10.2, -19.9, 0.1)
    here(lambda: cupcake(blue[0], PINK, WHITE, 2.2, 1, "cherry"), -8.6, -26.8, 0.1)
    here(lambda: pancakes(PINK, 1), -17.8, -21.2, 0.1, 0.95)
    here(lambda: cone(MINT, CHERRY, 2), -14.2, -28.2, 0.15)
    here(lambda: cupcake(ROSE, LEMON, WHITE, 1.7, 2, "star", tall=0.85), -24.3, -20.8, 0.3)
    here(lambda: teapot(blue[1], blue[0], 3), -24.0, -27.5, 0.15, 0.95)
    here(lambda: raft(LEMON, 4), -29.6, -21.4, 0.35)
    here(lambda: lighthouse(CHERRY, 5), -34.2, -24.2, 0.3)
    here(lambda: cupcake(LILAC, PINK, WHITE, 2.3, 6, "berry"), -40.0, -26.0, 0.45)
    # To the right.
    here(lambda: teapot(PINK, ROSE, 7), 10.6, -21.0, -0.12, 0.9)
    here(lambda: teacup(WHITE, ROSE, 7), 14.9, -19.4, -0.4)
    here(lambda: cone(PINK, blue[0], 8), 14.6, -27.8, -0.1)
    here(lambda: stand(red[1], PINK, 9, post=red[0]), 20.4, -20.2, -0.12)
    here(lambda: cupcake(red[0], rgb("ff8f8a"), WHITE, 2.2, 10, "berry"), 21.0, -27.4, -0.15)
    here(lambda: macarons(11), 26.9, -21.0, -0.2)
    here(lambda: cupcake(PINK, MINT, WHITE, 1.8, 12, "cherry", tall=0.9), 28.6, -27.6, -0.25)
    here(lambda: jelly_bear(rgb("ff8a2c"), 13), 32.6, -21.6, -0.35)
    here(lambda: pancakes(MINT, 14), 37.6, -26.4, -0.35)
    # The left shore.
    here(lambda: cupcake(LEMON, blue[0], WHITE, 1.9, 15, "star", tall=0.9), -34.6, -14.2, 0.55)
    here(lambda: macarons(16, (blue[1], PINK, CREAM)), -39.6, -9.4, 0.6)
    here(lambda: stand(blue[1], LEMON, 17, 4, 3, blue[0]), -34.6, -5.6, 0.95)
    here(lambda: jelly_bear(rgb("4f8df5"), 18, False), -35.6, 1.4, 0.75, 0.85)
    here(lambda: whisk(19), -40.2, -2.4, 0.3)
    here(lambda: teacup(blue[1], WHITE, 20), -33.6, 7.4, 0.7)
    here(lambda: duck(), -36.6, 11.8, 0.8)
    # The right shore.
    here(lambda: lighthouse(red[0], 21), 35.6, -13.6, -0.45, 0.88)
    here(lambda: cupcake(MINT, ROSE, WHITE, 1.9, 22, "cherry", tall=0.9), 40.0, -7.2, -0.6)
    here(lambda: stand(PINK, red[1], 23, 4, 3), 34.4, -5.2, -0.95)
    here(lambda: pancakes(red[0], 24), 36.6, 2.0, -0.75, 0.8)
    here(lambda: raft(red[1], 25), 33.6, 8.2, -0.5)
    here(lambda: teacup(PINK, WHITE, 26), 37.0, 11.4, -0.8)
    for k, (x, z) in enumerate([(-5.9, -18.3), (-20.9, -25.0), (-14.1, -18.6), (-27.4, -24.3), (6.6, -25.6), (24.2, -24.4), (31.6, -18.2), (17.6, -23.8), (-31.9, -18.4), (-32.4, -9.6), (32.4, -9.8), (32.6, 1.6), (-38.8, 5.6)]):
        here(lambda: island(k % 3, k), x, z, k * 1.3, 0.8 + 0.12 * (k % 3))
    for x, z, s, c in [(-6.6, -23.6, -1, CHERRY), (6.9, -19.4, 1, CHERRY), (-20.8, -19.0, 1, blue[0]), (24.0, -18.6, -1, red[0]), (-36.8, -18.6, 1, LEAF), (38.4, -20.0, -1, LEAF)]:
        here(lambda: cane(2.6 + (x % 1), colours=(WHITE, c), lean=s), x, z, 0.1)
    # Strings of lights from roof to roof.
    for a, b, n in [((-8.6, 2.0, -26), (-14.2, 1.6, -27.4), 9), ((-14.2, 1.6, -27.4), (-24, 0.6, -26.8), 13), ((14.6, 1.6, -27), (21, 2.2, -26.6), 9), ((21, 2.2, -26.6), (28.6, 1.2, -26.8), 11)]:
        bunting(m, a, b, n, 1.2, lights=True)
    return m


# ---------------------------------------------------------------- the horizon
def fade(kit, amount):
    """Toward the haze; only part of the way, the game's fog does the rest."""
    for c in kit.c:
        c[:] = c * (1 - amount) + HAZE * amount


def birthday_cake(tiers, r, high, colours, candles=5, seed=1):
    m = Model()
    y = -1.0
    rr = rng(seed)
    for k in range(tiers):
        w = r * (1 - 0.27 * k)
        h = high * (1.0 if k else 1.15) + (1.0 if k == 0 else 0)
        body, icing = colours[k % len(colours)]
        turned(m, (0, y, 0), [(w * 0.99, 0), (w, h * 0.3), (w, h * 0.72), (w * 0.985, h)], body, 32, CRUMB)
        cap(m, (0, y + h, 0), w, icing, (0.12 * h, 0.62 * h), 0.3 * w, 0.05 * w, seed + k, 64, 0.02 * w)
        ring(m, (0, y + (1.2 if k == 0 else 0.12), 0), w * 1.02, 0.075 * w, icing if k % 2 else WHITE, n=40, sides=7, beads=14)
        if k < tiers - 1:
            for i in range(8):
                a = (i + 0.5 * (k % 2)) / 8 * TAU
                ball(m, (math.cos(a) * w * 0.87, y + h + 0.1 * w, math.sin(a) * w * 0.87), (w * 0.085,) * 3, [CHERRY, WHITE][k % 2], SHINY, sides=14, rows=10)
        y += h
    w = r * (1 - 0.27 * (tiers - 1))
    for i in range(candles):
        a = i / candles * TAU + 0.4
        q = w * 0.62 if candles > 1 else 0
        c = (math.cos(a) * q, y, math.sin(a) * q)
        t = 0.055 * r if candles > 1 else 0.09 * r
        long = high * (0.62 + rr.uniform(-0.06, 0.08)) * (1.6 if candles == 1 else 1)
        twist(m, c, [(t, 0), (t, long * 0.5), (t, long)], [WHITE, [PINK, BLUEBERRY[0], MINT, LEMON, LILAC][i % 5]], 4, 0.7, cols=2)
        turned(m, (c[0], y + long, c[2]), [(0.001, 0), (t * 0.9, t * 1.0), (t * 0.75, t * 1.9), (0.001, t * 4.2)], GLOW, 7, LIT)
    return m


def mountain(r, high, colour, seed=1):
    """A sugar loaf with icing snow that runs down its sides."""
    m = Model()
    n = 40
    a = np.linspace(0, TAU, n, endpoint=False)
    wave = 0.10 * np.sin(a * 2 + seed) + 0.05 * np.sin(a * 5 + seed * 2)

    def wide(h):
        return r * np.sqrt(np.clip(1 - np.clip(h, 0, 1) ** 1.35, 0, 1)) * (1 - 0.3 * np.clip(h, 0, 1))

    rows = []
    for t in (0, 0.2, 0.42, 0.66):
        q = wide(t) * (1 + wave * (1 - 0.6 * t))
        rows.append(np.stack([np.cos(a) * q, np.full(n, high * t - 1.0), np.sin(a) * q], -1))
    sheet(m, rows, colour, ICING, True, True)
    edge = 0.56 - 0.2 * np.abs(np.sin(a * 3.5 + seed)) ** 0.6 * (0.75 + 0.25 * np.sin(a * 2 + seed)) + 0.05 * np.sin(a * 3 + 2 * seed)
    edge[-1] = (edge[-2] + edge[0]) / 2
    rows = []
    for t, out in ((0.0, 0.0), (0.0, 0.06), (0.1, 0.085), (0.4, 0.06), (0.68, 0.06), (0.88, 0.05), (1.0, 0.0)):
        h = edge + (1 - edge) * t
        q = wide(h) * (1 + wave * (1 - 0.6 * h)) + out * r
        if t == 1.0:
            q = q * 0 + 0.001
        rows.append(np.stack([np.cos(a) * q, high * h * 1.02 - 1.0 + (0.02 * high if out else 0), np.sin(a) * q], -1))
    sheet(m, rows, WHITE, ICING, True, True)
    return m


def gingerbread():
    """The castle in the middle distance. Nobody has ever eaten its door."""
    m = Model()
    ginger, dark = rgb("c98048"), rgb("a8622f")

    def edge(line, r=0.2):
        rope(m, line, r, WHITE, 5)

    def tower(x, z, r, high, roof, colour, lit=2):
        turned(m, (x, 0, z), [(r, -1), (r * 0.97, high * 0.5), (r, high)], ginger, 18, CRUMB)
        ring(m, (x, high, z), r * 1.08, r * 0.17, WHITE, n=24, sides=6, beads=9)
        ring(m, (x, high * 0.45, z), r * 1.0, r * 0.08, WHITE, n=20, sides=4)
        turned(m, (x, high, z), [(r * 1.25, 0), (r * 1.12, roof * 0.12), (r * 0.62, roof * 0.52), (r * 0.2, roof * 0.86), (0.001, roof)], colour, 18, SHINY)
        cap(m, (x, high + roof * 0.50, z), r * 0.6, WHITE, (roof * 0.05, roof * 0.24), r * 0.5, r * 0.12, int(abs(x) * 7) + 3, 24, roof * 0.5, 0.95)
        ball(m, (x, high + roof * 1.02, z), (r * 0.2,) * 3, GOLD, SHINY, sides=8, rows=6)
        for k in range(lit):
            plate(m, (x, high * (0.72 - 0.4 * k), z + r), arch(r * 0.5, r * 0.95, 7), 0.2, GLOW, LIT)
            rope(m, [(x + p[0], high * (0.72 - 0.4 * k) + p[1], z + r + 0.08) for p in np.vstack([arch(r * 0.6, r * 1.05, 7)[1:], arch(r * 0.6, r * 1.05, 7)[:2]])], r * 0.06, WHITE, 4)

    pillow(m, (0, 3.2, 0), (15, 8.4, 4), ginger, bevel=0.3, step=3, puff=0.05, stuff=CRUMB)
    for k in range(8):
        mallow_shape(m, (-6.3 + k * 1.8, 7.3, 1.3), 0.62, 0.95, [WHITE, PINK][k % 2], sides=10)
    pillow(m, (0, 5.5, -2.2), (8.5, 13, 4), dark, bevel=0.3, step=3, puff=0.05, stuff=CRUMB)
    gable = [(-4.7, 0), (4.7, 0), (0, 5.4)]
    plate(m, (0, 11.8, -1.0), np.array([(-4.4, 0), (-2.2, 0), (0, 0), (2.2, 0), (4.4, 0), (3.3, 1.35), (2.2, 2.7), (1.1, 4.05), (0, 5.3), (-1.1, 4.05), (-2.2, 2.7), (-3.3, 1.35)]), 2.4, ginger, CRUMB, round_=0.1)
    edge([(-4.9, 11.6, 0.3), (-2.4, 14.6, 0.3), (0, 17.4, 0.3)], 0.34)
    edge([(4.9, 11.6, 0.3), (2.4, 14.6, 0.3), (0, 17.4, 0.3)], 0.34)
    plate(m, (0, 13.4, 0.3), heart(1.15), 0.3, GLOW, LIT)
    ring(m, (0, 9.4, -0.1), 1.05, 0.2, WHITE, basis=turn(0, math.pi / 2), n=20, sides=5)
    plate(m, (0, 9.4, -0.15), circle(1.0, 16), 0.2, GLOW, LIT)
    for s in (-1, 1):
        gumdrop(m, (s * 4.9, 11.5, -0.4), 0.75, 1.3, [PINK, MINT][(s + 1) // 2])
    plate(m, (0, -0.6, 2.0), arch(3.6, 5.6, 11), 0.5, CHOC, CRUMB)
    line = np.vstack([arch(4.0, 5.9, 11)[1:], arch(4.0, 5.9, 11)[:1]])
    edge([(x, y - 0.6, 2.3) for x, y in line], 0.26)
    for s in (-1, 1):
        plate(m, (s * 4.4, 3.4, 2.05), heart(0.85), 0.25, GLOW, LIT)
    edge([(x, 6.4 + 0.35 * math.cos(x * 2.4), 2.15) for x in np.linspace(-7, 7, 33)], 0.17)
    tower(-7.8, 0.6, 1.9, 9.5, 5.2, PINK)
    tower(7.8, 0.6, 1.9, 9.5, 5.2, PINK)
    tower(-4.6, -3.2, 1.35, 14.5, 4.6, MINT, 1)
    tower(4.8, -3.4, 1.6, 17.0, 5.6, BLUEBERRY[0], 1)
    ring(m, (0, 0.0, 0), 9.4, 0.8, WHITE, n=36, sides=5, wobble=0.4, basis=np.diag([1.0, 1, 0.55]))
    return m


def far():
    m = Model()

    def here(model, x, z, yaw=0.0, scale=1.0):
        shade([model], [model], 6, 3.0)
        trim(model, -0.1, buried=tree_of([model]), small=1.8)
        COUNTS.append((sum(len(f) for f in model.f), "%d,%d" % (x, z)))
        fade(model, float(np.interp(-z, [34, 48, 75], [0.05, 0.13, 0.32])))
        put(m, model, (x, SEA, z), yaw, scale)

    vanilla, straw, choc = (CREAM, PINK), (rgb("ffb3c8"), WHITE), (MILK, CREAM)
    mint, blue = (rgb("c9f0d6"), WHITE), (BLUEBERRY[1], WHITE)
    here(gingerbread(), 1.5, -49, 0.0, 0.86)
    here(birthday_cake(3, 5.6, 3.6, [vanilla, straw, blue], 5, 1), -24, -42, 0.2)
    here(birthday_cake(3, 5.2, 3.3, [choc, vanilla, straw], 1, 2), 25, -41, 0.5)
    here(birthday_cake(3, 8.5, 5.0, [straw, vanilla, mint], 5, 3), -51, -53, 0.0)
    here(birthday_cake(3, 8.2, 4.8, [(rgb("ffd9a0"), CLEMENTINE[0]), vanilla, choc], 5, 4), 52, -51, 0.9)
    here(birthday_cake(2, 4.4, 3.0, [mint, vanilla], 3, 5), -46, -35, 0.4)
    here(birthday_cake(2, 4.6, 2.9, [blue, straw], 3, 6), 46, -34.5, 0.4)
    for k, (x, z, r, h, c) in enumerate([(-29, -66, 10, 19, LILAC), (-14, -72, 8, 15, PINK), (17, -70, 9, 18, SKY), (33, -68, 10, 21, PINK), (-67, -69, 11, 20, SKY), (66, -70, 11, 22, LILAC), (-41, -72, 8, 13, MINT), (50, -74, 9, 15, MINT)]):
        here(mountain(r, h, c, k + 1), x, z)
    # Swells in the cream, so it is not a flat sea.
    for k, (x, z, w) in enumerate([(-14, -37, 6), (13, -36, 5), (-34, -46, 8), (37, -45, 7), (-18, -58, 10), (22, -58, 9), (62, -40, 7), (-62, -42, 7)]):
        part = Kit()
        ball(part, (0, -0.3, 0), (w, 0.11 * w + 0.5, w * 0.4), WHITE, sides=22, rows=9)
        here(part, x, z)
    for x, z, h, c, s in [(-12, -40, 6.5, CHERRY, 1), (-36, -38, 6, LEAF, -1), (13, -43, 7, CHERRY, -1), (36, -40, 6, BLUEBERRY[0], 1), (15.5, -44, 5, CHERRY, 1)]:
        part = Model()
        striped(part, hook(h, 1.2, s), 0.4, (WHITE, c), 7, 13)
        here(part, x, z)
    return m


# ---------------------------------------------------------------- the fountain
FX, FZ = 0.0, -21.0
POOL = -0.86
# Each bowl: radius of the rim, height of the rim.
BOWLS = [(2.95, 1.75), (1.9, 3.95), (1.08, 5.75)]
STREAMS = [9, 7, 5]


def critter_shape(kit, body, look=True, crown=GOLD, scale=1.0, at=(0, 0, 0), stuff=ICING):
    part = Kit()
    turned(part, (0, 0, 0), [(0.001, 0.0), (0.13, 0.01), (0.2, 0.09), (0.205, 0.17), (0.185, 0.25), (0.2, 0.33), (0.185, 0.42), (0.11, 0.49), (0.001, 0.51)], body, 12, stuff, shape=lambda v, a, r: v * [1, 1, 0.9])
    pale = WHITE if look else body
    ball(part, (0, 0.17, 0.085), (0.13, 0.12, 0.11), pale, stuff, sides=8, rows=5)
    ball(part, (0, 0.305, 0.15), (0.085, 0.055, 0.055), pale, stuff, sides=8, rows=5)
    for s in (-1, 1):
        ball(part, (s * 0.145, 0.475, 0.0), (0.062, 0.062, 0.035), body, stuff, sides=7, rows=4)
        ball(part, (s * 0.145, 0.475, 0.022), (0.036, 0.036, 0.022), PINK if look else body, stuff, sides=6, rows=4)
        ball(part, (s * 0.078, 0.375, 0.162), (0.026, 0.034, 0.018), INK if look else body, SHINY, sides=6, rows=4)
        ball(part, (s * 0.13, 0.315, 0.135), (0.032, 0.022, 0.018), PINK if look else body, stuff, sides=5, rows=4)
        ball(part, (s * 0.215, 0.27, 0.05), (0.038, 0.085, 0.038), body, stuff, turn(0, 0.3, -s * 0.75), 5, 4)
        ball(part, (s * 0.09, 0.02, 0.1), (0.055, 0.03, 0.08), PINK if look else body, stuff, sides=6, rows=4)
    ball(part, (0, 0.335, 0.205), (0.02, 0.015, 0.014), INK if look else body, SHINY, sides=4, rows=4)
    n = 10
    a = np.linspace(0, TAU, n, endpoint=False)
    low = np.stack([np.cos(a) * 0.095, np.full(n, 0.475), np.sin(a) * 0.095], -1)
    top = np.stack([np.cos(a) * 0.115, np.where(np.arange(n) % 2 == 0, 0.6, 0.535), np.sin(a) * 0.115], -1)
    sheet(part, [low, top], crown, SHINY, True, True)
    sheet(part, [low, top], tuple(np.asarray(crown) * 0.75), SHINY, True)
    kit.merge(part, np.eye(3) * scale, at)


def fountain():
    kit = Kit()
    big = 4.3

    def flat_front(v, angle, row):
        # Room for the spout.
        out = v.copy()
        out[:, 2] = np.minimum(out[:, 2], np.where(out[:, 1] > -2.05, 3.22, 9.0))
        return out

    # The cake it stands on: sponge, cream, sponge, jam, sponge.
    turned(kit, (0, 0, 0), [(big * 0.985, -4.4), (big, -3.2), (big, -2.95)], SPONGE, 56, CRUMB)
    ring(kit, (0, -2.85, 0), big * 0.98, 0.15, WHITE, n=56, sides=7, wobble=0.12)
    turned(kit, (0, 0, 0), [(big, -2.75), (big, -2.0)], rgb("ffb3c8"), 56, CRUMB)
    ring(kit, (0, -2.0, 0), big * 0.98, 0.14, CHERRY, SHINY, n=56, sides=7, wobble=0.12)
    turned(kit, (0, 0, 0), [(big, -1.84), (big, -1.2), (big * 0.98, -1.05)], SPONGE, 56, CRUMB, shape=flat_front)
    # Icing over the edge, but not where the spout is.
    a = np.linspace(math.pi / 2 + 0.72, math.pi / 2 + TAU - 0.72, 84)
    outs = np.stack([np.cos(a), 0 * a, np.sin(a)], -1)
    hem(kit, outs * big + [0, -1.02, 0], outs, WHITE, (0.25, 1.0), 0.62, 0.16, 4)
    turned(kit, (0, 0, 0), [(big + 0.02, -1.02), (3.7, -0.98), (0.001, -0.98)], WHITE, 48, shape=flat_front)
    b = np.linspace(a[0] - 0.12, a[-1] + 0.12, 44)
    rope(kit, np.stack([np.cos(b) * 3.72, np.full(44, -0.78), np.sin(b) * 3.72], -1), 0.27, PINK, 9)
    rope(kit, np.stack([np.cos(b) * 3.72, np.full(44, -0.5), np.sin(b) * 3.72], -1), 0.075, GOLD, 6, SHINY)
    for k in range(22):
        q = np.interp(k + 0.5, [0, 22], [a[0] + 0.06, a[-1] - 0.06])
        ball(kit, (math.cos(q) * (big - 0.12), -0.84, math.sin(q) * (big - 0.12)), (0.2, 0.2, 0.2), GOLD if k % 2 else CHERRY, SHINY, sides=11, rows=8)
    for q in (a[0], a[-1]):
        ball(kit, (math.cos(q) * big, -1.12, math.sin(q) * big), (0.34, 0.3, 0.34), WHITE, sides=14, rows=9)
    # The spout: a broad gilded tongue of wafer down to the river.
    t = np.linspace(0, 1, 9)
    z = 2.95 + 1.45 * t
    y = -1.02 - 0.73 * t ** 1.8
    half = 1.75 + 1.05 * t ** 1.3
    u = np.linspace(-1, 1, 11)
    floor = np.array([[(half[i] * q, y[i] + 0.10 * abs(q) ** 6, z[i]) for q in u] for i in range(9)])
    sheet(kit, floor, WAFER, CRUMB, False, True)
    lip = [(half[-1] * q, -1.79 + 0.02 * abs(q), 4.4) for q in u]
    rope(kit, lip, 0.1, GOLD, 8, SHINY)
    skirt = np.array([[(half[-1] * q * s, h, zz) for q in u] for h, zz, s in ((-1.82, 4.4, 1.0), (-2.3, 4.32, 0.97), (-3.0, 4.1, 0.86), (-4.2, 4.0, 0.8))])
    sheet(kit, skirt, PINK, ICING, False, True)
    n = 34
    line = np.stack([np.linspace(-half[-1], half[-1], n), np.full(n, -1.86), np.full(n, 4.4)], -1)
    hem(kit, line, np.tile([0, 0, 1.0], (n, 1)), WHITE, (0.2, 0.8), 0.55, 0.1, 8)
    for s in (-1, 1):
        rail = [(s * (half[i] + 0.12), y[i] + 0.12 + 0.12 * (1 - t[i]), z[i]) for i in range(9)]
        rope(kit, rail, 0.2, WHITE, 9)
        rope(kit, [(p[0], p[1] + 0.19, p[2]) for p in rail], 0.06, GOLD, 6, SHINY)
        ball(kit, (rail[-1][0], rail[-1][1] + 0.12, rail[-1][2]), (0.3, 0.3, 0.3), GOLD, SHINY, sides=14, rows=9)
        ball(kit, (rail[0][0], rail[0][1], rail[0][2]), (0.27, 0.27, 0.27), WHITE, sides=14, rows=9)
        ball(kit, (rail[0][0], rail[0][1] + 0.27, rail[0][2]), (0.13, 0.13, 0.13), GOLD, SHINY, sides=10, rows=7)
        # Lanterns of candy cane at the shore.
        twist(kit, (s * 3.75, -1.0, 2.25), [(0.16, -0.4), (0.15, 0.8), (0.15, 1.9)], [WHITE, CHERRY], 6, 1.4)
        ball(kit, (s * 3.75, 1.2, 2.25), (0.34, 0.36, 0.34), GLOW, LIT, sides=12, rows=9)
        turned(kit, (s * 3.75, 0.85, 2.25), [(0.2, 0), (0.3, 0.06), (0.22, 0.14)], GOLD, 12, SHINY)
        turned(kit, (s * 3.75, 1.44, 2.25), [(0.33, 0), (0.22, 0.14), (0.05, 0.3), (0.001, 0.36)], GOLD, 12, SHINY)
    # Bowls on turned stems.
    foot = -1.0
    for k, (r, rim) in enumerate(BOWLS):
        deep = 0.42 * r ** 0.6
        bowl = [(0.24 * r, -deep * 1.55), (0.42 * r, -deep * 1.3), (0.78 * r, -deep * 0.85), (0.97 * r, -deep * 0.35), (1.0 * r, 0.0), (0.96 * r, 0.05), (0.9 * r, -deep * 0.25), (0.6 * r, -deep * 0.4), (0.3 * r, -deep * 0.4)]
        lobes = 12
        turned(kit, (0, rim, 0), bowl, [PINK, MILKY, PINK][k], 36, SHINY, shape=lambda v, q, row: v * np.stack([1 + 0.025 * np.cos(q * lobes)] * 3, -1) ** np.array([1, 0, 1]))
        ring(kit, (0, rim + 0.02, 0), r * 0.985, 0.075, GOLD, SHINY, n=48, sides=6)
        ring(kit, (0, rim - deep * 0.9, 0), r * 0.77, 0.06, GOLD, SHINY, n=36, sides=5)
        top = rim - deep * 1.45
        w = 0.36 * r ** 0.7
        turned(kit, (0, foot, 0), [(w * 1.9, 0), (w * 1.95, 0.12), (w * 1.2, 0.26), (w * 0.8, (top - foot) * 0.45), (w * 1.05, (top - foot) * 0.8), (w * 1.5, top - foot)], WHITE, 24)
        ring(kit, (0, foot + (top - foot) * 0.5, 0), w * 0.82, 0.09, GOLD, SHINY, n=20, sides=6)
        foot = rim - deep * 0.4
    # The top: the first king, in gold, on a cushion of cream.
    dollop(kit, (0, BOWLS[2][1] - 0.15, 0), (0.62, 0.62), WHITE, 9)
    critter_shape(kit, GOLD, False, GOLD, 2.7, (0, BOWLS[2][1] + 0.18, 0), SHINY)
    # Fruit on sticks, waiting to be dipped.
    r = rng(3)
    for k in range(11):
        q = math.pi / 2 + (0.95 + (TAU - 1.9) * k / 10)
        out = np.array([math.cos(q), 0, math.sin(q)])
        low, high = out * 3.0 + [0, -0.9, 0], out * (3.95 + 0.12 * (k % 2)) + [0, 1.0 + 0.45 * (k % 3), 0]
        rope(kit, [low, high], 0.05, WAFER, 5, CRUMB)
        way = (high - low) / np.linalg.norm(high - low)
        side = np.cross(way, [0, 1.0, 0.01])
        side /= np.linalg.norm(side)
        basis = np.stack([side, way, np.cross(side, way)], -1)
        for i in range(2 + k % 2):
            c = low + (high - low) * (1.0 - 0.27 * i)
            kind = (k + i) % 4
            if kind == 0:
                berry(kit, c - way * 0.22, (0.27, 0.52), basis, 10, seeds=False)
            elif kind == 1:
                mallow_shape(kit, c - way * 0.2, 0.25, 0.4, WHITE, basis, 10)
            elif kind == 2:
                ball(kit, c, (0.26, 0.24, 0.26), LEAF if i else CLEMENTINE[0], SHINY, sides=10, rows=7)
            else:
                turned(kit, c, [(0.001, -0.1), (0.25, -0.1), (0.29, 0), (0.25, 0.1), (0.001, 0.1)], LEMON, 12, ICING, basis)
    cherries = [(0.7, 0), (2.4, 0), (4.0, 0), (5.5, 0)]
    for q, _ in cherries:
        for k in range(2):
            cherry(kit, (math.cos(q) * BOWLS[1][0] * 1.0, BOWLS[1][1] + 0.12, math.sin(q) * BOWLS[1][0] * 1.0), 0.17)
            break
    ring(kit, (0, SEA + 0.02, 0), big + 0.12, 0.36, WHITE, n=48, sides=6, wobble=0.3)
    out = Kit()
    out.merge(kit, at=(FX, 0, FZ))
    return out


def flow():
    """Sheets of chocolate. uv.x goes once round each bowl (or once across the tongue), uv.y is 0 where a stream
    starts and 1 where it ends. The exporter turns V over, so Godot reads 1 at the start: castle_look.gd turns it
    back with `turned`."""
    kit = Kit()

    def pour(rows, stream, across=(0, 1)):
        grid = np.asarray(rows, float)
        sheet(kit, grid + [FX, 0, FZ], CHOC, SHINY)
        cols = grid.shape[1]
        kit.uv[-1][:, 0] = np.tile(np.linspace(*across, cols), len(grid))
        kit.uv[-1][:, 1] = np.repeat(np.asarray(stream, float), cols)

    a = np.linspace(0, TAU, 33)
    ends = [BOWLS[1][1] - 0.2, BOWLS[0][1] - 0.2, POOL - 0.02]
    for low, k in zip(ends, (2, 1, 0)):
        r, rim = BOWLS[k]
        # The mirror of chocolate in the bowl.
        pour([np.stack([np.cos(a) * q * r, np.full(33, rim + y), np.sin(a) * q * r], -1) for q, y in ((0.2, -0.05), (0.6, -0.05), (0.93, -0.03))], (0, 0.12, 0.2))
        fall = rim - low
        count = STREAMS[k]
        dice = rng(k + 5)
        for i in range(count):
            mid = math.pi / 2 + (i + (0.5 if k == 1 else 0.0)) / count * TAU
            fat = TAU / count * dice.uniform(0.36, 0.44)
            line = [(0.84, -0.035, 0.9), (0.96, 0.08, 1.0), (1.05, 0.05, 1.0), (1.09, -0.1, 0.97)]
            line += [(1.09 + 0.05 * q, -0.1 - (fall - 0.1) * q, 0.95 - 0.36 * math.sin(min(q * 1.25, 1) * math.pi / 2)) for q in (0.2, 0.42, 0.64, 0.84)]
            line += [(1.16, -fall + 0.05, 0.75), (1.26, -fall - 0.03, 1.15)]
            u = np.linspace(-1, 1, 7)
            rows = []
            for q, y, w in line:
                bulge = (0.13 if y < 0.05 else 0.05) * np.sqrt(np.maximum(1 - u ** 2, 0)) + 0.012 * np.cos(u * 7 + i)
                out = q * r + bulge - 0.06
                spread = mid + u * fat * w
                rows.append(np.stack([np.cos(spread) * out, np.full(7, rim + y) - 0.03 * u ** 4, np.sin(spread) * out], -1))
            line = np.array(line)
            s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(line[:, :2] * [r, 1], axis=0), axis=1))])
            pour(rows, 0.15 + 0.85 * s / s[-1], ((mid - fat) / TAU, (mid + fat) / TAU))
    # The pool, running outward, and the tongue into the river.
    pour([np.stack([np.cos(a) * q, np.full(33, POOL), np.sin(a) * q], -1) for q in (0.3, 2.0, 3.6)], np.linspace(0, 1, 3))
    t = np.linspace(0, 1, 13)
    z = np.array([2.2, 2.6, 2.95, 3.2, 3.45, 3.7, 3.95, 4.2, 4.4, 4.52, 4.6, 4.64, 4.66])
    drop = np.clip((z - 2.95) / 1.45, 0, 1)
    y = np.maximum(-1.02 - 0.73 * drop ** 1.8 + 0.17, -9)
    y[:3] = [POOL - 0.05, POOL + 0.01, POOL + 0.03]
    y[8:] = [-1.6, -1.64, -1.74, -1.9, -2.2]
    half = np.interp(z, [2.2, 3.0, 4.4, 4.7], [1.5, 1.72, 2.72, 2.8])
    u = np.linspace(-1, 1, 21)
    rows = [[(half[i] * q, y[i] + (0.035 * math.cos(q * 9 + 1) + 0.02 * math.cos(q * 17)) * min(1, t[i] * 1.5) - 0.05 * abs(q) ** 8, z[i]) for q in u] for i in range(13)]
    pour(rows, t)
    return kit


# ---------------------------------------------------------------- pieces for the game to place
def stick(kit, high, r=0.07, colours=(WHITE, WHITE)):
    twist(kit, (0, 0, 0), [(r, 0), (r, high * 0.5), (r, high)], colours, 4, 1.5, 0.03, cols=3)
    dollop(kit, (0, -0.02, 0), (0.26, 0.24), WHITE, 7)


def bow(kit, at, size, colour):
    x, y, z = at
    for s in (-1, 1):
        ball(kit, (x + s * size * 0.62, y + size * 0.12, z), (size * 0.6, size * 0.36, size * 0.2), colour, SHINY, turn(0, 0, s * 0.35), 9, 6)
        ball(kit, (x + s * size * 0.32, y - size * 0.6, z), (size * 0.18, size * 0.55, size * 0.08), colour, SHINY, turn(0, 0, s * 0.35), 7, 5)
    ball(kit, (x, y, z + 0.02), (size * 0.24,) * 3, colour, SHINY, sides=8, rows=6)


def lolly_a():
    kit = Kit()
    r, high = 0.72, 2.42
    stick(kit, high - r * 0.9, 0.075, (WHITE, PINK))
    turns = 2.1
    for arm, c in enumerate((ROSE, WHITE)):
        t = np.linspace(0.02, 1, 30)
        a = t * turns * TAU + arm * math.pi
        q = t * (r - 0.09)
        rope(kit, np.stack([np.cos(a) * q, high + np.sin(a) * q, 0 * a], -1), (0.052 + 0.045 * np.minimum(1, t * 3)) * np.clip((1.03 - t) * 14, 0.25, 1) ** 0.5, c, 6, SHINY)
    bow(kit, (0, high - r - 0.12, 0.08), 0.24, BLUEBERRY[0])
    return kit


def lolly_b():
    kit = Kit()
    r, high = 0.62, 1.95
    stick(kit, high - r * 0.9)
    a = np.linspace(0, TAU, 32, endpoint=False)
    edge = np.full(32, r)
    p = np.stack([np.cos(a), np.sin(a)], -1)
    for c in ((0.36, 0.5), (0.58, 0.26), (0.12, 0.66)):
        # Where the ray from the middle meets each tooth mark.
        c = np.array(c) * 1.02
        along = p @ c
        inside_ = along ** 2 - c @ c + 0.2 ** 2
        near_ = np.where((inside_ > 0) & (along > 0), along - np.sqrt(np.maximum(inside_, 0)), 9)
        edge = np.minimum(edge, near_)
    plate(kit, (0, high, 0), p * edge[:, None], 0.24, MINT, SHINY, back=True, round_=0.4)
    for s in (-1, 1):
        for q, c in ((0.36, WHITE), (0.17, LEMON)):
            ring(kit, (-0.06, high - 0.04, s * 0.125), q, 0.045, c, SHINY, turn(0, math.pi / 2), 20 if q > 0.2 else 14, 5)
    bow(kit, (0, high - r - 0.1, 0.08), 0.2, CLEMENTINE[0])
    return kit


def lolly_c():
    kit = Kit()
    high = 1.72
    stick(kit, high - 0.3, 0.065, (WHITE, CHERRY))
    shape = heart(0.62, 28)
    plate(kit, (0, high, 0), shape, 0.26, CHERRY, SHINY, dome=0.06, back=True, round_=0.45)
    line = np.vstack([shape, shape[:2]]) * 0.8
    for s in (-1, 1):
        rope(kit, [(x, high + y + 0.02, s * 0.15) for x, y in line], 0.032, WHITE, 5)
    return kit


def candy_bush():
    kit = Kit()
    for k, (x, y, z, r) in enumerate([(-0.24, 0, 0.12, 0.2), (0.2, 0, 0.2, 0.19), (0.3, 0, -0.12, 0.18), (-0.1, 0, -0.24, 0.2), (-0.36, 0, -0.1, 0.15), (0.0, 0, 0.36, 0.13), (0.02, 0.19, 0.03, 0.2), (0.06, 0.38, 0.0, 0.13)]):
        gumdrop(kit, (x, y, z), r, r * 1.45, [PINK, LEMON, MINT, LILAC, CLEMENTINE[1], SKY, CHERRY, LEMON][k], 10)
    return kit


def flower():
    kit = Kit()
    rope(kit, [(0, 0, 0), (0.01, 0.12, 0), (0, 0.24, 0.01)], 0.018, LEAF, 5)
    for s in (-1, 1):
        ball(kit, (s * 0.07, 0.06, 0), (0.075, 0.015, 0.03), LEAF, basis=turn(0.3 * s, 0, s * 0.5), sides=6, rows=5)
    b = turn(0, -0.35)
    part = Kit()
    for k in range(5):
        a = k / 5 * TAU
        ball(part, (math.cos(a) * 0.085, 0, math.sin(a) * 0.085), (0.075, 0.026, 0.06), WHITE, basis=turn(-a, 0, 0.2), sides=8, rows=5)
    ball(part, (0, 0.015, 0), (0.045, 0.035, 0.045), LEMON, SHINY, sides=8, rows=5)
    kit.merge(part, turn(0, 0.45), (0, 0.27, 0.01))
    return kit


def mallow():
    kit = Kit()
    twist(kit, (0, 0, 0), [(0.001, 0), (0.24, 0.0), (0.33, 0.04), (0.35, 0.13), (0.35, 0.3), (0.33, 0.41), (0.25, 0.46), (0.001, 0.47)], [WHITE, PINK], 6, 0.22, 0.03, ICING, cols=4)
    return kit


def cloud(seed, blobs):
    kit = Kit()
    tint = [rgb("ffd3e6"), rgb("ffe6f1"), rgb("e9dcff")]
    for k, (x, y, z, r) in enumerate(blobs):
        def fluff(p, k=k):
            n = p / np.maximum(np.linalg.norm(p, axis=1, keepdims=True), 1e-6)
            return p + n * (0.2 * r * noise(p + k * 9, 1.3 / r, seed))[:, None]
        ball(kit, (x, y, z), (r * 1.15, r * 0.86, r), tint[k % 3], sides=17, rows=10, shape=fluff)
    return kit


def balloon():
    kit = Kit()
    macaron(kit, (0, 0, 0), 0.46, PINK, CREAM, sides=18)
    ring(kit, (0, 0.3, 0), 0.42, 0.055, WAFER, CRUMB, n=20, sides=5)
    for k in range(4):
        a = k / 4 * TAU + 0.78
        rope(kit, [(math.cos(a) * 0.38, 0.28, math.sin(a) * 0.38), (math.cos(a) * 0.5, 1.5, math.sin(a) * 0.5)], 0.018, WAFER_DARK, 4)
    for k in range(4):
        a = k / 4 * TAU
        ball(kit, (math.cos(a) * 0.5, 0.12, math.sin(a) * 0.5), (0.085, 0.12, 0.085), CANDY[k], SHINY, sides=9, rows=7)
    # A cupcake, the wrong way up: icing below, paper above.
    turns, count = 3.0, 48
    t = np.linspace(0, 1, count)
    a = t * turns * TAU
    q = 0.26 + 0.92 * t ** 0.75
    rope(kit, np.stack([np.cos(a) * q, 1.12 + 1.45 * t, np.sin(a) * q], -1), 0.14 + 0.24 * t * np.clip((1 - t) * 14 + 0.3, 0, 1), WHITE, 8)
    turned(kit, (0, 0, 0), [(0.2, 1.1), (0.55, 1.45), (1.0, 2.0), (1.25, 2.6)], PINK, 20)

    def pleats(v, a_, row):
        by = 1 + 0.045 * np.cos(a_ * 16)
        return v * np.stack([by, np.ones(len(v)), by], -1)
    turned(kit, (0, 0, 0), [(1.3, 2.5), (1.36, 2.62), (1.24, 3.1), (1.04, 3.55), (0.8, 3.72), (0.001, 3.78)], BLUEBERRY[0], 48, shape=pleats)
    ring(kit, (0, 2.6, 0), 1.4, 0.075, LEMON, n=34, sides=7)
    cherry(kit, (0, 3.86, 0), 0.14)
    return kit


def south():
    m = Model()

    def here(model, x, z, yaw=0.0, scale=1.0):
        shade([model], [model], 8, 1.4)
        trim(model, -0.15)
        put(m, model, (x, SEA, z), yaw, scale)
    here(island(2, 1), -14.5, 20.5, 0.4, 1.2)
    here(island(1, 2), -21.0, 22.0, 1.0, 1.15)
    here(duck(False), -28.5, 20.5, 0.9, 0.95)
    here(island(0, 3), -32.5, 23.5, 0.0, 1.2)
    here(island(1, 4), 14.8, 20.4, 0.2, 1.2)
    here(island(2, 5), 21.6, 22.4, 2.0, 1.2)
    here(island(0, 6), 27.5, 20.0, 1.0, 1.3)
    here(island(1, 7), 33.0, 22.0, 2.4, 1.1)
    return m


# ---------------------------------------------------------------- all of it
def scene_bits():
    """Only for the pictures: a slab for the land, the sea, the river."""
    land, sea, river = Kit(), Kit(), Kit()
    for s in (-1, 1):
        pillow(land, (s * 16.625, -2.2, 0), (25.75, 4.4, 33), rgb("bfe8b8"), bevel=0.3, step=6, puff=0)
        pillow(land, (s * 23.1, 1.5, 0), (12.8, 3.0, 17.5), TEAM[(s + 1) // 2][1], bevel=0.3, step=6, puff=0)
    sea.add([(-300, SEA, -300), (-300, SEA, 60), (300, SEA, 60), (300, SEA, -300)], [(0, 1, 2), (0, 2, 3)])
    paint(sea, WHITE)
    river.add([(-3.75, -1.75, -16.5), (-3.75, -1.75, 17), (3.75, -1.75, 17), (3.75, -1.75, -16.5)], [(0, 1, 2), (0, 2, 3)])
    paint(river, CHOC, SHINY)
    return {"land_": land, "sea_": sea, "river_": river}


VIEWS = {
    "game_left": ((-8, 11, 14), (-8, 0, -6), 55),
    "game_right": ((20, 13, 12), (20, 0, -9), 45),
    "low_left": ((-10, 7, 14), (-12, -0.5, -20), 40),
    "low_right": ((12, 7, 14), (14, -0.5, -20), 40),
    "wide": ((0, 16, 30), (0, 0, -22), 34),
    "fountain": ((-4, 4.5, -4), (0, 1.6, -21), 42),
    "spout": ((-3, 3.5, -9.5), (0, -1.3, -17.5), 40),
    "left": ((-26, 5.5, 13), (-37, -2, -6), 38),
    "right": ((26, 5.5, 13), (37, -2, -6), 38),
    "village_left": ((-14, 3.4, -9.5), (-17.5, -1.2, -23), 24),
    "village_right": ((15, 3.4, -9.5), (20, -1.2, -23), 24),
    "south": ((14, 9, 34), (22, -3, 21), 34),
}


def main():
    folder = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    bpy.ops.wm.read_factory_settings(use_empty=True)
    DETAIL[0] = 0.62
    village = near()
    say("near", len(village.spots), "places")
    DETAIL[0] = 0.72
    made = {"fountain": fountain(), "fountain_flow": flow(), "near": village}
    DETAIL[0], FAR[0] = 0.5, True
    made["far"] = far()
    FAR[0] = False
    DETAIL[0] = 0.55
    made["south"] = south()
    DETAIL[0] = 0.8
    say("big things made")
    small = {"lolly_a": lolly_a(), "lolly_b": lolly_b(), "lolly_c": lolly_c(), "candy_bush": candy_bush(), "flower": flower(), "mallow": mallow()}
    small["strawberry"] = Kit()
    berry(small["strawberry"], (0, 0.0, 0), (0.34, 0.78))
    DETAIL[0] = 0.9
    small["cloud_a"] = cloud(1, [(-2.6, 1.2, 0, 1.2), (-1.2, 1.7, 0.2, 1.6), (0.6, 2.1, -0.1, 1.9), (2.2, 1.5, 0.2, 1.4), (3.2, 1.0, 0, 0.9), (0.2, 1.0, 0.7, 1.3), (-1.7, 0.95, 0.6, 1.0)])
    small["cloud_b"] = cloud(2, [(-3.0, 0.9, 0, 0.9), (-1.7, 1.4, 0, 1.4), (0.0, 1.3, 0.3, 1.4), (1.6, 1.9, -0.1, 1.8), (3.0, 1.1, 0.1, 1.1), (0.7, 0.9, 0.8, 1.0)])
    DETAIL[0] = 0.7
    small["balloon"] = balloon()
    DETAIL[0] = 1.0
    small["critter"] = Kit()
    critter_shape(small["critter"], rgb("ffffff"))
    made.update(small)
    shade([made["fountain"]], [made["fountain"], made["fountain_flow"]], 8, 1.4)
    for key, kit in small.items():
        shade([kit], [kit], 8, 2.5 if key.startswith("cloud") else 0.5)
        trim(kit, buried=tree_of([kit]))
    for key, kit in made.items():
        trim(kit, SEA - 0.1 if key == "fountain" else None, CAMERAS if key in ("fountain", "near", "far") else None, tree_of([kit, made["fountain_flow"]]) if key == "fountain" else None, shadow=key == "near")
    say("shaded")
    if folder:
        say("triangles by place", COUNTS)
    objects = save("beyond", made, {"near": 76, "far": 76, "fountain": 64, "south": 76, "lolly_a": 180, "lolly_c": 70, "candy_bush": 180, "strawberry": 76, "cloud_a": 180, "cloud_b": 180, "critter": 180, "fountain_flow": 180, "balloon": 76})
    # Ninety places are a crowd; leave out some of the rest, evenly.
    chosen = np.unique(np.linspace(0, len(village.spots) - 1, 90).round().astype(int))
    spots = [[round(float(c), 3) for c in village.spots[i]] for i in chosen]
    for spot in spots:
        spot[3] = round((spot[3] + math.pi) % TAU - math.pi, 3)
        if abs(spot[3]) > 1.3:
            spot[3] = round(math.atan2(-spot[0] * 0.6, 4 - spot[2]), 3)
    json.dump(spots, open(os.path.join(GAME, "modes", "castle", "villagers.json"), "w"))
    say("written,", len(spots), "places")
    if folder:
        by_name = {o.name: o for o in objects}
        extra = [to_object(k, kit, 40, False) for k, kit in scene_bits().items()]
        # A crowd, to see whether they stand on something.
        for i, (x, y, z, yaw) in enumerate(spots):
            twin = bpy.data.objects.new("crowd%d" % i, by_name["critter"].data)
            twin.location, twin.rotation_euler = (x, -z, y), (0, 0, yaw)
            bpy.context.collection.objects.link(twin)
        small_ones = [by_name[k] for k in small]
        for obj in small_ones:
            obj.hide_render = True
        everything = objects + extra
        wanted = folder[1:] or list(VIEWS)
        for name in wanted:
            if name in VIEWS:
                picture(os.path.join(folder[0], name + ".png"), everything, *VIEWS[name])
        if "small" in wanted or not folder[1:]:
            for obj in bpy.data.objects:
                if obj.type == "MESH":
                    obj.hide_render = obj not in small_ones
            x = 0.0
            for obj in small_ones:
                wide = 8.5 if obj.name.startswith("cloud") else 2.6 if obj.name == "balloon" else 1.5
                obj.location = (0, 0, 0)
                obj.location.x = x + wide / 2
                x += wide if not obj.name.startswith("cloud") else 0
                if obj.name.startswith("cloud"):
                    obj.location = (3 + (8.5 if obj.name.endswith("b") else 0), 9, 4)
                if obj.name in ("critter", "flower", "candy_bush", "mallow", "strawberry"):
                    obj.scale = (1.6,) * 3
            picture(os.path.join(folder[0], "small.png"), small_ones, (x / 2, 3.2, 17), (x / 2, 2.2, 0), 38)
    say("done")


main()
