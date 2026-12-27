"""Models the playing field of Crumblecake Castles: meadows, cut cake edges, the three ways across, things to hide
behind, the jelly trampoline and small sweets to scatter. The numbers come from modes/castle/castle_map.gd.
Run: blender -b --factory-startup -P godot/art/castle/build_field.py [-- <folder for pictures> [view,view]]
Writes modes/castle/meshes/field.glb."""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from sweets import *  # noqa: F403



def numbers():
    """castle_map() for the lists that use FORD_Z.x and the like."""
    out = castle_map()
    text = open(os.path.join(GAME, "modes", "castle", "castle_map.gd"), encoding="utf8").read().replace("\r", "")
    for name in ("SLOPES", "CROSSINGS"):
        body = re.search(r"^const %s := (\[.*?^\])" % name, text, re.S | re.M).group(1)
        out[name] = eval(re.sub(r"_Z\.([xy])", lambda m: "_Z[%d]" % "xy".index(m[1]), body), {}, dict(out))
    return out


M = numbers()
BANK, DEEP, WALL, LONG, YARD = M["BANK"], M["DEEP"], M["WALL"], M["LONG"], M["YARD"]
FORD, FORD_Z, TUNNEL_Z = M["FORD"], M["FORD_Z"], M["TUNNEL_Z"]
RIVER = -1.75
WHITE = rgb("fff9ec")
WHITECHOC, WHITECHOC_DARK = rgb("ffeccb"), rgb("e9c796")
MALLOW, MALLOW_PINK = rgb("fff6f2"), rgb("ffc3d2")
JAM, RASP = rgb("c81f45"), rgb("ee2b56")
LIME, GRAPE = rgb("8fd64a"), rgb("a36be0")
GRASS = [rgb("7fe0c2"), rgb("a6e58c")]
LIP = [rgb("a9f3dc"), rgb("cbf5a8")]
CANDIES = [ROSE, LEMON, rgb("5b9bff"), rgb("ff9a3c"), LIME, GRAPE]
FLAT = 0.35


def parts(what, kit, before={}):
    """How many triangles were added to this kit since the last question."""
    count = sum(len(f) for f in kit.f)
    say(what, count - before.get(id(kit), 0))
    before[id(kit)] = count


def mix(a, b, t):
    t = np.asarray(t, float)[..., None]
    return np.asarray(a) * (1 - t) + np.asarray(b) * t


def tone(kit, work):
    """Repaints what was added last: work(points, colours) gives new colours."""
    kit.c[-1][:] = work(kit.v[-1], kit.c[-1])


def grain(kit, dark, scale=3.0, by=0.5, salt=0):
    """Patches of a second colour, so that nothing is one flat tone."""
    tone(kit, lambda v, c: mix(c, dark, np.clip(0.5 + 0.9 * fbm(v, scale, 3, salt), 0, 1) * by))


def sheet(kit, points, colour, stuff=ICING, flip=False, loop=False):
    """points: (rows, columns, 3). A smooth skin over them."""
    points = np.asarray(points, float)
    rows, cols = points.shape[:2]
    i, j = np.meshgrid(np.arange(rows - 1), np.arange(cols if loop else cols - 1), indexing="ij")
    j2 = (j + 1) % cols
    a, b, c, d = i * cols + j, i * cols + j2, (i + 1) * cols + j2, (i + 1) * cols + j
    f = np.concatenate([np.stack([a, b, c], -1).reshape(-1, 3), np.stack([a, c, d], -1).reshape(-1, 3)])
    kit.add(points.reshape(-1, 3), f[:, ::-1] if flip else f)
    colour = np.asarray(colour, float)
    paint(kit, colour.reshape(-1, 3) if colour.ndim == 3 else colour, stuff)


def candy(kit, path, radius, colours, bands=6, per=2, twist=5.0, stuff=SHINY):
    """A stick with stripes winding round it, the borders between the colours are sharp."""
    path = np.asarray(path, float)
    far = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(path, axis=0), axis=1))])
    ahead = np.gradient(path, axis=0)
    ahead /= np.linalg.norm(ahead, axis=1, keepdims=True)
    side = np.cross(ahead[0], [0.02, 0.1, 1.0] if abs(ahead[0][2]) < 0.9 else [0.02, 1.0, 0.1])
    rings = []
    for k in range(len(path)):
        side = side - ahead[k] * (side @ ahead[k])
        side /= np.linalg.norm(side)
        rings.append((side, np.cross(ahead[k], side)))
    radius = np.broadcast_to(np.asarray(radius, float), (len(path),))
    for b in range(bands):
        angle = np.linspace(b, b + 1, per + 1) / bands * TAU
        skin = [path[k] + radius[k] * (np.outer(np.cos(angle + far[k] * twist), rings[k][0]) + np.outer(np.sin(angle + far[k] * twist), rings[k][1])) for k in range(len(path))]
        sheet(kit, skin, colours[b % len(colours)], stuff)


def gum(kit, at, size, colour, sides=10):
    """A sugared gumdrop: (radius, height)."""
    r, h = size
    turned(kit, at, [(r * 0.86, 0), (r, h * 0.12), (r * 0.9, h * 0.45), (r * 0.68, h * 0.78), (r * 0.36, h * 0.96), (0.001, h)], colour, sides, 0.45)
    tone(kit, lambda v, c: mix(c, WHITE, 0.10 + 0.26 * np.clip((v[:, 1] - at[1]) / h, 0, 1) ** 2))


def bar(kit, at, size, cells, colour, groove, basis=np.eye(3), deep=0.035, stuff=SHINY, bevel=0.05, pad=0.03, seed=1, sides=None, dome=0.0):
    """A slab with raised squares on top, like a bar of chocolate or a wafer. `at` is the middle of its top."""
    half = np.asarray(size, float) / 2
    nx, nz = cells
    r = rng(seed)
    part = Kit()
    sides = groove if sides is None else sides
    # The body, a rounded frame down from the grooves.
    ring = lambda inset, y: [(x * (half[0] - inset), y, z * (half[2] - inset)) for x, z in ((-1, -1), (-0.0, -1), (1, -1), (1, 0), (1, 1), (0, 1), (-1, 1), (-1, 0))]
    low = -size[1]
    rows = [ring(bevel, -deep), ring(bevel * 0.3, -deep - bevel * 0.4), ring(0, -deep - bevel), ring(0, low + bevel), ring(bevel, low)]
    sheet(part, rows, sides, stuff, flip=False, loop=True)
    for y, turn_ in ((-deep, 1), (low, -1)):
        q = [(-half[0] + bevel, y, -half[2] + bevel), (half[0] - bevel, y, -half[2] + bevel), (half[0] - bevel, y, half[2] - bevel), (-half[0] + bevel, y, half[2] - bevel)]
        part.add(q, [(0, 2, 1), (0, 3, 2)] if turn_ > 0 else [(0, 1, 2), (0, 2, 3)])
        paint(part, groove, stuff)
    gap = 0.014
    wx, wz = (2 * half[0] - 0.03) / nx, (2 * half[2] - 0.03) / nz
    for i in range(nx):
        for k in range(nz):
            cx, cz = -half[0] + 0.015 + wx * (i + 0.5), -half[2] + 0.015 + wz * (k + 0.5)
            corner = ((-1, -1), (1, -1), (1, 1), (-1, 1))
            v = [(cx + a * (wx / 2 - gap), -deep, cz + b * (wz / 2 - gap)) for a, b in corner]
            v += [(cx + a * (wx / 2 - gap - pad * 0.4), -deep * 0.25, cz + b * (wz / 2 - gap - pad * 0.4)) for a, b in corner]
            v += [(cx + a * (wx / 2 - gap - pad * 1.3), 0.0, cz + b * (wz / 2 - gap - pad * 1.3)) for a, b in corner]
            f = [(8, 10, 9), (8, 11, 10)]
            for lo, hi in ((0, 4), (4, 8)):
                for e in range(4):
                    g = (e + 1) % 4
                    f += [(lo + e, hi + g, lo + g), (lo + e, hi + e, hi + g)]
            part.add(v, f)
            shade_ = r.uniform(0.0, 0.22)
            paint(part, mix(colour, groove, shade_), stuff)
            part.c[-1][:4] = groove
    kit.merge(part, basis, at)


# ---- Meadows ----------------------------------------------------------------------------------------------------
def way_near(p, line):
    """How far each point (x, z) is from a bent line."""
    best = np.full(len(p), 99.0)
    for a, b in zip(line[:-1], line[1:]):
        a, b = np.array(a, float), np.array(b, float)
        t = np.clip(((p - a) @ (b - a)) / ((b - a) @ (b - a)), 0, 1)
        best = np.minimum(best, np.linalg.norm(p - a - t[:, None] * (b - a), axis=1))
    return best


def crossing(z):
    """1 where a way across joins the bank."""
    return ((np.abs(z) < 2.32) | ((z > FORD_Z[0] - 0.02) & (z < FORD_Z[1] + 0.02)) | ((z > TUNNEL_Z[0] - 0.02) & (z < TUNNEL_Z[1] + 0.02))).astype(float)


PATHS = [([(3.6, 0), (7, 0.15), (10.4, 0)], 1.45), ([(3.6, -12.1), (5.4, -11.9), (7.0, -10.4), (8.2, -9.4)], 0.95), ([(8.2, -9.4), (7.9, -6.0), (8.6, -2.6), (9.2, 0)], 0.55),
         ([(3.6, 11.5), (8.0, 11.6), (12.6, 12.4), (18.6, 12.9), (24.0, 13.1), (27.0, 12.4), (28.2, 10.4)], 0.95), ([(9.0, 0), (9.2, 4.5), (9.0, 8.4), (8.4, 11.5)], 0.5)]


