"""Models the two castles of Crumblecake Castles: layer cakes with wafer ramps, waffle-cone towers and a throne.
Run: blender -b --factory-startup -P godot/art/castle/build_castles.py            writes modes/castle/meshes/castles.glb
     ... -- <folder> [name ...]                                                    also takes pictures there
Everything is built as the right (+x) castle; the left one is turned into its mirror image at the end."""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from sweets import *  # noqa: F403



def numbers():
    """castle_map() of sweets.py, which also understands FORD_Z.x."""
    text = open(os.path.join(GAME, "modes", "castle", "castle_map.gd"), encoding="utf8").read().replace("\r", "")
    out = {}
    for name, value in re.findall(r"^const (\w+) := (.*?)(?=\n(?:const|##|#|static|\n)|\Z)", text, re.S | re.M):
        value = re.sub(r"Vector[23]", "", value)
        for k, axis in enumerate("xyz"):
            value = re.sub(r"\b([A-Z_]+)\.%s\b" % axis, r"\1[%d]" % k, value)
        out[name] = eval(value, {}, dict(out))
    return out


M = numbers()
WALL, YARD, HIGH, LONG, GATE = M["WALL"], M["YARD"], M["HIGH"], M["LONG"], M["GATE"]
ENTRY = tuple(M["BREACH"])
SLICE_END, SLICE_HIGH = M["SLICE_END"], M["SLICE_HIGH"]
UP = np.array([0.0, 1.0, 0.0])
JAM = [rgb("5a3fa8"), CHERRY]
PEARL, HONEY, BISCUIT = rgb("fffaf0"), rgb("ffb84a"), rgb("dda05a")
SPRINKLES = [PINK, LEMON, MINT, rgb("5b9bff"), rgb("ff9a3c"), CHERRY, PEARL]


def mix(a, b, t):
    t = np.asarray(t, float)
    if t.ndim:
        t = t[..., None]
    return np.asarray(a) * (1 - t) + np.asarray(b) * t


# ---------------------------------------------------------------- shapes
def sheet(kit, p, colour, stuff=ICING, out=None, core=None, closed=False):
    """A grid of points (rows, columns, 3) as a surface that faces `out`, or away from the point or axis `core`."""
    p = np.asarray(p, float)
    rows, cols = p.shape[:2]
    v = p.reshape(-1, 3)
    k, i = np.meshgrid(np.arange(rows - 1), np.arange(cols if closed else cols - 1), indexing="ij")
    j = (i + 1) % cols
    a, b, c, d = (k * cols + i).ravel(), (k * cols + j).ravel(), ((k + 1) * cols + j).ravel(), ((k + 1) * cols + i).ravel()
    f = np.vstack([np.stack([a, b, c], -1), np.stack([a, c, d], -1)])
    n = triangle_normals(v, f)
    keep = np.linalg.norm(n, axis=1) > 1e-7
    f, n = f[keep], n[keep]
    if not len(f):
        return
    way = np.asarray(out, float) if core is None else v[f].mean(1) - np.asarray(core, float)
    if np.sum(n * way) < 0:
        f = f[:, ::-1]
    kit.add(v, f)
    paint(kit, (1, 1, 1), stuff)
    kit.c[-1][:] = np.broadcast_to(np.asarray(colour, float), p.shape).reshape(-1, 3) if np.ndim(colour) > 1 else colour


def striped(kit, p, tones, per, core):
    """A closed sheet in upright stripes with hard borders: `per` columns each. tones(column, row) gives the colour."""
    p = np.asarray(p, float)
    rows, cols = p.shape[:2]
    for k in range(0, cols, per):
        pick = np.arange(k, k + per + 1) % cols
        c = np.array([[tones(k + i, row) if i < per else tones(k + i - 1, row) for i in range(per + 1)] for row in range(rows)])
        q = p[:, pick]
        mid = q.mean((0, 1)) - np.asarray(core)
        sheet(kit, q, c, ICING, out=mid * [1, 0, 1])


def pressed(kit, p, colours, out):
    """One square of a waffle: rings of four points from the rib down, and a floor."""
    p = np.asarray(p, float)
    sheet(kit, p, np.broadcast_to(np.array(colours)[:, None], p.shape), CRUMB, out=out, closed=True)
    n = kit.n - 4
    f = np.array([(n, n + 1, n + 2), (n, n + 2, n + 3)])
    if triangle_normals(kit.v[-1], f - (kit.n - len(kit.v[-1]))).sum(0) @ np.asarray(out) < 0:
        f = f[:, ::-1]
    kit.f[-1] = np.vstack([kit.f[-1], f])


def line(a, b, step):
    a, b = np.asarray(a, float), np.asarray(b, float)
    n = max(1, int(round(np.linalg.norm(b - a) / step)))
    return a + (b - a) * np.linspace(0, 1, n + 1)[:, None]


def around(at, radius, sides):
    t = np.linspace(0, TAU, sides, endpoint=False)
    way = np.stack([np.cos(t), np.sin(t)], -1)
    return np.asarray(at)[None] + way * radius, way


def frames(path):
    path = np.asarray(path, float)
    ahead = np.gradient(path, axis=0)
    ahead /= np.linalg.norm(ahead, axis=1, keepdims=True)
    side = np.cross(ahead[0], UP if abs(ahead[0][1]) < 0.9 else [1.0, 0, 0])
    sides, ups = [], []
    for w in ahead:
        side = side - w * (side @ w)
        side = side / np.linalg.norm(side)
        sides.append(side)
        ups.append(np.cross(side, w))
    return path, np.array(sides), np.array(ups)


def cable(kit, path, radius, colour, ridges=5, turns=1.6, stuff=ICING, deep=0.2, squash=1.0):
    """A line from a star nozzle: a ridged cord that turns as it goes. `path` is already in small steps."""
    path, side, up = frames(path)
    far = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(path, axis=0), axis=1))])
    radius = np.broadcast_to(np.asarray(radius, float), (len(path),))
    a = np.linspace(0, TAU, ridges * 2, endpoint=False)[None] + far[:, None] * turns * TAU
    r = radius[:, None] * np.where(np.arange(ridges * 2) % 2, 1 - deep, 1)[None]
    p = path[:, None] + (np.cos(a) * r)[..., None] * side[:, None] + (np.sin(a) * r * squash)[..., None] * up[:, None]
    p = np.concatenate([path[None, :1].repeat(ridges * 2, 1), p, path[None, -1:].repeat(ridges * 2, 1)])
    n = 2 * ridges
    v = p.reshape(-1, 3)
    before = kit.n
    sheet(kit, p, colour, stuff, core=(0, 0, 0), closed=True)
    # Which way is out follows from the middle of the first ring.
    f = kit.f[-1] - before
    mid = f[len(f) // 2]
    ring = np.clip(mid[0] // n - 1, 0, len(path) - 1)
    normals = triangle_normals(v, f)
    centre = path[np.clip(f[:, 0] // n - 1, 0, len(path) - 1)]
    if np.sum(normals * (v[f].mean(1) - centre)) < 0:
        kit.f[-1] = kit.f[-1][:, ::-1]


def candy(kit, path, radius, colours, strips=6, per=2, turns=0.7, stuff=SHINY):
    """A candy cane: stripes with hard borders that wind round it, a little plump."""
    path, side, up = frames(path)
    far = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(path, axis=0), axis=1))])
    radius = np.broadcast_to(np.asarray(radius, float), (len(path),))
    for s in range(strips):
        t = np.linspace(0, 1, per + 1)
        a = (s + t)[None] / strips * TAU + far[:, None] * turns * TAU
        r = radius[:, None] * (1 + 0.05 * np.sin(t * math.pi))[None]
        p = path[:, None] + (np.cos(a) * r)[..., None] * side[:, None] + (np.sin(a) * r)[..., None] * up[:, None]
        mid = p.mean(1) - path
        before = kit.n
        sheet(kit, p, colours[s % len(colours)], stuff, out=UP)
        f = kit.f[-1] - before
        v = p.reshape(-1, 3)
        if np.sum(triangle_normals(v, f) * mid[np.minimum(f[:, 0] // (per + 1), len(path) - 1)]) < 0:
            kit.f[-1] = kit.f[-1][:, ::-1]


def swirl(kit, at, size, colour, ridges=6, twist=0.9, spin=0.0, lean=(0, 0)):
    """A piped rosette with real ridges for few triangles: (radius, height)."""
    n = ridges * 2
    rows = [(0.9, 0.0), (1.04, 0.28), (0.66, 0.7), (0.0, 1.06)]
    p = []
    for r, h in rows:
        a = np.linspace(0, TAU, n, endpoint=False) + spin + twist * h
        by = r * np.where(np.arange(n) % 2, 0.92, 1.03)
        p.append(np.stack([at[0] + np.cos(a) * by * size[0] + lean[0] * h * h, np.full(n, at[1] + h * size[1]), at[2] + np.sin(a) * by * size[0] + lean[1] * h * h], -1))
    p = np.array(p)
    tone = np.array([mix(colour, np.asarray(colour) * 0.9, float(k % 2)) for k in range(n)])
    sheet(kit, p, np.broadcast_to(tone[None], p.shape), ICING, core=(at[0], at[1] + size[1] * 0.2, at[2]), closed=True)


def row_of(kit, pts, size, colour, space, seed=1, ridges=4, y=0.0, every=None):
    """Rosettes along a line of (x, z) points."""
    pts = np.asarray(pts, float)
    far = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(pts, axis=0), axis=1))])
    count = max(1, int(round(far[-1] / space)))
    r = rng(seed)
    for k in range(count):
        t = far[-1] * (k + 0.5) / count
        by = r.uniform(0.9, 1.1)
        c = colour if every is None or k % every[0] else every[1]
        swirl(kit, (np.interp(t, far, pts[:, 0]), y, np.interp(t, far, pts[:, 1])), (size[0] * by, size[1] * by), c, ridges, spin=r.uniform(0, 6))


def squircle(w, d, sides, power=0.4):
    t = np.linspace(0, TAU, sides, endpoint=False) + math.pi / sides
    c, s = np.cos(t), np.sin(t)
    return np.stack([np.sign(c) * np.abs(c) ** power * w / 2, np.sign(s) * np.abs(s) ** power * d / 2], -1)


def stack(kit, at, ring, rows, colour, stuff=ICING, basis=np.eye(3), top=True, wave=None):
    """An outline pulled up through rows of (size, height); `wave` moves the height of the first two rows."""
    p = np.array([np.stack([ring[:, 0] * s, np.full(len(ring), y), ring[:, 1] * s], -1) for s, y in rows])
    if wave is not None:
        p[0, :, 1] += wave
        p[1, :, 1] += wave
    if top:
        p = np.concatenate([p, np.broadcast_to(np.array([0, rows[-1][1], 0.0]), (1, len(ring), 3))])
    core = np.array([0, (rows[0][1] + rows[-1][1]) / 2, 0])
    p, core = p @ basis.T + np.asarray(at), basis @ core + np.asarray(at)
    sheet(kit, p, colour, stuff, core=core, closed=True)


