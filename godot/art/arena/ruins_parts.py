"""The pieces with a character of their own: arch, bell, statue, tree, reliefs, props, far islands."""
import math

import bpy
import numpy as np

from kit import *  # noqa: F403

LINE = (0.12, -3, 0.2)
BRONZE, IRON, WOOD, ROPE = (1, 0.0, 0.5), (1, 0.33, 0.3), (1, 0.66, 0.5), (1, 1.0, 0.6)


def ground_plane(y):
    kit = Kit()
    kit.add([[-60, y, -60], [60, y, -60], [60, y, 60], [-60, y, 60]], [[0, 2, 1], [0, 3, 2]])
    return kit


# ---------------------------------------------------------------- pictures as height
def ellipse(x, y, cx, cy, rx, ry, turn_by=0.0):
    c, s = math.cos(turn_by), math.sin(turn_by)
    dx, dy = x - cx, y - cy
    u, w = (dx * c + dy * s) / rx, (-dx * s + dy * c) / ry
    return 1 - np.sqrt(u * u + w * w)


ANIMALS = {
    "bun": [(-0.05, -0.12, 0.3, 0.22, 0.1), (0.24, 0.12, 0.17, 0.15, 0), (0.2, 0.36, 0.055, 0.2, 0.2), (0.32, 0.35, 0.055, 0.19, -0.15), (-0.34, -0.06, 0.09, 0.09, 0), (0.18, -0.3, 0.14, 0.06, 0), (-0.14, -0.31, 0.2, 0.07, 0)],
    "fox": [(-0.02, -0.08, 0.27, 0.15, 0.08), (0.27, 0.12, 0.16, 0.12, -0.1), (0.4, 0.07, 0.1, 0.05, -0.2), (0.2, 0.26, 0.05, 0.11, 0.25), (0.31, 0.26, 0.05, 0.11, -0.1), (-0.34, 0.1, 0.12, 0.27, 0.55), (0.14, -0.28, 0.05, 0.15, 0.1), (-0.17, -0.28, 0.05, 0.15, -0.1), (0.05, -0.27, 0.045, 0.14, 0.2)],
    "bear": [(-0.04, -0.04, 0.32, 0.23, 0), (0.28, 0.13, 0.17, 0.16, 0), (0.17, 0.28, 0.07, 0.07, 0), (0.36, 0.28, 0.07, 0.07, 0), (0.17, -0.28, 0.09, 0.14, 0), (-0.22, -0.28, 0.1, 0.14, 0), (0.4, 0.08, 0.08, 0.06, 0)],
    "duck": [(-0.05, -0.12, 0.31, 0.18, 0.12), (0.2, 0.18, 0.14, 0.14, 0), (0.36, 0.16, 0.1, 0.04, -0.05), (-0.36, 0.0, 0.12, 0.07, 0.6), (-0.06, -0.08, 0.18, 0.09, 0.2), (0.12, 0.02, 0.1, 0.16, -0.2)],
    "cat": [(-0.06, -0.06, 0.26, 0.17, 0), (0.25, 0.14, 0.15, 0.13, 0), (0.17, 0.29, 0.045, 0.09, 0.25), (0.33, 0.29, 0.045, 0.09, -0.25), (-0.36, 0.18, 0.05, 0.24, 0.2), (0.12, -0.27, 0.05, 0.14, 0), (-0.22, -0.27, 0.05, 0.14, 0), (-0.13, -0.27, 0.05, 0.13, 0.1)],
}


def picture(x, y, animal):
    """Raised height of a carved animal on a unit panel."""
    best = np.full(x.shape, -1.0)
    for shape in ANIMALS[animal]:
        best = np.maximum(best, ellipse(x, y, *shape))
    body = smooth(0.0, 0.32, best) * 0.75 + smooth(0.0, 0.9, best) * 0.35
    eye = ellipse(x, y, 0.29, 0.16, 0.022, 0.03)
    body -= smooth(0, 0.4, eye) * 0.4
    r = np.hypot(x + 0.02, y - 0.02)
    a = np.arctan2(y, x)
    swirl = smooth(0.55, 0.95, np.cos(r * 34 + a * 2)) * 0.16 * (best < -0.12) * smooth(0.62, 0.4, r)
    return body + swirl


def panel(kit, at, yaw, w, h, animal, seed, mirrored=False):
    spin = turn(yaw)
    block(kit, np.asarray(at) - spin @ np.array([0, 0, 0.16]), (w + 0.22, h + 0.2, 0.3), spin, bevel=0.06, seed=seed, step=0.25, chips=3)
    nx, ny = 46, 34
    gx, gy = np.meshgrid(np.linspace(-0.5, 0.5, nx), np.linspace(-0.5, 0.5, ny))
    height = picture(-gx if mirrored else gx, gy, animal) * 0.085
    edge = np.minimum(0.5 - np.abs(gx), (0.5 - np.abs(gy)) * h / w)
    frame = smooth(0.0, 0.02, edge) * smooth(0.075, 0.05, edge)
    height = np.where(edge < 0.075, frame * 0.055, height * smooth(0.075, 0.11, edge))
    p = np.stack([gx * w, gy * h, height - 0.005], -1).reshape(-1, 3)
    p += np.stack([noise(p + seed, 4, 1), noise(p + seed, 4, 2), noise(p + seed, 7, 3) * 0.7], -1) * 0.008
    index = np.arange(nx * ny).reshape(ny, nx)
    a, b, c, d = index[:-1, :-1].ravel(), index[:-1, 1:].ravel(), index[1:, 1:].ravel(), index[1:, :-1].ravel()
    f = np.vstack([np.stack([a, b, c], -1), np.stack([a, c, d], -1)])
    wear = smooth(0.03, 0.09, height).ravel()
    kit.add(p @ spin.T + np.asarray(at), f, (1, -0.4, 0.62), np.stack([wear * 0.7, np.zeros(len(p))], -1))


def friezes(stone, chunks):
    by_id = {c["id"]: np.array(c["poly"], float) for c in chunks}

    def along(name, a, b, animals, y=-0.98, w=1.15, h=0.86, out=0.06, seed=0):
        a, b = np.array(a, float), np.array(b, float)
        way = (b - a) / np.linalg.norm(b - a)
        outward = np.array([-way[1], way[0]])
        yaw = math.atan2(outward[0], outward[1])
        for i, animal in enumerate(animals):
            p = a + (b - a) * (i + 0.5) / len(animals) + outward * out
            panel(stone[name], (p[0], y, p[1]), yaw, w, h, animal, seed + i, mirrored=i % 2 == 1)

    along("front", (-2.9, 6.2), (0, 6.6), ["fox", "bun"], seed=900)
    along("front", (0, 6.6), (2.9, 6.2), ["bear", "duck"], seed=905)
    along("front_left", (-6.8, 5.6), (-2.9, 6.2), ["duck", "cat", "bear"], w=1.0, seed=910)
    along("front_right", (2.9, 6.2), (7.2, 5.2), ["bun", "fox", "cat"], w=1.1, seed=915)
    along("core", (-2.6, 3.2), (2.6, 3.2), ["bear", "fox", "bun", "duck"], w=1.0, seed=920)
    along("shelf", (7.17, 4.6), (10.9, 4.5), ["cat", "bear"], y=0.75, w=1.25, h=0.95, seed=925)
    along("shrine", (4.6, 0.4), (7.0, 0.9), ["fox"], y=2.35, w=1.35, h=1.0, seed=930)
    along("west", (-6.9, 0.88), (-4.6, 0.4), ["bun"], y=0.82, w=1.2, h=0.9, seed=935)


