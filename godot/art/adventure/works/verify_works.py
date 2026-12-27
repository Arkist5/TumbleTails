"""Clearance sweeps on the actual glTF. Run after build_works.py.
blender -b --factory-startup -t 2 -P godot/art/adventure/works/verify_works.py
"""
from dataclasses import dataclass
from pathlib import Path
import struct
import sys

import bpy
from mathutils.bvhtree import BVHTree

sys.path.insert(0, str(Path(__file__).resolve().parent))
from build_works import *  # noqa: F403
from conveyor import deform  # noqa: E402

FILE = Path(ARGS.get("source", OUT)).resolve()
FRAME = to_blender(I).T


@dataclass
class Part:
    v: np.ndarray
    f: np.ndarray

    def place(self, offset=ZERO, basis=I):
        return Part(self.v @ basis.T + offset, self.f)

    def tree(self):
        return BVHTree.FromPolygons(self.v.tolist(), self.f.tolist(), all_triangles=True)


def load():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(FILE))
    parts = {}
    for obj in bpy.context.scene.objects:
        key, mesh = obj.name, obj.data
        assert key in NAMES and key == mesh.name and obj.parent is None and obj.type == "MESH"
        assert obj.rotation_euler.to_quaternion().angle < 1.e-5
        assert np.allclose(np.array(obj.location) @ FRAME, PIVOTS.get(key, ZERO), atol=.000001)
        assert all(m.name in SURFACES for m in mesh.materials)
        assert key.endswith("_tread") == bool(mesh.uv_layers)
        assert len(mesh.color_attributes) == 1
        v = np.empty(3 * len(mesh.vertices), np.float32)
        f = np.empty(3 * len(mesh.loop_triangles), np.int32)
        mesh.vertices.foreach_get("co", v)
        mesh.loop_triangles.foreach_get("vertices", f)
        parts[key] = Part(v.reshape(-1, 3) @ FRAME, f.reshape(-1, 3))
        assert len(parts[key].f)
    if FILE == OUT:
        assert set(parts) == set(NAMES)
        assert json.loads(OUT.with_suffix(".json").read_text(encoding="utf8")) == parameters()
    print(FILE.name, len(parts), "parts", sum(len(p.f) for p in parts.values()), "triangles")
    return parts


def metadata():
    # The lamp lenses, halo and button must be tintable. Some versions of the
    # exporter silently flatten the material colour when a vertex layer is used.
    with FILE.open("rb") as f:
        magic, version, size, length, chunk = struct.unpack("<4sIII4s", f.read(20))
        assert (magic, version, chunk) == (b"glTF", 2, b"JSON") and FILE.stat().st_size == size
        gltf = json.loads(f.read(length))
    assert not gltf.get("images") and not gltf.get("animations")
    assert {node["name"] for node in gltf["nodes"]} <= set(NAMES)
    for mat in gltf["materials"]:
        name = mat["name"]
        pbr = mat["pbrMetallicRoughness"]
        assert np.allclose((pbr["roughnessFactor"], pbr["metallicFactor"]), SURFACES[name])
        assert mat.get("alphaMode", "OPAQUE") == "OPAQUE"
        if name in TINT:
            assert np.allclose(pbr["baseColorFactor"], [*rgb(TINT[name]), 1.])
        if name in LUMEN:
            tint, power = LUMEN[name]
            assert np.allclose(mat["emissiveFactor"], rgb(tint))
            assert np.isclose(mat["extensions"]["KHR_materials_emissive_strength"]["emissiveStrength"], power)
    for mesh in gltf["meshes"]:
        for primitive in mesh["primitives"]:
            attrs = primitive["attributes"]
            assert {"COLOR_0", "POSITION", "NORMAL"} <= attrs.keys()
            assert mesh["name"].endswith("_tread") == ("TEXCOORD_0" in attrs)


def walking_surface(parts, key):
    # Check the nominal support plane through actual geometry. A thin groove
    # between boards is fine as long as its immediate neighbours give support.
    names = [k for k in parts if k.startswith(key)]
    trees = [parts[k].place(PIVOTS.get(k, ZERO)).tree() for k in names]
    vertices = np.vstack([parts[k].v + PIVOTS.get(k, ZERO) for k in names])
    half = RUN if key == "belt_long" else RUN * .5
    assert np.allclose(vertices.min(0)[[0, 2]], [-half, -3.2])
    assert np.allclose(vertices.max(0)[[0, 2]], [half, 3.2])
    assert -.09 < vertices[:, 1].max() < .09 and -3. < vertices[:, 1].min() < -1.3

    def solid(x, z):
        return any(tree.ray_cast((x, .1, z), (0., -1., .0), .185)[0] is not None for tree in trees)

    xs = np.arange(.124 - half, half - .124, .061)
    zs = np.arange(-3.076, 3.077, .061)
    gaps = [(x, z) for x in xs for z in zs if not solid(x, z)]
    for x, z in gaps:
        assert any(solid(x + dx, z + dz) for dx, dz in ((.055, .0), (-.055, .0), (.0, .055), (.0, -.055))), (key, x, z)
    print(f"{key} supports {len(xs) * len(zs):,} sampled positions.")