def meadow(side):
    kit = Kit()
    way = -1 if side == 0 else 1

    def line(a, b, first, last, step=0.47):
        near = [0, 0.09, 0.2, FLAT]
        start = [a + n for n in near] if first else [a]
        end = [b - n for n in near[::-1]] if last else [b]
        middle = np.linspace(start[-1], end[0], int(round((end[0] - start[-1]) / step)) + 1)
        return np.array(start[:-1] + list(middle) + end[1:])

    # Both pieces share the z lines of the front strip, so they meet without a crack.
    front = line(YARD, DEEP, False, True)
    zs = np.concatenate([line(-DEEP, YARD, True, False)[:-1], front])
    for xs, zz in ((line(BANK, WALL, True, False), zs), (line(WALL, LONG, False, True), front)):
        gx, gz = np.meshgrid(xs, zz, indexing="ij")
        r = rng(5)
        inner = np.zeros(gx.shape)
        inner[5:-5, 5:-5] = 1
        gx = gx + r.uniform(-0.11, 0.11, gx.shape) * inner
        gz = gz + r.uniform(-0.11, 0.11, gz.shape) * inner
        edge = np.minimum(np.minimum(gz + DEEP, DEEP - gz), LONG - gx)
        river = np.where(crossing(gz) > 0, 9.0, gx - BANK)
        edge = np.minimum(edge, river)
        y = -0.045 * np.clip(1 - edge / FLAT, 0, 1) ** 2
        p = np.stack([gx, gz], -1).reshape(-1, 2)
        q = np.stack([gx, 0 * gx, gz], -1).reshape(-1, 3)
        base = mix(GRASS[side], LIP[side], np.clip(0.45 + 0.7 * fbm(q, 0.33, 3, 4), 0, 1) * 0.75)
        base = mix(base, rgb("5fc39d") if side == 0 else rgb("7cc86a"), np.clip(fbm(q, 0.8, 2, 9), 0, 1) * 0.65)
        crumbs = np.zeros(len(p))
        for path, wide in PATHS:
            away = way_near(p, path) + 0.55 * fbm(q, 0.9, 3, 7)
            crumbs = np.maximum(crumbs, 1 - smooth(wide * 0.55, wide * 1.25, away))
        biscuit = mix(rgb("f3c681"), rgb("d0934f"), np.clip(0.5 + fbm(q, 1.7, 2, 3), 0, 1) * 0.8)
        colour = mix(base, biscuit, crumbs * 0.92)
        points = np.stack([gx * way, y, gz], -1)
        sheet(kit, points, colour.reshape(gx.shape + (3,)), ICING, flip=way < 0)
        # Biscuit is matt and porous, icing is not.
        kit.uv[-1][:, 1] = 0.3 * crumbs
    return kit


# ---- The cut edge ------------------------------------------------------------------------------------------------
# From the top down: (depth where it starts, colour, stuff, how far it swells out)
LAYERS = [(-0.05, SPONGE, CRUMB, 0.0), (-0.95, CREAM, ICING, 0.09), (-1.17, rgb("ffb3c4"), CRUMB, -0.02), (-1.92, JAM, SHINY, 0.10), (-2.12, SPONGE, CRUMB, 0.0),
          (-2.95, CREAM, ICING, 0.09), (-3.22, MILK, CRUMB, -0.02), (-4.05, CHOC_DEEP, SHINY, 0.08), (-4.3, SPONGE, CRUMB, 0.0), (-5.2, CREAM, ICING, 0.12), (-6.0, None, 0, 0)]


def edge(kit, a, b, out, side, fine=True, bites=(), seed=1, opened=False, depth=-6.0, lip=True):
    """One side of the land from a to b, (x, z) each. bites: (metres along, height, radius)."""
    a, b, out = np.asarray(a, float), np.asarray(b, float), np.asarray(out, float)
    length = np.linalg.norm(b - a)
    along = (b - a) / length
    step = 0.8 if fine else 2.6
    s = list(np.linspace(0, length, max(2, int(length / step)) + 1))
    plain = np.array(s)
    r = rng(seed)
    flip = np.cross([along[0], 0, along[1]], [0, -1, 0]) @ np.array([out[0], 0, out[1]]) < 0
    for (top, colour, stuff, swell), (bottom, _, _, _) in zip(LAYERS[:-1], LAYERS[1:]):
        if top <= depth:
            break
        bitten = any(at_y + radius > bottom and at_y - radius < top for _, at_y, radius in bites)
        # Only the layers that were bitten need columns close together.
        s = list(plain)
        for at, at_y, radius in bites:
            if at_y + radius > bottom - 0.05 and at_y - radius < top + 0.05:
                s = [q for q in s if abs(q - at) > radius * 1.15] + list(np.linspace(at - radius * 1.15, at + radius * 1.15, 21))
        s = np.array(sorted(s))
        rows = max(3, int((top - bottom) / 0.17) + 1) if bitten else (4 if fine and stuff != CRUMB else 3)
        t = np.linspace(0, 1, rows)
        y = np.repeat((top + (bottom - top) * t)[:, None], len(s), 1)
        wave = np.stack([a[0] + along[0] * s, 0 * s, a[1] + along[1] * s], -1)
        # The layers of a real cake never lie quite level.
        y = y + 0.05 * noise(wave, 0.45, int(-top * 7))[None] * (0 if top > -0.1 else 1) * (1 - t[:, None]) + 0.05 * noise(wave, 0.45, int(-bottom * 7))[None] * t[:, None]
        push = swell * np.sin(np.pi * (0.12 + 0.76 * t))[:, None] * (1 + 0.45 * noise(wave, 1.3, 5))[None] + 0.012
        p = np.stack([wave[None, :, 0] + 0 * y, y, wave[None, :, 2] + 0 * y], -1)
        if stuff == CRUMB:
            push = push + 0.045 * noise(p, 2.3, 8) + 0.03 * noise(p, 5.0, 9)
        colours = np.broadcast_to(np.asarray(colour), y.shape + (3,)).copy()
        if stuff == CRUMB:
            dark = CRUST if colour is SPONGE else np.asarray(colour) * 0.72
            colours = mix(colours, dark, np.clip(0.42 + 0.9 * fbm(p, 1.9, 3, 2), 0, 1) * 0.65)
            colours = mix(colours, dark, (np.abs(t - 0.5) * 2)[:, None] ** 4 * 0.55 * np.ones_like(y))
        for at, at_y, radius in bites:
            # Tooth marks: the hole is a ring of small scoops.
            dx, dy = (s[None] - at), (y - at_y)
            angle = np.arctan2(dy, dx)
            far = np.sqrt(dx**2 + dy**2) / (radius * (0.86 + 0.18 * np.abs(np.sin(angle * 3.5 + 0.4))))
            hole = np.clip((1 - far) * 3.2, 0, 1)
            push = push * (1 - hole) - radius * 0.72 * (0.75 * hole + 0.25 * np.sqrt(np.clip(1 - far**2, 0, 1))) + 0.05 * hole * np.abs(np.sin(dx * 9 / radius))
            colours = mix(colours, mix(colours, WHITE, 0.45 if stuff == CRUMB else 0.0), hole)
            colours = colours * (1 - 0.45 * np.clip(1 - np.abs(far - 0.88) / 0.14, 0, 1) - 0.16 * hole * (np.sin(dx * 18 / radius) > 0.3))[..., None]
        p[..., 0] += out[0] * push
        p[..., 2] += out[1] * push
        sheet(kit, p, colours, stuff, flip=flip)
    if lip:
        icing_lip(kit, a, b, out, side, fine, bites, seed, opened)
    if not fine:
        return
    # Berries and crumbs pressed into the cream.
    for level, count in ((-1.05, 0.16), (-3.08, 0.09)):
        if level < depth:
            continue
        for _ in range(int(length * count)):
            at = r.uniform(0.4, length - 0.4)
            if any(abs(at - q) < radius + 0.3 for q, _, radius in bites):
                continue
            p = a + along * at + out * 0.10
            ball(kit, (p[0], level + r.uniform(-0.03, 0.03), p[1]), np.full(3, r.uniform(0.12, 0.17)), [CHERRY, rgb("3b4fb0"), ROSE][int(r.integers(3))], SHINY, sides=7, rows=5)


def tongues(length, r, base, wide, deep, gap, skip=()):
    """Columns along an edge and how far the icing runs down there. The columns sit closer where a drop curves,
    so few of them make round drops."""
    s, low = [0.0], [base]
    at = r.uniform(0.02, gap[1])
    while True:
        w = r.uniform(*wide)
        if at + 2 * w > length:
            break
        drop = deep[min(int(r.uniform(0, 1) ** 1.7 * len(deep)), len(deep) - 1)] * r.uniform(0.85, 1.15) * (w / wide[1]) ** 0.4
        if any(abs(at + w - q) < radius * 1.1 for q, _, radius in skip):
            drop = 0.04
        turn_ = np.linspace(-math.pi / 2, math.pi / 2, 7 if drop > 0.3 or w > 0.3 else 5)
        s += list(at + w + w * np.sin(turn_))
        low += list(base + drop * np.cos(turn_) ** 0.85)
        at += 2 * w + r.uniform(*gap)
        s.append(at - 0.5 * r.uniform(*gap))
        low.append(base * 0.9)
    s.append(length)
    low.append(base)
    order = np.argsort(s)
    return np.array(s)[order], np.array(low)[order]


def pour(kit, a, b, top, out, s, low, rows, colour, stuff=ICING, soft_ends=False):
    """A skin of icing over an edge. rows: (push outward, share of the drop, lift)."""
    along = (b - a) / np.linalg.norm(b - a)
    body = np.sqrt(np.clip((np.minimum(s - s[0], s[-1] - s) + 0.01) / 0.16, 0, 1)) if soft_ends else np.ones(len(s))
    flip = np.cross([along[0], 0, along[1]], [0, -1, 0]) @ np.array([out[0], 0, out[1]]) < 0
    skin = []
    for push, share, lift in rows:
        wide = push * (body if push > 0 else 1) * (1 + 0.3 * np.clip(low - 0.3, 0, 1) * (share > 0.6))
        p = a[None] + along[None] * s[:, None] + out[None] * wide[:, None]
        skin.append(np.stack([p[:, 0], top + lift - low * share * (0.4 + 0.6 * body), p[:, 1]], -1))
    skin = np.array(skin)
    sheet(kit, skin, colour(skin) if callable(colour) else colour, stuff, flip=flip)