def disc(kit, at, ring, colour, stuff=ICING, basis=np.eye(3)):
    """A flat face with an outline in its own (u, v) plane, looking along the third axis."""
    p = np.stack([np.pad(ring, ((0, 0), (0, 1))), np.broadcast_to(np.append(ring.mean(0), 0), (len(ring), 3))])
    sheet(kit, p @ basis.T + np.asarray(at), colour, stuff, out=basis[:, 2], closed=True)


def plate(kit, at, ring, thick, colour, stuff=ICING, basis=np.eye(3), bevel=0.05, puff=0.0):
    """A biscuit: an outline in (u, v) with some thickness and round edges, puffed up in the middle."""
    mid = ring.mean(0)
    away = ring - mid
    reach = np.linalg.norm(away, axis=1, keepdims=True)
    rows = []
    for inset, high in ((0, 0), (0, thick - bevel), (bevel * 0.3, thick - bevel * 0.3), (bevel, thick), (reach.min() * 0.45, thick + puff * 0.7)):
        rows.append(np.column_stack([mid + away * np.maximum(1 - inset / reach, 0), np.full(len(ring), high)]))
    rows.append(np.broadcast_to(np.append(mid, thick + puff), (len(ring), 3)))
    p = np.array(rows) @ basis.T + np.asarray(at)
    sheet(kit, p, colour, stuff, core=np.asarray(at) + basis @ np.append(mid, thick * 0.3), closed=True)


def crown_top(x):
    return np.interp(x, [-1, -0.52, 0, 0.52, 1], [0.62, 0.02, 0.8, 0.02, 0.62])


def crown(kit, at, width, colour, basis=np.eye(3), thick=0.03, stuff=SHINY, columns=12, balls=True, jewels=None, both=False):
    x = np.linspace(-1, 1, columns + 1)
    low, high = -0.62 + 0.1 * x * x, crown_top(x)
    p = []
    for t, z in ((0, 0), (0.06, 1), (0.5, 1.15), (0.94, 1), (1, 0)):
        y = low + (high - low) * t
        p.append(np.stack([x * (0.8 + 0.2 * (y + 0.62) / 1.3) * width / 2, y * width / 2, np.full_like(x, z * thick)], -1))
    p = np.array(p)
    for turned_ in ((1, -1) if both else (1,)):
        q = p * np.array([1, 1, turned_])
        sheet(kit, q @ basis.T + np.asarray(at), colour, stuff, out=basis[:, 2] * turned_)
    if balls:
        for cx, cy in ((-1, 0.68), (0, 0.88), (1, 0.68)):
            ball(kit, np.asarray(at) + basis @ np.array([cx * width / 2, cy * width / 2, thick * 0.6]), (width * 0.055, width * 0.055, thick * 1.1), colour, stuff, basis, 6, 4)
    if jewels is not None:
        for k, cx in enumerate((-0.5, 0, 0.5)):
            ball(kit, np.asarray(at) + basis @ np.array([cx * width / 2, -0.32 * width / 2, thick]), (width * 0.055, width * 0.07, thick * 0.6), jewels[k % len(jewels)], SHINY, basis, 6, 4)


# ---------------------------------------------------------------- cake
LAYERS = [(-0.2, 0.86, "sponge"), (0.86, 0.95, "jam"), (0.93, 1.09, "cream"), (1.07, 1.86, "sponge"), (1.86, 1.95, "jam"), (1.93, 2.09, "cream"), (2.07, 2.96, "sponge")]
# Every layer its own flavour, from the foot up, and the crust of each.
COCOA, COCOA_CRUST, BERRY, BERRY_CRUST = rgb("a87045"), rgb("7d4c2b"), rgb("cbb2ee"), rgb("9c80cf")
STRAW, STRAW_CRUST = rgb("ffb3bd"), rgb("e88696")
FLAVOURS = [[(COCOA, COCOA_CRUST), (SPONGE, CRUST), (BERRY, BERRY_CRUST), (SPONGE, CRUST)], [(COCOA, COCOA_CRUST), (SPONGE, CRUST), (STRAW, STRAW_CRUST), (SPONGE, CRUST)]]


def cake(kit, pts, outs, side, seed, layers=LAYERS, ceil=None, closed=False, bites=(), rows=5, core=None):
    """The naked side of a layer cake along (x, z) points: crumb, cream that is squeezed out, jam that runs."""
    pts, outs = np.asarray(pts, float), np.broadcast_to(np.asarray(outs, float), (len(pts), 2))
    r = rng(seed)
    for y0, y1, kind in layers:
        fine = rows > 3
        t = np.array(([0, 0.06, 0.5, 0.94, 1] if fine else [0, 0.07, 0.93, 1]) if kind == "sponge" else ([0, 0.3, 0.7, 1] if fine else [0, 0.5, 1]))
        if kind == "sponge" and len(bites) > 1 and y0 < 2:
            t = np.concatenate([[0, 0.05], np.linspace(0.14, 0.86, 7), [0.95, 1]])
        n = len(t)
        flavour, crust = FLAVOURS[side][0 if y0 < 0.5 else 1 if y0 < 1.5 else 2 if y0 < 3.5 else 3]
        y = np.repeat((y0 + (y1 - y0) * t)[:, None], len(pts), 1)
        at = np.stack([np.repeat(pts[None, :, 0], n, 0), y, np.repeat(pts[None, :, 1], n, 0)], -1)
        w1, w2 = noise(at, 1.1, seed), noise(at, 4.3, seed + 3)
        if kind == "sponge":
            push = np.interp(t, [0, 0.06, 0.5, 0.94, 1], [-0.035, 0.008, 0.012, 0.008, -0.035])[:, None] + w1 * 0.012 + w2 * 0.022
            edge = smooth(0.32, 0.5, np.abs(t - 0.5))[:, None]
            colour = mix(flavour, crust, np.clip(edge * 0.8 + np.maximum(w2, 0) * 0.5, 0, 1)) * (1 + 0.1 * w1[..., None])
        elif kind == "cream":
            push = np.interp(t, [0, 0.3, 0.7, 1], [-0.02, 0.055, 0.05, -0.03])[:, None] * (1 + 0.5 * w1)
            y = y + 0.02 * w1
            colour = np.broadcast_to(np.asarray(CREAM), at.shape)
        else:
            push = np.interp(t, [0, 0.3, 0.7, 1], [0.0, 0.05, 0.05, 0.0])[:, None]
            run = np.maximum(noise(np.stack([pts[:, 0] * 2.6, np.full(len(pts), y0 * 3 + seed), pts[:, 1] * 2.6], -1), 1.0, seed), 0) ** 1.5 * 0.13
            y = y - run[None] * (1 - t)[:, None]
            colour = np.broadcast_to(np.asarray(JAM[side]), at.shape)
        for bx, by, bz, br in bites:
            d = np.linalg.norm(np.stack([at[..., 0] - bx, y - by, at[..., 2] - bz], -1), axis=-1) / br
            into = np.clip(1 - d**4, 0, 1) ** 0.5 * br * 0.8
            push = np.minimum(push, 0.03 - into)
            if kind == "sponge":
                colour = mix(colour, np.asarray(flavour) * 1.12, np.clip(into / br * 3, 0, 1))
                colour = mix(colour, crust, 0.7 * smooth(1.25, 1.05, d) * smooth(0.9, 1.0, d) * (into <= 0))
        if ceil is not None:
            y = np.minimum(y, ceil[None])
        p = np.stack([at[..., 0] + outs[None, :, 0] * push, y, at[..., 2] + outs[None, :, 1] * push], -1)
        face = np.array([outs[0][0], 0, outs[0][1]])
        start = kit.n
        sheet(kit, p, colour, SHINY if kind == "jam" else (CRUMB if kind == "sponge" else ICING), out=face, core=None if core is None else (core[0], (y0 + y1) / 2, core[1]), closed=closed)
        if ceil is not None and kit.n > start:
            # The wafer covers the flattened tops of the cake layers.
            flattened = (y == ceil[None]).ravel()
            kit.f[-1] = kit.f[-1][~flattened[kit.f[-1] - start].all(1)]


def tongues(length, wide, long, seed, closed=False):
    """Where icing runs down: places along the edge, how far down (0..1 of a tongue) and how low, as round tongues."""
    r = rng(seed)
    count = max(1, int(round(length / (wide * 1.35))))
    pitch = length / count
    s, low, drop = [], [], []
    rest = long[0] * 0.45
    for k in range(count):
        mid, half = pitch * (k + 0.5 + r.uniform(-0.08, 0.08)), wide * r.uniform(0.38, 0.56)
        deep = long[0] + (long[1] - long[0]) * r.uniform() ** 1.4
        for q, h in ((-1.12, 0.0), (-0.96, 0.35), (-0.76, 0.8), (-0.32, 1.0), (0.32, 1.0), (0.76, 0.8), (0.96, 0.35), (1.12, 0.0)):
            s.append(mid + q * half)
            low.append(rest * (0.8 if h == 0 else 1) + (deep - rest) * h)
            drop.append(h)
    s, low, drop = np.array(s), np.array(low), np.array(drop)
    if not closed:
        s = np.concatenate([[0], np.clip(s, 0.01, length - 0.01), [length]])
        low, drop = np.pad(low, 1, constant_values=rest), np.pad(drop, 1)
    return s, low, drop


def glaze(kit, pts, outs, top, colour, seed=1, long=(0.25, 0.8), wide=0.47, thick=0.1, apron=0.3, closed=False, core=None, stuff=ICING, lift=0.045):
    """Icing poured over an edge: a soft apron on top, a fat lip, and round tongues with a drop at the end."""
    pts, outs = np.asarray(pts, float), np.broadcast_to(np.asarray(outs, float), (len(pts), 2))
    if closed:
        pts, outs = np.vstack([pts, pts[:1]]), np.vstack([outs, outs[:1]])
    far = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(pts, axis=0), axis=1))])
    s, low, drop = tongues(far[-1], wide, long, seed, closed)
    at = s % far[-1] if closed else s
    pts, outs = (np.stack([np.interp(at, far, q[:, k]) for k in (0, 1)], -1) for q in (pts, outs))
    wavy = noise(np.stack([pts[:, 0], np.full(len(pts), seed), pts[:, 1]], -1), 1.6, seed) * 0.08
    p = []
    for push, up, share in ((-apron, -0.02, 0), (-apron + 0.07, lift * 0.8, 0), (thick * 0.45, lift, 0), (thick, -0.06, 0.0), (thick * 1.15, 0, 0.82), (thick * 0.3, 0, 1.0)):
        out_by = push + (wavy if push < 0 and up else 0) + (drop * 0.035 if share > 0.8 else 0)
        p.append(np.stack([pts[:, 0] + outs[:, 0] * out_by, top + up - low * share, pts[:, 1] + outs[:, 1] * out_by], -1))
    face = np.array([outs[0][0], 0.6, outs[0][1]])
    sheet(kit, p, colour, stuff, out=face, core=None if core is None else (core[0], top - 0.4, core[1]), closed=closed)