def medallion(kit, at, radius):
    """The heart of the court: a carved paw inside a ring of bells and rays."""
    rows, sides = 40, 120
    rr = np.concatenate([np.linspace(0.02, 0.985, rows), [1.0]]) * radius
    aa = np.linspace(0, TAU, sides, endpoint=False)
    r, a = np.meshgrid(rr, aa, indexing="ij")
    x, z = r * np.cos(a), r * np.sin(a)
    u, w = x / radius, -z / radius
    h = np.zeros_like(r)
    pad = np.maximum.reduce([ellipse(u, w, 0, -0.13, 0.24, 0.19), ellipse(u, w, -0.1, -0.2, 0.13, 0.12), ellipse(u, w, 0.1, -0.2, 0.13, 0.12)])
    toes = np.maximum.reduce([ellipse(u, w, -0.27, 0.07, 0.085, 0.115, 0.35), ellipse(u, w, -0.1, 0.23, 0.09, 0.125, 0.1), ellipse(u, w, 0.1, 0.23, 0.09, 0.125, -0.1), ellipse(u, w, 0.27, 0.07, 0.085, 0.115, -0.35)])
    h += smooth(0.0, 0.3, np.maximum(pad, toes)) * 0.03
    q = r / radius
    for ring in (0.52, 0.58, 0.86, 0.93):
        h -= smooth(0.016, 0.004, np.abs(q - ring)) * 0.03
    rays = np.abs(((a / TAU * 24) % 1) - 0.5) * 2
    h += smooth(0.6, 0.62, q) * smooth(0.84, 0.82, q) * smooth(0.25, 0.5, rays * smooth(0.95, 0.55, q) + 0.12) * 0.02
    crack = np.abs(noise(np.stack([x, np.zeros_like(x), z], -1), 1.3, 8) - 0.15)
    h -= smooth(0.03, 0.0, crack) * 0.03
    y = h - 0.012 + noise(np.stack([x, np.zeros_like(x), z], -1), 2.4, 4) * 0.006
    y[-1] -= 0.05
    v = np.stack([x + at[0], y + at[1], z + at[2]], -1).reshape(-1, 3)
    f = []
    for k in range(rows):
        for i in range(sides):
            j = (i + 1) % sides
            p, s, t, o = k * sides + i, k * sides + j, (k + 1) * sides + j, (k + 1) * sides + i
            f += [(p, s, t), (p, t, o)]
    wear = smooth(0.008, 0.028, h).reshape(-1)
    kit.add(v, f, (1, -0.45, 0.72), np.stack([wear * 0.8, np.zeros(len(v))], -1))


def fluted(kit, start, end, radius, flat=None, seed=0, sides=90, ragged=(0.0, 0.0), flutes=15, spacing=0.22, tint=0.7):
    """A length of column. `flat` planes the top off at that distance from the axis, as if worn by feet."""
    start, end = np.asarray(start, float), np.asarray(end, float)
    length = np.linalg.norm(end - start)
    along = (end - start) / length
    side = np.cross(along, [0, 1.0, 0]) if abs(along[1]) < 0.9 else np.array([1.0, 0, 0])
    side /= np.linalg.norm(side)
    up = np.cross(side, along)
    n = max(5, int(length / spacing))
    ts = np.concatenate([[0.0, 0.05], np.linspace(0.14, length - 0.14, n), [length - 0.05, length]])
    aa = np.linspace(0, TAU, sides, endpoint=False)
    rows, wears = [], []
    for k, t in enumerate(ts):
        lip = min(t, length - t)
        r = radius * (1 - 0.1 * smooth(0.18, 0.24, lip) * np.abs(np.cos(aa * flutes / 2)) ** 0.6)
        r = r - (0.09 if lip <= 0 else 0.03 if lip < 0.06 else 0)
        x, y = np.cos(aa) * r, np.sin(aa) * r
        if flat is not None:
            y = np.minimum(y, flat + noise(np.stack([x, np.full(sides, t), np.zeros(sides)], -1), 1.8, seed) * 0.02)
        far = np.full(sides, t)
        for end_at, amount in ((0.0, ragged[0]), (length, ragged[1])):
            if amount:
                bite = (noise(np.stack([x, y, np.full(sides, end_at + seed)], -1), 1.6, 3) * 0.5 + 0.5) * amount
                near = 1 - np.clip(abs(t - end_at) / 0.8, 0, 1)
                far = far + (bite if end_at == 0 else -bite) * near
        p = start + np.outer(far, along) + np.outer(x, side) + np.outer(y, up)
        p += np.stack([noise(p, 1.9, s + seed) for s in (1, 2, 3)], -1) * 0.018
        rows.append(p)
        wears.append(np.full(sides, 0.9 if lip < 0.1 else 0.0) + 0.45 * (np.abs(np.cos(aa * flutes / 2)) < 0.3))
    v = np.vstack(rows)
    f = []
    for k in range(len(ts) - 1):
        for i in range(sides):
            j = (i + 1) % sides
            a, b, c, d = k * sides + i, k * sides + j, (k + 1) * sides + j, (k + 1) * sides + i
            f += [(a, c, b), (a, d, c)]
    m = len(v)
    v = np.vstack([v, rows[0].mean(0)[None], rows[-1].mean(0)[None]])
    f += [(i, (i + 1) % sides, m) for i in range(sides)]
    f += [((len(ts) - 1) * sides + (i + 1) % sides, (len(ts) - 1) * sides + i, m + 1) for i in range(sides)]
    kit.add(v, f, (1, 0.0, tint), np.stack([np.concatenate([np.concatenate(wears), [0, 0]]).clip(0, 1), np.zeros(len(v))], -1))


def bridge(data):
    a, b = np.array(data["from"], float), np.array(data["to"], float)
    along = (b - a) / np.linalg.norm(b - a)
    up = np.cross([0, 0, 1.0], along)
    start, end = a - along * data["tail"], b + along * data["tail"]
    flat = data["radius"] * 0.86
    out = []
    for i in range(data["drums"]):
        kit = Kit()
        p, q = [start + (end - start) * t / data["drums"] for t in (i, i + 1)]
        fluted(kit, p + along * 0.015 - up * flat, q - along * 0.015 - up * flat, data["radius"] + 0.03, flat=flat, seed=20 + i)
        out.append(kit)
    return out


def drum_stub(kit, at, radius, height):
    fluted(kit, at + np.array([0, -0.1, 0]), at + np.array([0, height, 0]), radius, seed=44, ragged=(0, 0.0), spacing=0.16)
    block(kit, at + [0, 0.06, 0], (radius * 2.16, 0.2, radius * 2.16), turn(0.3), bevel=0.05, seed=45, step=0.25, chips=4)


# ---------------------------------------------------------------- the arch, the statue, the tree
def spire(kit, x, z, top, radius, seed, bottom=-8.4, sides=9, taper=0.6, tint=0.4, spacing=0.5, lumps=0.45):
    r = rng(seed)
    poly = [(x + math.cos(TAU * k / sides) * radius * r.uniform(0.82, 1.15), z + math.sin(TAU * k / sides) * radius * r.uniform(0.82, 1.15)) for k in range(sides)]
    cliff(kit, np.array(poly), top, bottom, seed, taper=taper, lumps=lumps, spacing=spacing, inset=0.05, tint=tint)
    return poly


