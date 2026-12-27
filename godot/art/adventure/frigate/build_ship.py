"""Build Sharkbait Bay's Islander from the project root.
python -B godot/art/adventure/frigate/build_ship.py
blender -b --factory-startup -t 2 -P godot/art/adventure/frigate/build_ship.py
Inspect a part with -- out=study.glb select=deck,hull rays=4
film_ship.py exercises the real exported meshes and pivots, including the cloth weights.
"""
import sys
from pathlib import Path
from importlib import import_module

sys.path.insert(0, str(Path(__file__).resolve().parent))
from dock import *  # noqa: F403
from islander import BAY, GROUPS, NAMES, PIVOTS, save_layout

OUT = BAY / "islander.glb"
ARGS = dict(s.split("=", 1) for s in sys.argv[sys.argv.index("--") + 1:] if "=" in s) if "--" in sys.argv else {}
SAILS = GROUPS["sails"] + GROUPS["flags"]
BUDGET = 350000
ART = {
    "hull": "timbers", "deck": "planks", "rudder": "timbers",
    "helm": "tiller", "wheel": "tiller", "figurehead": "hound",
    **dict.fromkeys(GROUPS["rails"], "bulwarks"),
    **dict.fromkeys(GROUPS["feet"] + GROUPS["upper"], "spars"),
    **dict.fromkeys(GROUPS["rigging"], "cordage"),
    **dict.fromkeys(SAILS, "canvas"),
}
assert len(set(NAMES)) == len(NAMES)


def construct(name):
    model.start()
    motion.clear()
    if name.startswith("lantern_"):
        import_module("bulwarks").lantern(name)
    else:
        getattr(import_module(ART[name]), name)()
    v, f, c, slots = np.vstack(model.v), np.vstack(model.f), np.vstack(model.c), np.concatenate(model.m)
    assert np.isfinite(v).all() and np.isfinite(c).all(), name
    assert set(model.slots).issubset(FINISHES), (name, model.slots)
    uv = None
    if name in SAILS:
        assert len(motion) == len(model.v) == len(dict(motion))
        uv = np.vstack([uv for _, uv in sorted(motion)])
        assert uv.shape == (len(v), 2) and np.isfinite(uv).all()
        assert uv.min() > -.00001 and uv.max() < 1.00001
    else:
        assert not motion
    # A few faces at poles have zero area by construction. Test at export precision.
    p = (v - PIVOTS.get(name, ZERO)).astype(np.float32)
    area = np.linalg.norm(np.cross(p[f[:, 1]] - p[f[:, 0]], p[f[:, 2]] - p[f[:, 0]]), axis=1)
    keep = area > 1.e-8
    used, indices = np.unique(f[keep], return_inverse=True)
    v, f, c, slots = v[used], indices.reshape(-1, 3), c[used], slots[keep]
    if uv is not None:
        uv = np.clip(uv[used], .0, 1.)
    print(f"{name:24s} {len(f):6d} triangles  {len(v):6d} verts  {len(model.slots)} paints",
          f"  {v.min(0).round(3)} : {v.max(0).round(3)}", flush=True)
    return v, f, np.clip(c, .0, 1.), slots, tuple(model.slots), uv


def check(name, piece):
    v, f, _, slots, finishes, uv = piece
    assert np.max(np.abs(v[:, 0])) <= 16.0001 and v[:, 1].min() >= KEEL - .0001, name
    assert np.max(np.abs(v[:, 2])) <= 7.2001, name
    low = v[v[:, 1] < 5.]
    assert len(low) == 0 or np.max(np.abs(low[:, 2])) <= 6.0001, name
    assert set(slots) == set(range(len(finishes)))
    if name in SAILS:
        assert finishes == (DUCK,) and uv[:, 0].max() > .4 and uv[:, 0].min() < .001
    if name in PIVOTS:
        assert np.max(np.linalg.norm(v - PIVOTS[name], axis=1)) < (3.86 if name == "rudder" else 1.39), name
    # Do not let the exporter hide accidentally doubled details in a different slot.
    _, refs = np.unique(v.astype(np.float32), axis=0, return_inverse=True)
    triangles = np.sort(refs.ravel()[f], axis=1)
    dup = len(f) - len(np.unique(triangles, axis=0))
    if dup:
        print(f"Repeated faces on {name}: {dup}", flush=True)
    assert not dup


