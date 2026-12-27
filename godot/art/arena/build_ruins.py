"""Models Mossbell Ruins from arena/ruins_layout.json.
Run: blender -b --factory-startup -P godot/art/arena/build_ruins.py -- godot/arena [fast]
Writes meshes/ruins.glb (one mesh for each stone, named after it) and ruins_scatter.json (grass)."""
import json
import math
import os
import sys
import time

import bpy
import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *  # noqa: F403
import ruins_parts as parts

OUT = sys.argv[sys.argv.index("--") + 1]
FAST = "fast" in sys.argv
LAYOUT = json.load(open(OUT + "/ruins_layout.json"))
FOOT = -1.75
DEEP = -8.4
STARTED = time.time()


def say(*words):
    print("[%5.1fs]" % (time.time() - STARTED), *words, flush=True)


def outline(chunk):
    return ccw(np.array(chunk["poly"], float))


def paving(kit, chunk, index):
    poly = outline(chunk)
    top = chunk["y"]
    seed = 100 + index * 13
    if chunk["id"] == "core":
        centre = np.array([0.0, 0.25])
        stones = []
        for ring, (r0, r1, count) in enumerate([(1.5, 2.55, 11), (2.55, 3.7, 15), (3.7, 5.0, 19), (5.0, 7.0, 23)]):
            for k in range(count):
                a0, a1 = [TAU * (k + s + ring * 0.37) / count for s in (0, 1)]
                arc = np.linspace(a0, a1, 6)
                far = [centre + r1 * np.array([math.cos(a), math.sin(a)]) for a in arc]
                near = [centre + r0 * np.array([math.cos(a), math.sin(a)]) for a in arc[::-1]]
                cell = clip_to(far + near, poly)
                if len(cell) >= 3 and abs(area(cell)) > 0.12:
                    stones.append(np.array(cell))
        for k, cell in enumerate(stones):
            slab(kit, cell, top, 0.36, seed + k, chip=0.16, tilt=0.006)
        parts.medallion(kit, (centre[0], top, centre[1]), 1.46)
        return
    size = {"shrine": 1.22, "shrine_outer": 1.22, "shrine_back": 1.22}.get(chunk["id"], 1.02)
    for k, cell in enumerate(flagstones(poly, size, seed)):
        slab(kit, cell, top, 0.36, seed + k, chip=0.4)


def masonry(kit, chunk, index, chunks):
    poly = outline(chunk)
    top = chunk["y"] - 0.35
    for k in range(len(poly)):
        a, b = poly[k], poly[(k + 1) % len(poly)]
        if np.linalg.norm(b - a) < 0.2:
            continue
        hidden = shared_level(a, b, chunk, chunks)
        # Faces against a neighbour only show once it has gone: fewer, larger, rougher stones.
        low = hidden is not None and hidden >= chunk["y"] - 0.01
        wall(kit, a, b, top, FOOT, 1000 + index * 40 + k, course=0.56 if low else 0.46, length=1.5 if low else 1.0, step=0.5 if low else 0.27, chips=1 if low else 2, out=-0.05 if low else 0.0)


def shared_level(a, b, chunk, chunks):
    middle = (a + b) / 2
    out = np.array([(b - a)[1], -(b - a)[0]])
    probe = middle + out / np.linalg.norm(out) * 0.15
    for other in chunks:
        if other is not chunk and inside(np.array(other["poly"], float), probe[None])[0]:
            return other["y"]
    return None


def stairs(kit, chunks):
    data = LAYOUT["stairs"]
    count = data["steps"]
    x0, x1 = data["poly"][0][0], data["poly"][1][0]
    run = (data["z1"] - data["z0"]) / count
    rise = (data["y0"] - data["y1"]) / count
    r = rng(5)
    for k in range(count):
        z = data["z0"] + run * k
        height = data["y0"] - rise * (k + 0.5)
        x = x0
        while x < x1 - 0.05:
            w = min(r.uniform(0.7, 1.25), x1 - x)
            if x1 - x - w < 0.4:
                w = x1 - x
            deep = run + 0.22
            block(kit, (x + w / 2, height - 0.2 + r.uniform(-0.012, 0.012), z + deep / 2 - 0.16), (w - 0.02, 0.42, deep), turn(r.normal(0, 0.012), 0, r.normal(0, 0.008)), bevel=0.055, seed=300 + k * 9 + int(x * 10), step=0.2, chips=2)
            x += w
        for side in (x0 - 0.02, x1 + 0.02):
            block(kit, (side, height / 2 - 0.12, z + run / 2), (0.3, max(height, 0.1) + 0.3, run + 0.05), None, bevel=0.05, seed=400 + k + int(side * 7), step=0.3, chips=1)