def icing_lip(kit, a, b, out, side, fine, bites, seed, opened):
    """The fat rim of icing with drips. Stays below y = 0.02 and leaves the ways across open."""
    length = np.linalg.norm(b - a)
    along = (b - a) / length
    rows = [(-0.05, 0.0, -0.05), (0.03, 0.0, 0.006), (0.10, 0.0, 0.01), (0.16, 0.12, 0.0), (0.205, 0.84, 0), (0.12, 1.0, 0), (0.0, 0.97, 0)]
    if fine:
        s, low = tongues(length, rng(seed + 50), 0.17, (0.17, 0.41), (0.14, 0.26, 0.45, 0.9), (0.05, 0.3), bites)
    else:
        s = np.linspace(0, length, int(length / 0.8) + 1)
        low = 0.25 + 0.1 * noise(np.stack([s, 0 * s, 0 * s], -1), 0.9, 3)
        rows = [rows[k] for k in (0, 2, 3, 5)]

    def colour(skin):
        c = mix(np.asarray(LIP[side]), WHITE, np.clip(0.12 + 0.25 * noise(skin, 0.8, 3), 0, 1))
        return mix(c, GRASS[side], np.linspace(0, 0.7, len(rows))[:, None] * np.ones(skin.shape[1]))

    keep = crossing(a[1] + along[1] * s) < 0.5 if opened else np.ones(len(s), bool)
    for run in np.split(np.arange(len(s)), np.nonzero(np.diff(keep.astype(int)))[0] + 1):
        if keep[run[0]] and len(run) > 2:
            pour(kit, a, b, 0.0, out, s[run], low[run], rows, colour, soft_ends=opened)


def banks():
    kit = Kit()
    for side, way in enumerate((-1, 1)):
        x = lambda v: v * way
        south = [(4.6, -1.5, 0.75), (17.8, -2.25, 0.95)] if side else [(9.4, -1.6, 0.9), (21.3, -1.3, 0.6)]
        edge(kit, (x(BANK), DEEP), (x(LONG), DEEP), (0, 1), side, True, south, 3 + side)
        edge(kit, (x(BANK), -DEEP), (x(BANK), DEEP), (-way, 0), side, True, [(10.3, -0.85, 0.5) if side else (23.3, -0.9, 0.55)], 7 + side, True, -2.9)
        edge(kit, (x(LONG), -DEEP), (x(LONG), DEEP), (way, 0), side, False, (), 11 + side)
        edge(kit, (x(BANK), -DEEP), (x(LONG), -DEEP), (0, -1), side, False, (), 15 + side)
        # Round pillars of cream hide the corners at the front.
        for cx, out in ((BANK, -1), (LONG, 1)):
            path = [(x(cx + out * 0.02), y, DEEP + 0.02) for y in np.linspace(-0.1, -6, 9)]
            rope(kit, path, [0.16 + 0.03 * math.sin(k * 2.4) for k in range(9)], CREAM, 9)
            path = [(x(cx), y, DEEP) for y in (-0.03, -0.12, -0.3, -0.62, -0.78)]
            rope(kit, path, [0.13, 0.2, 0.2, 0.18, 0.09], LIP[side], 10)
    parts("edges", kit)
    # Crumbs that fell out of the bites and got stuck in the cream below.
    r = rng(12)
    for side, way, at, y, radius in ((1, 1, BANK + 4.6, -1.5, 0.75), (1, 1, BANK + 17.8, -2.25, 0.95), (0, -1, BANK + 9.4, -1.6, 0.9), (0, -1, BANK + 21.3, -1.3, 0.6)):
        for _ in range(7):
            size = r.uniform(0.05, 0.12)
            ball(kit, (way * (at + r.uniform(-0.8, 0.8) * radius), y - radius * r.uniform(0.75, 1.15), DEEP + r.uniform(-0.02, 0.1)), size * r.uniform(0.8, 1.3, 3), SPONGE, CRUMB, turn(r.uniform(0, 3), r.uniform(0, 1)), 8, 5, lambda v: v * (1 + 0.25 * noise(v + at, 9, 2))[:, None])
            grain(kit, CRUST, 6.0, 0.6)
    mouse(kit, (-BANK - 9.4, -2.08, DEEP - 0.12))
    fork(kit, (BANK + 18.0, -2.2, DEEP - 0.35))
    return kit


def mouse(kit, at):
    """A sugar mouse who ate the hole it lives in."""
    part = Kit()
    pink = rgb("ffb0c6")
    ball(part, (0, 0.2, -0.06), (0.21, 0.2, 0.3), pink, ICING, sides=14, rows=9)
    ball(part, (0, 0.27, 0.17), (0.155, 0.145, 0.19), pink, ICING, sides=14, rows=8)
    ball(part, (0, 0.25, 0.36), (0.032,) * 3, ROSE, SHINY, sides=8, rows=5)
    for way in (-1, 1):
        ball(part, (way * 0.13, 0.42, 0.10), (0.095, 0.105, 0.03), pink, ICING, sides=12, rows=6)
        ball(part, (way * 0.13, 0.42, 0.125), (0.06, 0.07, 0.02), ROSE, ICING, sides=10, rows=5)
        ball(part, (way * 0.075, 0.325, 0.30), (0.028,) * 3, CHOC_DEEP, SHINY, sides=8, rows=6)
        ball(part, (way * 0.068, 0.337, 0.324), (0.009,) * 3, WHITE, LIT, sides=5, rows=4)
        ball(part, (way * 0.07, 0.14, 0.27), (0.045, 0.035, 0.05), pink, ICING, sides=8, rows=5)
    pillow(part, (0, 0.15, 0.32), (0.12, 0.10, 0.09), SPONGE, 0.4, 0.3, bevel=0.03, step=0.3, stuff=CRUMB)
    path = [(0.16, 0.05, -0.1), (0.3, 0.03, 0.05), (0.38, 0.0, 0.18), (0.42, -0.12, 0.26), (0.38, -0.27, 0.27), (0.44, -0.4, 0.27)]
    rope(part, path, [0.03, 0.028, 0.026, 0.024, 0.02, 0.012], CHERRY, 6, SHINY)
    kit.merge(part, turn(0.25) * 1.25, at)


def fork(kit, at):
    """Somebody has already begun."""
    part = Kit()
    z = np.array([0.0, 0.25, 0.42, 0.55, 0.7, 1.2, 1.6, 1.8, 1.88])
    wide = np.array([0.23, 0.24, 0.21, 0.11, 0.055, 0.05, 0.09, 0.085, 0.02])
    path = np.stack([0 * z, 0.10 * np.sin(z * 2.2), z], -1)
    ring = np.linspace(0, TAU, 10, endpoint=False)
    skin = path[:, None] + np.stack([np.outer(wide, np.cos(ring)), np.outer(np.minimum(wide, 0.045), np.sin(ring)), np.zeros((9, 10))], -1)
    sheet(part, skin, GOLD, SHINY, loop=True)
    for k in range(4):
        x = (k - 1.5) * 0.135
        rope(part, [(x, 0.0, 0.05), (x, -0.02, -0.2), (x, 0.0, -0.45)], [0.04, 0.034, 0.02], GOLD, 6, SHINY)
    kit.merge(part, turn(0.5, 0.42, 0.25), at)


# ---- Edging ------------------------------------------------------------------------------------------------------
def meringue(kit, at, size, colour, r):
    rows = [(0.9, 0.0), (1.05, 0.14), (0.97, 0.36), (0.74, 0.52), (0.66, 0.66), (0.33, 0.88), (0.001, 1.0)]
    lean = r.uniform(-0.05, 0.05, 2)

    def ridges(v, angle, row):
        high = v[:, 1] / size[1]
        by = 1 + 0.13 * np.cos(4 * (angle + 1.5 * high)) * np.clip(1.2 - high, 0, 1)
        out = v.copy()
        out[:, 0] = v[:, 0] * by + lean[0] * high**2
        out[:, 2] = v[:, 2] * by + lean[1] * high**2
        return out

    turned(kit, at, [(a * size[0], h * size[1]) for a, h in rows], colour, 12, ICING, turn(r.uniform(0, 6)), ridges)
    tone(kit, lambda v, c: mix(c, rgb("e9b98a"), 0.55 * np.clip((v[:, 1] - at[1]) / size[1] - 0.72, 0, 1) / 0.28))


def rim():
    kit = Kit()
    r = rng(31)
    for side, way in enumerate((-1, 1)):
        lines = [((BANK + 0.5, -DEEP - 0.1), (LONG - 0.2, -DEEP - 0.1)), ((LONG + 0.1, -DEEP + 0.1), (LONG + 0.1, -YARD - 1.0)), ((LONG + 0.1, YARD + 1.0), (LONG + 0.1, DEEP - 0.3))]
        for a, b in lines:
            a, b = np.array(a), np.array(b)
            count = int(round(np.linalg.norm(b - a) / 1.45))
            for k in range(count + 1):
                p = a + (b - a) * k / count
                meringue(kit, (p[0] * way, -0.06, p[1]), (r.uniform(0.40, 0.48), r.uniform(0.44, 0.55)), mix(WHITE, TEAM[side][1], 0.0 if k % 2 else 0.5), r)
                if k < count:
                    q = a + (b - a) * (k + 0.5) / count
                    gum(kit, (q[0] * way, -0.05, q[1]), (0.21, r.uniform(0.30, 0.36)), CANDIES[(k + side * 2) % 6], 6)
    return kit


