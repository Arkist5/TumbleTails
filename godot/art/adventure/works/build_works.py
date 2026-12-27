"""Build the toy works kit from the project root.
python -B godot/art/adventure/works/build_works.py
blender -b --factory-startup -t 2 -P godot/art/adventure/works/build_works.py
A quick study takes -- out=qa/sample.glb select=deck,press rays=4

In game, use sibling meshes named as in works.json. Preserve imported translations.
  deck, press     6.4 x 6.4. Press plate radius 2.2. Walking plane y=0.
  belt_long       12.8 x 6.4. Add _tread, _left, _right. See conveyor.py.
  belt_short      6.4 x 6.4. Same assembly, pitch and direction as belt_long.
  shutdown        Add _cap, _1, _2, _3. Depress _cap from y=.68 by up to .16.
                  Each numbered root is one lamp repeated on four sides.
                  Tint the neutral cap and halo surfaces for the completed state.
  crate           Centre pivot. Place .725 above deck. Swap for _1 through _6.
                  Fragment pivots are in the individual wooden panels.
The test rig and mechanical checks read these exported components directly.
"""
from importlib import import_module
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from jig import *  # noqa: F403
from build_ship import ARGS, to_blender  # noqa: E402

ART = {
    **dict.fromkeys(TILES, "tiles"),
    **dict.fromkeys(CONVEYORS, "conveyor"),
    **dict.fromkeys(SWITCH, "cutout"),
    **dict.fromkeys(PRIZE, "prize"),
}


def construct(name):
    model.start()
    motion.clear()
    import_module(ART[name]).draw(name)
    v, f, c = np.vstack(model.v), np.vstack(model.f), np.vstack(model.c)
    slots, paints = np.concatenate(model.m), tuple(model.slots)
    assert np.isfinite(v).all() and np.isfinite(c).all() and set(paints) <= set(SURFACES), paints
    uv = None
    if name.endswith("_tread"):
        assert len(motion) == len(model.v) == len(dict(motion))
        uv = np.vstack([weights for _, weights in sorted(motion)])
        assert uv.shape == (len(v), 2) and np.isfinite(uv).all()
        assert uv.min() > -.00001 and uv.max() < 1.00001
    else:
        assert not motion
    # Remove fan degeneracies at poles. Catch duplicates, including details that
    # landed on top of one another after the conversion to 32-bit vertices.
    p = (v - PIVOTS.get(name, ZERO)).astype(np.float32)
    area = np.linalg.norm(np.cross(p[f[:, 1]] - p[f[:, 0]], p[f[:, 2]] - p[f[:, 0]]), axis=1)
    keep = area > 1.e-8
    used, indices = np.unique(f[keep], return_inverse=True)
    v, f, c, slots = v[used], indices.reshape(-1, 3), c[used], slots[keep]
    if uv is not None:
        uv = np.clip(uv[used], .0, 1.)
    assert set(slots) == set(range(len(paints)))
    _, refs = np.unique(p[used], axis=0, return_inverse=True)
    triangles = np.sort(refs.ravel()[f], axis=1)
    assert len(f) == len(np.unique(triangles, axis=0)), name
    print(f"{name:19s} {len(f):6d} triangles, {len(paints)} surfaces, "
          f"{v.min(0).round(3)} – {v.max(0).round(3)}", flush=True)
    return v, f, np.clip(c, .0, 1.), slots, paints, uv


def check(pieces):
    for name in TILES + tuple(BELTS):
        if name not in pieces:
            continue
        keys = [k for k in pieces if k.startswith(name)]
        v = np.vstack([pieces[k][0] for k in keys])
        span = (RUN if name == "belt_long" else RUN * .5, RUN * .5)
        assert np.allclose(np.abs(v[:, [0, 2]]).max(0), span)
        assert v[:, 1].max() < .09 and v[:, 1].min() > -3.
        assert sum(len(pieces[k][4]) for k in keys) <= 5
    if set(SWITCH) <= pieces.keys():
        v = np.vstack([pieces[k][0] for k in SWITCH])
        assert np.linalg.norm(v[:, [0, 2]], axis=1).max() <= .801
        assert np.isclose(v[:, 1].min(), .0) and np.isclose(v[:, 1].max(), 1.05)
        assert sum(len(pieces[k][4]) for k in SWITCH) <= 9
    if set(PRIZE) <= pieces.keys():
        v = pieces["crate"][0]
        f = np.vstack([pieces[k][0] for k in PRIZE[1:]])
        assert np.allclose(v.min(0), -HALF) and np.allclose(v.max(0), HALF)
        assert np.allclose(v, f)
    if set(pieces) == set(NAMES):
        belt = [k for k in CONVEYORS if k.startswith("belt_long")]
        total = sum(len(pieces[k][1]) * count for keys, count in (
            (TILES[:1], 10), (TILES[1:], 3), (belt, 6), (SWITCH, 3), (PRIZE[:1], 3)) for k in keys)
        print(f"Play set at 10 decks, 3 presses, 6 long conveyors, 3 switches and 3 prizes {total:,} triangles.")
        assert total <= 300000