def cover(kit, data, index):
    w, h, d = data["size"]
    spin = turn(data["yaw"])
    at = np.array([data["x"], data["y"], data["z"]])
    r = rng(700 + index)
    if data["id"] == "drum":
        parts.drum_stub(kit, at, w / 2, h)
    elif data["id"] in ("rubble", "giant_step"):
        block(kit, at + [0, h / 2 - 0.1, 0], (w, h + 0.2, d), spin, bevel=0.09, seed=701 + index, step=0.17, chips=5, rough=0.03)
    else:
        # A stretch of broken wall: two courses and a cap that is part missing.
        x = -w / 2
        while x < w / 2 - 0.05:
            part = min(r.uniform(0.5, 0.8), w / 2 - x)
            if w / 2 - x - part < 0.3:
                part = w / 2 - x
            block(kit, at + spin @ np.array([x + part / 2, h * 0.27, 0]), (part - 0.02, h * 0.56, d * 0.92), spin, bevel=0.05, seed=int(r.integers(1 << 30)), step=0.2)
            x += part
        block(kit, at + spin @ np.array([-w * 0.14, h * 0.77, 0]), (w * 0.72, h * 0.46, d * 1.04), spin, bevel=0.07, seed=720 + index, step=0.17, chips=4)
        block(kit, at + spin @ np.array([w * 0.37, h * 0.76, 0]), (w * 0.25, h * 0.44, d * 0.95), spin @ turn(0.16), bevel=0.06, seed=730 + index, step=0.17, chips=3)


def pebbles(kit, poly, y, count, seed, keep_from=()):
    r = rng(seed)
    poly = ccw(poly)
    for _ in range(count):
        k = r.integers(len(poly))
        a, b = poly[k], poly[(k + 1) % len(poly)]
        p = a + (b - a) * r.uniform() + (poly.mean(0) - a) * r.uniform(0.03, 0.1)
        s = r.uniform(0.05, 0.13)
        block(kit, (p[0], y + s * 0.3, p[1]), (s * r.uniform(1, 1.8), s, s * r.uniform(1, 1.5)), turn(r.uniform(0, 6)), bevel=s * 0.4, seed=int(r.integers(1 << 30)), step=0.5, chips=2, rough=0.01)


def finish(kits, solids, alone={}):
    """Bake how sheltered every point is, then let moss gather where it is flat, damp and undisturbed."""
    tree = tree_of(solids)
    say("tree built,", sum(k.n for k in kits), "points to shade")
    for kit in kits:
        v, f, c, uv = kit.arrays()
        n = vertex_normals(v, f)
        rays = 8 if FAST else 22
        ao = ambient(v, n, tree, rays)
        if kit in alone:
            # Faces pressed against a neighbour come into the light once it has fallen: shade those as if it had.
            buried = np.where((ao < 0.32) & (v[:, 1] < alone[kit] - 0.3))[0]
            ao[buried] = np.maximum(ao[buried], ambient(v[buried], n[buried], tree_of([kit]), rays) * 0.9)
        up = smooth(0.25, 0.85, n[:, 1])
        patch = fbm(v, 0.42, 4, 77) + 0.35 * fbm(v, 1.9, 3, 78)
        # Feet keep the middle of the court clean.
        worn = 1 - smooth(1.5, 7.5, np.hypot(v[:, 0], v[:, 2] - 0.3)) * 0.9
        seam = 1 - ao
        grown = smooth(-0.05, 0.55, patch + seam * 1.05 - worn * 0.42 + c[:, 1] * 1.2 - 0.12)
        side = smooth(0.1, 0.7, patch + seam * 0.6 - 0.25 + c[:, 1]) * smooth(-0.35, 0.3, n[:, 1]) * 0.55
        moss = np.clip(np.maximum(grown * up, side), 0, 1)
        kit.v, kit.f, kit.uv = [v], [f], [uv]
        kit.c = [np.stack([np.minimum(ao, c[:, 0]), moss, c[:, 2]], -1)]