def arch(kit, metal, data):
    pier, tip = np.array(data["pier"], float), np.array(data["tip"], float)
    along = tip - pier
    span = np.linalg.norm(along)
    along /= span
    yaw = math.atan2(-along[1], along[0])
    face = turn(yaw)
    r = rng(31)
    spire(kit, pier[0] - 0.2, pier[1] - 0.2, 0.9, 2.5, 32, taper=0.75)
    for k in range(3):
        block(kit, (pier[0], 0.75 + k * 0.26, pier[1]), (3.0 - k * 0.36, 0.42, 2.7 - k * 0.32), face, bevel=0.08, seed=33 + k, step=0.24, chips=6)
    y, k = 1.45, 0
    while y < data["spring"] - 0.05:
        h = min(r.uniform(0.5, 0.66), data["spring"] - y)
        split = r.uniform(-0.25, 0.25)
        for s, w in ((-1, 0.95 + split), (1, 0.95 - split)):
            middle = np.array([(split + s * w) / 2 * 1.0, 0, 0]) if k % 2 == 0 else np.array([0, 0, (split + s * w) / 2 * 0.84])
            size = (w - 0.02, h - 0.02, 1.62) if k % 2 == 0 else (1.86, h - 0.02, w * 0.84 - 0.02)
            block(kit, np.array([pier[0], y + h / 2, pier[1]]) + face @ middle, size, face @ turn(r.normal(0, 0.012)), bevel=0.06, seed=int(r.integers(1 << 30)), step=0.2, chips=3)
        y += h
        k += 1
    for k, (w, h) in enumerate([(2.2, 0.2), (2.42, 0.22)]):
        block(kit, (pier[0], data["spring"] + 0.1 + k * 0.2, pier[1]), (w, h, w * 0.88), face, bevel=0.05, seed=60 + k, step=0.22, chips=3)
    spring, rise = data["spring"] + 0.35, data["crown"] - data["spring"] - 0.35

    def at(t):
        a = math.pi / 2 * t
        return np.array([span * (1 - math.cos(a)), spring + rise * math.sin(a)])

    count = 15
    for k in range(count):
        t0, t1 = k / count * 1.035, (k + 1) / count * 1.035
        p, q = at(t0), at(t1)
        middle = (p + q) / 2
        way = (q - p) / np.linalg.norm(q - p)
        tilt = math.atan2(way[1], way[0])
        deep = 1.24 - 0.36 * t1
        thick = 1.42 - 0.3 * t1
        long = np.linalg.norm(q - p)

        def wedge(v, long=long, deep=deep):
            v = v.copy()
            v[:, 0] *= 1 + 0.16 * v[:, 1] / deep * min(1.0, long)
            return v

        centre = np.array([pier[0] + along[0] * middle[0], middle[1], pier[1] + along[1] * middle[0]])
        lump = 0.05 if k % 3 == 1 else 0.0
        block(kit, centre, (long + 0.06, deep + lump, thick + lump), face @ turn(0, 0, tilt), bevel=0.075, seed=70 + k, step=0.17, chips=7 if k > count - 3 else 3, rough=0.02, warp=wedge)
        # An inner moulding gives the curve a clean line.
        block(kit, centre + face @ turn(0, 0, tilt) @ np.array([0, -deep / 2 + 0.02, 0]), (long + 0.03, 0.16, thick * 0.55), face @ turn(0, 0, tilt), bevel=0.05, seed=170 + k, step=0.3, chips=1)
    for k in range(4):
        end = at(1.04)
        p = np.array([pier[0] + along[0] * (end[0] + 0.12), end[1] + 0.2 - k * 0.2, pier[1] + along[1] * (end[0] + 0.12)])
        block(kit, p + face @ np.array([r.uniform(-0.05, 0.12), 0, r.uniform(-0.35, 0.35)]), (r.uniform(0.3, 0.55), 0.26, r.uniform(0.35, 0.6)), face @ turn(r.uniform(-0.5, 0.5), r.uniform(-0.4, 0.4), r.uniform(-0.4, 0.4)), bevel=0.05, seed=190 + k, step=0.15, chips=4)
    # An iron strap round the crown carries the chain.
    crown = np.array([0.0, 9.32, -2.7])
    for shift in (-0.27, 0.27):
        hoop = []
        for a in np.linspace(0, TAU, 25):
            c, s = math.cos(a), math.sin(a)
            squared = lambda v: math.copysign(abs(v) ** 0.35, v)
            hoop.append(crown + face @ np.array([shift, squared(s) * 0.56, squared(c) * 0.68]))
        tube(metal, hoop, 0.055, 6, IRON, caps=False)
    tube(metal, [crown + face @ np.array([-0.32, -0.57, 0]), crown + face @ np.array([0.32, -0.57, 0])], 0.06, 8, IRON)
    tube(metal, [crown + np.array([0, -0.5, 0]), crown + np.array([0, -0.62, 0])], 0.09, 8, IRON)


