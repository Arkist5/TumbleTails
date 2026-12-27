"""The Great Bakery Heist, Chapter 1. Run from the repository root.
blender -b --factory-startup -t 2 -P godot/art/adventure/bakery/build_bakery.py
... -- proof=qa/christmas24/bakeryArt/front.png source=glb angle=18 elevation=21
... -- proof=qa/christmas24/bakeryArt/high.png select=gateau,heart px=540 samples=8
... -- proof=qa/christmas24/bakeryArt/roll.png select=croissant pitch=134 angle=-26
Plain Python with NumPy checks geometry only. A proof never overwrites the game file.
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from sugar import *  # noqa: F403

OUT = Path(__file__).resolve().parents[3] / "adventure/bakery/props.glb"
ARGS = dict(s.split("=", 1) for s in sys.argv[sys.argv.index("--") + 1:] if "=" in s) if "--" in sys.argv else {}
PROOF = ARGS.get("proof")
NAMES = {
    "gateau": ("patisserie", (1.22, 1.15, 1.22)),
    "heart": ("patisserie", (.86, None, None)),
    "croissant": ("patisserie", (1.80, None, 1.10)),
    "counter": ("display", (3.40, 1.45, 1.55)),
    "cart": ("van", (4.60, 3.55, 2.20)),
    "oven": ("boulangerie", (4.40, 3.40, 2.40)),
    "tea": ("display", (3.20, None, 2.40)),
    "flour": ("boulangerie", (2.80, 1.35, 1.80)),
}


def sculpt(name):
    import importlib
    module, size = NAMES[name]
    model.start()
    getattr(importlib.import_module(module), name)()
    return model.pack(name, size)


def material(name):
    if name in bpy.data.materials:
        return bpy.data.materials[name]
    roughness, metallic = FINISHES[name]
    m = bpy.data.materials.new(name)
    m.use_backface_culling = True
    if not m.node_tree:
        m.use_nodes = True
    tree = m.node_tree
    node = tree.nodes["Principled BSDF"]
    colours = tree.nodes.new("ShaderNodeVertexColor")
    colours.layer_name = "Frost"
    tree.links.new(colours.outputs["Color"], node.inputs["Base Color"])
    node.inputs["Metallic"].default_value = metallic
    node.inputs["Roughness"].default_value = roughness
    if name == GLOW:
        node.inputs["Emission Color"].default_value = (*rgb("ff7622"), 1)
        node.inputs["Emission Strength"].default_value = 2.3
    return m


def mesh(name, arrays):
    from mathutils.bvhtree import BVHTree
    vertices, faces, col, slots, finishes = arrays
    assert len(finishes) < 10
    # Only self-occlusion. No shadows of neighbouring props, scenery or players.
    if int(ARGS.get("ao", 1)):
        normals = vertex_normals(vertices, faces)
        scale = max(1., 2. / np.ptp(vertices, axis=0).max())
        positions = scale * vertices
        tree = BVHTree.FromPolygons(positions.tolist(), faces.tolist(), all_triangles=True)
        openness = ambient(positions, normals, tree, rays=9, reach=.31)
        col *= .64 + .36 * openness[:, None]
    geometry = bpy.data.meshes.new(name)
    geometry.from_pydata((vertices * [1, 1, -1])[:, [0, 2, 1]].tolist(), [], faces.tolist())
    for finish in finishes:
        geometry.materials.append(material(finish))
    geometry.polygons.foreach_set("material_index", slots)
    geometry.polygons.foreach_set("use_smooth", np.ones(len(faces), bool))
    geometry.set_sharp_from_angle(angle=radians(67.0))
    colors = geometry.color_attributes.new("Frost", "FLOAT_COLOR", "POINT")
    colors.data.foreach_set("color", np.column_stack([col, np.ones(len(col))]).astype(np.float32).ravel())
    geometry.color_attributes.active_color = colors
    geometry.update()
    assert not geometry.validate(verbose=True), name
    obj = bpy.data.objects.new(name, geometry)
    bpy.context.collection.objects.link(obj)
    return obj


def studio(objects):
    """Small Cycles CPU shelf for inspecting the actual meshes from a fixed viewpoint."""
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = int(ARGS.get("samples", 6))
    scene.cycles.use_adaptive_sampling = False
    scene.cycles.max_bounces = 3
    scene.cycles.use_denoising = True
    scene.cycles.denoiser = "OPENIMAGEDENOISE"
    if hasattr(scene.cycles, "denoising_use_gpu"):
        scene.cycles.denoising_use_gpu = False
    scene.render.threads_mode = "FIXED"
    scene.render.threads = 2
    scene.view_settings.view_transform = "AgX"
    scene.view_settings.look = "AgX - Medium High Contrast"
    scene.world = bpy.data.worlds.new("Morning")
    if not scene.world.node_tree:
        scene.world.use_nodes = True
    world = scene.world.node_tree.nodes["Background"].inputs
    world["Color"].default_value = (.66, .72, .92, 1)
    world["Strength"].default_value = .66

    def lamp(source, power, size, tint, kind="AREA"):
        light = bpy.data.lights.new("Window", type=kind)
        light.energy = power
        light.color = tint
        if kind == "AREA":
            light.size = size
        else:
            light.angle = size
        obj = bpy.data.objects.new("Window", light)
        scene.collection.objects.link(obj)
        obj.location = source
        obj.rotation_euler = (-obj.location).to_track_quat("-Z", "Y").to_euler()

    lamp((-5, -4, 8), 2.55, .30, (1, .84, .67), "SUN")
    lamp((6, -7, 8), 650, 6, (.77, .9, 1.))
    lamp((2, 8, 8), 1400, 6, (1., .87, .65))
    elevation = radians(float(ARGS.get("elevation", 24)))
    heading = radians(float(ARGS.get("angle", 19)))
    pitch = radians(float(ARGS.get("pitch", 0)))
    view = bpy.data.cameras.new("Inspection")
    camera = bpy.data.objects.new("Inspection", view)
    scene.collection.objects.link(camera)
    scene.camera = camera
    camera.location = (0., -28 * cos(elevation), 28 * sin(elevation))
    camera.rotation_euler = (-camera.location).to_track_quat("-Z", "Y").to_euler()
    view.type = "ORTHO"
    cols = min(len(objects), int(ARGS.get("cols", 4)))
    rows = (len(objects) + cols - 1) // cols
    step = 2.45
    view.ortho_scale = step * max(rows, cols)
    right, up = np.array([1., 0., 0.]), np.array([0., sin(elevation), cos(elevation)])
    for index, obj in enumerate(objects):
        row, col = divmod(index, cols)
        obj.rotation_euler = (pitch, 0., heading)
        points = np.zeros(len(obj.data.vertices) * 3, dtype=np.float32)
        obj.data.vertices.foreach_get("co", points)
        p = points.reshape(-1, 3) @ np.array(obj.rotation_euler.to_matrix()).T
        floor = p[:, 2].min()
        p[:, 2] -= floor
        projected = p @ np.column_stack([right, up])
        scale = step * .855 / np.ptp(projected, axis=0).max()
        center = (projected.max(axis=0) + projected.min(axis=0)) * (scale / 2)
        obj.scale = (scale,) * 3
        obj.location = (step * (col - (cols - 1) / 2) - center[0],
                        (step * ((rows - 1) / 2 - row) - center[1]) / sin(elevation), -floor * scale)
    bpy.ops.mesh.primitive_plane_add(size=180, location=(0., 0., -.003))
    paper = bpy.data.materials.new("Studio backdrop")
    paper.diffuse_color = (*rgb("bed4d7"), 1)
    bpy.context.object.data.materials.append(paper)
    px = int(ARGS.get("px", 400))
    scene.render.resolution_x, scene.render.resolution_y = px * cols, px * rows
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"
    scene.render.filepath = str(Path(PROOF).resolve())
    bpy.ops.render.render(write_still=True)


def build():
    from mathutils import Matrix
    bpy.ops.wm.read_factory_settings(use_empty=True)
    names = ARGS["select"].split(",") if PROOF and "select" in ARGS else list(NAMES)
    if ARGS.get("source") == "glb":
        assert PROOF
        bpy.ops.import_scene.gltf(filepath=str(OUT))
        assert set(scene_obj.name for scene_obj in bpy.context.scene.objects) == set(NAMES)
        for obj in bpy.context.scene.objects:
            assert obj.type == "MESH" and obj.data.name == obj.name
            assert obj.matrix_world == Matrix.Identity(4) and not obj.parent
            assert abs(min(v.co.z for v in obj.data.vertices)) < .00001
            obj.hide_render = obj.name not in names
        objects = [bpy.data.objects[name] for name in names]
    else:
        objects = [mesh(name, sculpt(name)) for name in names]
    count = sum(len(o.data.polygons) for o in objects)
    print("Triangle total", count, flush=True)
    if PROOF:
        studio(objects)
        return
    assert count <= 215000
    OUT.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=str(OUT), export_format="GLB", export_yup=True, export_animations=False,
                              export_cameras=False, export_lights=False, export_materials="EXPORT",
                              export_texcoords=False, export_tangents=False, export_vertex_color="ACTIVE",
                              export_all_vertex_colors=False, export_apply=False, export_extras=False)


if __name__ == "__main__":
    if "bpy" in sys.modules:
        import bpy
        build()
    else:
        names = sys.argv[1:] or NAMES
        print("Triangle total", sum(len(sculpt(name)[1]) for name in names))