def material(name):
    if name in bpy.data.materials:
        return bpy.data.materials[name]
    m = bpy.data.materials.new(name)
    m.use_backface_culling = True
    if not m.node_tree:
        m.use_nodes = True
    roughness, metallic = FINISHES[name]
    tree = m.node_tree
    node = tree.nodes["Principled BSDF"]
    colour_node = tree.nodes.new("ShaderNodeVertexColor")
    colour_node.layer_name = "Varnish"
    tree.links.new(colour_node.outputs["Color"], node.inputs["Base Color"])
    node.inputs["Metallic"].default_value = metallic
    node.inputs["Roughness"].default_value = roughness
    if name == LAMP:
        node.inputs["Emission Color"].default_value = (*rgb("ff942d"), 1)
        node.inputs["Emission Strength"].default_value = 1.72
    return m


def light(pieces):
    """Contact shadows on the ship itself. Moving canvas, ropes and lanterns stay independent."""
    from mathutils.bvhtree import BVHTree
    rays = int(ARGS.get("rays", 8))
    if not rays:
        return
    fixed = []
    for name, piece in pieces.items():
        if name in SAILS or name in GROUPS["rigging"]:
            continue
        if name in PIVOTS:
            occlude([piece], BVHTree, rays)
        else:
            fixed.append(piece)
    if fixed:
        occlude(fixed, BVHTree, rays)


def occlude(group, tree_type, rays):
    vertices, faces, start = [], [], 0
    for v, f, *_ in group:
        vertices.append(v)
        faces.append(f + start)
        start += len(v)
    tree = tree_type.FromPolygons(np.vstack(vertices).tolist(), np.vstack(faces).tolist(), all_triangles=True)
    for v, f, c, slots, paints, _ in group:
        normals = vertex_normals(v, f)
        openness = ambient(v, normals, tree, rays=rays, reach=.467)
        amount = .39 * (1. - openness)
        if LAMP in paints:
            amount[f[slots == paints.index(LAMP)].ravel()] = .0
        c *= 1. - amount[:, None] * [1., .957, .793]


def to_blender(p):
    return (np.asarray(p) * [1., 1., -1.])[..., [0, 2, 1]]


def mesh(name, arrays):
    v, f, col, slots, finishes, uv = arrays
    pivot = PIVOTS.get(name, ZERO)
    geometry = bpy.data.meshes.new(name)
    geometry.from_pydata(to_blender(v - pivot).tolist(), [], f.tolist())
    for finish in finishes:
        geometry.materials.append(material(finish))
    geometry.polygons.foreach_set("material_index", slots)
    geometry.polygons.foreach_set("use_smooth", np.ones(len(f), bool))
    geometry.set_sharp_from_angle(angle=radians(65.))
    colors = geometry.color_attributes.new("Varnish", "FLOAT_COLOR", "POINT")
    colors.data.foreach_set("color", np.column_stack([col, np.ones(len(col))]).astype(np.float32).ravel())
    geometry.color_attributes.active_color = colors
    if uv is not None:
        layer = geometry.uv_layers.new(name="Wind")
        coords = uv[f.ravel()].astype(np.float32)
        # Match Godot UV.x and UV.y after the glTF exporter's V inversion.
        coords[:, 1] = 1. - coords[:, 1]
        layer.data.foreach_set("uv", coords.ravel())
    geometry.update()
    assert not geometry.validate(verbose=True), name
    obj = bpy.data.objects.new(name, geometry)
    obj.location = to_blender(pivot)
    bpy.context.collection.objects.link(obj)


def build(names):
    pieces = {name: construct(name) for name in names}
    for name, piece in pieces.items():
        check(name, piece)
    count = sum(len(p[1]) for p in pieces.values())
    slots = sum(len(p[4]) for p in pieces.values())
    print(f"{len(pieces)} pieces, {count:,} triangles, {slots} surfaces", flush=True)
    if set(pieces) == set(NAMES):
        assert count <= BUDGET
    if "bpy" not in sys.modules:
        return
    target = Path(ARGS["out"]).resolve() if "out" in ARGS else OUT
    if target == OUT:
        assert set(pieces) == set(NAMES) and int(ARGS.get("rays", 8)) > 0
    bpy.ops.wm.read_factory_settings(use_empty=True)
    light(pieces)
    for name, piece in pieces.items():
        mesh(name, piece)
    target.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=str(target), export_format="GLB", export_yup=True, export_animations=False,
                              export_cameras=False, export_lights=False, export_materials="EXPORT",
                              export_texcoords=True, export_tangents=False, export_vertex_color="ACTIVE",
                              export_all_vertex_colors=False, export_apply=False, export_extras=False)
    if target == OUT:
        save_layout()


if __name__ == "__main__":
    if "bpy" in sys.modules:
        import bpy
        build(ARGS["select"].split(",") if "select" in ARGS else NAMES)
    else:
        build(sys.argv[1:] or NAMES)
