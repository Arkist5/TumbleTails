"""Mesh building blocks for the arenas: noise, chunky stones, cliffs, tubes and lathes.
Everything is in Godot axes (+Y up, +Z toward the camera) and metres until to_object()."""
import math

import numpy as np

try:
    import bpy
    from mathutils import Vector
    from mathutils.bvhtree import BVHTree
except ImportError:
    bpy = None

TAU = math.tau


def rng(seed):
    return np.random.default_rng(seed)


# ---------------------------------------------------------------- noise
def _hash(ix, iy, iz, salt=0):
    h = (ix.astype(np.int64) * 374761393 + iy.astype(np.int64) * 668265263 + iz.astype(np.int64) * 2147483647 + salt * 974711) & 0xFFFFFFFF
    h = ((h ^ (h >> 13)) * 1274126177) & 0xFFFFFFFF
    h = ((h ^ (h >> 16)) * 2246822519) & 0xFFFFFFFF
    return ((h ^ (h >> 13)) & 0xFFFFFF) / 0xFFFFFF


def noise(p, scale=1.0, salt=0):
    """Smooth value noise, -1..1."""
    q = np.asarray(p, float) * scale
    i = np.floor(q)
    f = q - i
    f = f * f * f * (f * (f * 6 - 15) + 10)
    x, y, z = i[..., 0], i[..., 1], i[..., 2]
    out = 0
    for a in (0, 1):
        for b in (0, 1):
            for c in (0, 1):
                w = (f[..., 0] if a else 1 - f[..., 0]) * (f[..., 1] if b else 1 - f[..., 1]) * (f[..., 2] if c else 1 - f[..., 2])
                out = out + w * _hash(x + a, y + b, z + c, salt)
    return out * 2 - 1


def fbm(p, scale=1.0, octaves=4, salt=0):
    total, amp, norm = 0, 1.0, 0
    for o in range(octaves):
        total = total + amp * noise(p, scale * 2**o, salt + o * 17)
        norm += amp
        amp *= 0.5
    return total / norm


def cells(p, scale=1.0, salt=0):
    """Distance to the nearest and second nearest scattered point: chunky rock facets."""
    q = np.asarray(p, float) * scale
    i = np.floor(q)
    first = np.full(q.shape[:-1], 9.0)
    second = first.copy()
    for a in (-1, 0, 1):
        for b in (-1, 0, 1):
            for c in (-1, 0, 1):
                n = i + np.array([a, b, c])
                pt = n + np.stack([_hash(n[..., 0], n[..., 1], n[..., 2], salt + k) for k in (1, 2, 3)], -1)
                d = np.linalg.norm(pt - q, axis=-1)
                nearer = d < first
                second = np.where(nearer, first, np.minimum(second, d))
                first = np.where(nearer, d, first)
    return first, second