def material(name):
    if name in bpy.data.materials:
        return bpy.data.materials[name]
    m = bpy.data.materials.new(name)
    m.use_backface_culling = True
    if not m.node_tree:
        m.use_nodes = True
    tree = m.node_tree
    bsdf = tree.nodes["Principled BSDF"].inputs
    color = tree.nodes.new("ShaderNodeVertexColor")
    color.layer_name = "Lacquer"
    albedo = color.outputs["Color"]
    if name in TINT:
        tint = tree.nodes.new("ShaderNodeMix")
        tint.data_type = "RGBA"
        tint.blend_type = "MULTIPLY"
        tint.inputs[0].default_value = 1.
        tree.links.new(albedo, tint.inputs[6])
        tint.inputs[7].default_value = (*rgb(TINT[name]), 1)
        albedo = tint.outputs[2]
    tree.links.new(albedo, bsdf["Base Color"])
    bsdf["Roughness"].default_value, bsdf["Metallic"].default_value = SURFACES[name]
    if name in LUMEN:
        tint, power = LUMEN[name]
        bsdf["Emission Color"].default_value = (*rgb(tint), 1)
        bsdf["Emission Strength"].default_value = power
    return m


def shade_part(name, arrays):
    from mathutils.bvhtree import BVHTree

    v, f, col, slots, finishes, _ = arrays
    rays = int(ARGS.get("rays", 10))
    if rays and not name.endswith("_tread") and name not in SWITCH[2:]:
        tree = BVHTree.FromPolygons(v.tolist(), f.tolist(), all_triangles=True)
        shade = 1. - ambient(v, vertex_normals(v, f), tree, rays=rays, reach=.192 if name in TILES + CONVEYORS else .123)
        for key in TINT:
            if key in finishes:
                shade[f[slots == finishes.index(key)].ravel()] = .0
        col *= 1. - shade[:, None] * [.323, .296, .261]


def mesh(name, arrays):
    v, f, col, slots, finishes, uv = arrays
    pivot = PIVOTS.get(name, ZERO)
    geometry = bpy.data.meshes.new(name)
    geometry.from_pydata(to_blender(v - pivot).tolist(), [], f.tolist())
    for finish in finishes:
        geometry.materials.append(material(finish))
    geometry.polygons.foreach_set("material_index", slots)
    geometry.polygons.foreach_set("use_smooth", np.ones(len(f), bool))
    geometry.set_sharp_from_angle(angle=radians(63.))
    color = geometry.color_attributes.new("Lacquer", "FLOAT_COLOR", "POINT")
    color.data.foreach_set("color", np.column_stack([col, np.ones(len(col))]).astype(np.float32).ravel())
    geometry.color_attributes.active_color = color
    if uv is not None:
        layer = geometry.uv_layers.new(name="Belt")
        coords = uv[f.ravel()].astype(np.float32)
        coords[:, 1] = 1. - coords[:, 1]
        layer.data.foreach_set("uv", coords.ravel())
    geometry.update()
    assert not geometry.validate(verbose=True), name
    obj = bpy.data.objects.new(name, geometry)
    obj.location = to_blender(pivot)
    bpy.context.collection.objects.link(obj)


def build(names):
    pieces = {name: construct(name) for name in names}
    check(pieces)
    if "bpy" not in sys.modules:
        return
    target = Path(ARGS["out"]).resolve() if "out" in ARGS else OUT
    if target == OUT:
        assert set(pieces) == set(NAMES) and int(ARGS.get("rays", 10)) > 0
    bpy.ops.wm.read_factory_settings(use_empty=True)
    complete = set(PRIZE) <= pieces.keys()
    for key, piece in pieces.items():
        if not complete or key not in PRIZE[1:]:
            shade_part(key, piece)
    if complete:
        # Preserve the paint across the break frame, down to the occluded seams.
        start = 0
        for key in PRIZE[1:]:
            col = pieces[key][2]
            col[:] = pieces["crate"][2][start:start + len(col)]
            start += len(col)
    for key, piece in pieces.items():
        mesh(key, piece)
    target.parent.mkdir(exist_ok=True, parents=True)
    bpy.ops.export_scene.gltf(filepath=str(target), export_format="GLB", export_yup=True,
                              export_animations=False, export_cameras=False, export_lights=False,
                              export_materials="EXPORT", export_texcoords=True, export_tangents=False,
                              export_vertex_color="ACTIVE", export_all_vertex_colors=False,
                              export_apply=False, export_extras=False)
    if set(names) == set(NAMES):
        write_constants(target)


if __name__ == "__main__":
    if "bpy" in sys.modules:
        import bpy
        build(ARGS["select"].split(",") if "select" in ARGS else NAMES)
    else:
        build(sys.argv[1:] or NAMES)