def blob(shapes, voxel, keep, smooth_by=6):
    """Fuse ellipsoids into one carved form: (x, y, z, rx, ry, rz, pitch, roll)."""
    meshes = []
    for x, y, z, rx, ry, rz, *angles in shapes:
        bpy.ops.mesh.primitive_uv_sphere_add(segments=28, ring_count=18)
        obj = bpy.context.object
        v = np.zeros(len(obj.data.vertices) * 3)
        obj.data.vertices.foreach_get("co", v)
        v = v.reshape(-1, 3)[:, [0, 2, 1]] * [1, 1, -1]
        v = (v * [rx, ry, rz]) @ turn(0, *(angles or (0, 0))).T + [x, y, z]
        obj.data.vertices.foreach_set("co", np.stack([v[:, 0], -v[:, 2], v[:, 1]], -1).ravel())
        meshes.append(obj)
    bpy.ops.object.select_all(action="DESELECT")
    for obj in meshes:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = meshes[0]
    bpy.ops.object.join()
    obj = bpy.context.object
    remesh = obj.modifiers.new("fuse", "REMESH")
    remesh.mode, remesh.voxel_size = "VOXEL", voxel
    soft = obj.modifiers.new("soft", "SMOOTH")
    soft.iterations, soft.factor = smooth_by, 0.5
    thin = obj.modifiers.new("thin", "DECIMATE")
    thin.ratio = keep
    tri = obj.modifiers.new("tri", "TRIANGULATE")
    done = bpy.data.meshes.new_from_object(obj.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    v = np.zeros(len(done.vertices) * 3)
    done.vertices.foreach_get("co", v)
    v = v.reshape(-1, 3)
    f = np.array([list(p.vertices) for p in done.polygons])
    bpy.data.objects.remove(obj)
    return np.stack([v[:, 0], v[:, 2], -v[:, 1]], -1), f


def statue(kit, at, yaw, size):
    """A stone guardian: a round, dozing bear-cat with its paws on its belly and a bell at its neck."""
    both = lambda x, *rest: [(x, *rest), (-x, *rest[:-1], -rest[-1]) if len(rest) == 7 else (-x, *rest)]
    shapes = [(0, 0.95, 0, 1.12, 1.05, 0.98), (0, 0.5, 0.05, 1.25, 0.6, 1.1), (0, 2.12, 0.1, 0.95, 0.76, 0.8), (0, 1.93, 0.66, 0.36, 0.24, 0.3)]
    shapes += both(0.62, 2.78, 0.0, 0.27, 0.36, 0.17, 0.0, -0.35)
    shapes += both(0.72, 1.98, 0.42, 0.3, 0.24, 0.3)
    shapes += both(0.8, 1.15, 0.5, 0.27, 0.56, 0.3, 0.75, 0.55)
    shapes += both(0.34, 0.98, 0.96, 0.24, 0.17, 0.19)
    shapes += both(0.72, 0.24, 0.92, 0.38, 0.28, 0.42)
    for toe in (0.52, 0.72, 0.91):
        shapes += both(toe, 0.17, 1.3, 0.115, 0.13, 0.13)
    v, f = blob(shapes, 0.05, 0.36)
    face = BVHTree.FromPolygons(v.tolist(), f.tolist())
    n = vertex_normals(v, f)
    v = v - n * (fbm(v, 2.2, 3, 5) * 0.022)[:, None]
    wear = np.clip(0.3 + 0.8 * noise(v, 1.5, 9), 0, 1) * 0.5
    spin = turn(yaw)
    kit.add(v * size @ spin.T + at, f, (1, 0.3, 0.66), np.stack([wear, np.zeros(len(v))], -1))

    def inlay(points, thick):
        """A dark carved line laid on the body, so it stays crisp from far off."""
        path = []
        for x, y in points:
            hit = face.ray_cast(Vector((x, y, 4)), Vector((0, 0, -1)))[0]
            if hit is not None:
                path.append(np.array(hit) + [0, 0, -thick * 0.25])
        taper = np.sin(np.linspace(0.25, math.pi - 0.25, len(path))) ** 0.5
        tube(kit, np.array(path) * size @ spin.T + at, thick * size * taper, 7, LINE)

    for side in (-1, 1):
        inlay([(side * 0.4 + 0.19 * math.cos(t), 2.2 - 0.13 * math.sin(t)) for t in np.linspace(0.1, math.pi - 0.1, 13)], 0.034)
        inlay([(side * (0.02 + 0.1 * (1 - math.cos(t))), 1.93 - 0.09 * math.sin(t)) for t in np.linspace(0.1, math.pi - 0.2, 9)], 0.022)
    inlay([(x, 2.06 - abs(x) * 0.35) for x in np.linspace(-0.1, 0.1, 7)], 0.05)
    inlay([(t * 0.031 * math.cos(t), 0.66 + t * 0.031 * math.sin(t)) for t in np.linspace(0.6, 11.5, 60)], 0.026)


def leaf(kit, at, way, up, length, width, colour, sway, phase, fold=0.25):
    way = way / np.linalg.norm(way)
    side = np.cross(way, up)
    side /= max(np.linalg.norm(side), 1e-6)
    lift = np.cross(side, way)
    p = np.array([at, at + way * length * 0.42 + side * width / 2 + lift * width * fold, at + way * length, at + way * length * 0.42 - side * width / 2 + lift * width * fold])
    kit.add(p, [(0, 1, 2), (0, 2, 3)], colour, [(sway * 0.6, phase), (sway, phase), (sway * 1.2, phase), (sway, phase)])


def round_leaf(kit, at, way, up, length, width, colour, sway, phase):
    """A soft oval, cupped and drooping at the tip."""
    way = way / np.linalg.norm(way)
    side = np.cross(way, up)
    side /= max(np.linalg.norm(side), 1e-6)
    lift = np.cross(side, way)
    line = [(0, 0), (0.36, 0.2), (0.5, 0.5), (0.33, 0.82), (0, 1), (-0.33, 0.82), (-0.5, 0.5), (-0.36, 0.2)]
    p = [at + side * x * width + way * y * length + lift * (0.3 * abs(x) * width - 0.28 * y * y * length) for x, y in line]
    kit.add(p, [(0, 1, 7), (1, 2, 7), (2, 6, 7), (2, 3, 6), (3, 5, 6), (3, 4, 5)], colour, [(sway * (0.6 + 0.6 * y), phase) for _, y in line])


CORAL = np.array([[0.80, 0.20, 0.10], [0.90, 0.34, 0.11], [0.72, 0.12, 0.12], [0.96, 0.50, 0.16], [0.62, 0.10, 0.13]])
IVY = np.array([[0.09, 0.22, 0.12], [0.14, 0.30, 0.13], [0.07, 0.19, 0.13], [0.21, 0.36, 0.13]])


def tree(wood, leaves, base, height, seed, count, spread=1.0, size=0.34, palette=CORAL, lean=(0, 0)):
    r = rng(seed)
    base = np.asarray(base, float)
    path = [base + np.array([lean[0] * t**1.4 + math.sin(t * 5.0) * 0.32 * height / 8, height * 0.62 * t, lean[1] * t**1.4 + math.cos(t * 4.2) * 0.26 * height / 8]) for t in np.linspace(0, 1, 11)]
    girth = height / 14
    WOOD = (1, 0.66, 0.08)
    tube(wood, path, girth * (1.25 - 0.75 * np.linspace(0, 1, 11) + 0.7 * np.exp(-np.linspace(0, 1, 11) * 14)), 12, WOOD, bumps=0.22, seed=seed)
    for k in range(6):
        a = TAU * k / 6 + r.uniform(-0.3, 0.3)
        out = np.array([math.cos(a), 0, math.sin(a)])
        tube(wood, [base + out * girth * d + np.array([0, h, 0]) for d, h in ((0.3, 0.75), (1.3, 0.3), (2.5, -0.02), (3.6, -0.4))], np.array([0.5, 0.36, 0.24, 0.08]) * girth, 7, WOOD, bumps=0.2, seed=k)
    puffs = []
    for k in range(9):
        t = r.uniform(0.5, 1.0) if k > 1 else 0.98
        i = min(int(t * 10), 9)
        start = path[i]
        a = TAU * k / 9 * 1.9 + r.uniform(-0.3, 0.3)
        reach = height * r.uniform(0.26, 0.42) * spread
        tip = start + np.array([math.cos(a) * reach, height * r.uniform(0.14, 0.32), math.sin(a) * reach])
        bend = (start + tip) / 2 + np.array([0, height * 0.05, 0]) + r.normal(0, 0.12, 3) * height / 8
        tube(wood, [start, (start + bend) / 2 + [0, 0.06, 0], bend, (bend + tip) / 2, tip], np.array([0.42, 0.34, 0.25, 0.16, 0.05]) * girth, 7, WOOD, bumps=0.15, seed=k + 9)
        puffs.append((tip, height * r.uniform(0.17, 0.23) * spread))
        puffs.append(((bend + tip) / 2 + r.normal(0, 0.3, 3), height * r.uniform(0.12, 0.17) * spread))
    puffs.append((path[-1] + [0, height * 0.2, 0], height * 0.21 * spread))
    weight = np.array([p[1] ** 2 for p in puffs])
    for k in r.choice(len(puffs), count, p=weight / weight.sum()):
        middle, reach = puffs[k]
        d = r.normal(size=3)
        d /= np.linalg.norm(d)
        d[1] = abs(d[1]) * 0.9 - 0.25
        p = middle + d * reach * r.uniform(0.6, 1.0) * np.array([1.18, 0.62, 1.18])
        shade = np.clip(0.62 + 0.5 * d[1] + r.normal(0, 0.09), 0.3, 1.15)
        way = d * 0.7 + r.normal(0, 0.55, 3) + [0, -0.35, 0]
        round_leaf(leaves, p, way, d + r.normal(0, 0.25, 3), size * r.uniform(0.8, 1.35), size * r.uniform(0.6, 0.85), np.clip(palette[r.integers(len(palette))] * shade, 0, 1), 0.5 + 0.5 * reach, r.uniform(0, 1))
    return puffs


def stone_lantern(kit, metal, at, size=1.0):
    at = np.asarray(at, float)
    block(kit, at + np.array([0, 0.12, 0]) * size, np.array([0.62, 0.26, 0.62]) * size, turn(0.2), 0.05, 1, 0.2)
    lathe_at(kit, [(0.15, 0.2), (0.12, 0.5), (0.15, 0.82), (0.3, 0.88), (0.3, 0.97), (0.0, 0.98)], at, size, 8)
    for a in range(4):
        d = turn(math.pi / 2 * a + math.pi / 4) @ np.array([0.24, 0, 0])
        block(kit, at + (d + [0, 1.14, 0]) * size, np.array([0.08, 0.36, 0.08]) * size, turn(math.pi / 2 * a + math.pi / 4), 0.015, a, 0.3, 0)
    lathe_at(metal, [(0.0, 0.98), (0.13, 1.0), (0.15, 1.12), (0.11, 1.25), (0.0, 1.29)], at, size, 10, (1, 0.5, 1.0))
    lathe_at(kit, [(0.0, 1.29), (0.5, 1.28), (0.46, 1.36), (0.24, 1.5), (0.09, 1.58), (0.11, 1.68), (0.0, 1.78)], at, size, 8)


def lathe_at(kit, profile, at, size, sides, colour=(1, 0, 0.6)):
    lathe(kit, [(r * size, y * size) for r, y in profile], sides, colour, shape=lambda v, a, k: v + at)


def scenery(layout):
    out = {"stone": Kit(), "metal": Kit(), "wood": Kit(), "leaf": Kit()}
    stone = out["stone"]
    arch(stone, out["metal"], layout["arch"])
    # The guardian and its tree look down from their own crag behind the shrine.
    spire(stone, 7.2, -11.4, 3.0, 2.9, 81, taper=0.75)
    for k, s in enumerate([(3.5, 0.4, 3.1), (3.0, 0.36, 2.6)]):
        block(stone, (7.0, 3.1 + k * 0.34, -11.0), s, turn(-0.2), bevel=0.08, seed=82 + k, step=0.28, chips=6)
    statue(stone, np.array([7.0, 3.62, -11.0]), -0.2, 1.36)
    spire(stone, 13.6, -8.6, 1.7, 2.3, 84, taper=0.7)
    tree(out["wood"], out["leaf"], (13.7, 1.6, -8.8), 9.2, 12, 8200, spread=1.05, size=0.27, lean=(-1.5, -0.5))
    stone_lantern(stone, out["metal"], (9.5, 2.95, -10.3), 1.05)
    stone_lantern(stone, out["metal"], (4.9, 2.9, -9.9), 1.05)
    # Standing remains on the left, low enough to frame and not crowd.
    spire(stone, -13.6, -6.6, -0.2, 2.0, 86, taper=0.7)
    fluted(stone, (-13.6, -0.6, -6.7), (-13.5, 4.6, -6.8), 0.62, seed=87, ragged=(0, 0.9), sides=75)
    spire(stone, -15.4, 0.8, -2.2, 1.7, 88, taper=0.65)
    spire(stone, 15.2, 1.6, -2.6, 1.9, 89, taper=0.65)
    fluted(stone, (15.4, -3.2, 1.4), (14.9, -0.6, 1.9), 0.55, seed=90, ragged=(0, 0.7), sides=75)
    return out


def ruin_gate(kit, x, y, z, yaw, size, seed):
    """A whole arch for the far islands, simple but with the same proportions."""
    face = turn(yaw)
    at = np.array([x, y, z], float)
    r = rng(seed)
    for side in (-1, 1):
        for k in range(6):
            block(kit, at + face @ np.array([side * 2.3, 0.35 + k * 0.7, 0]) * size, np.array([1.1 + 0.06 * (k % 2), 0.68, 1.1]) * size, face @ turn(r.normal(0, 0.03)), 0.07 * size, int(r.integers(1 << 30)), 0.5 * size, 2)
    for k in range(11):
        if seed % 2 and k in (6, 7):
            continue
        a = math.pi * (k + 0.5) / 11
        p = np.array([-math.cos(a) * 2.3, 4.2 + math.sin(a) * 2.3, 0])
        block(kit, at + face @ p * size, np.array([0.72, 1.05, 1.0]) * size, face @ turn(0, 0, math.pi / 2 - a), 0.07 * size, int(r.integers(1 << 30)), 0.45 * size, 2)


def far_country():
    """Islands in the mist behind the stage, thinning out with distance."""
    out = {"stone": Kit(), "leaf": Kit()}
    kit, wood = out["stone"], Kit()
    PINE = np.array([[0.10, 0.20, 0.13], [0.15, 0.26, 0.13], [0.24, 0.31, 0.13]])
    islands = [
        # x, z, top, radius, gate size, gate yaw, trees, coral
        (1.5, -36, -1.5, 5.2, 1.35, 0.05, 0, False), (-21, -25, -1.2, 4.2, 0.95, 0.5, 2, False), (24, -27, -0.4, 4.6, 0.0, 0, 3, True),
        (-37, -48, 2.5, 6.5, 1.5, 0.35, 2, True), (40, -52, 4.0, 7.5, 1.7, -0.4, 3, False), (-13, -62, 2.0, 5.5, 0.0, 0, 4, False), (17, -66, 4.0, 6.5, 1.8, -0.2, 2, True),
        (-60, -78, 7.0, 10, 2.2, 0.4, 3, False), (64, -88, 9.0, 12, 2.2, -0.5, 4, False), (-28, -98, 7.0, 10, 2.5, 0.1, 3, True), (6, -112, 9.0, 12, 0.0, 0, 5, False),
        (-24, -4, -3.4, 2.4, 0.0, 0, 1, False), (25, -6, -3.0, 2.8, 0.0, 0, 1, False), (-20.5, 9, -4.0, 1.8, 0, 0, 0, False), (21, 10, -4.1, 2.0, 0, 0, 0, False),
    ]
    for i, (x, z, top, radius, gate, yaw, trees, coral) in enumerate(islands):
        big = max(1.0, radius / 4)
        spire(kit, x, z, top, radius, 200 + i, bottom=-10, taper=0.62, spacing=0.95 * big, lumps=0.6 * big, sides=9)
        r = rng(230 + i)
        if gate:
            ruin_gate(kit, x, top - 0.2, z, yaw, gate, 240 + i)
        for k in range(trees):
            a = r.uniform(0, TAU)
            d = radius * r.uniform(0.35, 0.7)
            tree(wood, out["leaf"], (x + math.cos(a) * d, top - 0.2, z + math.sin(a) * d - (radius * 0.3 if gate else 0)), r.uniform(4.0, 6.0) * big**0.8, 260 + i * 5 + k, 300, size=0.72 * big, palette=CORAL if coral else PINE)
    v, f, _, _ = wood.arrays()
    kit.add(v, f, (1, -1.0, 0.0), (0, 0))
    return out


# ---------------------------------------------------------------- things that grow
def cushion(kit, at, size, seed):
    r = rng(seed)
    rows, sides = 4, 9
    v, f = [], []
    for k in range(rows):
        a = math.pi / 2 * k / rows
        for i in range(sides):
            b = TAU * i / sides + k * 0.35
            q = size * (1 + 0.22 * math.sin(b * 2 + seed) + r.normal(0, 0.05))
            v.append([math.cos(a) * math.cos(b) * q, math.sin(a) * size * 0.42 - 0.02, math.cos(a) * math.sin(b) * q])
    v.append([0, size * 0.43, 0])
    for k in range(rows - 1):
        for i in range(sides):
            j = (i + 1) % sides
            p, s, t, o = k * sides + i, k * sides + j, (k + 1) * sides + j, (k + 1) * sides + i
            f += [(p, t, s), (p, o, t)]
    f += [((rows - 1) * sides + i, len(v) - 1, (rows - 1) * sides + (i + 1) % sides) for i in range(sides)]
    v = np.array(v)
    kit.add(v + at, f, np.stack([0.62 + 0.38 * v[:, 1] / (size * 0.43), np.ones(len(v)), np.full(len(v), r.uniform())], -1), (0, 0))


def ivy_leaf(kit, at, way, out, size, colour, sway, phase):
    way = way / np.linalg.norm(way)
    side = np.cross(way, out)
    side /= max(np.linalg.norm(side), 1e-6)
    lift = np.cross(side, way)
    line = [(0, 0), (0.38, 0.02), (0.62, 0.3), (0.34, 0.45), (0.3, 0.72), (0, 1.12), (-0.3, 0.72), (-0.34, 0.45), (-0.62, 0.3), (-0.38, 0.02)]
    p = [at + (side * x + way * y + lift * (0.22 - abs(x) * 0.5 - (y - 0.4) ** 2 * 0.35)) * size for x, y in line]
    p.append(at + (way * 0.4 + lift * 0.12) * size)
    n = len(line)
    kit.add(p, [(i, (i + 1) % n, n) for i in range(n)], colour, [(sway, phase)] * (n + 1))
    kit.c[-1][-1] *= 0.72


def vine(kit, start, down, outward, length, seed, density=1.0, size=0.17):
    r = rng(seed)
    p = np.array(start, float)
    side = np.cross(outward, [0, 1.0, 0])
    drift = r.uniform(-0.3, 0.3)
    walked = 0.0
    while walked < length:
        step = 0.075 / density
        drift = np.clip(drift + r.normal(0, 0.16), -0.7, 0.7)
        p = p + (np.asarray(down) + side * drift) * step
        walked += step
        thin = 1 - 0.55 * walked / length
        for _ in range(2 if r.uniform() < 0.5 else 1):
            q = p + side * r.normal(0, 0.07 + 0.07 * thin) + outward * r.uniform(0.02, 0.08)
            colour = IVY[r.integers(len(IVY))] * r.uniform(0.75, 1.3)
            way = np.array([0, -0.8, 0]) + side * r.normal(0, 0.7) + outward * r.uniform(0.1, 0.5)
            ivy_leaf(kit, q, way, outward + r.normal(0, 0.25, 3), size * thin * r.uniform(0.6, 1.0), np.clip(colour, 0, 1), 0.12 + 0.2 * walked / length, r.uniform())


def ivy(stone, scenery_stone, chunks, layout):
    r = rng(66)
    out = {}
    for chunk in chunks:
        kit = out[chunk["id"] + "__leaf"] = Kit()
        poly = ccw(np.array(chunk["poly"], float))
        for k in range(len(poly)):
            a, b = poly[k], poly[(k + 1) % len(poly)]
            size = np.linalg.norm(b - a)
            out_flat = np.array([b[1] - a[1], a[0] - b[0]]) / size
            middle = (a + b) / 2 + out_flat * 0.2
            below = [c for c in chunks if c is not chunk and inside(np.array(c["poly"], float), middle[None])[0]]
            drop = chunk["y"] - (below[0]["y"] if below else -2.6)
            if drop < 0.5:
                continue
            clumps = int(size * 0.42 + r.uniform(0, 1.0))
            for _ in range(clumps):
                t = r.uniform(0.06, 0.94)
                p = a + (b - a) * t + out_flat * 0.05
                for _ in range(int(r.integers(2, 5))):
                    q = p + (b - a) / size * r.normal(0, 0.22)
                    vine(kit, (q[0], chunk["y"] + 0.02, q[1]), (0, -1, 0), np.array([out_flat[0], 0, out_flat[1]]), min(drop * 0.9, r.uniform(0.4, 2.1)), int(r.integers(1 << 30)))
    kit = out["scenery__leaf"] = Kit()
    data = layout["arch"]
    pier, tip = np.array(data["pier"]), np.array(data["tip"])
    way = (tip - pier) / np.linalg.norm(tip - pier)
    span = np.linalg.norm(tip - pier)
    front = np.array([-way[1], 0, way[0]])
    front = front if front[2] > 0 else -front
    for k in range(34):
        a = math.pi / 2 * r.uniform(0.05, 0.93)
        reach = span * (1 - math.cos(a))
        y = data["spring"] + 0.35 + (data["crown"] - data["spring"] - 0.35) * math.sin(a) + r.uniform(-0.1, 0.5)
        p = np.array([pier[0] + way[0] * reach, y, pier[1] + way[1] * reach]) + front * 0.66
        vine(kit, p, (0, -1, 0), front, r.uniform(0.5, 1.7), 2000 + k, size=0.2)
    for k in range(16):
        turn_by = r.choice(4) * math.pi / 2
        face = turn(math.atan2(-way[1], way[0]) + turn_by) @ np.array([0, 0, 1.0])
        side = np.cross(face, [0, 1, 0])
        p = np.array([pier[0], r.uniform(2.0, 5.0), pier[1]]) + face * 0.92 + side * r.uniform(-0.75, 0.75)
        vine(kit, p, (0, -1, 0), face, r.uniform(0.8, 2.2), 2100 + k, size=0.2)
    return out


# ---------------------------------------------------------------- props
def bell_mesh(data):
    kit = Kit()
    r, h = data["radius"], data["height"]
    outer = [(0.90, 0.02), (1.0, 0.0), (1.02, 0.035), (0.985, 0.085), (0.93, 0.13), (0.945, 0.15), (0.945, 0.175), (0.915, 0.19), (0.86, 0.27), (0.80, 0.37), (0.765, 0.46), (0.79, 0.475), (0.79, 0.5), (0.755, 0.515),
             (0.735, 0.6), (0.72, 0.7), (0.735, 0.715), (0.735, 0.74), (0.70, 0.755), (0.665, 0.83), (0.57, 0.905), (0.42, 0.955), (0.24, 0.985), (0.2, 1.0), (0.19, 1.05), (0.0, 1.06)]
    dense = []
    for (r0, y0), (r1, y1) in zip(outer, outer[1:]):
        n = max(1, int(abs(y1 - y0) / 0.0135))
        dense += [(r0 + (r1 - r0) * t / n, y0 + (y1 - y0) * t / n) for t in range(n)]
    dense.append(outer[-1])
    profile = [(a * r, y * h) for a, y in dense]
    sides = 200

    def carve(v, a, row):
        y = v[:, 1] / h
        out = np.zeros(len(v))
        # Animals walk round the waist; studs above; a wave round the lip.
        u = (a / TAU * 5) % 1 - 0.5
        names = list(ANIMALS)
        which = (a / TAU * 5).astype(int)
        band = (y > 0.2) & (y < 0.455)
        for k in range(5):
            sel = band & (which == k)
            out[sel] += picture(-u[sel] * 1.9, (y[sel] - 0.322) / 0.25, names[k]) * 0.05
        studs = np.hypot(((a / TAU * 24) % 1 - 0.5) / 24 * TAU * 0.74 * r, (y - 0.785) * h)
        out += smooth(0.05, 0.025, studs) * 0.03
        petals = np.abs(((a / TAU * 16) % 1) - 0.5) * 2
        out += ((y > 0.525) & (y < 0.7)) * smooth(0.12, 0.3, petals - (y - 0.525) * 4.5) * 0.018
        out += ((y > 0.09) & (y < 0.13)) * np.cos(a * 32) * 0.008
        d = np.stack([np.cos(a), np.zeros(len(a)), np.sin(a)], -1)
        dent = noise(v, 1.6, 3) * 0.006
        return v + d * (out + dent)[:, None]

    lathe(kit, profile, sides, BRONZE, shape=carve)
    inner = [(0.90, 0.02), (0.84, 0.1), (0.72, 0.35), (0.63, 0.65), (0.5, 0.85), (0.0, 0.92)]
    lathe(kit, [(a * r, y * h) for a, y in inner[::-1]], 48, (0.35, 0.0, 0.5))
    # Crown loops for the chain, and the clapper.
    for a in range(3):
        d = turn(math.pi / 3 * a) @ np.array([1.0, 0, 0])
        loop = [np.array([0, h * 1.02, 0]) + d * math.cos(t) * 0.2 + np.array([0, math.sin(t) * 0.22, 0]) for t in np.linspace(0, math.pi, 11)]
        tube(kit, loop, 0.045, 8, BRONZE)
    tube(kit, [(0, h * 0.9, 0), (0, h * 0.5, 0), (0, h * 0.12, 0)], [0.03, 0.03, 0.04], 8, IRON)
    lathe(kit, [(0.0, -0.1), (0.1, -0.08), (0.17, 0.02), (0.15, 0.13), (0.06, 0.22), (0.0, 0.24)], 14, IRON)
    return kit


def link_mesh(data):
    kit = Kit()
    top = data["mouth"] + data["height"] + 0.2
    long = (data["anchor"][1] - top) / data["links"] / 2 * 0.5 + 0.055
    loop = []
    for t in np.linspace(0, TAU, 21):
        loop.append([math.cos(t) * 0.105, math.sin(t) * 0.09 + math.copysign(long - 0.09, math.sin(t)) * min(1, abs(math.sin(t)) * 3), 0])
    tube(kit, loop, 0.034, 7, IRON, caps=False)
    return kit


POT = [(0.0, 0.0), (0.17, 0.0), (0.19, 0.02), (0.27, 0.14), (0.325, 0.3), (0.315, 0.43), (0.25, 0.54), (0.185, 0.6), (0.18, 0.65), (0.225, 0.7), (0.235, 0.73), (0.2, 0.735)]


def pot_paint(y, a):
    """Vertex colour: sheltered look, then which paint."""
    band = (y > 0.27) & (y < 0.4)
    zig = np.abs(((a / TAU * 9) % 1) - 0.5) * 2
    mark = band & (np.abs((y - 0.335) / 0.05 - (zig * 2 - 1)) < 0.42)
    ring = (np.abs(y - 0.26) < 0.012) | (np.abs(y - 0.41) < 0.012) | (y > 0.66)
    return np.where(mark | ring, 1.0, np.where(band, 0.6, 0.15))


def pot_mesh():
    kit = Kit()
    fine = []
    for (r0, y0), (r1, y1) in zip(POT, POT[1:]):
        n = max(1, int(math.hypot(r1 - r0, y1 - y0) / 0.022))
        fine += [(r0 + (r1 - r0) * t / n, y0 + (y1 - y0) * t / n) for t in range(n)]
    lathe(kit, fine + [POT[-1], (0.16, 0.7), (0.15, 0.6), (0.24, 0.45), (0.0, 0.3)], 54, (1, 0, 0.5))
    v, c = kit.v[0], kit.c[0]
    c[:, 1] = pot_paint(v[:, 1], np.arctan2(v[:, 2], v[:, 0]))
    c[-54 * 4:, 0] = 0.3
    v += np.stack([noise(v, 5, k) for k in range(3)], -1) * 0.004
    return kit


def shards():
    """The same pot in thick curved pieces that fit together."""
    out = []
    cuts = [(0, 0.02, 0.32, 3, 0.0), (1, 0.32, 0.56, 4, 0.5), (2, 0.56, 0.735, 2, 0.2)]
    line = np.array(POT)
    for _, y0, y1, count, shift in cuts:
        for k in range(count):
            kit = Kit()
            a0, a1 = TAU * (k + shift) / count, TAU * (k + 1 + shift) / count
            nu, nv = 9, 5
            grid = []
            for layer in (0.0, 0.045):
                for j in range(nv):
                    for i in range(nu):
                        jag = 0.05 * math.sin(i * 2.4 + k * 2 + j)
                        y = y0 + (y1 - y0) * j / (nv - 1) + (jag if j in (0, nv - 1) and 0.03 < y0 + (y1 - y0) * j / (nv - 1) < 0.7 else 0)
                        a = a0 + (a1 - a0) * i / (nu - 1) + 0.12 * math.sin(j * 2.2 + (0 if i else 1)) * (i in (0, nu - 1))
                        r = np.interp(y, line[1:-1, 1], line[1:-1, 0]) - layer
                        grid.append([math.cos(a) * r, y, math.sin(a) * r])
            v = np.array(grid)
            f = []
            m = nu * nv
            at = lambda i, j, s: s * m + j * nu + i
            for j in range(nv - 1):
                for i in range(nu - 1):
                    f += [(at(i, j, 0), at(i + 1, j + 1, 0), at(i + 1, j, 0)), (at(i, j, 0), at(i, j + 1, 0), at(i + 1, j + 1, 0))]
                    f += [(at(i, j, 1), at(i + 1, j, 1), at(i + 1, j + 1, 1)), (at(i, j, 1), at(i + 1, j + 1, 1), at(i, j + 1, 1))]
            rim = [(i, 0) for i in range(nu)] + [(nu - 1, j) for j in range(1, nv)] + [(i, nv - 1) for i in range(nu - 2, -1, -1)] + [(0, j) for j in range(nv - 2, 0, -1)]
            for (i, j), (p, q) in zip(rim, rim[1:] + rim[:1]):
                f += [(at(i, j, 0), at(p, q, 0), at(p, q, 1)), (at(i, j, 0), at(p, q, 1), at(i, j, 1))]
            c = np.ones((len(v), 3))
            c[:, 1] = pot_paint(v[:, 1], np.arctan2(v[:, 2], v[:, 0]))
            c[m:, 1] = 0.0
            c[:, 2] = 0.5
            kit.add(v, f, c)
            kit.c[0] = c
            out.append(kit)
    return out


def ball_mesh():
    kit = Kit()
    v, f = blob([(0, 0, 0, 0.48, 0.48, 0.48)], 0.035, 0.6, 2)
    d = v / np.linalg.norm(v, axis=1, keepdims=True)
    h = np.zeros(len(v))
    for axis in range(3):
        h -= smooth(0.05, 0.02, np.abs(d[:, axis])) * 0.022
        for side in (-1, 1):
            u, w = d[:, (axis + 1) % 3], d[:, (axis + 2) % 3]
            sel = d[:, axis] * side > 0.55
            paw = np.maximum.reduce([ellipse(u, w, 0, -0.12, 0.22, 0.17)] + [ellipse(u, w, x, y, 0.085, 0.11) for x, y in ((-0.25, 0.07), (-0.09, 0.2), (0.09, 0.2), (0.25, 0.07))])
            h += sel * smooth(0, 0.3, paw) * 0.02
    h += fbm(v, 5, 3, 4) * 0.01
    kit.add(d * (0.48 + h)[:, None], f, (1, 0.05, 0.75), np.stack([smooth(-0.005, 0.015, h), np.zeros(len(v))], -1))
    return kit


def plank(kit, at, size, seed, yaw=0.0, roll=0.0, bevel=0.018, tint=0.5):
    block(kit, at, size, turn(yaw, 0, roll), bevel, seed, step=0.22, chips=1, rough=0.007, tint=tint, moss=0.66)


def bench_mesh():
    kit = Kit()
    for k, z in enumerate((-0.155, 0.0, 0.155)):
        plank(kit, (0.01 * k, 0.47, z), (1.7 - 0.03 * k, 0.085, 0.145), 10 + k, tint=0.35 + 0.2 * k)
    for x in (-0.6, 0.6):
        plank(kit, (x, 0.22, 0), (0.13, 0.44, 0.36), 20 + int(x * 10), tint=0.3)
        plank(kit, (x, 0.045, 0), (0.2, 0.09, 0.48), 30 + int(x * 10), tint=0.25)
    plank(kit, (0, 0.2, 0), (1.24, 0.09, 0.07), 41, tint=0.45)
    return kit


def gong_mesh():
    kit = Kit()
    for x in (-0.58, 0.58):
        plank(kit, (x, 0.62, 0), (0.1, 1.22, 0.1), 50 + int(x * 10), tint=0.3)
        plank(kit, (x, 0.05, 0), (0.15, 0.1, 0.52), 54 + int(x * 10), tint=0.25)
    plank(kit, (0, 1.24, 0), (1.5, 0.11, 0.13), 58, tint=0.35)
    plank(kit, (0, 1.32, 0), (1.62, 0.07, 0.19), 59, tint=0.5)
    plank(kit, (0, 0.15, 0), (1.16, 0.07, 0.07), 60, tint=0.4)
    disc = Kit()
    lathe(disc, [(0.0, 0.075), (0.09, 0.07), (0.13, 0.03), (0.3, 0.025), (0.33, 0.04), (0.36, 0.025), (0.42, 0.0), (0.43, -0.05), (0.40, -0.06), (0.3, -0.03), (0.0, -0.02)][::-1], 44, BRONZE)
    v, f, c, uv = disc.arrays()
    kit.add(v @ turn(0, math.pi / 2, 0).T + [0, 0.72, 0], f, c, uv)
    for x in (-0.22, 0.22):
        tube(kit, [(x, 1.2, 0), (x * 0.98, 1.06, 0)], 0.016, 6, ROPE)
    return kit


def lantern_mesh():
    """Hangs from its ring at the origin."""
    kit = Kit()
    glow = (1, 0.5, 1.0)
    lathe(kit, [(0.0, -0.62), (0.05, -0.61), (0.15, -0.57), (0.21, -0.46), (0.225, -0.34), (0.2, -0.22), (0.14, -0.15), (0.0, -0.14)], 16, glow, shape=lambda v, a, k: v * np.stack([1 + 0.03 * np.cos(a * 8), np.ones(len(a)), 1 + 0.03 * np.cos(a * 8)], -1))
    for y, r in ((-0.6, 0.12), (-0.145, 0.15)):
        lathe(kit, [(0.0, y + 0.03), (r, y + 0.03), (r + 0.015, y), (r, y - 0.03), (0.0, y - 0.03)][::-1], 14, WOOD)
    tube(kit, [(0, -0.12, 0), (0, 0, 0)], 0.012, 6, ROPE)
    tube(kit, [(0, -0.63, 0), (0, -0.86, 0)], [0.02, 0.05], 7, (1, 1.0, 0.1))
    return kit


def tuft_mesh():
    """Blades share the root; uv.x is how far each point bends."""
    kit = Kit()
    r = rng(8)
    for k in range(9):
        a = r.uniform(0, TAU)
        out = np.array([math.cos(a), 0, math.sin(a)])
        side = np.array([-out[2], 0, out[0]])
        h = r.uniform(0.13, 0.27)
        root = out * r.uniform(0.0, 0.07)
        w = r.uniform(0.013, 0.02)
        lean = r.uniform(0.04, 0.12)
        v, c, uv = [], [], []
        for t in (0.0, 0.4, 0.75):
            p = root + out * lean * t * t * 1.5 + np.array([0, h * t, 0])
            for s in (-1, 1):
                v.append(p + side * s * w * (1 - t * 0.55))
                c.append((0.35 + 0.5 * t,) * 3)
                uv.append((t, k / 9))
        v.append(root + out * lean * 1.5 + np.array([0, h, 0]))
        c.append((1, 1, 1))
        uv.append((1, k / 9))
        kit.add(v, [(0, 1, 3), (0, 3, 2), (2, 3, 5), (2, 5, 4), (4, 5, 6)])
        kit.c[-1], kit.uv[-1] = np.array(c), np.array(uv)
    return kit


def flag_mesh():
    """One square of cloth hanging from its top edge. uv is the place on the cloth."""
    kit = Kit()
    nx, ny = 9, 11
    gx, gy = np.meshgrid(np.linspace(-0.5, 0.5, nx), np.linspace(0, -1, ny))
    ragged = np.where(gy < -0.99, 0.05 * np.sin(gx * 23) - 0.03, 0)
    v = np.stack([gx * 0.52, (gy + ragged) * 0.62, gx * 0], -1).reshape(-1, 3)
    i = np.arange(nx * ny).reshape(ny, nx)
    a, b, c, d = i[:-1, :-1].ravel(), i[:-1, 1:].ravel(), i[1:, 1:].ravel(), i[1:, :-1].ravel()
    kit.add(v, np.vstack([np.stack([a, c, b], -1), np.stack([a, d, c], -1)]), (1, 1, 1), np.stack([gx + 0.5, -gy], -1).reshape(-1, 2))
    return kit


def bird_mesh():
    kit = Kit()
    body = [(0, 0, -0.32), (0, 0.02, -0.1), (0, 0.03, 0.12), (0, 0.02, 0.3)]
    tube(kit, body, [0.015, 0.06, 0.055, 0.012], 6, (0.2, 0.17, 0.2), (0, 0))
    for s in (-1, 1):
        kit.add([[0, 0.03, 0.14], [0, 0.03, -0.12], [s * 0.34, 0.03, 0.12], [s * 0.34, 0.03, -0.1], [s * 0.78, 0.03, -0.12]], [(0, 2, 3), (0, 3, 1), (2, 4, 3)] if s > 0 else [(0, 3, 2), (0, 1, 3), (2, 3, 4)], (0.2, 0.17, 0.2), [(0, 0), (0, 0), (0.45, 0), (0.45, 0), (1, 0)])
        kit.uv[-1] = np.array([(0, 0), (0, 0), (0.45, 0), (0.45, 0), (1, 0)], float)
    return kit


def leaf_bit():
    kit = Kit()
    round_leaf(kit, np.array([0, 0, -0.09]), np.array([0, 0, 1.0]), np.array([0, 1.0, 0]), 0.18, 0.12, (1, 1, 1), 0, 0)
    return kit


def small_things(layout, rays):
    out = {"bell": (bell_mesh(layout["bell"]), 50), "link": (link_mesh(layout["bell"]), 60), "pot": (pot_mesh(), 45), "ball": (ball_mesh(), 60), "bench": (bench_mesh(), 40), "gong": (gong_mesh(), 45),
           "lantern": (lantern_mesh(), 50), "tuft": (tuft_mesh(), 180), "flag": (flag_mesh(), 180), "bird": (bird_mesh(), 180), "leafbit": (leaf_bit(), 180)}
    for i, kit in enumerate(shards()):
        out["shard%d" % i] = (kit, 40)
    for name in ("bell", "bench", "gong", "ball", "pot"):
        kit = out[name][0]
        v, f, c, uv = kit.arrays()
        floor = Kit() if name in ("bell", "ball") else ground_plane(-0.01)
        open_to = ambient(v, vertex_normals(v, f), tree_of([kit, floor]), rays, 0.7)
        c = c.copy()
        c[:, 0] = np.minimum(c[:, 0], open_to)
        kit.v, kit.f, kit.c, kit.uv = [v], [f], [c], [uv]
    return out
