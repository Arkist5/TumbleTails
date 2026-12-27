"""Offline stage proofs only. No camera, actors, lighting or destruction baked into the box."""
from pathlib import Path

import numpy as np

from velvet import I, LAMP, METAL, Y, ZERO, blend, rgb, rot, tipping, v
from packed import Scene, king, player


def paints(grain=False):
    import bpy
    for k in range(6):
        mat = bpy.data.materials.new("Finish "+str(k))
        if mat.node_tree is None:
            mat.use_nodes = True
        graph = mat.node_tree
        nodes = graph.nodes
        link = graph.links.new
        inputs = nodes.get("Principled BSDF").inputs
        inputs["Roughness"].default_value = (.829, .772, .269, .323, .850, .211)[k]
        inputs["Metallic"].default_value = .603 if k == METAL else .021
        tint = nodes.new("ShaderNodeVertexColor")
        tint.layer_name = "Dye"
        link(tint.outputs["Color"], inputs["Base Color"])
        if k == LAMP:
            link(tint.outputs["Color"], inputs["Emission Color"])
            inputs["Emission Strength"].default_value = .507
        if k in (0, 1, 4):
            inputs["Sheen Weight"].default_value = .080
            if grain:
                rest = nodes.new("ShaderNodeTexCoord")
                nap = nodes.new("ShaderNodeTexNoise")
                nap.inputs["Scale"].default_value = 47. if k == 1 else 80.
                nap.inputs["Detail"].default_value = 1.7
                bump = nodes.new("ShaderNodeBump")
                bump.inputs["Strength"].default_value = .389
                bump.inputs["Distance"].default_value = .012
                link(rest.outputs["Object"], nap.inputs["Vector"])
                link(nap.outputs["Fac"], bump.inputs["Height"])
                link(bump.outputs["Normal"], inputs["Normal"])
        yield mat


def backdrop(scene):
    import bpy
    from mathutils import Vector
    scene.world = bpy.data.worlds.new("Midnight blue")
    if scene.world.node_tree is None:
        scene.world.use_nodes = True
    graph = scene.world.node_tree
    graph.nodes["Background"].inputs["Color"].default_value = (.015, .024, .056, 1.)
    for axis, watts, tone in [((-.58, .95, .52), 3.23, (1., .907, .824)),
                              ((.9, .43, .76), 1.303, (.73, .861, 1.)),
                              ((.08, .57, -1.), 2.85, (.939, .768, .914)),
                              ((.0, -.55, .48), .831, (.699, .792, 1.))]:
        data = bpy.data.lights.new("Sun", "SUN")
        data.energy, data.color, data.angle = watts, tone, .301
        lamp = bpy.data.objects.new("Lamp", data)
        scene.collection.objects.link(lamp)
        lamp.rotation_euler = (-Vector((axis[0], -axis[2], axis[1]))).to_track_quat("-Z", "Y").to_euler()


def frame(scene, options):
    import bpy
    scene.render.resolution_percentage = 100
    scene.render.resolution_x = int(options.get("px", 1060))
    scene.render.resolution_y = int(options.get("py", 668))
    centre = np.array([float(x) for x in options.get("at", "0,0,0").split(",")])
    width = float(options.get("width", 37.5))
    rise = float(options.get("rise", 27.))
    yaw = float(options.get("yaw", 0.))
    data = bpy.data.cameras.new("Lens")
    camera = bpy.data.objects.new("Camera", data)
    scene.collection.objects.link(camera)
    scene.camera = camera
    if "flat" in options:
        data.type, data.ortho_scale = "ORTHO", width
        distance = 55.
    else:
        angle = np.deg2rad(float(options.get("lens", 39.)))
        data.angle = angle
        distance = width/(2.*np.tan(.5*angle))
    towards = rot(x=-rise, y=yaw)@v(0., .0, distance)
    at = centre+towards
    camera.location = (at[0], -at[2], at[1])
    # Retain the +Z foreground at a vertical elevation, where automatic up vectors flip.
    camera.rotation_euler = (np.deg2rad(90.-rise), .0, np.deg2rad(yaw))


def draw(scene, finishes, item, offset=ZERO, spin=I, warning=.0):
    import bpy
    name, p, n, c, uv, uv2, f = item
    p = p@spin.T+offset
    n = n@spin.T
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(np.column_stack((p[:, 0], -p[:, 2], p[:, 1])).tolist(), [], f.tolist())
    for material in finishes:
        mesh.materials.append(material)
    mesh.polygons.foreach_set("material_index", uv[f[:, 0], 1].astype(np.int32))
    mesh.polygons.foreach_set("use_smooth", np.ones(len(f), bool))
    dye = c[:, :3]*(.65+.35*uv2[:, :1])
    if warning > .0:
        dye = blend(dye, rgb("ff5226"), warning*(.244+.756*c[:, 3]))
    paint = mesh.color_attributes.new("Dye", "FLOAT_COLOR", "POINT")
    paint.data.foreach_set("color", np.column_stack((dye, np.ones(len(p)))).astype(np.float32).ravel())
    mesh.color_attributes.active_color = paint
    mesh.update()
    mesh.normals_split_custom_set_from_vertices(np.column_stack((n[:, 0], -n[:, 2], n[:, 1])).tolist())
    obj = bpy.data.objects.new(name, mesh)
    scene.collection.objects.link(obj)


def arrange(scene, finishes, box, opts):
    gone = set(opts.get("gone", "").split(","))
    falling = set(opts.get("fall", "").split(","))
    for name, node in box.nodes.items():
        if name in gone:
            continue
        if "centre" in opts and name != "hub":
            continue
        if "solo" in opts and name != opts["solo"]:
            continue
        if "late" in opts and name.startswith("outer_"):
            continue
        spin, offset = I, ZERO
        if name in falling:
            drop = float(opts.get("drop", 4.8))
            angle = np.deg2rad(float(opts["tilt"])) if "tilt" in opts else min(1.9, .024*drop**2)
            spin, offset = tipping(node.at, angle, float(opts.get("roll", -.18)),
                                   float(opts.get("drift", 3.2)))
            offset -= drop*Y
        warning = .83 if name in opts.get("warn", "").split(",") else .0
        draw(scene, finishes, (name, *node.arrays()), node.at+offset, spin, warning)
    if "king" in opts:
        for item in king(opts["king"] or "idle"):
            draw(scene, finishes, item, spin=rot(y=float(opts.get("turn", .0))))
    if "cast" in opts:
        for spec in opts["cast"].split("/"):
            who, x, z, yaw = spec.split(",")
            for item in player(who):
                draw(scene, finishes, item, v(float(x), .011, float(z)), rot(y=float(yaw)))


def preview(path, options):
    import bpy
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.render.threads_mode, scene.render.threads = "FIXED", 2
    scene.cycles.samples = int(options.get("samples", 5))
    scene.cycles.use_denoising = True
    scene.cycles.max_bounces = 2
    scene.view_settings.view_transform = "AgX"
    scene.view_settings.look = "AgX - Medium High Contrast"
    backdrop(scene)
    frame(scene, options)
    arrange(scene, list(paints("grain" in options)), Scene(path).model(), options)
    scene.render.filepath = str(Path(options["proof"]).resolve())
    bpy.ops.render.render(write_still=True)