def sprinkle(kit, at, seed, size=0.085):
    r = rng(seed)
    a = r.uniform(0, TAU)
    way = np.array([math.cos(a), r.uniform(-0.15, 0.15), math.sin(a)]) * size
    at = np.asarray(at, float)
    tube(kit, [at - way, at + way], size * 0.3, 4)
    paint(kit, SPRINKLES[int(r.integers(len(SPRINKLES)))], SHINY)


# ---------------------------------------------------------------- fruit
def blueberry(kit, at, size, basis=np.eye(3), sides=16, rows=11):
    def dent(v):
        q = v.copy()
        far = np.linalg.norm(q[:, [0, 2]], axis=1) / size
        q[:, 1] -= np.where(q[:, 1] > 0, np.exp(-((far / 0.3) ** 2)) * 0.32 * size, 0)
        return q

    ball(kit, at, (size, size * 0.92, size), TEAM[0][3], SHINY, basis, sides, rows, dent)
    v = (kit.v[-1] - np.asarray(at)) @ basis
    kit.c[-1][:] = mix(TEAM[0][3], TEAM[0][1], np.clip(0.28 + 0.3 * noise(v, 2.0 / size, 4) - v[:, 1] / size * 0.1, 0, 0.6))
    for k in range(5):
        a = k * TAU / 5
        tip = np.array([math.cos(a), 0, math.sin(a)])
        p = np.array([tip * 0.2 * size + UP * 0.72 * size, tip * 0.34 * size + UP * 0.92 * size, tip * 0.5 * size + UP * 1.02 * size])
        tube(kit, p @ basis.T + np.asarray(at), np.array([0.13, 0.11, 0.02]) * size, 5)
        paint(kit, mix(TEAM[0][3], (0, 0, 0.05), 0.35), SHINY)


def strawberry_slice(kit, at, size, basis, thick=0.03):
    """A strawberry cut in half, tip down, looking along the third axis of `basis`: red rind, pink flesh, a pale heart."""
    outline = np.array([(0, 0.62), (0.34, 0.80), (0.70, 0.72), (0.90, 0.40), (0.84, 0.02), (0.60, -0.44), (0.30, -0.84), (0, -1.0), (-0.30, -0.84), (-0.60, -0.44), (-0.84, 0.02), (-0.90, 0.40), (-0.70, 0.72), (-0.34, 0.80)]) * size
    at, mid = np.asarray(at, float), np.array([0, 0.05 * size])

    def ring(share, out):
        return np.column_stack([mid + (outline - mid) * share, np.full(len(outline), out)])

    steps = [(1.0, -thick), (1.04, thick * 0.6), (0.94, thick * 1.5), (0.84, thick * 1.5), (0.80, thick * 1.35), (0.46, thick * 1.5), (0.40, thick * 1.3), (0.0, thick * 1.4)]
    tones = [TEAM[1][2], TEAM[1][3], TEAM[1][3], TEAM[1][3], rgb("ff7f86"), rgb("ff9a9c"), rgb("fff0e6"), rgb("fff8f0")]
    p = np.array([ring(a, b) for a, b in steps]) @ basis.T + at
    sheet(kit, p, np.broadcast_to(np.array(tones)[:, None], p.shape), SHINY, out=basis[:, 2], closed=True)
    for way in (-0.55, 0.0, 0.55):
        tip = np.array([math.sin(way) * 0.5, 0.74 + math.cos(way) * 0.34, 0.05]) * size
        ball(kit, at + basis @ (tip * [1, 1, 0] + [0, 0, thick * 1.2]), (size * 0.15, size * 0.27, size * 0.06), LEAF, ICING, basis @ turn(0, 0, -way), 6, 4)


def leaf(kit, at, size, yaw):
    u = np.linspace(0, 1, 5)
    wide = np.sin(np.clip(u * 0.96 + 0.04, 0, 1) * math.pi) * 0.28 * size
    p = [np.stack([u * size, 0.22 * size * np.sin(u * 2.4) + lift, k * wide], -1) for k, lift in ((-1, 0.05 * size), (0, 0.0), (1, 0.05 * size))]
    p = np.array(p) @ turn(yaw).T + np.asarray(at)
    sheet(kit, p, LEAF, SHINY, out=UP)
    sheet(kit, p - UP * 0.006, LEAF, SHINY, out=-UP)


def fruit(kit, side, at, size, seed=0):
    fine = (10, 7) if size < 0.17 else (12, 8)
    if side == 0:
        blueberry(kit, at, size, turn(seed * 1.7, 0.45, 0.1), *fine)
    else:
        berry(kit, np.asarray(at, float) - UP * size * 0.75, (size * 0.92, size * 1.95), turn(seed * 1.7, 0.12, 0.08), fine[0], seeds=size > 0.17)


# ---------------------------------------------------------------- the yard
def yard(kit, side):
    team = TEAM[side]
    x0, z0, x1, z1 = WALL, -YARD, LONG, YARD
    lx0, _, lx1, lz1, _ = M["FLOORS"][3]
    r = rng(40 + side)
    # The floor: big squares of fondant, two tones that hardly differ, on a bed of icing.
    pale = [mix(CREAM, PEARL, 0.5), mix(CREAM, team[1], 0.34)]
    groove = mix(mix(CREAM_DARK, team[1], 0.3), PEARL, 0.25)
    for ax, az, bx, bz in ((x0, z0, x1, z1), (lx0, z1, lx1, lz1)):
        gx, gz = np.meshgrid(np.linspace(ax, bx, max(3, int((bx - ax) / 1.1))), np.linspace(az, bz, max(3, int((bz - az) / 1.1))))
        sheet(kit, np.stack([gx, np.full_like(gx, HIGH - 0.006), gz], -1), groove, ICING, out=UP)
    q = 1.3
    spots = [(x0 + q, z0 + q, x1 - q, z1 - q, 7, 10), (lx0 + 0.32, z1 - 0.32, lx1 - 0.08, lz1 - 0.34, 2, 2)]
    for ax, az, bx, bz, nx, nz in spots:
        w, d = (bx - ax) / nx, (bz - az) / nz
        ring = squircle(w - 0.035, d - 0.035, 8, 0.12)
        for i in range(nx):
            for k in range(nz):
                x, z = ax + w * (i + 0.5), az + d * (k + 0.5)
                c = pale[(i + k) % 2] * (1 + 0.035 * r.uniform(-1, 1))
                p = [np.stack([x + ring[:, 0] * by, np.full(8, HIGH + h) + 0, z + ring[:, 1] * by], -1) for by, h in ((1, -0.004), (0.955, 0.016), (0, 0.016))]
                # The top is its own piece, so it is shaded flat and calm.
                sheet(kit, p[:2], np.broadcast_to(np.array([c * 0.93, c])[:, None], (2, 8, 3)), ICING, out=UP, closed=True)
                sheet(kit, p[1:], np.broadcast_to(c, (2, 8, 3)), ICING, out=UP, closed=True)
    # An inlaid border of petits fours, with a gold thread on the inside.
    tile = squircle(0.73, 0.52, 8, 0.2)
    inset = 0.82
    for a, b in (((x0 + inset, z0 + inset), (x1 - inset, z0 + inset)), ((x1 - inset, z0 + inset), (x1 - inset, z1 - inset)), ((x1 - inset, z1 - inset), (x0 + inset, z1 - inset)), ((x0 + inset, z1 - inset), (x0 + inset, z0 + inset))):
        length = math.dist(a, b)
        count = int(round(length / 0.8))
        for k in range(count):
            t = k / count
            x, z = a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t
            c = [mix(team[1], team[0], 0.35), PEARL, mix(PINK, PEARL, 0.35), PEARL][k % 4]
            stack(kit, (x, HIGH, z), tile * r.uniform(0.96, 1.03), [(1, -0.01), (0.9, 0.028)], c, ICING, turn(r.normal(0, 0.03) + (math.pi / 2 if a[0] == b[0] else 0)))
    q = inset + 0.38
    for a, b in (((x0 + q, z0 + q), (x1 - q, z0 + q)), ((x1 - q, z0 + q), (x1 - q, z1 - q)), ((x1 - q, z1 - q), (x0 + q, z1 - q)), ((x0 + q, z1 - q), (x0 + q, z0 + q))):
        path = line((a[0], HIGH + 0.004, a[1]), (b[0], HIGH + 0.004, b[1]), 6)
        tube(kit, path, 0.035, 5, squash=0.8)
        paint(kit, GOLD, SHINY)
    # Sides that are seen: the west face, the landing and the ramp.
    # Keep a gap in the lip and the icing for the second wafer ramp.
    west = [line((x0, z0), (x0, ENTRY[1]), 0.34), line((x0, GATE - 0.05), (x0, z1), 0.34),
            line((x0, ENTRY[3]), (x0, -GATE + 0.05), 0.34)]
    if side:
        west[1] = np.stack([np.full(34, x0), np.concatenate([np.linspace(GATE - 0.05, 3.7, 5), np.linspace(3.8, 5.3, 20), np.linspace(5.6, z1, 9)])], -1)
    bite = [(0, 0, 0, 0.01)]
    fruit_bite = [(x0, 1.5, 4.18, 0.33), (x0, 1.66, 4.55, 0.36), (x0, 1.5, 4.92, 0.33), (x0, 1.2, 4.55, 0.5)]
    for k, pts in enumerate(west):
        cake(kit, pts, (-1, 0), side, 3 + k, bites=fruit_bite if side == 1 and k == 1 else bite, rows=6)
        glaze(kit, pts, (-1, 0), HIGH, team[0], 11 + k + side * 7)
    bite = [(0, 0, 0, 0.01)] if side else [(19.88, 1.5, lz1, 0.33), (20.25, 1.66, lz1, 0.36), (20.62, 1.5, lz1, 0.33), (20.25, 1.2, lz1, 0.5)]
    for pts, out, s in ((line((lx0, z1), (lx0, lz1), 0.35), (-1, 0), 21), (line((lx0, lz1), (lx1, lz1), 0.34 if side else 0.08), (0, 1), 22)):
        cake(kit, pts, out, side, s, bites=bite, rows=6)
        glaze(kit, pts, out, HIGH, team[0], s + side * 5)
    # The corner where two lips meet.
    ball(kit, (lx0, HIGH - 0.07, lz1), (0.13, 0.115, 0.13), team[0], sides=10, rows=7)
    # South face beside the landing, mostly behind the ramp and the turrets.
    for a, b in ((x0, lx0), (lx1, x1)):
        cake(kit, line((a, z1), (b, z1), 0.9), (0, 1), side, 5, rows=3)
        glaze(kit, line((a, z1), (b, z1), 0.12), (0, 1), HIGH, team[0], 31 + side, long=(0.2, 0.55))
    # Back and east: nobody looks there for long.
    deep = [(-2.0, 0.86, "sponge")] + LAYERS[1:]
    cake(kit, line((x0, z0), (x1, z0), 2.0), (0, -1), side, 6, deep, rows=3)
    cake(kit, line((x1, z0), (x1, z1), 2.0), (1, 0), side, 7, deep, rows=3)
    glaze(kit, line((x0, z0), (x1, z0), 0.2), (0, -1), HIGH, team[0], 33, wide=2.6)
    glaze(kit, line((x1, z0), (x1, z1), 0.2), (1, 0), HIGH, team[0], 34, wide=2.6)
    # Cream piped along the foot.
    size, space = (0.24, 0.28), 0.48
    for k, (a, b) in enumerate((((x0 - 0.05, -7.1), (x0 - 0.05, -GATE - 0.1)), ((x0 - 0.05, GATE + 0.1), (x0 - 0.05, 7.1)), ((lx0 - 0.05, z1 + 0.5), (lx0 - 0.05, lz1)), ((lx0, lz1 + 0.05), (27.0, lz1 + 0.05)), ((11.6, GATE + 0.05), (x0 - 0.2, GATE + 0.05)))):
        if k == 0:
            row_of(kit, [a, (x0 - 0.05, ENTRY[1])], size, CREAM, space, 50)
            a = (x0 - 0.05, ENTRY[3])
        row_of(kit, [a, b], size, CREAM, space, 50 + k, every=(4, PINK))
    # Candy canes on the corners, like the edges of a gingerbread house.
    for k, (x, z) in enumerate(((lx0 - 0.02, lz1 + 0.02), (lx1, lz1 + 0.04), (x0 - 0.05, GATE + 0.12), (x0 - 0.05, -GATE - 0.12))):
        candy(kit, line((x, -0.05, z), (x, HIGH - (0.12 if k == 0 else 0.3), z), 0.36), 0.1, [CHERRY, CREAM], 4, 2, 0.6)
    # Fruit pressed into the cream between the layers.
    for k, z in enumerate((3.05, 5.7, 6.75), 3):
        y = (1.98, 1.02)[k % 2]
        if side == 0:
            for d in (-0.16, 0.13):
                ball(kit, (x0 - 0.03, y + d * 0.2, z + d), (0.15, 0.15, 0.15), mix(team[3], team[1], 0.15), SHINY, sides=9, rows=7)
        else:
            basis = np.stack([[0, 0, 1.0], [0, 1.0, 0], [-1.0, 0, 0]], -1)
            strawberry_slice(kit, (x0 - 0.02, y, z), 0.29, basis)