def contacts(hits, key, fixed, moving, tree):
    contact = fixed.overlap(tree)
    if contact:
        where = moving.v[moving.f[[j for i, j in contact]]].mean(1)
        hits.setdefault(key, []).append(where)


def clear(hits):
    for key, points in hits.items():
        p = np.vstack(points)
        print(key, len(points), "frames overlap", p.min(0).round(4), p.max(0).round(4), p[0].round(4))
    assert not hits


def rolls(parts, base, length):
    key = base + "_tread"
    tread = parts[key]
    mesh = bpy.data.objects[key].data
    idx = np.empty(len(mesh.loops), np.int32)
    xy = np.empty((len(idx), 2), np.float32)
    normals = np.empty((len(idx), 3), np.float32)
    mesh.loops.foreach_get("vertex_index", idx)
    mesh.uv_layers[0].data.foreach_get("uv", xy.ravel())
    mesh.corner_normals.foreach_get("vector", normals.ravel())
    uv = np.empty((len(tread.v), 2), np.float32)
    uv[idx] = xy
    uv[:, 1] = 1. - uv[:, 1]
    n = np.empty_like(tread.v)
    n[idx] = normals @ FRAME
    assert np.all(np.isfinite(uv)) and uv.min() >= .0 and uv.max() <= 1.
    assert np.isclose(uv[:, 0].min(), .0) and uv[:, 0].max() > .99
    assert np.isclose(uv[:, 1].min(), .69) and np.isclose(uv[:, 1].max(), .825)
    for travel in (.0, length, -length):
        p, ns = deform(tread.v, n, uv, length, travel)
        assert np.max(np.abs(p - tread.v)) < 1.e-5 and np.max(np.abs(ns - n)) < 1.e-5
    moving = tread.v[:, 1] > -.05
    for d in (.043, -.031):
        v, _ = deform(tread.v, None, uv, length, d)
        assert abs((v[moving] - tread.v[moving])[:, 0].mean() - d) < .0014
    frame = parts[base].tree()
    half = RUN if base == "belt_long" else RUN / 2
    hits = {}
    steps = int(ARGS.get("frames", 43))
    for travel in np.linspace(-.363 * length, .637 * length, steps, endpoint=False):
        v, normal = deform(tread.v, n, uv, length, travel)
        assert np.abs(np.linalg.norm(normal, axis=1) - 1.).max() < .0003
        assert abs(v[:, 0]).max() < half and v[:, 1].max() < .014
        assert np.isclose(abs(v[:, 2]).max(), REACH)
        obj = Part(v, tread.f)
        tree = obj.tree()
        contacts(hits, "tread/frame", frame, obj, tree)
        for roller in (base + "_left", base + "_right"):
            drum = parts[roller].place(PIVOTS[roller], turn(roll=-travel / RADIUS))
            drum_tree = drum.tree()
            contacts(hits, roller + "/frame", frame, drum, drum_tree)
            contacts(hits, roller + "/tread", tree, drum, drum_tree)
    clear(hits)
    print(f"{base} at {steps} poses, no contact, UV loop and signed normal rotation verified.")


def button(parts):
    hits = {}
    trees = {k: parts[k].tree() for k in SWITCH if k != "shutdown_cap"}
    for depth in np.linspace(.0, STROKE, 17):
        part = parts["shutdown_cap"].place(PIVOTS["shutdown_cap"] - depth * Y)
        moving = part.tree()
        for key, tree in trees.items():
            contacts(hits, key, tree, part, moving)
        assert part.v[:, 1].min() >= .0
        assert np.isclose(part.v[:, 1].max(), 1.05 - depth)
    clear(hits)
    print("Cap clear at 17 heights, including the end stops.")


def crate(parts):
    intact = parts["crate"]
    p = np.vstack([parts[k].v[parts[k].f] + PIVOTS[k] for k in PRIZE[1:]])
    assert np.allclose(intact.v.min(0), -HALF) and np.allclose(intact.v.max(0), HALF)
    assert len(p) == len(intact.f)
    # Compare triangle centres after rounding and reordering by shape.
    def signature(tris):
        c = tris.mean(1).round(5)
        return c[np.lexsort(c.T)]
    assert np.allclose(signature(p), signature(intact.v[intact.f]), atol=.00005)
    print("All six walls reassemble the intact crate at rest.")


if __name__ == "__main__":
    metadata()
    parts = load()
    for key in TILES + tuple(BELTS):
        if key in parts and (key not in BELTS or key + "_tread" in parts):
            walking_surface(parts, key)
    for base, length in BELTS.items():
        if all(base + suffix in parts for suffix in ("", "_tread", "_left", "_right")):
            rolls(parts, base, length)
    if set(SWITCH) <= parts.keys():
        button(parts)
    if set(PRIZE) <= parts.keys():
        crate(parts)