def cushions(kit_by_chunk, chunks):
    """Little domes of moss in the seams, so it has a body of its own."""
    r = rng(91)
    out = {}
    for chunk in chunks:
        kit = kit_by_chunk[chunk["id"]]
        v, f, c, _ = kit.arrays()
        n = vertex_normals(v, f)
        good = np.where((n[:, 1] > 0.5) & (c[:, 1] > 0.6) & (v[:, 1] > chunk["y"] - 0.3) & (c[:, 0] < 0.9))[0]
        spots = []
        if len(good):
            for i in r.permutation(good)[:900]:
                p = v[i]
                if all((p[0] - q[0]) ** 2 + (p[2] - q[2]) ** 2 > 0.16 for q in spots):
                    spots.append(p)
                if len(spots) > (10 if chunk["id"] == "core" else 26):
                    break
        for p in spots:
            s = r.uniform(0.08, 0.2)
            parts.cushion(kit, p, s, int(r.integers(1 << 30)))
        out[chunk["id"]] = spots
    return out


def grass_points(kit_by_chunk, chunks):
    r = rng(55)
    out = {}
    for chunk in chunks:
        v, f, c, _ = kit_by_chunk[chunk["id"]].arrays()
        tri = v[f]
        n = triangle_normals(v, f)
        size = np.linalg.norm(n, axis=1) / 2
        up = n[:, 1] / np.maximum(size * 2, 1e-9)
        green = c[f, 1].mean(1)
        weight = size * (up > 0.6) * smooth(0.45, 0.95, green) * (tri[:, :, 1].mean(1) > chunk["y"] - 1.0)
        if weight.sum() <= 0:
            continue
        count = int(min(weight.sum() * 40, 380))
        pick = r.choice(len(f), count, p=weight / weight.sum())
        a, b = r.uniform(size=(2, count))
        flip = a + b > 1
        a[flip], b[flip] = 1 - a[flip], 1 - b[flip]
        p = tri[pick, 0] + (tri[pick, 1] - tri[pick, 0]) * a[:, None] + (tri[pick, 2] - tri[pick, 0]) * b[:, None]
        out[chunk["id"]] = [[round(float(x), 3) for x in (*q, r.uniform(0, TAU), r.uniform(0.6, 1.25) * (0.75 if chunk["id"] == "core" else 1))] for q in p]
    return out


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    chunks = LAYOUT["chunks"]
    stone = {}
    for i, chunk in enumerate(chunks):
        kit = stone[chunk["id"]] = Kit()
        paving(kit, chunk, i)
        masonry(kit, chunk, i, chunks)
        cliff(kit, outline(chunk), FOOT + 0.1, DEEP, 50 + i, taper=0.8 if chunk["id"] == "core" else 0.66)
        if chunk["id"] == LAYOUT["stairs"]["chunk"]:
            stairs(kit, chunks)
        for k, data in enumerate(LAYOUT["blocks"]):
            if data["chunk"] == chunk["id"]:
                cover(kit, data, k)
        pebbles(kit, outline(chunk), chunk["y"], 9, 800 + i)
    parts.friezes(stone, chunks)
    say("stones")
    drums = parts.bridge(LAYOUT["bridge"])
    scenery = parts.scenery(LAYOUT)
    far = parts.far_country()
    say("scenery")
    solid = list(stone.values()) + drums
    everything = solid + [scenery["stone"]]
    finish(everything, everything + [parts.ground_plane(-9.0)], {stone[c["id"]]: c["y"] for c in chunks})
    finish([far["stone"]], [far["stone"]])
    say("shaded")
    cushions(stone, chunks)
    scatter = grass_points(stone, chunks)
    json.dump(scatter, open(OUT + "/ruins_scatter.json", "w"), separators=(",", ":"))
    say("grass", sum(len(p) for p in scatter.values()))
    objects = [to_object(name, kit) for name, kit in stone.items()]
    objects += [to_object("drum%d" % i, kit) for i, kit in enumerate(drums)]
    ivy = parts.ivy(stone, scenery["stone"], chunks, LAYOUT)
    objects += [to_object(name, kit, 180, False) for name, kit in ivy.items() if kit.n]
    objects += [to_object("scenery", scenery["stone"]), to_object("far", far["stone"], 50)]
    objects += [to_object("scenery_metal", scenery["metal"]), to_object("tree_wood", scenery["wood"], 60)]
    objects += [to_object("tree_leaf", scenery["leaf"], 180, False), to_object("far_leaf", far["leaf"], 180, False)]
    for name, (kit, sharp) in parts.small_things(LAYOUT, 8 if FAST else 24).items():
        objects.append(to_object(name, kit, sharp))
    total = 0
    for obj in objects:
        total += len(obj.data.polygons)
        if len(obj.data.polygons) > 9000:
            print("  %-22s %7d triangles" % (obj.name, len(obj.data.polygons)))
    say("triangles", total)
    export(OUT + "/meshes/ruins.glb", objects)
    say("done")


main()