# ---- The bridge --------------------------------------------------------------------------------------------------
def bridge():
    kit = Kit()
    x0, z0, x1, z1, _ = M["CROSSINGS"][0]
    r = rng(8)
    count, gap = 12, 0.02
    wide = (x1 - x0 - gap * (count + 1)) / count
    for k in range(count):
        x = x0 + gap + wide / 2 + k * (wide + gap)
        long = z1 - z0 - r.uniform(0.0, 0.03)
        dark = k % 3 == 1
        colour, groove = (MILK, CHOC) if dark else (mix(WAFER, WAFER_DARK, r.uniform(0, 0.3)), WAFER_DARK)
        first = len(kit.v)
        bar(kit, (x, 0, 0), (wide, 0.19, long), (2, 8), colour, groove, deep=0.03, stuff=SHINY if dark else CRUMB, bevel=0.045, pad=0.035, seed=k)
        # Both ends were dipped in chocolate.
        for i in range(first, len(kit.v)):
            v = kit.v[i]
            dip = np.abs(v[:, 2]) > (1.12 if k % 4 == 2 else 1.68)
            if not dark:
                kit.c[i][dip] = mix(CHOC, MILK, 0.25 + 0.4 * (v[dip, 1] > -0.01))
                kit.uv[i][dip, 1] = SHINY
    for z in (1.55,):
        path = [(x, -0.41, z) for x in np.linspace(x0 - 0.1, x1 + 0.1, 15)]
        candy(kit, path, 0.225, [WAFER, CHOC], 6, 2, 3.2, CRUMB)
    for z in (-1.95, 1.95):
        for lift, thick in ((0.0, 0.2), (-0.36, 0.11)) if z > 0 else ((0.0, 0.2),):
            path = [(x, -2.6 + (2.02 + lift) * math.sqrt(max(0.0, 1 - (x / 3.75) ** 2)), z) for x in np.sin(np.linspace(-math.pi / 2, math.pi / 2, 15)) * 3.72]
            rope(kit, path, thick, CHOC, 9, SHINY)
            grain(kit, MILK, 1.2, 0.7)
        for x in (-2.6, -1.3, 1.3, 2.6) if z > 0 else ():
            top = -2.6 + 2.02 * math.sqrt(1 - (x / 3.75) ** 2)
            rope(kit, [(x, top, z), (x, -0.3, z)], 0.1, MILK, 8, SHINY)
    # A garland of cream along the side everybody sees, with a cherry at every knot.
    knots = np.linspace(x0 + 0.12, x1 - 0.12, 7)
    for a, b in zip(knots[:-1], knots[1:]):
        t = np.linspace(0, 1, 9)
        path = np.stack([a + (b - a) * t, -0.24 - 0.34 * (1 - (2 * t - 1) ** 2), np.full(9, z1 + 0.06)], -1)
        candy(kit, path, 0.07 + 0.035 * np.sin(np.pi * t), [CREAM, mix(CREAM, PINK, 0.65)], 4, 2, 5.0, ICING)
    for i, x in enumerate(knots):
        dollop(kit, (x, -0.24, z1 + 0.02), (0.15, 0.17), CREAM, 6, 4, basis=turn(0, math.pi / 2))
        ball(kit, (x, -0.24, z1 + 0.19), (0.085,) * 3, CHERRY, SHINY, sides=8, rows=5)
    # Hand rail of candy canes, only at the back.
    z = z0 - 0.1
    for x in (-3.2, -1.6, 0.0, 1.6, 3.2):
        path = [(x, -0.3, z), (x, 0.0, z), (x, 0.24, z)] + [(x + 0.12 * (1 - math.cos(a)), 0.34 + 0.12 * math.sin(a), z) for a in np.linspace(0, math.pi * 1.15, 7)]
        candy(kit, path, 0.045, [WHITE, CHERRY], 6, 1, 16.0)
    t = np.linspace(x0 + 0.3, x1 - 0.3, 25)
    rope(kit, np.stack([t, 0.27 + 0.045 * np.cos(t * TAU / 1.6), np.full(25, z + 0.055)], -1), 0.045, CHERRY, 7, SHINY)
    for sx in (-1, 1):
        for z in (z0 - 0.14, z1 + 0.14):
            at = (sx * (x1 - 0.12), 0.0, z)
            turned(kit, (at[0], -0.7, z), [(0.13, 0), (0.17, 0.1), (0.17, 0.62), (0.21, 0.68), (0.2, 0.76), (0.001, 0.77)], CHOC, 12, SHINY)
            gum(kit, (at[0], 0.03, z), (0.2, 0.36), TEAM[0 if sx < 0 else 1][0], 14)
    return kit


# ---- The ford ----------------------------------------------------------------------------------------------------
def mallow(kit, at, size, colour, basis=np.eye(3), sides=18):
    """A marshmallow with its top at `at`: (radius, height)."""
    r, h = size
    turned(kit, at, [(r * 0.94, -h), (r * 1.02, -h * 0.5), (r * 0.98, -0.10), (r * 0.86, -0.02), (r * 0.6, 0), (0.001, 0)], colour, sides, ICING, basis)


def ford():
    kit = Kit()
    r = rng(17)
    x1 = 1.3
    z0, z1 = FORD_Z
    middle = (z0 + z1) / 2
    for i, x in enumerate((-0.655, 0.655)):
        for k, z in enumerate((middle - 0.805, middle + 0.805)):
            white = (i + k) % 2 == 0
            bar(kit, (x, FORD, z), (1.27, 0.3, 1.58), (3, 4), WHITECHOC if white else rgb("ffc9d3"), WHITECHOC_DARK if white else rgb("e8909f"), turn(r.uniform(-0.008, 0.008)), 0.045, SHINY, 0.06, 0.045, 5 + i * 2 + k)
    for x in (-x1, 0, x1):
        rope(kit, [(x, FORD - (0.06 if x else 0.075), z) for z in np.linspace(z0 + 0.02, z1 - 0.02, 12)], [0.055 + 0.01 * (k % 2) for k in range(12)], PINK if x else CREAM, 6)
    run = BANK - x1
    slope = math.atan2(-FORD, run)
    long = math.hypot(run, FORD)
    for way in (-1, 1):
        basis = turn(0, 0, way * slope)
        on = lambda t, z: np.array([way * (x1 + run * t), FORD * (1 - t), z])
        part = 0.92 / long
        for t0, t1, cells, white in ((0.01, 0.335, 2, way > 0), (0.665, 0.995, 2, way < 0)):
            for k in range(2):
                pale = white == (k == 0)
                bar(kit, on((t0 + t1) / 2, middle + (k - 0.5) * 1.61), (long * (t1 - t0) - 0.02, 0.3, 1.58), (cells, 4), WHITECHOC if pale else rgb("ffc9d3"), WHITECHOC_DARK if pale else rgb("e8909f"), basis, 0.045, SHINY, 0.06, 0.045, 40 + k + way)
        for k in range(4):
            mallow(kit, on(0.5, z0 + 0.4 + k * 0.8), (0.425, 0.95), [MALLOW, MALLOW_PINK][(k + (way > 0)) % 2], basis, 16)
        # Small ones fill the gaps.
        for k in range(3):
            for t in (0.375, 0.625):
                mallow(kit, on(t, z0 + 0.8 + k * 0.8), (0.15, 0.4), [MALLOW_PINK, LEMON, MALLOW][(k + (t > 0.5)) % 3], basis, 7)
    # What keeps it all afloat: big marshmallows on both sides, their tops level with the way.
    for z, out in ((z0 - 0.26, -1), (z1 + 0.26, 1)):
        for k, x in enumerate((-1.2, -0.42, 0.42, 1.2)):
            mallow(kit, (x, FORD - r.uniform(0.0, 0.03), z), (0.37, 0.9), [MALLOW, MALLOW_PINK, MALLOW, rgb("fff0c2")][(k + (out > 0)) % 4], turn(0, r.uniform(-0.04, 0.04), r.uniform(-0.04, 0.04)), 15)
        for way in (-1, 1):
            for t in (0.22, 0.52, 0.82):
                p = (way * (x1 + run * t), FORD * (1 - t) - 0.03, z)
                mallow(kit, p, (0.3, 1.0 + t), [MALLOW, MALLOW_PINK][int(t * 10) % 2], turn(0, 0, way * slope * 0.7), 12)
    # Foam where the river laps at it.
    for z in (z0 - 0.55, z1 + 0.55):
        for x in np.arange(-2.5, 2.6, 0.5):
            ball(kit, (x + r.uniform(-0.1, 0.1), RIVER, z + r.uniform(-0.12, 0.06)), (r.uniform(0.2, 0.34), 0.08, r.uniform(0.12, 0.2)), CREAM, ICING, sides=8, rows=4)
    return kit


# ---- The tunnel --------------------------------------------------------------------------------------------------
LOG_HALF = 4.05


def log_curve(t, inner=False):
    """Round the log from the back foot (0) over the top to the lip above the open front (1): z and y."""
    t = np.asarray(t, float)
    angle = np.radians(205) - np.radians(205 - 28) * t
    c, s = np.cos(angle), np.sin(angle)
    if inner:
        # Tight round the solid parts: the wall at -13.65 and the ceiling at 2.15.
        z = -12.05 + 1.62 * np.sign(c) * np.abs(c) ** 0.55
        y = 0.55 + 1.64 * np.sign(s) * np.abs(s) ** 0.5
        y = np.where(c > -0.55, np.maximum(y, 2.165), y)
        return z, np.where(t < 0.12, np.minimum(y, 0.3), y)
    z = -12.2 + 1.93 * np.sign(c) * np.abs(c) ** 0.8
    y = 0.95 + 2.32 * np.sign(s) * np.abs(s) ** 0.78
    return z, y


def log_point(t, x, out=0.0):
    z, y = log_curve(t)
    a, b = log_curve(np.asarray(t) - 0.004), log_curve(np.asarray(t) + 0.004)
    dz, dy = b[0] - a[0], b[1] - a[1]
    n = np.sqrt(dz**2 + dy**2)
    return np.stack([np.broadcast_to(x, z.shape), y + dz / n * out, z - dy / n * out], -1)


def spiral(kit, at, radius, basis, rounds=2.6, sides=22, bulge=0.05):
    """A slice of swiss roll seen from its end: cream winding through sponge. Lies in the xz plane, faces up."""
    count = int(rounds * sides)
    a = np.linspace(0, rounds * TAU, count + 1)
    pitch = radius / rounds
    part = Kit()
    for lo, hi, colour, up, stuff in ((-1.0, -0.34, SPONGE, 0.0, CRUMB), (-0.34, 0.0, CREAM, bulge, ICING)):
        rows = []
        for t in ((0, 0.5, 1) if up else (0, 1)):
            rad = np.clip(a / TAU * pitch + (lo + (hi - lo) * t) * pitch, 0, radius)
            rows.append(np.stack([np.cos(a) * rad, np.full(len(a), up * (1 if t == 0.5 else 0.35)), np.sin(a) * rad], -1))
        sheet(part, rows, colour, stuff, flip=True)
    kit.merge(part, basis, at)