# ---------------------------------------------------------------- ramps
def wafer(kit, origin, along, across, normal, nx, nz, seed):
    # One pressed square: a flat rib all round it, sloping sides, a darker floor.
    u, w = np.linalg.norm(along) / nx, np.linalg.norm(across) / nz
    along, across = along / (nx * u), across / (nz * w)
    r = rng(seed)
    rib, slope = 0.07, 0.06
    corner = np.array([(-1, -1), (1, -1), (1, 1), (-1, 1)], float)
    outer = corner * [u / 2, w / 2]
    mid, low = corner * [u / 2 - rib, w / 2 - rib], corner * [u / 2 - rib - slope, w / 2 - rib - slope]
    for i in range(nx):
        for k in range(nz):
            at = origin + along * u * (i + 0.5) + across * w * (k + 0.5)
            p = []
            for ring, down in ((outer, 0.0), (mid, 0.0), (low, -0.02)):
                p.append(at + ring[:, :1] * along + ring[:, 1:] * across + normal * down)
            baked = np.clip(0.35 + 0.5 * noise(at[None], 0.6, seed)[0] + r.uniform(-0.12, 0.12), 0, 1)
            top = mix(mix(WAFER, rgb("f6d08e"), 0.5), WAFER, baked)
            pit = mix(WAFER, WAFER_DARK, 0.4 + 0.4 * baked)
            pressed(kit, p, (top, top, pit), normal)
    return r


def ramp(kit, side, box, seed, seen):
    """A wafer on a wedge of cake. The grid is pressed 2 cm into it."""
    team = TEAM[side]
    x0, z0, x1, z1, h0, h1 = box
    along = np.array([x1 - x0, h1 - h0, 0.0])
    rise = along[1] / along[0]
    length = np.linalg.norm(along)
    normal = np.array([-along[1], along[0], 0]) / length
    pitch = 0.68 if box is ENTRY else 0.57
    nx, nz = int(round(length / pitch)), int(round((z1 - z0) / pitch))
    r = wafer(kit, np.array([x0, h0, z0]), along, np.array([0, 0, z1 - z0]), normal, nx, nz, seed)
    along = along / length
    for z, out in ((z1, 1.0), (z0, -1.0)):
        if (z, out) not in seen:
            continue
        # The edge of the wafer: two sheets with cream between them.
        xs = np.linspace(x0, x1, int((x1 - x0) / (0.36 if out > 0 else 0.9)) + 1)
        h = h0 + (xs - x0) * rise
        for a, b, c, s, bulge in ((0, 0.09, WAFER, CRUMB, 0.02), (0.08, 0.2, PEARL, ICING, 0.05), (0.19, 0.29, WAFER_DARK, CRUMB, 0.02)):
            p = [np.stack([xs, h - d, np.full_like(xs, z) + out * q], -1) for d, q in ((a, 0), (a * 0.7 + b * 0.3, bulge), (a * 0.3 + b * 0.7, bulge), (b, -0.01))]
            sheet(kit, p, c, s, out=(0, 0, out))
        edge = out * 0.65 if box is ENTRY else out
        cake(kit, np.stack([xs, np.full_like(xs, z)], -1), (0, edge), side, seed, ceil=h - 0.26, rows=5 if out > 0 else 3)
    for z, out in ((z1, 1.0), (z0, -1.0)):
        if (z, out) not in seen and z == YARD:
            continue
        if box is ENTRY:
            start = np.array([x0, h0 - 0.046, z - out * 0.066])
            cable(kit, line(start, start + along * length, 0.29), 0.076, team[0], 3, 0.65)
            continue
        start = np.array([x0, h0 - 0.052, z + out * 0.045])
        cable(kit, line(start, start + along * length, 0.195), 0.1, team[0], 3, 0.72)
        for k in range(6 if out > 0 else 0):
            t = (k + 0.5 + r.uniform(-0.3, 0.3)) / 6
            sprinkle(kit, start + along * length * t + normal * 0.09, seed * 50 + k, 0.06)


# ---------------------------------------------------------------- the breakable slice
def fracture(kit, at, basis, path, width):
    """A tapered split in a sugar surface, with a thin broken edge catching the light."""
    p = np.array(path, float)
    # Mitre the joins. A simple tangent there can erase the crossbar of a sharp zigzag.
    n = np.diff(p, axis=0)[:, ::-1] * [1, -1]
    n /= np.linalg.norm(n, axis=1, keepdims=True)
    before, after = np.vstack([n[0], n]), np.vstack([n, n[-1]])
    normal = before + after
    normal /= np.linalg.norm(normal, axis=1, keepdims=True)
    normal *= (np.asarray(width) / np.maximum(0.58, (normal * before).sum(axis=1)))[:, None]
    lines = []
    for offset, height in ((-1.28, 0), (-0.82, 0.002), (1.0, 0.002)):
        lines.append(np.column_stack((p + normal * offset, np.full(len(p), height))))
    colours = np.array([CREAM, CHOC_DEEP, rgb("371923")])[:, None]
    sheet(kit, np.array(lines) @ basis.T + at, colours, CRUMB, out=basis[:, 2])


def target(kit, side, at):
    """Chocolate backed bullseye with a split right through its jam centre."""
    team = TEAM[side]
    facing = turn(-math.pi / 2)
    a = np.linspace(0, TAU, 30, endpoint=False)
    rows = [(1.00, -0.028, CHOC_DEEP), (1.01, 0.013, CHOC), (0.96, 0.029, CHOC_DEEP),
            (0.93, 0.032, HONEY), (0.844, 0.035, GOLD), (0.83, 0.028, team[2]),
            (0.76, 0.041, team[0]), (0.655, 0.046, team[3]), (0.64, 0.039, CREAM_DARK),
            (0.58, 0.048, PEARL), (0.41, 0.047, PEARL), (0.395, 0.046, team[2]),
            (0.34, 0.053, team[0]), (0, 0.056, team[3])]
    panel = np.array([np.stack((r * np.cos(a), r * np.sin(a), a * 0 + h), axis=1) for r, h, _ in rows])
    sheet(kit, panel @ facing.T + at, np.array([c for _, _, c in rows])[:, None], SHINY,
          out=facing[:, 2], closed=True)
    split = [(0.29, 1.51), (-0.02, 1.20), (0.17, 0.97), (-0.02, 0.76), (0.16, 0.56),
             (-0.26, 0.03), (0.21, 0.10), (-0.17, -0.48), (0.0, -0.66),
             (-0.24, -0.95), (-0.14, -1.17), (-0.47, -1.53)]
    front = at + facing[:, 2] * 0.061
    fracture(kit, front, facing, split[2:-2], [0.044, 0.049, 0.056, 0.083, 0.09, 0.059, 0.044, 0.031])
    wafer_face = at + facing[:, 2] * 0.009
    fracture(kit, wafer_face, facing, split[:4], [0.004, 0.038, 0.042, 0.036])
    fracture(kit, wafer_face, facing, split[-4:], [0.038, 0.04, 0.036, 0.003])
    for arm in (
        [(-0.01, 0.34), (-0.36, 0.28), (-0.49, 0.49), (-0.86, 0.39),
         (-1.08, 0.41), (-1.20, 0.62), (-1.47, 0.72)],
        [(0.02, -0.20), (0.34, -0.37), (0.5, -0.21), (0.92, -0.39),
         (1.07, -0.48), (1.34, -0.26), (1.46, -0.30)],
    ):
        fracture(kit, front + facing[:, 2] * 0.002, facing, arm[:4], [0.048, 0.043, 0.041, 0.029])
        fracture(kit, wafer_face, facing, arm[2:], [0.036, 0.032, 0.027, 0.019, 0.003])


