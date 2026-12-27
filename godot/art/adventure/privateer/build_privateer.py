"""Build a reusable kit for the Islander's four guns, six pumps and rival ship.
python -B godot/art/adventure/privateer/build_privateer.py
blender -b --factory-startup -t 2 -P godot/art/adventure/privateer/build_privateer.py
For a partial study use -- out=qa/gun.glb select=cannon_carriage,cannon_barrel,cannonball

Station meshes are siblings in Godot axes. Preserve their imported translations.

* Point a station's +Z outboard. At a gun, yaw its parent ±42 degrees, then use
  negative X rotation on cannon_barrel for up to 32 degrees of elevation.
  Move it back from AXLE along its local Z by up to RANGE. MUZZLE is local to
  that barrel. The radius .38 shot has its own centred mesh.
* Rotate pump_wheel around Z and lift pump_plunger by up to LIFT. The plunger's
  BEACON surface takes a per-instance emission override for a red alarm.
  NOZZLE marks the outlet pointing towards the player on the inboard side.
* The rival shares the Islander's -3.25 waterline. Keep its three roots together.
  VERTEX.x += .265 * UV.x * sin(phase + TAU * UV.y) moves enemy_sails.
  Enemy cannon ports are given in rival.py by BROAD, PORT_Y and ±OUTLET.
* Use the exported roughness, metalness and emission factors with vertex albedo.
  film_privateer.py and verify_privateer.py exercise these transforms on the GLB.
"""
from importlib import import_module
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from foundry import *  # noqa: F403
from build_ship import ARGS, to_blender  # noqa: E402

OUT = BAY / "privateer.glb"
GUN = ("cannon_carriage", "cannon_barrel", "cannonball")
PUMP = ("pump", "pump_wheel", "pump_plunger")
RIVAL = ("enemy", "enemy_sails", "enemy_lights")
NAMES = GUN + PUMP + RIVAL


def construct(name):
    model.start()
    motion.clear()
    module = "broadside" if name in GUN else "well" if name in PUMP else "rival"
    getattr(import_module(module), name)()
    v, f, c = np.vstack(model.v), np.vstack(model.f), np.vstack(model.c)
    slots, paints = np.concatenate(model.m), tuple(model.slots)
    assert np.isfinite(v).all() and np.isfinite(c).all() and set(paints) <= set(SURFACES), paints
    uv = None
    if name == "enemy_sails":
        assert len(motion) == len(model.v) == len(dict(motion))
        uv = np.vstack([v for _, v in sorted(motion)])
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
    if set(GUN) <= pieces.keys():
        v, barrel, ball = (pieces[k][0] for k in GUN)
        assert np.abs(v[:, 0]).max() < .728 and np.abs(v[:, 2]).max() < .88
        assert np.isclose(v[:, 1].min(), .0)
        assert np.isclose(np.linalg.norm(ball, axis=1).max(), .38)
        assert np.isclose((barrel - AXLE)[:, 2].max(), MUZZLE[2])
    if set(PUMP) <= pieces.keys():
        v = np.vstack([pieces[k][0] for k in PUMP])
        assert np.linalg.norm(v[:, [0, 2]], axis=1).max() < .566
        assert np.isclose(v[:, 1].min(), .0)
        assert v[:, 1].max() < 1.171
    if set(NAMES) == pieces.keys():
        gun = sum(len(pieces[k][1]) for k in GUN[:2])
        pump = sum(len(pieces[k][1]) for k in PUMP)
        rival = sum(len(pieces[k][1]) for k in RIVAL)
        assert gun * 4 + pump * 6 < 86000 and rival < 75001
        print(f"Deck equipment at game quantities {gun * 4 + pump * 6:,} triangles, rival {rival:,}.")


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
    tree.links.new(color.outputs["Color"], bsdf["Base Color"])
    bsdf["Roughness"].default_value, bsdf["Metallic"].default_value = SURFACES[name]
    if name in LUMEN:
        tint, power = LUMEN[name]
        bsdf["Emission Color"].default_value = (*rgb(tint), 1)
        bsdf["Emission Strength"].default_value = power
    return m


def mesh(name, arrays):
    from mathutils.bvhtree import BVHTree

    v, f, col, slots, finishes, uv = arrays
    pivot = PIVOTS.get(name, ZERO)
    rays = int(ARGS.get("rays", 8))
    if rays and name not in ("enemy_sails", "enemy_lights", "cannonball"):
        tree = BVHTree.FromPolygons(v.tolist(), f.tolist(), all_triangles=True)
        shade = 1. - ambient(v, vertex_normals(v, f), tree, rays=rays, reach=.519 if name == "enemy" else .136)
        for key in LUMEN:
            if key in finishes:
                shade[f[slots == finishes.index(key)].ravel()] = .0
        col *= 1. - shade[:, None] * [.323, .296, .261]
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
        layer = geometry.uv_layers.new(name="Wind")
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
        assert set(pieces) == set(NAMES) and int(ARGS.get("rays", 8)) > 0
    bpy.ops.wm.read_factory_settings(use_empty=True)
    for key, piece in pieces.items():
        mesh(key, piece)
    target.parent.mkdir(exist_ok=True, parents=True)
    bpy.ops.export_scene.gltf(filepath=str(target), export_format="GLB", export_yup=True,
                              export_animations=False, export_cameras=False, export_lights=False,
                              export_materials="EXPORT", export_texcoords=True, export_tangents=False,
                              export_vertex_color="ACTIVE", export_all_vertex_colors=False,
                              export_apply=False, export_extras=False)


if __name__ == "__main__":
    if "bpy" in sys.modules:
        import bpy
        build(ARGS["select"].split(",") if "select" in ARGS else NAMES)
    else:
        build(sys.argv[1:] or NAMES)