def mushroom(kit, at, size, colour=CHERRY, lean=0.0):
    basis = turn(lean * 3, lean, lean * 0.7)
    turned(kit, at, [(0.42 * size, -0.05), (0.34 * size, 0.15 * size), (0.26 * size, 0.6 * size), (0.3 * size, 0.85 * size)], WHITE, 10, ICING, basis)
    top = np.asarray(at) + basis @ np.array([0, 0.75 * size, 0])
    turned(kit, top, [(0.3 * size, 0.0), (0.72 * size, -0.02 * size), (0.8 * size, 0.1 * size), (0.66 * size, 0.38 * size), (0.36 * size, 0.58 * size), (0.001, 0.64 * size)], colour, 16, SHINY, basis)
    for k in range(6):
        a = k * TAU / 5
        p = np.array([0.52 * math.cos(a), 0.45, 0.52 * math.sin(a)]) if k < 5 else np.array([0, 0.63, 0])
        ball(kit, top + basis @ (p * size), (0.1 * size, 0.07 * size, 0.1 * size), WHITE, ICING, sides=6, rows=3)


def robin(kit, at, size=1.0, yaw=0.0):
    """Round, cross about the cold, and made of marzipan."""
    part = Kit()
    brown, cream = rgb("a8703f"), CREAM
    ball(part, (0, 0.2, 0), (0.2, 0.19, 0.22), brown, ICING, sides=14, rows=8)
    ball(part, (0, 0.18, 0.055), (0.165, 0.155, 0.18), rgb("ff6a3a"), ICING, sides=11, rows=7)
    ball(part, (0, 0.10, 0.05), (0.13, 0.10, 0.15), cream, ICING, sides=11, rows=7)
    ball(part, (0, 0.38, 0.05), (0.145, 0.135, 0.14), brown, ICING, sides=14, rows=8)
    ball(part, (0, 0.355, 0.085), (0.115, 0.1, 0.118), rgb("ff6a3a"), ICING, sides=11, rows=7)
    for s in (-1, 1):
        ball(part, (s * 0.062, 0.405, 0.172), (0.024,) * 3, CHOC_DEEP, SHINY, sides=8, rows=6)
        ball(part, (s * 0.056, 0.413, 0.192), (0.008,) * 3, WHITE, LIT, sides=5, rows=4)
        ball(part, (s * 0.185, 0.21, -0.01), (0.05, 0.11, 0.15), rgb("8b5930"), ICING, turn(0, 0.45), sides=9, rows=6)
        rope(part, [(s * 0.06, 0.03, 0.05), (s * 0.065, -0.02, 0.06), (s * 0.07, -0.025, 0.12)], 0.014, LEMON, 5, SHINY)
    turned(part, (0, 0.365, 0.185), [(0.03, 0), (0.02, 0.03), (0.001, 0.07)], GOLD, 7, SHINY, turn(0, math.pi / 2))
    ball(part, (0, 0.22, -0.25), (0.06, 0.03, 0.13), rgb("8b5930"), ICING, turn(0, 0.5), sides=8, rows=5)
    kit.merge(part, turn(yaw) * size, at)


def tunnel():
    kit = Kit()
    r = rng(23)
    z0, z1 = TUNNEL_Z
    # The bark: ridges along the log.
    ts, xs = np.linspace(0, 1, 52), np.linspace(-LOG_HALF, LOG_HALF, 15)
    tt, xx = np.meshgrid(ts, xs, indexing="ij")
    flat = np.stack([xx * 0.55, tt * 14, 0 * tt], -1)
    ridge = np.abs(noise(flat, 1.1, 4)) * 1.6
    ridge = np.clip(ridge + 0.35 * noise(flat * [3, 1.6, 1], 1.3, 6), 0, 1)
    skin = log_point(tt, xx, 0)
    lift = log_point(tt, xx, 1) - skin
    skin = skin + lift * (0.12 * ridge - 0.03)[..., None]
    sheet(kit, skin, mix(mix(CHOC_DEEP, CHOC, 0.45), rgb("a86d42"), np.clip(ridge * 1.25, 0, 1)), CRUMB)
    # Inside it is light sponge, so whoever hides there can be seen.
    zi, yi = log_curve(ts[::3], True)
    inside_ = np.stack([np.stack([np.full(len(zi), x), yi, zi], -1) for x in np.linspace(-LOG_HALF, LOG_HALF, 9)], 1)
    sheet(kit, inside_, mix(SPONGE, CREAM, np.clip(0.5 + 0.6 * noise(inside_, 1.4, 3), 0, 1) * 0.6), CRUMB, flip=True)
    parts("bark", kit)
    # The lip over the open side.
    a, b = log_point(np.full(15, 1.0), xs, 0.0), np.stack([xs, np.full(15, log_curve(1.0, True)[1]), np.full(15, log_curve(1.0, True)[0])], -1)
    out = [a + (b - a) * t + np.array([0, 0, 0.13 * math.sin(math.pi * t)]) for t in np.linspace(0, 1, 6)]
    sheet(kit, out, mix(CHOC, MILK, 0.5), SHINY)
    # Both ends: cream and sponge winding from the lip round to the foot.
    rounds = 5
    t = np.linspace(0, 1, 25)
    zi, yi = log_curve(t, True)
    zo, yo = log_curve(t)
    for way in (-1, 1):
        for k in range(-1, rounds):
            for lo, hi, colour, stuff, puff in ((0.0, 0.62, SPONGE, CRUMB, 0.0), (0.62, 1.0, WHITE if k % 2 else PINK, ICING, 0.075)):
                rows = []
                for m in ((0, 0.5, 1) if puff else (0, 1)):
                    f = np.clip((k + lo + (hi - lo) * m + t) / rounds, 0, 1)
                    f = 0.04 + 0.92 * f
                    rows.append(np.stack([np.full(len(t), way * (LOG_HALF + 0.01 + (puff if m == 0.5 else 0.0))), yi + (yo - yi) * f, zi + (zo - zi) * f], -1))
                if np.ptp(np.array(rows)[:, :, 1:], axis=0).max() > 0.01:
                    sheet(kit, rows, colour, stuff, flip=way > 0)
        for q in (0.0, 1.0):
            path = log_point(t, way * (LOG_HALF - 0.02), 0.03) if q else np.stack([np.full(25, way * LOG_HALF), yi, zi], -1)
            rope(kit, path[::2], 0.085 if q else 0.05, MILK if q else CREAM, 7, SHINY if q else ICING)
    parts("ends", kit)
    # Snow of frosting on top, running down in tongues toward the front.
    xs, run_ = tongues(LOG_HALF * 2 - 0.24, rng(44), 0.0, (0.2, 0.36), (0.04, 0.08, 0.13, 0.18), (0.05, 0.2))
    xs = xs - LOG_HALF + 0.12
    front = np.minimum(0.79 + 0.02 * np.sin(xs * 1.7) + run_, 0.985)
    back = 0.40 + 0.05 * np.sin(xs * 2.3 + 1)
    ends = np.sqrt(np.clip(np.minimum(xs - xs[0], xs[-1] - xs) / 0.3, 0.02, 1))
    middle = (front + back) / 2
    rows = []
    for t_, thick in ((0, -0.01), (0.04, 0.12), (0.25, 0.19), (0.5, 0.20), (0.75, 0.15), (0.92, 0.16), (0.985, 0.11), (1.0, -0.01)):
        rows.append(log_point(middle + (back + (front - back) * t_ - middle) * (0.75 + 0.25 * ends), xs, 0) + (log_point(middle, xs, 1) * 0 + (log_point(back + (front - back) * t_, xs, 1) - log_point(back + (front - back) * t_, xs, 0))) * (thick * ends * (1 + 0.2 * noise(np.stack([xs, 0 * xs + t_ * 3, 0 * xs], -1), 1.2, 3)))[:, None])
    sheet(kit, rows, mix(WHITE, rgb("dfeeff"), 0.25), ICING)
    parts("snow", kit)
    # A sawn-off branch with its own little spiral.
    for x, t_, lean, size in ((2.55, 0.74, 0.35, 0.34), (-3.0, 0.5, -0.3, 0.26)):
        foot = log_point(np.array([t_]), x, -0.1)[0]
        basis = turn(0, 0.75 if t_ > 0.6 else -0.1, -lean)
        turned(kit, foot, [(size * 1.35, 0), (size * 1.05, 0.15), (size, 0.35), (size * 1.02, 0.5), (size * 0.9, 0.53)], mix(CHOC, MILK, 0.4), 16, CRUMB, basis, lambda v, a, row: v * (1 + 0.05 * np.cos(a * 8))[:, None] ** [1, 0, 1])
        spiral(kit, foot + basis @ np.array([0, 0.53, 0]), size * 0.92, basis, 2.4, 14, 0.03)
    on = lambda x, t_, up=0.17: log_point(np.array([t_]), x, up)[0]
    mushroom(kit, on(-1.75, 0.70), 0.42, CHERRY, 0.12)
    mushroom(kit, on(-1.28, 0.76), 0.27, CHERRY, -0.2)
    mushroom(kit, on(-2.2, 0.77), 0.22, rgb("ff9a3c"), 0.25)
    robin(kit, on(0.75, 0.70, 0.16), 1.25, 0.35)
    # Holly beside the bird.
    for a in (0.5, 2.4, 4.0):
        p = on(-0.35, 0.72, 0.21)
        ball(kit, p + np.array([math.cos(a) * 0.2, 0.0, math.sin(a) * 0.12]), (0.2, 0.03, 0.09), LEAF, SHINY, turn(-a, 0.2), sides=10, rows=5)
    for k in range(3):
        ball(kit, on(-0.35, 0.72, 0.24) + np.array([0.07 * math.cos(k * 2.1), 0.03, 0.07 * math.sin(k * 2.1)]), (0.065,) * 3, CHERRY, SHINY, sides=9, rows=6)
    parts("friends", kit)
    # Posts of candy at the open side and at the back.
    for sx in (-1, 1):
        for z, top in ((-10.4, 2.35), (-13.72, 2.2)):
            candy(kit, [(sx * 3.85, y, z) for y in np.linspace(-0.05, top, 12 if z > -12 else 7)], 0.15, [WHITE, CHERRY] if z > -12 else [WHITE, MILK], 6, 2, 3.4 if z > -12 else 2.0)
        dollop(kit, (sx * 3.85, -0.04, -10.4), (0.24, 0.2), CREAM, 8, 4)
        dollop(kit, (sx * 3.85, 2.42, -10.42), (0.24, 0.26), CREAM, 8, 4, basis=turn(0, math.pi))
        gum(kit, (sx * 3.85, 2.33, -10.16), (0.09, 0.12), TEAM[0 if sx < 0 else 1][0], 9)
    parts("posts", kit)
    # The floor: six biscuits side by side, and beams of chocolate below.
    for k in range(6):
        wide = 7.5 / 6
        bar(kit, (-3.75 + wide * (k + 0.5), 0, (z0 + z1) / 2), (wide - 0.02, 0.28, z1 - z0), (2, 5), mix(WAFER, CREAM, 0.25 if k % 2 else 0.05), WAFER_DARK, np.eye(3), 0.035, CRUMB, 0.06, 0.05, 60 + k)
    for z in (z0 + 0.5, z1 - 0.35):
        path = [(x, -2.6 + 2.1 * math.sqrt(max(0.0, 1 - (x / 3.75) ** 2)), z) for x in np.sin(np.linspace(-math.pi / 2, math.pi / 2, 15)) * 3.72]
        rope(kit, path, 0.2, CHOC, 9, SHINY)
        grain(kit, MILK, 1.2, 0.7)
    south, thin = np.array([0.0, 1.0]), [(-0.02, 0, -0.03), (0.05, 0, 0), (0.09, 0.15, 0), (0.09, 0.6, 0), (0.115, 0.88, 0), (0.0, 1.0, 0)]
    s, low = tongues(7.4, rng(5), 0.12, (0.12, 0.24), (0.08, 0.16, 0.3), (0.03, 0.12))
    pour(kit, np.array([-3.7, z1 - 0.05]), np.array([3.7, z1 - 0.05]), -0.04, south, s, low, thin, CREAM)
    # Chocolate runs off the lip, above everybody's head.
    s, low = tongues(8.0, rng(9), 0.1, (0.14, 0.3), (0.05, 0.1, 0.19), (0.03, 0.12))
    pour(kit, np.array([-4.0, -10.44]), np.array([4.0, -10.44]), 2.4, south, s, low, thin, CHOC, SHINY)
    # Fairy lights under the lip make the inside glow.
    for k, x in enumerate(np.linspace(-3.3, 3.3, 9)):
        ball(kit, (x, 2.27 - 0.04 * (k % 2), -10.29), (0.075, 0.1, 0.075), [LEMON, PINK, rgb("a9ccff")][k % 3], LIT, sides=8, rows=6)
    return kit