def slice_top(kit, side):
    """A cap of thick fruit icing flowing over the wafer and the cake on both sides."""
    x0, z0, _, z1, _, _ = ENTRY
    x1, y = SLICE_END, SLICE_HIGH
    centre = np.array([(x0 + x1) / 2, (z0 + z1) / 2])
    team = TEAM[side]
    # A thin coat of icing seals the square corners under the rounded overhang.
    base = np.array([[x0 + 0.012, z0 - 0.008], [x1 + 0.012, z0 - 0.008],
                     [x1 + 0.012, z1 + 0.008], [x0 + 0.012, z1 + 0.008]])
    stack(kit, (centre[0], y, centre[1]), base - centre, [(1, -0.116), (1, -0.077),
          (0.988, -0.042)], team[0])
    ring, normals = [], []
    for i, (dx, dz) in enumerate(((1, 1), (-1, 1), (-1, -1), (1, -1))):
        corner = centre + np.array([dx, dz]) * (np.array([x1 - x0, z1 - z0]) / 2 - 0.24)
        for a in np.linspace(i, i + 1, 5) * math.pi / 2:
            normal = np.array([math.cos(a), math.sin(a)])
            ring.append(corner + normal * 0.18)
            normals.append(normal)
    stack(kit, (centre[0], y, centre[1]), np.array(ring) - centre,
          [(1, -0.18), (1.025, -0.10), (1, -0.04), (0.94, -0.014)], team[0])
    glaze(kit, ring, normals, y - 0.052, team[0], 148 + side, long=(0.31, 0.73),
          wide=0.815, thick=0.062, apron=0.26, closed=True, core=centre, lift=0.052)
    # A broken corner is a useful clue when the camera is looking down from the castle.
    flat = turn(pitch=-math.pi / 2)
    here = np.array([x0, y + 0.008, centre[1]])
    fracture(kit, here, flat, [(0.04, -0.29), (0.44, -0.5), (0.79, -0.22),
             (1.24, -0.35), (1.49, 0.1), (2.12, -0.18), (2.47, -0.05), (3.38, -0.55)],
             [0.044, 0.058, 0.045, 0.076, 0.058, 0.048, 0.03, 0.002])
    fracture(kit, here, flat, [(1.48, 0.1), (1.36, 0.51), (1.66, 0.72), (1.59, 1.27)],
             [0.054, 0.051, 0.025, 0.002])
    for x, z in ((0.53, -0.97), (0.94, 0.88), (2.6, 0.67), (3.52, -0.82)):
        at = here + [x, 0, z]
        if side == 1:
            strawberry_slice(kit, at, 0.22, flat @ turn(roll=x * 3.0), 0.014)
        else:
            for d in (-0.10, 0.1):
                ball(kit, at + [d, -0.014, d * 0.52], (0.135, 0.046, 0.135), TEAM[0][3],
                     SHINY, sides=9, rows=5)


def slice_wall(side):
    """Only the part above the slope comes off. The wedge stays on the castle."""
    kit = Kit()
    x0, z0, _, z1, _, _ = ENTRY
    depth = z1 - z0
    x = x0 + 0.032
    mid = (z0 + z1) / 2
    wafer(kit, np.array([x, -0.016, z0]), np.array([0, 0, depth]), UP * 3.62,
          np.array([-1, 0, 0]), 5, 6, 92)
    target(kit, side, np.array([x, 1.65, mid]))
    # The sponge runs down to the sloping filling in the permanent lower wedge.
    layers = LAYERS[:-1] + [(2.07, SLICE_HIGH - 0.08, "sponge")]
    for z, out in ((z0, -1), (z1, 1)):
        side_piece = Kit()
        pts = line((x, z), (SLICE_END, z), 0.36)
        cake(side_piece, pts, (0, out), side, 820 + out, layers, rows=3)
        v, f, c, uv = side_piece.arrays()
        v[:, 2] = z + (v[:, 2] - z) * 0.48
        floor = np.minimum(HIGH, HIGH * (v[:, 0] - x0) / (WALL - x0)) - 0.07
        keep = ~np.all((v[:, 1] < floor)[f], axis=1)
        v[:, 1] = np.maximum(v[:, 1], floor)
        kit.add(v, f[keep], c, uv)
        p = line((x + 0.03, -0.034, z - out * 0.04), (x + 0.03, 3.58, z - out * 0.04), 0.33)
        candy(kit, p, 0.083, [PEARL, TEAM[side][0]], 4, 2, 0.45)
        ball(kit, p[-1], (0.086, 0.091, 0.086), TEAM[side][0], SHINY, sides=6, rows=4)
    # The short inside edge of the slice is a biscuit above the tiled yard.
    wafer(kit, np.array([SLICE_END, HIGH - 0.03, z0]), np.array([0, 0, depth]),
          UP * 0.62, np.array([1, 0, 0]), 5, 1, 93)
    slice_top(kit, side)
    return kit


# ---------------------------------------------------------------- low walls
def battlements(side):
    """One mesh per collision piece in CastleMap.PARAPETS order."""
    r = rng(60 + side)
    count = 0
    parts = [slice_wall(side)]
    for at, size in M["PARAPETS"][1:]:
        kit = Kit()
        long_z = size[2] > size[0]
        length, wide, high = max(size[0], size[2]), min(size[0], size[2]), size[1]
        n = max(3, int(round(length / 0.78)))
        n += 1 - n % 2
        unit = length / n
        for k in range(n):
            off = -length / 2 + unit * (k + 0.5)
            x, z = at[0] + (0 if long_z else off), at[2] + (off if long_z else 0)
            basis = turn(r.normal(0, 0.025) + (math.pi / 2 if long_z else 0))
            ring = squircle(unit - 0.015, wide, 8, 0.3)
            seed = int(r.integers(1 << 30))
            if k % 2 == 0:
                petit(kit, (x, HIGH, z), ring, high + r.uniform(0.01, 0.04), basis, side, count, seed)
                count += 1
            else:
                biscuit(kit, (x, HIGH, z), ring, high - r.uniform(0.0, 0.03), basis, side, seed)
        parts.append(kit)
    return parts


def parapets(kit, side):
    for section in battlements(side):
        kit.merge(section)


def morsel(side):
    """A snapped-off corner, with filling visible in flight. Centred for tumbling."""
    kit = Kit()
    ring = np.array([(-0.30, -0.30), (0.01, -0.25), (0.33, -0.31), (0.37, 0.05),
                     (0.20, 0.29), (0.02, 0.22), (-0.22, 0.32), (-0.37, 0.16)])
    stack(kit, (0, 0, 0), ring, [(0, -0.28), (0.77, -0.28), (1, -0.22),
          (0.93, -0.04)], SPONGE, CRUMB, top=False)
    stack(kit, (0, 0, 0), ring, [(0.93, -0.04), (1.02, 0.01), (0.92, 0.06)], PEARL, top=False)
    stack(kit, (0, 0, 0), ring, [(0.92, 0.06), (0.97, 0.19)], CRUST, CRUMB, top=False)
    stack(kit, (0, 0, 0), ring, [(0.97, 0.19), (1.08, 0.22),
          (0.96, 0.285)], TEAM[side][0], SHINY)
    return kit


def wafer_chip():
    """A little honey-coloured flake for the crumbs around the impact."""
    kit = Kit()
    ring = np.array([(-0.42, -0.34), (0.35, -0.45), (0.42, 0.08), (0.10, 0.38), (-0.16, 0.27)])
    stack(kit, (0, 0, 0), ring, [(0, -0.18), (1, -0.13), (0.86, 0.16)], WAFER, CRUMB, top=False)
    stack(kit, (0, 0, 0), ring, [(0.86, 0.16), (0.71, 0.21)], HONEY, CRUMB)
    return kit


def petit(kit, at, ring, high, basis, side, kind, seed):
    """A little iced cake, sometimes with something on top."""
    team = TEAM[side]
    r = rng(seed)
    body = [SPONGE, mix(PINK, PEARL, 0.25), SPONGE, mix(team[1], PEARL, 0.2)][kind % 4]
    coat = [team[0], PEARL, team[0], PINK][kind % 4]
    line_ = high * 0.5
    stack(kit, at, ring, [(0.96, -0.03), (0.97, line_ + 0.05)], body, CRUMB if kind % 2 == 0 else ICING, basis, False)
    a = np.linspace(0, TAU, len(ring), endpoint=False)
    wave = 0.07 * np.sin(a * 3 + r.uniform(0, 6)) + 0.03 * np.sin(a * 2 + r.uniform(0, 6))
    stack(kit, at, ring, [(0.96, line_), (1.05, line_ + 0.02), (1.03, high - 0.08), (0.84, high)], coat, ICING, basis, True, wave)
    top = np.asarray(at) + UP * (high - 0.01)
    if kind % 4 == 1:
        swirl(kit, top, (0.15, 0.2), PINK, 5, spin=r.uniform(0, 6))
        ball(kit, top + UP * 0.23, (0.07, 0.07, 0.07), CHERRY, SHINY, sides=8, rows=6)
    elif kind % 8 == 3:
        fruit(kit, side, top + UP * 0.1, 0.14, kind)
    else:
        for k in range(2):
            sprinkle(kit, top + [r.uniform(-0.12, 0.12), 0.015, r.uniform(-0.12, 0.12)], seed + k, 0.05)


def biscuit(kit, at, ring, high, basis, side, seed):
    """Two shortbreads with a filling."""
    r = rng(seed)
    a, b = high * 0.4, high * 0.6
    c = mix(BISCUIT, CRUST, r.uniform(0, 0.5))
    stack(kit, at, ring, [(0.96, -0.03), (0.98, a)], c, CRUMB, basis, False)
    stack(kit, at, ring, [(0.94, a - 0.03), (0.94, b + 0.03)], (PEARL, JAM[side])[int(r.integers(2))], ICING, basis, False)
    stack(kit, at, ring, [(0.88, b), (0.99, b + 0.05), (0.98, high - 0.06), (0.86, high)], mix(c, WAFER, 0.5), CRUMB, basis)


# ---------------------------------------------------------------- towers
def window(kit, at, yaw, width, high, side):
    """A lit pane of candy glass in a biscuit arch, with cream on the sill."""
    basis = turn(yaw)
    at = np.asarray(at, float)
    t = np.linspace(0, math.pi, 9)
    arch = np.vstack([[[width / 2, 0]], np.stack([np.cos(t) * width / 2, high - width / 2 + np.sin(t) * width / 2], -1), [[-width / 2, 0]]])
    disc(kit, at + basis[:, 2] * 0.07, arch, LEMON, LIT, basis)
    kit.c[-1][:] = LEMON
    kit.c[-1][len(arch):] = rgb("fff6cc")
    p = np.column_stack([arch, np.full(len(arch), 0.05)]) @ basis.T + at
    tube(kit, p, 0.09, 6)
    paint(kit, PEARL, ICING)
    for a, b in (((0, 0), (0, high)), ((-width / 2, high * 0.48), (width / 2, high * 0.48))):
        tube(kit, np.array([[*a, 0.075], [*b, 0.075]]) @ basis.T + at, 0.032, 5)
        paint(kit, WAFER_DARK, CRUMB)
    for k in range(3):
        swirl(kit, at + basis @ np.array([(k - 1) * width * 0.44, -0.12, 0.09]), (0.14, 0.17), TEAM[side][0] if k == 1 else CREAM, 3, spin=k)