def smooth(a, b, x):
    t = np.clip((np.asarray(x, float) - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


# ---------------------------------------------------------------- polygons in x,z
def area(poly):
    x, z = np.asarray(poly).T
    return 0.5 * np.sum(x * np.roll(z, -1) - np.roll(x, -1) * z)


def ccw(poly):
    poly = np.asarray(poly, float)
    return poly if area(poly) > 0 else poly[::-1]


def clip(poly, point, normal):
    """Keep the side of the line that the normal points away from."""
    out = []
    n = len(poly)
    d = [(p[0] - point[0]) * normal[0] + (p[1] - point[1]) * normal[1] for p in poly]
    for i in range(n):
        j = (i + 1) % n
        if d[i] <= 0:
            out.append(poly[i])
        if (d[i] < 0 < d[j]) or (d[j] < 0 < d[i]):
            t = d[i] / (d[i] - d[j])
            out.append(np.asarray(poly[i]) + (np.asarray(poly[j]) - poly[i]) * t)
    return out


def clip_to(poly, frame):
    """Clip any polygon to a convex one."""
    frame = ccw(frame)
    for i in range(len(frame)):
        a, b = frame[i], frame[(i + 1) % len(frame)]
        e = b - a
        poly = clip(poly, a, (e[1], -e[0]))
        if len(poly) < 3:
            return []
    return poly


def inside(poly, pts, margin=0.0):
    poly = ccw(poly)
    ok = np.ones(len(pts), bool)
    for i in range(len(poly)):
        a, b = poly[i], poly[(i + 1) % len(poly)]
        e = (b - a) / np.linalg.norm(b - a)
        ok &= (pts[:, 0] - a[0]) * -e[1] + (pts[:, 1] - a[1]) * e[0] >= margin
    return ok


def flagstones(poly, size, seed, relax=5):
    """Irregular paving: relaxed Voronoi cells inside a convex outline."""
    r = rng(seed)
    poly = ccw(poly)
    count = max(3, int(area(poly) / (size * size)))
    lo, hi = poly.min(0), poly.max(0)
    pts = np.zeros((0, 2))
    while len(pts) < count:
        more = r.uniform(lo, hi, (count * 3, 2))
        pts = np.vstack([pts, more[inside(poly, more, 0.1)]])[:count]
    out = []
    for step in range(relax + 1):
        out = []
        for i, p in enumerate(pts):
            cell = [np.array(q) for q in poly]
            for k in np.argsort(np.sum((pts - p) ** 2, 1))[1:14]:
                cell = clip(cell, (p + pts[k]) / 2, pts[k] - p)
                if len(cell) < 3:
                    break
            if len(cell) >= 3:
                out.append(np.array(cell))
        if step < relax:
            pts = np.array([c.mean(0) for c in out])
    return out


def resample(poly, spacing):
    out = []
    for i in range(len(poly)):
        a, b = np.asarray(poly[i], float), np.asarray(poly[(i + 1) % len(poly)], float)
        n = max(1, int(round(np.linalg.norm(b - a) / spacing)))
        out += [a + (b - a) * k / n for k in range(n)]
    return np.array(out)


# ---------------------------------------------------------------- the kit
class Kit:
    """Collects triangles. Colour is (ao, moss, tint) for stone or plain colour for the rest.
    uv is (wear, spare) for stone and (sway, phase) for leaves."""

    def __init__(self):
        self.v, self.c, self.uv, self.f, self.n = [], [], [], [], 0

    def add(self, v, f, c=(1, 0, 0.5), uv=(0, 0)):
        v = np.asarray(v, float)
        f = np.asarray(f, int)
        self.v.append(v)
        self.c.append(np.broadcast_to(np.asarray(c, float), (len(v), 3)).copy())
        self.uv.append(np.broadcast_to(np.asarray(uv, float), (len(v), 2)).copy())
        self.f.append(f + self.n)
        self.n += len(v)

    def merge(self, other, basis=np.eye(3), at=(0, 0, 0)):
        v, f, c, uv = other.arrays()
        self.add(v @ np.asarray(basis).T + np.asarray(at), f, c, uv)

    def arrays(self):
        if not self.v:
            return np.zeros((0, 3)), np.zeros((0, 3), int), np.zeros((0, 3)), np.zeros((0, 2))
        return np.vstack(self.v), np.vstack(self.f), np.vstack(self.c), np.vstack(self.uv)


def turn(yaw=0.0, pitch=0.0, roll=0.0):
    cy, sy, cx, sx, cz, sz = math.cos(yaw), math.sin(yaw), math.cos(pitch), math.sin(pitch), math.cos(roll), math.sin(roll)
    ry = np.array([[cy, 0, sy], [0, 1, 0], [-sy, 0, cy]])
    rx = np.array([[1, 0, 0], [0, cx, -sx], [0, sx, cx]])
    rz = np.array([[cz, -sz, 0], [sz, cz, 0], [0, 0, 1]])
    return ry @ rx @ rz


_lattices = {}


def _lattice(n):
    """Surface of a box as a grid with shared corners."""
    if n in _lattices:
        return _lattices[n]
    index, pts, tris = {}, [], []

    def at(key):
        if key not in index:
            index[key] = len(pts)
            pts.append(key)
        return index[key]

    for axis in range(3):
        u, w = (axis + 1) % 3, (axis + 2) % 3
        for side in (0, n[axis]):
            for i in range(n[u]):
                for j in range(n[w]):
                    quad = []
                    for a, b in ((0, 0), (1, 0), (1, 1), (0, 1)):
                        key = [0, 0, 0]
                        key[axis], key[u], key[w] = side, i + a, j + b
                        quad.append(at(tuple(key)))
                    if side == 0:
                        quad = quad[::-1]
                    # Alternate the diagonal so chipped corners do not all fold one way.
                    if (i + j) % 2:
                        tris += [(quad[0], quad[1], quad[2]), (quad[0], quad[2], quad[3])]
                    else:
                        tris += [(quad[0], quad[1], quad[3]), (quad[1], quad[2], quad[3])]
    _lattices[n] = (np.array(pts), np.array(tris))
    return _lattices[n]


def block(kit, centre, size, basis=None, bevel=0.05, seed=0, step=0.22, chips=2, rough=0.012, tint=None, moss=0.0, warp=None):
    """One hand-cut stone: rounded edges, broken corners, slightly wavy faces."""
    r = rng(seed)
    half = np.asarray(size, float) / 2
    bevel = min(bevel, half.min() * 0.7)
    n = tuple(int(np.clip(round(s / step), 1, 7)) + 2 for s in size)
    pts, tris = _lattice(n)
    p = np.zeros((len(pts), 3))
    for a in range(3):
        line = np.concatenate([[-half[a]], np.linspace(-half[a] + bevel, half[a] - bevel, n[a] - 1), [half[a]]])
        p[:, a] = line[pts[:, a]]
    core = np.clip(p, -(half - bevel), half - bevel)
    d = p - core
    length = np.linalg.norm(d, axis=1, keepdims=True)
    p = core + d / np.maximum(length, 1e-9) * bevel
    wear = (np.sum(np.abs(d) > bevel * 0.3, axis=1) >= 2).astype(float)
    for _ in range(chips):
        corner = r.choice([-1.0, 1.0], 3)
        way = corner * r.uniform(0.25, 1.0, 3)
        way /= np.linalg.norm(way)
        cut = np.dot(way, corner * half) - r.uniform(0.25, 0.75) * min(half.min(), 0.3)
        over = p @ way - cut
        hit = over > 0
        p[hit] -= way * over[hit, None]
        wear[hit] = np.maximum(wear[hit], 0.75)
    offset = r.uniform(0, 50, 3)
    p = p + np.stack([noise(p + offset, 2.6, s) for s in (1, 2, 3)], -1) * rough * 1.6
    if warp is not None:
        p = warp(p)
    if basis is not None:
        p = p @ np.asarray(basis).T
    tint = r.uniform() if tint is None else tint
    kit.add(p + np.asarray(centre), tris, (1, moss, tint), np.stack([wear, np.zeros(len(p))], -1))


def slab(kit, poly, top, thick, seed, gap=0.028, bevel=0.05, tilt=0.012, chip=0.35, tint=None, lift=0.0, spacing=0.26):
    """A paving stone from a flat outline, with a softly dished top and knocked corners."""
    r = rng(seed)
    poly = ccw(poly)
    if area(poly) < 0.05:
        return
    middle = poly.mean(0)
    # Knock some corners off before rounding.
    cut = []
    for i in range(len(poly)):
        a, b, c = poly[i - 1], poly[i], poly[(i + 1) % len(poly)]
        s = r.uniform(0.1, 0.24) if r.uniform() < chip else 0.05
        la, lc = np.linalg.norm(a - b), np.linalg.norm(c - b)
        if min(la, lc) < 0.08:
            continue
        s = min(s, la * 0.4, lc * 0.4)
        cut += [b + (a - b) / la * s, b + (c - b) / lc * s * r.uniform(0.6, 1.3) * 0.9]
    if len(cut) < 3:
        return
    ring = resample(np.array(cut), spacing)
    m = len(ring)
    away = middle - ring
    reach = np.linalg.norm(away, axis=1, keepdims=True)
    away /= np.maximum(reach, 1e-6)
    lean = r.uniform(-tilt, tilt, 2)
    size = math.sqrt(area(poly))
    rows, wears = [], []
    wave = r.uniform(0, 40)

    def row(inset, drop, wear):
        q = ring + away * np.minimum(gap + inset, reach * 0.9)
        y = top + lift - drop + (q - middle) @ lean
        if inset > bevel:
            y = y + noise(np.stack([q[:, 0], np.full(m, wave), q[:, 1]], -1), 1.7) * 0.012
        rows.append(np.stack([q[:, 0], y, q[:, 1]], -1))
        wears.append(np.full(m, wear))

    ragged = noise(np.stack([ring[:, 0], np.full(m, wave), ring[:, 1]], -1), 3.5) * 0.014
    ring = ring + away * (ragged[:, None] + 0.006)
    row(0.012, thick, 0.0)
    row(0.0, bevel * 1.25, 0.35)
    row(bevel * 0.28, bevel * 0.42, 1.0)
    row(bevel, 0.0, 0.8)
    row(max(bevel * 2.2, size * 0.2), 0.0, 0.0)
    v = np.vstack(rows + [np.array([[middle[0], top + lift + noise(np.array([[middle[0], wave, middle[1]]]), 1.7)[0] * 0.012, middle[1]]])])
    faces = []
    for k in range(len(rows) - 1):
        for i in range(m):
            j = (i + 1) % m
            a, b, c, d = k * m + i, k * m + j, (k + 1) * m + j, (k + 1) * m + i
            faces += [(a, c, b), (a, d, c)]
    last = (len(rows) - 1) * m
    faces += [(last + i, m * len(rows), last + (i + 1) % m) for i in range(m)]
    tint = r.uniform() if tint is None else tint
    kit.add(v, faces, (1, 0, tint), np.stack([np.concatenate(wears + [[0.0]]), np.zeros(len(v))], -1))


def wall(kit, a, b, top, bottom, seed, depth=0.5, course=0.46, length=0.95, step=0.24, chips=2, out=0.0, skip=0.0):
    """Courses of blocks along an edge; a and b in the order ccw() gives, so the solid side is inside the outline."""
    r = rng(seed)
    a, b = np.asarray(a, float), np.asarray(b, float)
    along = b - a
    total = np.linalg.norm(along)
    along /= total
    outward = np.array([along[1], -along[0]])
    yaw = math.atan2(-along[1], along[0])
    y = top
    row = 0
    while y > bottom + 0.12:
        h = min(course * r.uniform(0.82, 1.2), y - bottom)
        if y - h - bottom < 0.2:
            h = y - bottom
        x = 0.0
        first = True
        while x < total - 0.02:
            w = length * r.uniform(0.6, 1.35) * (0.55 if first and row % 2 else 1)
            if total - x - w < 0.35:
                w = total - x
            first = False
            if r.uniform() >= skip:
                poke = r.uniform(-0.035, 0.03) + out
                middle = a + along * (x + w / 2) + outward * (poke - depth / 2)
                spin = turn(yaw + r.normal(0, 0.014), r.normal(0, 0.014), r.normal(0, 0.01))
                block(kit, (middle[0], y - h / 2, middle[1]), (w - 0.025, h - 0.022, depth), spin, bevel=r.uniform(0.04, 0.075), seed=int(r.integers(1 << 30)), step=step, chips=chips)
            x += w
        y -= h
        row += 1


def cliff(kit, poly, top, bottom, seed, taper=0.72, lumps=0.34, spacing=0.3, rise=0.3, inset=0.12, tint=0.35):
    """Natural rock under the masonry: stacked, faceted, narrowing into the mist."""
    poly = ccw(poly)
    ring = resample(poly, spacing)
    middle = ring.mean(0)
    m = len(ring)
    levels = np.arange(top, bottom - rise, -rise)
    rows = []
    for k, y in enumerate(levels):
        t = (top - y) / (top - bottom)
        shrink = 1 - (1 - taper) * t**1.2
        flat = middle + (ring - middle) * shrink
        p = np.stack([flat[:, 0], np.full(m, y), flat[:, 1]], -1)
        p[:, 1] += noise(p, 0.9, seed) * rise * 0.35 * (k > 0)
        away = flat - middle
        away /= np.linalg.norm(away, axis=1, keepdims=True)
        near, far = cells(p * np.array([1, 0.75, 1]), 0.85, seed)
        layer = np.modf(p[:, 1] * 0.7 + noise(p, 0.35, seed + 5) * 0.8 + 50)[0]
        joint = smooth(0.16, 0.0, far - near)
        push = (0.45 - near) * lumps * 1.5 - joint * lumps * 0.55 + (0.5 - layer) * 0.34 + noise(p, 2.2, seed + 9) * 0.05 - inset
        if k == 0:
            push = np.minimum(push, -inset)
        p[:, 0] += away[:, 0] * push
        p[:, 2] += away[:, 1] * push
        rows.append(p)
    v = np.vstack(rows + [np.array([[middle[0], levels[-1], middle[1]], [middle[0], levels[0], middle[1]]])])
    faces = []
    for k in range(len(rows) - 1):
        for i in range(m):
            j = (i + 1) % m
            a, b, c, d = k * m + i, k * m + j, (k + 1) * m + j, (k + 1) * m + i
            faces += [(a, b, c), (a, c, d)] if (i + k) % 2 else [(a, b, d), (b, c, d)]
    faces += [((len(rows) - 1) * m + i, (len(rows) - 1) * m + (i + 1) % m, len(v) - 2) for i in range(m)]
    faces += [((i + 1) % m, i, len(v) - 1) for i in range(m)]
    kit.add(v, faces, (1, 0, tint), (0.15, 1))


def tube(kit, path, radii, sides=8, colour=(1, 0, 0.5), uv=(0, 0), bumps=0.0, seed=0, caps=True, squash=1.0):
    path = np.asarray(path, float)
    radii = np.broadcast_to(np.asarray(radii, float), (len(path),))
    ahead = np.gradient(path, axis=0)
    ahead /= np.linalg.norm(ahead, axis=1, keepdims=True)
    side = np.cross(ahead[0], [0.0, 1.0, 0.01] if abs(ahead[0][1]) < 0.9 else [1.0, 0, 0])
    side /= np.linalg.norm(side)
    v = []
    for i, p in enumerate(path):
        side = side - ahead[i] * np.dot(side, ahead[i])
        side /= np.linalg.norm(side)
        up = np.cross(side, ahead[i])
        turn_by = np.linspace(0, TAU, sides, endpoint=False)
        ring = p + radii[i] * (np.outer(np.cos(turn_by), side) + np.outer(np.sin(turn_by), up) * squash)
        v.append(ring)
    v = np.vstack(v)
    if bumps:
        middle = np.repeat(path, sides, 0)
        v = middle + (v - middle) * (1 + bumps * noise(v, 3.0, seed)[:, None])
    faces = []
    for k in range(len(path) - 1):
        for i in range(sides):
            j = (i + 1) % sides
            a, b, c, d = k * sides + i, k * sides + j, (k + 1) * sides + j, (k + 1) * sides + i
            faces += [(a, c, b), (a, d, c)]
    if caps:
        v = np.vstack([v, path[:1], path[-1:]])
        last = (len(path) - 1) * sides
        faces += [(i, (i + 1) % sides, len(v) - 2) for i in range(sides)]
        faces += [(last + (i + 1) % sides, last + i, len(v) - 1) for i in range(sides)]
    kit.add(v, faces, colour, uv)


def lathe(kit, profile, sides=32, colour=(1, 0, 0.5), uv=(0, 0), shape=None):
    """profile: (radius, height) from the bottom up. shape may move points: f(v, angle, row)."""
    profile = np.asarray(profile, float)
    angles = np.linspace(0, TAU, sides, endpoint=False)
    v = np.array([[r * math.cos(a), y, r * math.sin(a)] for r, y in profile for a in angles])
    if shape is not None:
        v = shape(v, np.tile(angles, len(profile)), np.repeat(np.arange(len(profile)), sides))
    faces = []
    for k in range(len(profile) - 1):
        for i in range(sides):
            j = (i + 1) % sides
            a, b, c, d = k * sides + i, k * sides + j, (k + 1) * sides + j, (k + 1) * sides + i
            faces += [(a, c, b), (a, d, c)]
    kit.add(v, faces, colour, uv)


# ---------------------------------------------------------------- shading data
def triangle_normals(v, f):
    n = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])
    return n