# ---- Things to hide behind -----------------------------------------------------------------------------------------
def heart(kit, at, size, colour, basis=np.eye(3)):
    a = np.linspace(0, TAU, 18, endpoint=False)
    ring = np.stack([0.95 * np.sin(a) ** 3, -(0.8125 * np.cos(a) - 0.3125 * np.cos(2 * a) - 0.125 * np.cos(3 * a) - 0.0625 * np.cos(4 * a))], -1) * size
    part = Kit()
    rows = [np.stack([ring[:, 0] * k, np.full(18, h * size), ring[:, 1] * k], -1) for k, h in ((1.0, -0.1), (1.0, 0.12), (0.85, 0.24), (0.45, 0.3), (0.01, 0.31))]
    sheet(part, rows, colour, SHINY, loop=True, flip=True)
    kit.merge(part, basis, at)


def chocolate(kit, at, size, side):
    x, y, z = at
    w, h, d = size
    r = rng(4 + side)
    each = h / 2
    bar(kit, (x, each - 0.01, z), (w, each - 0.01, d), (7, 1), MILK, CHOC, np.eye(3), 0.07, SHINY, 0.07, 0.045, 3)
    bar(kit, (x, h, z), (w - 0.05, each - 0.015, d - 0.04), (7, 3), MILK, CHOC, np.eye(3), 0.07, SHINY, 0.07, 0.045, 5)
    # Squares on the faces that look at you, too.
    for k in range(3) if side else range(4, 7):
        for level in (0, 1):
            pillow(kit, (x + (k - 3) * w / 7.1, each * (level + 0.44), z + d / 2 - 0.015), (w / 7 - 0.06, each * 0.58, 0.09), MILK, bevel=0.03, step=0.5, puff=0.0, stuff=SHINY)
            grain(kit, CHOC, 2.0, 0.5, k)
    # The wrapper: paper in the team's colour, then torn foil.
    way = -1 if side == 0 else 1
    for level, start, paper in ((1, 0.16, 0.42), (0, 0.30, 0.52)):
        y0, y1 = each * level + 0.012, each * (level + 1) + 0.022
        dd = d / 2 + (0.035 if level == 0 else 0.03)
        around = [(y0, -dd), (y0 + 0.1, -dd - 0.004), (y1 - 0.09, -dd), (y1 - 0.02, -dd + 0.03), (y1 + 0.006, -dd + 0.1), (y1 + 0.012, -dd * 0.35), (y1 + 0.012, dd * 0.35), (y1 + 0.006, dd - 0.1), (y1 - 0.02, dd - 0.03), (y1 - 0.09, dd), (y0 + 0.2, dd + 0.006), (y0 + 0.08, dd + 0.004), (y0, dd)]
        ring = np.array(around)
        wrap = [(start, paper + 0.02, GOLD, SHINY, 9), (paper, paper + 0.05, TEAM[side][2], ICING, 2), (paper + 0.05, paper + 0.17, CREAM, ICING, 3), (paper + 0.17, 0.93, TEAM[side][0], ICING, 4), (0.93, 1.012, TEAM[side][2], ICING, 2)]
        for index, (first, last, colour, stuff, cols) in enumerate(wrap):
            foil = index == 0
            skin = np.zeros((len(ring), cols, 3))
            for i, (yy, zz) in enumerate(ring):
                begin = first + (0.055 * (-1) ** i * r.uniform(0.3, 1.2) if foil else 0.012 * (-1) ** i if index == 1 else 0.0)
                s = begin + (last - begin) * np.linspace(0, 1, cols)
                grow = 0.0 if foil else 0.01 + 0.014 * np.sin(np.pi * np.clip((s - paper) / (1 - paper), 0, 1))
                skin[i, :, 0] = x + way * (s - 0.5) * w
                skin[i, :, 1] = yy + grow * (yy > y1 - 0.05) + (0.016 * noise(np.stack([s * 11, 0 * s + i, 0 * s], -1), 1.7, 5) if foil else 0)
                skin[i, :, 2] = z + zz + np.sign(zz) * (grow + (0.014 * noise(np.stack([s * 13, 0 * s + i, 0 * s], -1), 1.7, 8) if foil else 0))
            colours = np.broadcast_to(np.asarray(colour), skin.shape).copy()
            colours = mix(colours, WHITE, np.clip(noise(skin, 9.0, 2), 0, 1) * (0.6 if foil else 0.12))
            sheet(kit, skin, colours, stuff, flip=way > 0)
        # The end of the packet.
        cap = np.array([(x + way * (0.5 * w + 0.03), yy, z + zz) for yy, zz in ring])
        kit.add(np.vstack([cap, [(x + way * (0.5 * w + 0.035), (y0 + y1) / 2, z)]]), [(i, i + 1, len(ring)) if way > 0 else (i + 1, i, len(ring)) for i in range(len(ring) - 1)] + [((len(ring) - 1), 0, len(ring)) if way > 0 else (0, len(ring) - 1, len(ring))])
        paint(kit, TEAM[side][2], ICING)
    heart(kit, (x + way * 0.27 * w, h + 0.022, z), 0.17, CREAM)
    heart(kit, (x + way * 0.27 * w, each * 0.5, z + d / 2 + 0.036), 0.12, CREAM, turn(0, math.pi / 2))


def sugar(kit, at, size, side):
    x, y, z = at
    w, h, d = size
    r = rng(9)
    # Two layers of cubes, one of them pink, a little askew like a child stacked them.
    n = 4
    for level in (0, 1):
        for k in range(n):
            each = d / n
            tint = [WHITE, mix(WHITE, PINK, 0.6), WHITE, mix(WHITE, TEAM[side][1], 0.85)][(k + level * 2 + side) % 4]
            size_ = np.array([w - r.uniform(0.0, 0.05), h / 2 - 0.012, each - 0.02])
            block(kit, (x + r.uniform(-0.02, 0.02), h / 2 * (level + 0.5), z - d / 2 + each * (k + 0.5)), size_, turn(r.uniform(-0.03, 0.03)), 0.05, k + level * 9 + side, 0.26, 2, 0.006)
            paint(kit, tint, CRUMB)
            v = kit.v[-1]
            kit.v[-1] = v + np.stack([noise(v, 11, 1), 0.4 * noise(v, 11, 2), noise(v, 11, 3)], -1) * 0.011
            tone(kit, lambda v, c: mix(c, mix(c, rgb("d9c3d8"), 0.8), np.clip(noise(v, 15, 4), 0, 1) * 0.6))
    # Sugar roses on two of them.
    for k, colour in ((0, TEAM[side][0]), (2, ROSE)):
        p = np.array([x, h - 0.005, z - d / 2 + d / n * (k + 0.5)])
        for a in range(5):
            q = a * TAU / 5
            ball(kit, p + [0.1 * math.cos(q), 0.018, 0.1 * math.sin(q)], (0.085, 0.03, 0.06), colour, ICING, turn(-q), sides=8, rows=5)
        ball(kit, p + [0, 0.03, 0], (0.05, 0.03, 0.05), LEMON, SHINY, sides=8, rows=5)
    heart(kit, (x, h * 0.75, z + d / 2 - 0.005), 0.16, TEAM[side][0], turn(0, math.pi / 2))