def tall_tower(kit, side, at, radius, top, seed, naked, lean):
    team = TEAM[side]
    x, z = at[0], at[2]
    core = (x, z)
    pts, outs = around(core, radius - 0.02, 24)
    cake(kit, pts, outs, side, seed, [(-2.0, 0.86, "sponge")] + LAYERS[1:], closed=True, rows=3, core=core)
    # Where it comes out of the yard: a fat ring of cream.
    ring, _ = around(core, radius + 0.03, 28)
    row_of(kit, np.vstack([ring, ring[:1]]), (0.21, 0.27), CREAM, 0.5, seed, ridges=3, y=HIGH - 0.02, every=(3, PINK))
    base = HIGH
    if naked:
        # A naked tier first, then a smaller step in fondant.
        base = HIGH + 2.05
        tier = [(HIGH - 0.05, HIGH + 0.92, "sponge"), (HIGH + 0.9, HIGH + 1.0, "jam"), (HIGH + 0.98, HIGH + 1.14, "cream"), (HIGH + 1.12, base, "sponge")]
        cake(kit, pts, outs, side, seed + 1, tier, closed=True, rows=5, core=core)
        many, out = around(core, radius - 0.02, 84)
        glaze(kit, many, out, base, team[0], seed, (0.2, 0.65), 0.36, 0.1, 0.35, True, core)
        ring, _ = around(core, radius - 0.1, 28)
        row_of(kit, np.vstack([ring, ring[:1]]), (0.19, 0.24), CREAM, 0.46, seed + 5, ridges=3, y=base + 0.03)
    r = radius - (0.2 if naked else 0.03)
    # Fluted fondant.
    sides = 48
    a = np.linspace(0, TAU, sides, endpoint=False)
    p = []
    for y in np.linspace(base, top, 3):
        q = r * np.where(np.arange(sides) % 4 == 0, 0.955, 1.0)
        p.append(np.stack([x + np.cos(a) * q, np.full(sides, y), z + np.sin(a) * q], -1))
    striped(kit, p, lambda k, row: CREAM if (k // 4) % 2 else mix(team[1], team[0], 0.6), 4, (x, (base + top) / 2, z))
    # A sweet cornice: sugar pearls under a lip.
    turned(kit, (x, top - 0.12, z), [(r * 0.9, -0.12), (r + 0.1, 0.0), (r + 0.16, 0.1), (r + 0.1, 0.2), (r * 0.8, 0.24)], PEARL, 32)
    for k in range(12):
        b = k * TAU / 12
        ball(kit, (x + math.cos(b) * (r + 0.07), top - 0.27, z + math.sin(b) * (r + 0.07)), (0.1, 0.1, 0.1), (GOLD, CHERRY)[k % 2], SHINY, sides=6, rows=4)
    # The roof.
    cone(kit, side, (x, top + 0.05, z), r + 0.3, 2.1 if naked else 2.0, lean, seed)
    window(kit, (x + math.sin(-0.35) * r * 0.96, base + 0.62, z + math.cos(-0.35) * r * 0.96), -0.35, 0.62, 1.1, side)
    if naked:
        window(kit, (x + math.sin(-0.75) * (radius - 0.03), HIGH + 0.75, z + math.cos(-0.75) * (radius - 0.03)), -0.75, 0.5, 0.85, side)
    else:
        window(kit, (x + math.sin(0.6) * r * 0.97, base + 1.75, z + math.cos(0.6) * r * 0.97), 0.6, 0.42, 0.72, side)
        # A candy cane leaning on it.
        cx, cz = x + 0.79, z + 0.74
        hook = [(cx, HIGH, cz), (cx, HIGH + 0.5, cz), (cx, HIGH + 1.0, cz), (cx, HIGH + 1.35, cz)] + [(cx + 0.2 - 0.2 * math.cos(q), HIGH + 1.35 + 0.22 * math.sin(q), cz) for q in np.linspace(0.4, 3.5, 7)]
        candy(kit, np.array(hook), 0.085, [CHERRY, PEARL], 6, 1, 1.0)


def cone(kit, side, at, radius, high, lean, seed):
    """A waffle cone, upside down, dipped in icing."""
    team = TEAM[side]
    at = np.asarray(at, float)
    n = 11

    def spot(a, t, push=0.0):
        q = radius * (1 - t) + push
        return at + np.array([math.cos(a) * q + lean[0] * t * t, t * high + push * 0.4, math.sin(a) * q + lean[1] * t * t])

    light, dark = mix(WAFER, rgb("f6d08e"), 0.35), mix(WAFER_DARK, WAFER, 0.25)
    # Rows get closer toward the tip so the diamonds stay diamonds.
    high_of = [0.0]
    while high_of[-1] < 0.62:
        high_of.append(high_of[-1] + 0.11 * (1 - high_of[-1] * 0.8))
    for k in range(len(high_of) - 2):
        for i in range(n):
            a = (i + 0.5 * (k % 2)) * TAU / n
            w = TAU / n / 2
            ring = [(a, high_of[k]), (a + w, high_of[k + 1]), (a, high_of[k + 2]), (a - w, high_of[k + 1])]
            mid = (a, (high_of[k] + high_of[k + 2]) / 2)
            p = [[spot(*q) for q in ring]]
            p.append([spot(mid[0] + (q[0] - mid[0]) * 0.76, mid[1] + (q[1] - mid[1]) * 0.76) for q in ring])
            p.append([spot(mid[0] + (q[0] - mid[0]) * 0.56, mid[1] + (q[1] - mid[1]) * 0.56, -0.05) for q in ring])
            pressed(kit, p, (light, light, dark), spot(a, mid[1]) - spot(a, mid[1], -radius))
    t = np.linspace(0, TAU, 2 * n, endpoint=False)
    sheet(kit, [[spot(q, h, -0.045) for q in t] for h in (0.0, high_of[2])], dark, CRUMB, core=spot(0, 0.1, -radius), closed=True)
    # The first half row is open below; a rolled rim closes it.
    t = np.linspace(0, TAU, 25)
    cable(kit, np.stack([at[0] + np.cos(t) * radius * 0.99, np.full(25, at[1] + 0.05), at[2] + np.sin(t) * radius * 0.99], -1), 0.12, WAFER, 3, 0.9, CRUMB, 0.2)
    sheet(kit, [np.stack([at[0] + np.cos(t[:-1]) * q, np.full(24, at[1] + 0.02), at[2] + np.sin(t[:-1]) * q], -1) for q in (radius, 0.1)], WAFER_DARK, CRUMB, out=-UP, closed=True)
    # The dip, running down in tongues.
    r = rng(seed + 9)
    a, low, _ = tongues(TAU, 0.78, (0.1, 0.34), seed + 9, True)
    down, sides = 0.66 - low, len(a)
    p = []
    for share, push in ((0, -0.02), (0.0, 0.07), (0.06, 0.1), (0.4, 0.075), (0.8, 0.09), (0.97, 0.06)):
        p.append([spot(a[i], down[i] + (1 - down[i]) * share, push) for i in range(sides)])
    p.append([spot(0, 1.03)] * sides)
    sheet(kit, p, team[0], ICING, core=spot(0, 0.6, -radius * 0.4), closed=True)
    for k in range(9):
        b, q = r.uniform(0, TAU), r.uniform(0.62, 0.86)
        sprinkle(kit, spot(b, q, 0.1), seed * 31 + k, 0.08)
    tip = spot(0, 1.0)
    swirl(kit, tip - UP * 0.2, (0.36, 0.34), PEARL, 6)
    if side == 0:
        blueberry(kit, tip + UP * 0.42, 0.42, turn(0.4, 0.5, 0.15))
    else:
        berry(kit, tip + UP * 0.08, (0.46, 0.98), turn(-0.25, 0.14, 0.1), 18)


def turret(kit, side, at, radius, top, seed, coat):
    """A cupcake on a stand of cake: low, so nobody disappears behind it."""
    team = TEAM[side]
    x, z = at[0], at[2]
    core = (x, z)
    pts, outs = around(core, radius - 0.06, 22)
    cake(kit, pts, outs, side, seed, LAYERS[:-1] + [(2.07, 2.3, "sponge")], closed=True, rows=3, core=core)
    many, out = around(core, radius - 0.07, 72)
    glaze(kit, many, out, 2.22, PINK if side else CREAM, seed, (0.18, 0.5), 0.42, 0.09, 0.2, True, core)
    # The paper case, pleated.
    sides = 56
    a = np.linspace(0, TAU, sides, endpoint=False)
    fold = np.arange(sides) % 2
    p, tones = [], []
    for y, q, deep in ((2.2, 0.8, 0.03), (2.3, 0.84, 0.05), (3.32, 1.03, 0.08), (3.38, 1.02, 0.08), (3.3, 0.94, 0.03)):
        rr = radius * q - fold * deep
        p.append(np.stack([x + np.cos(a) * rr, np.full(sides, y) + (0.02 * (1 - fold) if y > 3 else 0), z + np.sin(a) * rr], -1))
        tones.append([mix(CREAM if (k // 4) % 2 else team[0], team[2], 0.2 * fold[k]) for k in range(sides)])
    striped(kit, p, lambda k, row: tones[row][k % sides], 4, (x, 2.8, z))
    ring, _ = around(core, radius - 0.12, 24)
    row_of(kit, np.vstack([ring, ring[:1]]), (0.17, 0.19), CREAM if side else PINK, 0.5, seed, ridges=3, y=2.21)
    # The swirl.
    t = np.linspace(0, 1, 44)
    b = t * TAU * 2.75 + seed
    reach = (radius - 0.3) * (1 - t) ** 0.85
    path = np.stack([x + np.cos(b) * reach, 3.45 + 0.78 * t, z + np.sin(b) * reach], -1)
    cable(kit, path, 0.34 - 0.2 * t, coat, 4, 0.32, ICING, 0.09)
    turned(kit, (x, 3.3, z), [(radius * 0.95, 0), (radius * 0.8, 0.2), (0.4, 0.6), (0.01, 0.8)], coat, 16)
    fruit(kit, side, (x, 4.38, z), 0.24, seed)
    r = rng(seed + 2)
    for k in range(12):
        q, w = r.uniform(0, TAU), r.uniform(0.7, 0.98)
        sprinkle(kit, (x + math.cos(q) * w * radius * 0.9, 3.66 + 0.1 * r.uniform(), z + math.sin(q) * w * radius * 0.9), seed * 17 + k, 0.07)


def gate_post(kit, side, at, radius, top):
    team = TEAM[side]
    x, y, z = at
    candy(kit, line((x, y - 0.05, z), (x, top - 0.16, z), 0.24), radius * 0.86, [team[0], PEARL], 6, 2, 0.42)
    turned(kit, (x, y, z), [(radius * 1.12, -0.03), (radius * 1.2, 0.08), (radius * 1.12, 0.17), (radius * 0.8, 0.22)], GOLD, 14, SHINY)
    turned(kit, (x, top - 0.24, z), [(radius * 0.8, 0), (radius * 1.12, 0.05), (radius * 1.12, 0.12), (radius * 0.6, 0.18)], PEARL, 14)
    ball(kit, (x, top + 0.18, z), (0.3, 0.3, 0.3), GOLD, SHINY, sides=12, rows=8)


# ---------------------------------------------------------------- what it is all about
def throne(kit, side):
    team = TEAM[side]
    x, y, z = M["THRONE"]
    t = np.linspace(0, TAU, 32, endpoint=False)
    # A dais like a button, 4 cm high.
    turned(kit, (x, y, z), [(1.22, -0.02), (1.22, 0.015), (1.16, 0.035), (1.0, 0.036), (0.001, 0.038)], team[2], 32)
    for q, w, c in ((1.2, 0.035, GOLD),):
        rope(kit, np.stack([x + np.cos(np.append(t, 0)) * q, np.full(33, y + (0.012 if q > 1 else 0.022)), z + np.sin(np.append(t, 0)) * q], -1), w, c, 5, SHINY, caps=False)
    for k in range(14):
        b = (k + 0.5) * TAU / 14
        ball(kit, (x + math.cos(b) * 1.0, y + 0.028, z + math.sin(b) * 1.0), (0.05, 0.016, 0.05), PEARL, SHINY, sides=6, rows=3)
    back = np.stack([[0, 0, 1.0], [0, 1.0, 0], [-1.0, 0, 0]], -1)
    # The outline: shoulders and a round proud head.
    outline = [(-0.8, 0.02), (-0.83, 0.5), (-0.85, 0.95), (-0.84, 1.2), (-0.74, 1.36), (-0.58, 1.4), (-0.47, 1.5), (-0.36, 1.7), (-0.19, 1.85), (0, 1.9)]
    outline = np.array(outline + [(-u, v) for u, v in outline[-2::-1]])
    at = np.array([x + 1.32, y, z])
    plate(kit, at, outline, 0.3, BISCUIT, CRUMB, back, 0.07)
    # A second biscuit behind, so it is as good from the back.
    plate(kit, at - [0.02, 0, 0], outline * [-0.96, 0.97], 0.12, WAFER_DARK, CRUMB, np.stack([[0, 0, -1.0], [0, 1.0, 0], [1.0, 0, 0]], -1), 0.05)
    rim = np.column_stack([outline, np.full(len(outline), 0.27)]) @ back.T + at
    fine = np.array([rim[0] + (rim[0] * 0)] + [rim[k] * (1 - q) + rim[k + 1] * q for k in range(len(rim) - 1) for q in (0.5, 1.0)])
    tube(kit, fine, 0.075, 6)
    paint(kit, GOLD, SHINY)
    # Tufted fondant, with sugar buttons in the dimples.
    n, m = 12, 16
    i, j = np.meshgrid(np.arange(n + 1), np.arange(m + 1))
    u, v = i / n * 2 - 1, j / m
    wide = np.interp(v, [0, 0.5, 0.75, 1], [0.62, 0.66, 0.6, 0.3]) * np.sqrt(np.clip(1 - np.clip((v - 0.72) / 0.36, 0, 1) ** 2, 0.02, 1))
    puff = (1 - u**4) * (1 - (2 * v - 1) ** 6)
    quilt = np.abs(np.sin((i + j) * math.pi / 4) * np.sin((i - j) * math.pi / 4)) ** 0.8
    p = np.stack([u * wide, 0.12 + v * 1.42, 0.29 + puff * (0.07 + 0.055 * quilt)], -1) @ back.T + at
    sheet(kit, p, mix(mix(team[2], (0, 0, 0), 0.12), team[0], np.clip(quilt * 0.6, 0, 1)), ICING, out=back[:, 2])
    for a in range(2, n - 1):
        for b in range(2, m - 1):
            if (a + b) % 4 == 0 and (a - b) % 4 == 0 and b < 10:
                ball(kit, p[b, a] + back[:, 2] * 0.012, (0.045, 0.045, 0.025), GOLD, SHINY, back, 5, 3)
    crown(kit, at + [-0.43, 1.12, 0], 0.7, GOLD, back, 0.05, jewels=[CHERRY, MINT, CHERRY])
    # Candy sticks carry the corners, sweets for jewels.
    for s in (-1, 1):
        px, pz = x + 1.17, z + s * 0.93
        candy(kit, line((px, y, pz), (px, y + 1.3, pz), 0.13), 0.09, [team[0], PEARL], 6, 1, 1.0)
        ball(kit, (px, y + 1.43, pz), (0.16, 0.16, 0.16), GOLD, SHINY, sides=10, rows=7)
        swirl(kit, (px, y - 0.01, pz), (0.19, 0.2), PEARL, 6)
    fruit(kit, side, (x + 1.17, y + 1.99, z), 0.19, 1)
    for k, (jz, jy) in enumerate(((-0.72, 0.98), (0.72, 0.98), (-0.3, 1.62), (0.3, 1.62))):
        ball(kit, at + back @ np.array([jz, jy, 0.31]), (0.07, 0.07, 0.05), [CHERRY, CHERRY, MINT, MINT][k], SHINY, back, 7, 5)


def cushion(kit, side):
    """Where a stolen king has to sit. A tart with a crown on it."""
    team = TEAM[side]
    x, y, z = M["CUSHION"]
    wide = M["CUSHION_WIDE"]
    # Pastry, crimped.
    sides = 80
    a = np.linspace(0, TAU, sides, endpoint=False)
    p = []
    for q, h in ((1.1, -0.02), (1.09, 0.02), (1.045, 0.045), (0.985, 0.012)):
        by = wide * q * (1 + (0.045 * np.abs(np.sin(a * 8)) ** 0.7 if q > 1 else 0))
        p.append(np.stack([x + np.cos(a) * by, np.full(sides, y + h), z + np.sin(a) * by], -1))
    sheet(kit, p, np.broadcast_to(np.array([CRUST, BISCUIT, WAFER, BISCUIT])[:, None], (4, sides, 3)), CRUMB, out=UP, closed=True)
    t = np.linspace(0, TAU, 49)
    rope(kit, np.stack([x + np.cos(t) * wide * 0.965, np.full(49, y + 0.006), z + np.sin(t) * wide * 0.965], -1), 0.052, GOLD, 6, SHINY, caps=False, squash=0.8)
    # Velvet fondant: petals round a smooth middle.
    rows, sides = 10, 48
    a = np.linspace(0, TAU, sides, endpoint=False)
    p, tones = [], []
    for q in (0.965, 0.88, 0.78, 0.7, 0.64, 0.5, 0.0):
        petal = np.abs(np.sin(a * 8)) ** 0.6 * smooth(0.62, 0.72, q)
        ring = smooth(0.6, 0.66, q) * smooth(0.72, 0.66, q)
        high = 0.024 + 0.024 * petal * smooth(0.95, 0.85, q) - 0.012 * ring
        p.append(np.stack([x + np.cos(a) * wide * q, y + high, z + np.sin(a) * wide * q], -1))
        tones.append(mix(np.asarray(team[2]) * 0.8, team[0], np.clip(0.95 * petal + 0.12 * (q < 0.6), 0, 1)))
    sheet(kit, p, np.array(tones), ICING, out=UP, closed=True)
    ring = np.linspace(0, TAU, 33)
    rope(kit, np.stack([x + np.cos(ring) * wide * 0.64, np.full(33, y + 0.018), z + np.sin(ring) * wide * 0.64], -1), 0.03, PEARL, 5, caps=False)
    for k in range(16):
        b = k * TAU / 16
        ball(kit, (x + math.cos(b) * wide * 0.78, y + 0.03, z + math.sin(b) * wide * 0.78), (0.06, 0.02, 0.06), PEARL, SHINY, sides=6, rows=3)
    flat = np.stack([[1.0, 0, 0], [0, 0, -1.0], [0, 1.0, 0]], -1)
    crown(kit, (x, y + 0.017, z + 0.05), 1.62, GOLD, flat, 0.019, jewels=[CHERRY, PEARL, CHERRY], columns=16)


def finds(kit, side):
    """Things somebody forgot."""
    team = TEAM[side]
    if side == 0:
        # A golden spoon, stuck in the cake behind the wall.
        at, basis = np.array([22.55, HIGH - 0.5, -9.1]), turn(0.2, -0.22, 0.32)
        path = np.array([[0, h, 0.05 * math.sin(h * 2)] for h in np.linspace(0, 2.1, 9)])
        tube(kit, path @ basis.T + at, np.interp(np.linspace(0, 1, 9), [0, 0.6, 1], [0.09, 0.06, 0.09]), 8, squash=0.6)
        paint(kit, GOLD, SHINY)
        ball(kit, at + basis @ np.array([0, 2.55, 0]), (0.36, 0.52, 0.16), GOLD, SHINY, basis, 16, 9, lambda v: v * [1, 1, 1] - np.outer(np.where(v[:, 2] > 0, v[:, 2] * 1.5, 0), [0, 0, 1]))
    else:
        # Birthday candles, still burning.
        for k, (x, z, h) in enumerate(((22.3, -9.05, 1.5), (22.95, -9.1, 1.15), (23.55, -9.02, 1.35))):
            candy(kit, line((x, HIGH - 0.4, z), (x + 0.04 * (k - 1), HIGH + h, z), 0.3), 0.1, [(PINK, PEARL), (MINT, PEARL), (LEMON, PEARL)][k], 6, 2, 0.8, ICING)
            top = np.array([x + 0.04 * (k - 1), HIGH + h, z])
            tube(kit, [top, top + UP * 0.12], 0.018, 5)
            paint(kit, CHOC, CRUMB)
            turned(kit, top + UP * 0.1, [(0.001, 0), (0.075, 0.08), (0.06, 0.17), (0.001, 0.36)], rgb("ffd060"), 9, LIT)
    # Crumbs below the bite.
    r = rng(90 + side)
    for k in range(9):
        if side == 0:
            at = (20.25 + r.uniform(-0.7, 0.7), 0.03, M["FLOORS"][3][3] + r.uniform(0.35, 0.75))
        else:
            at = (WALL - r.uniform(0.35, 0.8), 0.03, 4.5 + r.uniform(-0.7, 0.7))
        s = r.uniform(0.04, 0.1)
        ball(kit, at, (s, s * 0.8, s), mix(SPONGE, CRUST, r.uniform()), CRUMB, turn(r.uniform(0, 6), 0.3), 6, 4)


def dig_out(kit):
    """Drops what is completely inside something solid: nobody will ever see it."""
    v, f, c, uv = kit.arrays()
    x, y, z = v.T
    e = 0.06
    lx0, lz0, lx1, lz1, _ = M["FLOORS"][3]
    hidden = (x > WALL + e) & (np.abs(z) < YARD - e) & (x < LONG - e) & (y < HIGH - e)
    hidden |= (x > lx0 + e) & (x < lx1 + 0.3) & (z > YARD - 0.3) & (z < lz1 - e) & (y < HIGH - e)
    for x0, z0, x1, z1, h0, h1 in M["SLOPES"][:2]:
        hidden |= (x > x0 - (x0 > 20) * 0.3) & (x < x1 + 0.3) & (z > z0 + (e if x0 < 20 else -0.3)) & (z < z1 - e) & (y < h0 + (h1 - h0) * (x - x0) / (x1 - x0) - 0.12)
    for at, radius, top in M["TOWERS"][:4]:
        hidden |= (np.hypot(x - at[0], z - at[2]) < radius - 0.35) & (y < (3.0 if top < 5 else top) - 0.1)
    front = (x < WALL + 0.5) | (z > YARD - 0.5)
    hidden |= (y < -0.03) & front & (z > -YARD - 0.2)
    # Not the hollows of the bites.
    hidden &= ~((x < WALL + 0.6) & (z > 3.6) & (z < 5.5) & (y > 0.5) & (y < 2.1))
    hidden &= ~((z > lz1 - 0.6) & (x > lx0 + 0.3) & (x < lx1 - 0.3) & (y > 0.5) & (y < 2.1))
    gone = hidden[f].all(1)
    f = f[~gone]
    used = np.unique(f)
    new = np.zeros(len(v), int)
    new[used] = np.arange(len(used))
    kit.v, kit.f, kit.c, kit.uv, kit.n = [v[used]], [new[f]], [c[used]], [uv[used]], len(used)
    return gone.sum()


def compact(kit):
    """Weld nearly coincident poles and keep all visible faces, including the candy glass."""
    v, f, c, uv = kit.arrays()
    edges = np.vstack([f[:, (0, 1)], f[:, (1, 2)], f[:, (2, 0)]])
    a, b = edges[np.linalg.norm(v[edges[:, 0]] - v[edges[:, 1]], axis=1) < 0.0015].T
    index = np.arange(len(v))
    while len(a) and np.any(index[a] != index[b]):
        np.minimum.at(index, a, index[b])
        np.minimum.at(index, b, index[a])
        index = index[index]
    f = index[f]
    f = f[np.linalg.norm(triangle_normals(v, f), axis=1) > 1e-7]
    used, remap = np.unique(f, return_inverse=True)
    kit.v, kit.f = [v[used]], [remap.reshape(f.shape)]
    kit.c, kit.uv, kit.n = [c[used]], [uv[used]], len(used)
    return kit


def castle(side):
    kit = Kit()
    yard(kit, side)
    parts = [("yard", sum(map(len, kit.f)))]

    def note(name):
        parts.append((name, sum(map(len, kit.f))))

    main_, slope = M["SLOPES"][0], M["SLOPES"][1]
    ramp(kit, side, main_, 5, {(GATE, 1.0), (-GATE, -1.0)})
    ramp(kit, side, slope, 8, {(slope[3], 1.0)})
    ramp(kit, side, ENTRY, 9, {(ENTRY[1], -1.0), (ENTRY[3], 1.0)})
    note("ramps")
    towers = M["TOWERS"]
    tall_tower(kit, side, *towers[0], 3, False, (0.0, 0.0) if side else (-0.32, 0.1))
    tall_tower(kit, side, *towers[1], 4, True, (0.3, 0.05) if side else (0.0, 0.0))
    note("tall")
    turret(kit, side, *towers[2], 6, CREAM)
    turret(kit, side, *towers[3], 7, PINK if side == 0 else mix(PINK, CREAM, 0.35))
    note("turrets")
    gate_post(kit, side, *towers[4])
    gate_post(kit, side, *towers[5])
    note("posts")
    throne(kit, side)
    note("throne")
    cushion(kit, side)
    note("cushion")
    finds(kit, side)
    note("finds")
    parts.append(("buried", parts[-1][1] - dig_out(kit)))
    say("castle", side, [(b[0], b[1] - a[1]) for a, b in zip([("", 0)] + parts, parts)])
    return kit


def flag(side):
    """The cloth only: the middle of its short side is at the origin, the tail lies along +x. Both sides are there."""
    kit = Kit()
    team = TEAM[side]
    long_, half = 1.7, 0.5
    x = np.linspace(0, long_, 15)
    t = np.linspace(-1, 1, 7)
    reach = half * (1 - 0.62 * (x / long_) ** 1.1)
    # A swallow tail: the middle ends earlier.
    p = np.array([[(xi * (1 - 0.2 * (1 - abs(q)) * (xi / long_) ** 3), q * h, 0) for xi, h in zip(x, reach)] for q in t])
    edge = np.abs(t) > 0.9
    c = np.array([[mix(team[0], team[2], 0.35 * float(edge[k])) for _ in x] for k in range(7)])
    for way in (1, -1):
        sheet(kit, p + [0, 0, 0.004 * way], c, ICING, out=(0, 0, way))
        for q in (-0.88, 0.88):
            stripe = np.array([[(xi * (1 - 0.2 * (1 - abs(q)) * (xi / long_) ** 3), (q + d) * h, 0.008 * way) for xi, h in zip(x, reach)] for d in (-0.06, 0.06)])
            sheet(kit, stripe, PEARL, ICING, out=(0, 0, way))
    crown(kit, (0.52, -0.02, 0), 0.62, PEARL, thick=0.012, stuff=ICING, columns=12, balls=False, both=True)
    return kit


def flagpole():
    kit = Kit()
    candy(kit, line((0, 0, 0), (0, 3.25, 0), 0.4), 0.055, [PEARL, GOLD], 4, 2, 0.8)
    ball(kit, (0, 3.32, 0), (0.12, 0.12, 0.12), GOLD, SHINY, sides=14, rows=9)
    swirl(kit, (0, -0.02, 0), (0.17, 0.16), PEARL, 6)
    return kit


def bunting(side):
    kit = Kit()
    team = TEAM[side]
    a, b, _, _, gate, _ = M["TOWERS"]
    lines = [((a[0][0] + 0.95, 6.35, a[0][2] + 0.25), (b[0][0] - 1.1, 6.75, b[0][2] + 0.3), 0.75, 20), ((a[0][0] + 0.1, 6.35, a[0][2] + 0.98), (gate[0][0], 5.3, gate[0][2] - 0.05), 0.35, 9)]
    for index, (p, q, sag, count) in enumerate(lines):
        p, q = np.array(p), np.array(q)
        t = np.linspace(0, 1, count * 2 + 1)
        path = p + (q - p) * t[:, None] - np.outer(4 * sag * t * (1 - t), UP)
        tube(kit, path, 0.025, 4)
        paint(kit, PEARL, ICING)
        r = rng(index + side)
        for k in range(count):
            u, v, w = path[2 * k], path[2 * k + 1], path[2 * k + 2]
            left, right = u + (w - u) * 0.12, u + (w - u) * 0.88
            tip = v - UP * 0.42
            across = np.cross(w - u, UP)
            across /= np.linalg.norm(across)
            tip = tip + across * r.uniform(-0.05, 0.05)
            c = [team[0], PEARL, PINK, team[1], PEARL][k % 5]
            for way in (1, -1):
                off = across * 0.008 * way
                mid = (left + right) / 2 + across * 0.02
                kit.add(np.array([left, mid, right, (left + tip) / 2, (right + tip) / 2, tip]) + off, [(0, 1, 3), (1, 4, 3), (1, 2, 4), (3, 4, 5)])
                paint(kit, c, ICING)
                f, vv = kit.f[-1] - (kit.n - 6), kit.v[-1]
                if triangle_normals(vv, f).sum(0) @ (across * way) < 0:
                    kit.f[-1] = kit.f[-1][:, ::-1]
    return kit


def mirror(kit):
    v, f, c, uv = kit.arrays()
    kit.v, kit.f, kit.c, kit.uv = [v * [-1, 1, 1]], [f[:, ::-1]], [c], [uv]
    return kit


def ground():
    """Only for shading and pictures: the meadow round the castle."""
    kit = Kit()
    p = [[(3.75, 0, -16.5), (16.75, 0, -16.5)], [(3.75, 0, 16.5), (16.75, 0, 16.5)]]
    sheet(kit, p, mix(MINT, PEARL, 0.35), ICING, out=UP)
    p = [[(16.75, 0, 8.75), (29.5, 0, 8.75)], [(16.75, 0, 16.5), (29.5, 0, 16.5)]]
    sheet(kit, p, mix(MINT, PEARL, 0.35), ICING, out=UP)
    return kit


SHOTS = {
    "whole": ((8, 17, 27), (20.5, 3.2, -0.5), 42),
    "turret": ((13.5, 7.5, 16), (17.6, 3.2, 8), 50),
    "far": ((18.5, 2 + 25 * 0.515, 1.5 + 25 * 0.857), (18.5, 2, 1.5), 45),
    "play": ((21, 3 + 16 * 0.515, 1.0 + 16 * 0.857), (21, 3, 1.0), 38),
    "near": ((20, 9.5, 13), (22.5, 3.4, 2.6), 50),
    "ramp": ((9.5, 8.5, 15.5), (15.5, 1.8, 2), 42),
    "side": ((21.5, 7.5, 24), (22.5, 1.6, 9), 45),
    "throne": ((22, 6.2, 1.6), (26.3, 3.9, -4.4), 50),
    "towers": ((21, 9.5, 8), (23.2, 6.0, -8), 42),
    "cushion": ((23.6, 8.4, 9.5), (23.6, 3, 3.8), 50),
    "west": ((9, 4.5, 11.5), (16.75, 2.0, 5), 45),
}


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    made = {}
    folder, *names = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else [None]
    # "try" builds only the castles in the pictures and writes no file: for quick looks.
    quick = "try" in names
    names = [n for n in names if n != "try"]
    for side in (0, 1):
        if quick and not any(n.endswith(str(side)) for n in names):
            continue
        kit = castle(side)
        shade([kit], [kit, ground()], 8, 1.3)
        # A broken wall must not leave a dark footprint across the newly open route.
        sections = battlements(side)
        shade(sections, [kit, *sections, ground()], 8, 1.3)
        for index, wall in enumerate(sections):
            compact(wall)
            made["battlement%d_%d" % (side, index)] = mirror(wall) if side == 0 else wall
        made["morsel%d" % side] = morsel(side)
        # Nobody likes a dirty floor: under the cushion and at the walls it stays light enough.
        v, uv = kit.v[0], kit.uv[0]
        floor = np.abs(v[:, 1] - HIGH - 0.006) < 0.016
        uv[floor, 0] = np.maximum(uv[floor, 0], 0.72)
        # The tall flutes have very few rows. Keep the shade from a window or cornice
        # local, rather than interpolating black all the way down to the next row.
        for (x, _, z), radius, top in M["TOWERS"][:2]:
            d = np.hypot(v[:, 0] - x, v[:, 2] - z)
            flutes = (v[:, 1] > HIGH) & (v[:, 1] <= top) & (d > radius - 0.28) & (d < radius + 0.015)
            uv[flutes, 0] = np.maximum(uv[flutes, 0], 0.52)
        compact(kit)
        hang = bunting(side)
        made["castle%d" % side] = mirror(kit) if side == 0 else kit
        made["bunting%d" % side] = mirror(hang) if side == 0 else hang
        say("shaded", side)
    for side in (0, 1):
        made["flag%d" % side] = flag(side)
    made["flagpole"] = flagpole()
    made["wafer_chip"] = wafer_chip()
    if quick:
        bpy.ops.wm.read_factory_settings(use_empty=True)
        objects = [to_object(key, kit, 80, False) for key, kit in made.items()]
        say("triangles", {o.name: len(o.data.polygons) for o in objects})
    else:
        objects = save("castles", made, 80)
    if folder is None:
        return
    for name, kit in (("ground1", ground()), ("ground0", mirror(ground()))):
        objects.append(to_object(name, kit, 60, False))
    by = {o.name: o for o in objects}
    for key in ("morsel0", "morsel1", "wafer_chip"):
        if key in by:
            by[key].hide_render = True
    for key in ("flag0", "flag1", "flagpole"):
        by[key].location = (12 if key != "flag0" else 9.5, 4, 2.6 if key != "flagpole" else 0)
    for name in names or ["play1", "play0"]:
        at, look, lens = SHOTS[name[:-1]]
        way = 1 if name[-1] == "1" else -1
        picture(os.path.join(folder, name + ".png"), objects, (at[0] * way, *at[1:]), (look[0] * way, *look[1:]), lens)


if __name__ == "__main__":
    main()