def vertex_normals(v, f):
    n = triangle_normals(v, f)
    out = np.zeros_like(v)
    for k in range(3):
        np.add.at(out, f[:, k], n)
    return out / np.maximum(np.linalg.norm(out, axis=1, keepdims=True), 1e-9)


def hemisphere(count, seed=3):
    i = np.arange(count) + 0.5
    phi = np.arccos(1 - i / count * 0.92)
    a = math.pi * (1 + 5**0.5) * i
    return np.stack([np.sin(phi) * np.cos(a), np.cos(phi), np.sin(phi) * np.sin(a)], -1)


def ambient(v, n, tree, rays=20, reach=1.6, seed=1):
    """How open to the sky each point is, 0..1, with nearer blockers counting more."""
    dirs = hemisphere(rays)
    r = rng(seed)
    out = np.ones(len(v))
    helper = np.where(np.abs(n[:, 1:2]) < 0.95, np.array([[0.0, 1, 0]]), np.array([[1.0, 0, 0]]))
    t = np.cross(helper, n)
    t /= np.maximum(np.linalg.norm(t, axis=1, keepdims=True), 1e-9)
    b = np.cross(n, t)
    spins = r.uniform(0, TAU, len(v))
    cast = tree.ray_cast
    for i in range(len(v)):
        c, s = math.cos(spins[i]), math.sin(spins[i])
        dx = dirs[:, 0] * c - dirs[:, 2] * s
        dz = dirs[:, 0] * s + dirs[:, 2] * c
        world = dx[:, None] * t[i] + dirs[:, 1:2] * n[i] + dz[:, None] * b[i]
        start = Vector(v[i] + n[i] * 0.015)
        blocked = 0.0
        for d in world:
            hit = cast(start, Vector(d), reach)
            if hit[3] is not None:
                blocked += 1 - (hit[3] / reach) ** 1.5 * 0.85
        out[i] = 1 - blocked / rays
    return out