def macarons(kit, at, size, side):
    x, _, z = at
    w, h, _ = size
    each = h / 3
    r = rng(2)
    names = [TEAM[side][0], rgb("ff9dbb"), rgb("a9dc8c")] if side else [TEAM[side][0], rgb("ffe08a"), rgb("ff9dbb")]
    for k in range(3):
        rad = w / 2 * (1.03 - 0.02 * k)
        c = (x + r.uniform(-0.015, 0.015), each * k, z + r.uniform(-0.015, 0.015))
        colour = names[k]
        dark = mix(colour, rgb("c98a4b"), 0.35)
        ruffle = lambda v, a, row: v * (1 + 0.026 * np.cos(a * 12 + row * 0.7))[:, None] ** [1, 0, 1]
        basis = turn(r.uniform(0, 6))
        turned(kit, c, [(rad * 0.62, 0.0), (rad * 0.88, each * 0.05), (rad * 0.98, each * 0.17), (rad * 0.985, each * 0.27)], colour, 24, 0.12, basis)
        turned(kit, c, [(rad * 0.95, each * 0.26), (rad * 1.0, each * 0.29), (rad * 0.99, each * 0.36), (rad * 0.92, each * 0.38)], dark, 36, CRUMB, basis, ruffle)
        turned(kit, c, [(rad * 0.88, each * 0.36), (rad * 0.94, each * 0.43), (rad * 0.94, each * 0.52), (rad * 0.88, each * 0.58)], CREAM, 22, ICING, basis)
        turned(kit, c, [(rad * 0.92, each * 0.57), (rad * 0.99, each * 0.59), (rad * 1.0, each * 0.66), (rad * 0.95, each * 0.69)], dark, 36, CRUMB, basis, ruffle)
        turned(kit, c, [(rad * 0.985, each * 0.68), (rad * 0.98, each * 0.8), (rad * 0.9, each * 0.92), (rad * 0.7, each * 0.985), (rad * 0.35, each), (0.001, each)], colour, 24, 0.12, basis)
        tone(kit, lambda v, c_: mix(c_, WHITE, np.clip(noise(v, 2.4, 6 + k), 0, 1) * 0.3))
    # Gold leaf and a raspberry's little cousins on the top one.
    for k in range(7):
        a, q = r.uniform(0, TAU), r.uniform(0.05, 0.4)
        ball(kit, (x + q * math.cos(a), h, z + q * math.sin(a)), (0.05, 0.012, 0.035), GOLD, SHINY, turn(a), sides=6, rows=4)


def pudding(kit, at, size, side):
    x, _, z = at
    w, h, d = size
    # A butter biscuit with a frilly edge.
    a = np.linspace(0, TAU, 60, endpoint=False)

    def square(half, corner, frill):
        c, s = np.cos(a), np.sin(a)
        r_ = 1 / (np.abs(c) ** 7 + np.abs(s) ** 7) ** (1 / 7)
        return np.stack([c * r_, s * r_], -1) * half * (1 + frill * np.cos(a * 15))[:, None]

    rows = []
    for half, y, frill in ((0.93, 0.0, 0.012), (1.0, 0.04, 0.022), (1.0, 0.12, 0.022), (0.95, 0.16, 0.014), (0.8, 0.165, 0), (0.7, 0.15, 0)):
        p = square(w / 2 * half, 0, frill)
        rows.append(np.stack([x + p[:, 0], np.full(60, y), z + p[:, 1]], -1))
    sheet(kit, rows, WAFER, CRUMB, loop=True, flip=True)
    tone(kit, lambda v, c: mix(c, WAFER_DARK, np.clip((np.hypot(v[:, 0] - x, v[:, 2] - z) - 0.66) * 3, 0, 1) * 0.55))
    # The jelly: a fluted cube with a shine and a wobble in its outline.
    colour, dark = (rgb("3f86ff"), rgb("1f3fb5")) if side == 0 else (rgb("ff8a1f"), rgb("e2480f"))
    rows, tones = [], []
    for half, y, t in ((0.9, 0.15, 0.95), (0.93, 0.22, 0.85), (0.89, 0.42, 0.5), (0.85, 0.64, 0.25), (0.82, 0.71, 0.05), (0.76, 0.745, 0.0), (0.68, 0.75, 0.0), (0.62, 0.738, 0.12), (0.3, 0.735, 0.1), (0.005, 0.735, 0.1)):
        p = square(w / 2 * half, 0, 0.018 if half > 0.75 else 0)
        rows.append(np.stack([x + p[:, 0], np.full(60, y), z + p[:, 1]], -1))
        tones.append(np.tile(mix(colour, dark, t), (60, 1)))
    sheet(kit, rows, np.array(tones), SHINY, loop=True, flip=True)
    # A light rim where the sun shines through, cream, and a fruit on top.
    rope(kit, [(x + p[0], 0.18, z + p[1]) for p in np.vstack([square(w / 2 * 0.93, 0, 0)[::2], square(w / 2 * 0.93, 0, 0)[:2]])], 0.045, CREAM, 5)
    dollop(kit, (x, 0.70, z), (0.27, 0.14), CREAM, 12, 8)
    ball(kit, (x, 0.765, z), (0.095, 0.085, 0.095), CHERRY if side else rgb("3b4fb0"), SHINY, sides=12, rows=8)
    for k in range(4):
        q = k * TAU / 4 + 0.78
        ball(kit, (x + 0.42 * math.cos(q), 0.74, z + 0.42 * math.sin(q)), (0.07, 0.035, 0.07), [LEMON, WHITE][k % 2], SHINY, sides=9, rows=5)


def petits(kit, at, size, side):
    """Three little iced cakes in paper cases."""
    x, _, z = at
    w, h, d = size
    n = 3
    each = w / n
    r = rng(3 + side)
    icings = [TEAM[side][0], rgb("ff9dbb"), TEAM[side][1]]
    for k in range(n):
        cx = x - w / 2 + each * (k + 0.5)
        half = np.array([each / 2 - 0.012, d / 2])
        a = np.linspace(0, TAU, 36, endpoint=False)
        c, s = np.cos(a), np.sin(a)
        box = np.stack([c, s], -1) / (np.abs(c) ** 9 + np.abs(s) ** 9)[:, None] ** (1 / 9)

        def ring(by, y, frill=0.0, low=None):
            p = box * half * by * (1 + frill * np.cos(a * 12))[:, None]
            return np.stack([cx + p[:, 0], np.full(36, y) if low is None else low, z + p[:, 1]], -1)

        # Sponge and jam show below the icing.
        sheet(kit, [ring(0.93, 0.0), ring(0.94, 0.3)], SPONGE, CRUMB, loop=True, flip=True)
        grain(kit, CRUST, 4.0, 0.7, k)
        sheet(kit, [ring(0.945, 0.3), ring(0.975, 0.335), ring(0.945, 0.37)], JAM, SHINY, loop=True, flip=True)
        sheet(kit, [ring(0.94, 0.37), ring(0.93, 0.6)], SPONGE, CRUMB, loop=True, flip=True)
        grain(kit, CRUST, 4.0, 0.7, k + 3)
        # The paper case.
        sheet(kit, [ring(0.96, 0.0, 0.015), ring(1.0, 0.2, 0.03), ring(1.0, 0.215, 0.03), ring(0.95, 0.2, 0.02)], mix(WHITE, icings[(k + 1) % 3], 0.25), CRUMB, loop=True, flip=True)
        turn_ = (a / TAU * 5 + 0.5 * k) % 5
        drop = np.array([0.09, 0.2, 0.05, 0.16, 0.24, 0.12])[(turn_.astype(int) + k * 2) % 6]
        low = h - 0.24 - drop * np.sqrt(np.clip(1 - ((turn_ % 1) * 2 - 1) ** 2, 0, 1))
        top = h - 0.015
        skin = [ring(0.93, 0, 0, low + 0.02), ring(0.985, 0, 0, low - 0.01), ring(1.02, 0, 0, low + 0.045), ring(1.0, 0, 0, (low + top - 0.1) / 2), ring(1.0, top - 0.09), ring(0.965, top - 0.03), ring(0.89, top), ring(0.004, top + 0.008)]
        sheet(kit, skin, icings[k], 0.15, loop=True, flip=True)
        tone(kit, lambda v, c_: mix(c_, WHITE, np.clip((v[:, 1] - top + 0.1) * 6, 0, 1) * 0.22))
        # Each has its own top: zigzag icing, a rosette, a heart.
        if k == 0:
            t = np.linspace(-1, 1, 25)
            rope(kit, np.stack([cx + t * half[0] * 0.75, np.full(25, top + 0.012), z + 0.26 * half[1] * 2 * (np.abs(((t * 3.5) % 2) - 1) - 0.5) * 1.2], -1), 0.024, WHITE, 6)
        elif k == 1:
            dollop(kit, (cx, top - 0.01, z), (0.19, 0.075), WHITE, 10, 6)
            for q in range(3):
                ball(kit, (cx + 0.07 * math.cos(q * 2.1), top + 0.045, z + 0.07 * math.sin(q * 2.1)), (0.04, 0.03, 0.04), CANDIES[q], SHINY, sides=7, rows=5)
        else:
            heart(kit, (cx, top + 0.008, z), 0.2, TEAM[side][2])


def cover(side):
    kit = Kit()
    way = -1 if side == 0 else 1
    for (at, size), make in zip(M["BLOCKS"], (chocolate, sugar, macarons, pudding, petits)):
        make(kit, (at[0] * way, 0.0, at[2]), size, side)
        parts("cover " + make.__name__, kit)
    return kit


# ---- Jelly and small sweets --------------------------------------------------------------------------------------
def jelly():
    kit = Kit()
    wide = M["JELLY_WIDE"]
    rows = [(0.93, 0.0), (0.985, 0.02), (1.0, 0.06), (0.985, 0.11), (0.955, 0.16), (0.93, 0.21), (0.915, 0.255), (0.89, 0.295), (0.845, 0.325), (0.78, 0.343), (0.7, 0.348), (0.62, 0.338), (0.56, 0.318), (0.5, 0.31), (0.36, 0.315), (0.2, 0.32), (0.001, 0.322)]

    def ribs(v, a, row):
        r_ = np.hypot(v[:, 0], v[:, 2]) / wide
        deep = 0.055 * smooth(0.55, 0.9, r_)
        by = 1 - deep * (1 - np.abs(np.cos(a * 9)) ** 0.7)
        return v * np.stack([by, 1 - deep * 1.1 * (1 - np.abs(np.cos(a * 9)) ** 0.7), by], -1)

    turned(kit, (0, 0, 0), [(a * wide, h) for a, h in rows], RASP, 72, SHINY, shape=ribs)
    v = kit.v[-1]
    r_ = np.hypot(v[:, 0], v[:, 2]) / wide
    glow = np.clip(v[:, 1] / 0.35, 0, 1) * smooth(0.5, 0.8, r_)
    kit.c[-1][:] = mix(mix(rgb("b80f38"), rgb("f0305c"), np.clip(v[:, 1] / 0.3, 0, 1)), rgb("ff7f9c"), glow * 0.55)
    return kit


def jelly_plate():
    kit = Kit()
    # Lace: every second frill is a hole, painted dark.
    a_n = 48

    def frill(v, a, row):
        r_ = np.hypot(v[:, 0], v[:, 2])
        return v * (1 + 0.035 * np.abs(np.sin(a * 12)) * smooth(1.2, 1.4, r_))[:, None] ** [1, 0, 1]

    turned(kit, (0, 0, 0), [(1.44, 0.004), (1.445, 0.018), (1.38, 0.024), (1.33, 0.022), (1.27, 0.026)], WHITE, a_n, CRUMB, shape=frill)
    turned(kit, (0, 0, 0), [(1.3, 0.01), (1.28, 0.04), (1.24, 0.05), (1.19, 0.046), (1.16, 0.028), (1.0, 0.024), (0.001, 0.024)], GOLD, 40, SHINY)
    tone(kit, lambda v, c: mix(c, rgb("d98f1e"), 0.6 * (np.hypot(v[:, 0], v[:, 2]) < 1.17)))
    for k in range(24):
        q = (k + 0.5) * TAU / 24
        ball(kit, (1.365 * math.cos(q), 0.024, 1.365 * math.sin(q)), (0.036, 0.008, 0.036), rgb("f3b8c6"), CRUMB, sides=6, rows=3)
    return kit


def candle():
    kit = Kit()
    dollop(kit, (0, -0.02, 0), (0.13, 0.1), CREAM, 9, 5)
    candy(kit, [(0, y, 0) for y in np.linspace(0, 0.5, 10)], [0.05] * 9 + [0.045], [WHITE, ROSE], 6, 2, 13.0, ICING)
    turned(kit, (0, 0.49, 0), [(0.052, -0.02), (0.056, 0.0), (0.046, 0.015), (0.001, 0.008)], mix(WHITE, PINK, 0.3), 12)
    ball(kit, (0.05, 0.46, 0.012), (0.014, 0.04, 0.014), WHITE, ICING, sides=6, rows=5)
    rope(kit, [(0, 0.49, 0), (0.003, 0.53, 0), (0.008, 0.555, 0)], 0.007, CHOC_DEEP, 5, CRUMB)
    turned(kit, (0, 0.525, 0), [(0.001, 0), (0.026, 0.02), (0.04, 0.052), (0.032, 0.095), (0.014, 0.14), (0.001, 0.175)], rgb("ffb52e"), 12, LIT, shape=lambda v, a, row: v + np.outer((v[:, 1] / 0.175) ** 2, [0.012, 0, 0]))
    tone(kit, lambda v, c: mix(rgb("fff3b0"), rgb("ff8a1f"), np.clip((v[:, 1] - 0.545) / 0.13, 0, 1)))
    return kit


def sprinkle():
    kit = Kit()
    path = [(x, 0.028, 0) for x in (-0.08, -0.074, -0.055, 0.055, 0.074, 0.08)]
    rope(kit, path, [0.008, 0.021, 0.028, 0.028, 0.021, 0.008], WHITE, 8, SHINY)
    return kit


def gumdrop():
    kit = Kit()
    gum(kit, (0, 0, 0), (0.17, 0.3), ROSE, 14)
    return kit


# ---- All together ------------------------------------------------------------------------------------------------
def boxes():
    """Rough castles, only to throw shade."""
    kit = Kit()
    for way in (-1, 1):
        def box(x0, z0, x1, z1, y0, y1):
            c = [(x * way, y, z) for y in (y0, y1) for x, z in ((x0, z0), (x1, z0), (x1, z1), (x0, z1))]
            kit.add(c, [(0, 1, 5), (0, 5, 4), (1, 2, 6), (1, 6, 5), (2, 3, 7), (2, 7, 6), (3, 0, 4), (3, 4, 7), (4, 5, 6), (4, 6, 7)])
        box(WALL, -YARD, LONG, YARD, -0.5, 3)
        box(19.0, YARD, 21.4, 11.6, -0.5, 3)
        for x0, z0, x1, z1, h0, h1 in M["SLOPES"][:2]:
            for k in range(6):
                a, b = x0 + (x1 - x0) * k / 6, x0 + (x1 - x0) * (k + 1) / 6
                box(a, z0, b, z1, -0.5, max(0.05, h0 + (h1 - h0) * (k + 0.5) / 6))
    for at, wide, top in M["TOWERS"][:4]:
        for way in (-1, 1):
            turned(kit, (at[0] * way, -0.3, at[2]), [(wide, 0), (wide, top), (0.001, top)], CREAM, 12)
    return kit


def views(folder, objects, only):
    by = {o.name: o for o in objects}
    loose = ["jelly", "jelly_plate", "candle", "sprinkle", "gumdrop"]
    for key in ("jelly", "jelly_plate"):
        by[key].location = (M["JELLY"][0], -M["JELLY"][2], 0)
    for k, key in enumerate(loose[2:]):
        by[key].location = (5.6 + k * 0.5, -8.0, 0)
    bpy.ops.mesh.primitive_plane_add(size=1, location=(0, 0, RIVER))
    river = bpy.context.object
    river.scale = (7.5, 33, 1)
    skin = bpy.data.materials.new("river")
    skin.use_nodes = True
    skin.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (*CHOC, 1)
    skin.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 0.15
    river.data.materials.append(skin)

    def cam(x, z, far, down=31):
        d = math.radians(down)
        return (x, far * math.sin(d), z + far * math.cos(d)), (x, 0.3, z)

    shots = {"all": (cam(0, 2, 46), 40), "mid": (cam(0, 0, 17), 50), "right": (cam(11, 4, 17), 50), "game": (cam(1, -7.5, 17), 50), "left": (cam(-11, 4, 17), 50), "south": (cam(8, 14.5, 17), 50), "tunnel": (cam(0, -11.5, 12), 50), "ford": (cam(0, 11.5, 10), 50),
             "back": (cam(12, -11, 16), 50), "choc": (cam(11, -6.8, 5), 50), "sugar": (cam(6.4, 5.4, 5), 50), "mac": (cam(12.6, 7, 6.5), 50), "pud": (cam(14.4, -12.8, 5), 50), "petit": (cam(20.6, 14.6, 5), 50), "bridge": (cam(0, 1.5, 8), 50),
             "bite": (((9.5, 0.5, 26.5), (9.5, -1.6, 16)), 50), "mouse": (((-13.15, -0.6, 19.6), (-13.15, -1.7, 16.5)), 45), "fork": (((21.8, 0.0, 22.5), (21.8, -2.0, 16.5)), 45), "end": (((7.5, 2.6, -7.5), (2.6, 1.6, -12)), 40), "small": (cam(6.1, 8, 2.4), 50), "robin": (cam(-0.3, -11.5, 4.6, 20), 50, 3.1)}
    for key in only or shots:
        shot = shots[key]
        (at, look), lens = shot[0], shot[1]
        if len(shot) > 2:
            at, look = (at[0], at[1] + shot[2], at[2]), (look[0], look[1] + shot[2], look[2])
        picture(os.path.join(folder, key + ".png"), objects, at, look, lens)


def main():
    made = {"meadow0": meadow(0), "meadow1": meadow(1), "banks": banks(), "rim": rim(), "bridge": bridge(), "ford": ford(), "tunnel": tunnel(), "cover0": cover(0), "cover1": cover(1)}
    small = {"jelly": jelly(), "jelly_plate": jelly_plate(), "candle": candle(), "sprinkle": sprinkle(), "gumdrop": gumdrop()}
    say("modelled")
    spot = Kit()
    spot.merge(small["jelly"], at=M["JELLY"])
    spot.merge(small["jelly"], at=(-M["JELLY"][0], 0, M["JELLY"][2]))
    shade(list(made.values()), list(made.values()) + [boxes(), spot], 9, 1.5)
    # Whoever hides in the tunnel must be easy to see.
    made["tunnel"].uv[0][:, 0] = 0.3 + 0.7 * made["tunnel"].uv[0][:, 0]
    for kit in small.values():
        shade([kit], [kit], 10, 0.5)
    say("shaded")
    objects = save("field", {**made, **small}, {"banks": 80, "tunnel": 72, "rim": 80, "ford": 65, "jelly": 80})
    say("size of the file", os.path.getsize(os.path.join(MESHES, "field.glb")) // 1024, "kB")
    for name, kit in {**made, **small}.items():
        v = kit.arrays()[0]
        say(name, "from", v.min(0).round(3), "to", v.max(0).round(3))
    if "--" in sys.argv:
        more = sys.argv[sys.argv.index("--") + 1:]
        views(more[0], objects, more[1].split(",") if len(more) > 1 else None)


main()