def tree_of(kits):
    v, f, n = [], [], 0
    for kit in kits:
        a, b, _, _ = kit.arrays()
        v.append(a)
        f.append(b + n)
        n += len(a)
    return BVHTree.FromPolygons(np.vstack(v).tolist(), np.vstack(f).tolist())


def to_object(name, kit, sharp=38.0, weighted=True):
    v, f, c, uv = kit.arrays()
    mesh = bpy.data.meshes.new(name)
    flipped = np.stack([v[:, 0], -v[:, 2], v[:, 1]], -1)
    mesh.from_pydata(flipped.tolist(), [], f.tolist())
    colour = mesh.color_attributes.new("Col", "FLOAT_COLOR", "POINT")
    colour.data.foreach_set("color", np.hstack([np.clip(c, 0, 1), np.ones((len(c), 1))]).astype(np.float32).ravel())
    mesh.color_attributes.active_color = colour
    layer = mesh.uv_layers.new(name="UVMap")
    loops = np.zeros(len(mesh.loops), np.int32)
    mesh.loops.foreach_get("vertex_index", loops)
    layer.data.foreach_set("uv", uv[loops].astype(np.float32).ravel())
    mesh.polygons.foreach_set("use_smooth", np.ones(len(mesh.polygons), bool))
    if sharp < 180:
        mesh.set_sharp_from_angle(angle=math.radians(sharp))
    mesh.update()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    if weighted:
        mod = obj.modifiers.new("weighted", "WEIGHTED_NORMAL")
        mod.keep_sharp = True
        mod.weight = 60
    return obj


def export(path, objects):
    bpy.ops.object.select_all(action="DESELECT")
    for obj in objects:
        obj.select_set(True)
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True, export_yup=True, export_apply=True, export_animations=False,
                              export_materials="NONE", export_vertex_color="ACTIVE", export_all_vertex_colors=False, export_active_vertex_color_when_no_material=True,
                              export_tangents=False)
