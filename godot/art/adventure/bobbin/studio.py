"""A small CPU turntable. The temporary poses only test the meshes and their pivots."""
import math
from pathlib import Path

import numpy as np

from loom import PAW, SHOULDER, Y, ZERO, hand, orient, turn, unit, v3


def stage(lion, action="idle"):
    """World transforms at the test pose. Rest is a translation tree and six local petal yaws."""
    rot, move = {}, {}
    for s, suffix in ((1, "L"), (-1, "R")):
        if action == "blink":
            rot["lid_"+suffix] = turn(x=45)
            rot["lower_"+suffix] = turn(x=-64)
        if action == "laugh":
            rot["lid_"+suffix] = turn(x=42)
            rot["lower_"+suffix] = turn(x=-72)
            rot["brow_"+suffix] = turn(z=-s*19)
            move["brow_"+suffix] = v3(0., .089, -.075)
            rot["jaw"] = turn(x=42)
            rot["cheek_"+suffix] = turn(z=s*9)
            rot["ear_"+suffix] = turn(z=s*10)
            rot["head"] = turn(x=-14, z=6)
        if action in ("glare", "slam"):
            rot["brow_"+suffix] = turn(z=18*s)
            move["brow_"+suffix] = v3(-s*.027, -.058, .034)
            rot["eye_"+suffix] = turn(x=11, y=8)
            rot["lid_"+suffix] = turn(x=14, z=8*s)
            rot["jaw"] = turn(x=18)
            rot["head"] = turn(x=5, z=3)
        if action == "regal":
            rot["head"] = turn(x=-6, z=-5)
            rot["ear_"+suffix] = turn(z=5*s)
            rot["eye_"+suffix] = turn(y=11, x=10)
            rot["lid_"+suffix] = turn(x=4 if s > 0 else 12)
            if s > 0:
                move["brow_"+suffix] = v3(0., .117, -.075)
                rot["brow_"+suffix] = turn(z=-29)
        if action == "slam" and s > 0:
            move["paw_"+suffix] = v3(3.74, 4.125, 1.565)-hand(PAW, s)
            rot["paw_"+suffix] = turn(x=36, z=-12*s)
        if action == "bow":
            rot["body"] = turn(x=68)
            move["body"] = v3(0., .62, 0.)
            rot["head"] = turn(x=53)
            move["paw_"+suffix] = v3(2.968*s, .805, 3.616)-hand(PAW, s)
            rot["paw_"+suffix] = turn(x=90, z=-7*s)
            rot["lid_"+suffix] = turn(x=45)
            rot["lower_"+suffix] = turn(x=-64)
            rot["jaw"] = turn(x=24)
        if action in ("open", "bow", "show"):
            for i in range(6):
                rot["petal_"+str(i)] = turn(x=77)
            move["gem"] = Y*.208
            if action == "bow":
                rot["gem"] = turn(x=-145)
        elif action != "idle":
            move["gem"] = -Y*.16
    transforms = {}
    for name, n in lion.nodes.items():
        base, basis = transforms.get(n.parent, (ZERO, np.eye(3)))
        pivot = base+basis@(n.at+move.get(name, ZERO))
        axes = basis@turn(y=n.yaw)@rot.get(name, np.eye(3))
        transforms[name] = (pivot, axes)
    return transforms


def model(lion, action):
    marks = stage(lion, action)
    for name, n in lion.nodes.items():
        p, normals, color, uv, uv2, faces = n.arrays()
        pivot, basis = marks[name]
        if name == "gem":
            if action in ("bow", "open", "show"):
                p *= 1.165
            elif action != "idle":
                p *= .69
        if name.startswith("arm_"):
            shoulder = hand(SHOULDER, 1 if name.endswith("L") else -1)
            reach = hand(PAW, 1 if name.endswith("L") else -1)-shoulder
            actual = marks["paw_"+name[-1]][0]-pivot
            axis = unit(reach)
            length = np.linalg.norm(actual)/np.linalg.norm(reach)
            p += np.outer(p@axis, axis)*(length-1.)
            normals += np.outer(normals@axis, axis)*(1./length-1.)
            basis = orient(basis@axis, actual)@basis
        yield name, p@basis.T+pivot, unit(normals@basis.T), color, uv, uv2, faces


def report(lion, action, full=False):
    transforms = stage(lion, action)
    for name, p, n, _, uv, _, _ in model(lion, action):
        surface = p+n*uv[:, :1]*.55
        if full or surface[:, 1].min() < -.05 or name in ("paw_L", "crown", "gem", "head", "body"):
            print(f" {name:14} at {transforms[name][0].round(3)}, "
                  f"bounds {surface.min(0).round(3)} to {surface.max(0).round(3)}")


def preview(lion, options, *, pose=model):
    """Preview the near, far, open and folded views. Never invokes a GPU renderer."""
    import bpy
    from mathutils import Vector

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
    scene.world = bpy.data.worlds.new("Night")
    if scene.world.node_tree is None:
        scene.world.use_nodes = True
    scene.world.node_tree.nodes["Background"].inputs["Color"].default_value = (.021, .035, .078, 1.)

    def shader(k):
        mat = bpy.data.materials.new("Textile"+str(k))
        if mat.node_tree is None:
            mat.use_nodes = True
        tree = mat.node_tree
        nodes, links = tree.nodes, tree.links
        paper = nodes.get("Principled BSDF").inputs
        paper["Roughness"].default_value = (.87, .84, .23, .26, .97, .16)[k]
        paper["Metallic"].default_value = .78 if k == 3 else .0
        colors = nodes.new("ShaderNodeVertexColor")
        colors.layer_name = "colors"
        links.new(colors.outputs["Color"], paper["Base Color"])
        if k in (0, 1, 4):
            paper["Sheen Weight"].default_value = .18 if k == 1 else .11
            if "grain" in options:
                tex = nodes.new("ShaderNodeTexCoord")
                noise = nodes.new("ShaderNodeTexNoise")
                noise.inputs["Scale"].default_value = 83. if k != 1 else 47.
                noise.inputs["Detail"].default_value = 1.8
                bump = nodes.new("ShaderNodeBump")
                bump.inputs["Strength"].default_value = .43
                bump.inputs["Distance"].default_value = .017
                links.new(tex.outputs["Object"], noise.inputs["Vector"])
                links.new(noise.outputs["Fac"], bump.inputs["Height"])
                links.new(bump.outputs["Normal"], paper["Normal"])
        if k == 5:
            links.new(colors.outputs["Color"], paper["Emission Color"])
            paper["Emission Strength"].default_value = .75
        return mat

    mats = list(map(shader, range(6)))
    selections = options.get("views", "idle@0,regal@36,idle@129").split(",")
    cols = int(options.get("cols", min(3, len(selections))))
    rows = math.ceil(len(selections)/cols)
    focus = options.get("focus", "all")
    focus_at = {"all": [0., 3.41, 0., 8.34], "face": [0., 4.43, .485, 5.34],
                "eyes": [0., 4.43, 1.10, 3.62], "crown": [0., 6.20, .0, 4.95],
                "bow": [0., 1.93, 2.1, 9.06]}
    cx, cy, cz, step = focus_at[focus]
    step = float(options.get("step", step))
    center = np.array([cx, cy, cz])
    if "center" in options:
        center = np.array(list(map(float, options["center"].split(","))))
    camera = bpy.data.objects.new("Camera", bpy.data.cameras.new("Orthographic"))
    scene.collection.objects.link(camera)
    scene.camera = camera
    camera.location = (0., -18., math.tan(math.radians(float(options.get("rise", 8.))))*18.)
    camera.rotation_euler = (-camera.location).to_track_quat("-Z", "Y").to_euler()
    up = camera.rotation_euler.to_matrix()@Vector((0., 1., 0.))
    camera.data.type = "ORTHO"
    camera.data.ortho_scale = step*max(rows, cols)
    px = int(options.get("px", 442))
    scene.render.resolution_x, scene.render.resolution_y = cols*px, rows*px
    scene.render.resolution_percentage = 100

    def coords(p):
        return np.ascontiguousarray(p[:, [0, 2, 1]]*(1, -1, 1), dtype="f4")

    for i, sample in enumerate(selections):
        row, col = divmod(i, cols)
        location = Vector((col-(cols-1)/2, 0, 0))*step + up*((rows-1)/2-row)*step
        action, _, yaw = sample.partition("@")
        spin = turn(y=float(yaw or 0.))
        if "ground" in options:
            mat = bpy.data.materials.new("Palace tiles")
            if mat.node_tree is None:
                mat.use_nodes = True
            mat.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (.055, .078, .135, 1.)
            mesh = bpy.data.meshes.new("Stage")
            points = np.array([(x*step*.485, -center[1], z*4.9)
                               for x, z in ((1, 1), (1, -1), (-1, -1), (-1, 1))])
            mesh.from_pydata(coords(points).tolist(), [], [(0, 1, 2, 3)])
            mesh.materials.append(mat)
            obj = bpy.data.objects.new("Stage", mesh)
            scene.collection.objects.link(obj)
            obj.location = location
        for name, p, normals, color, uv, uv2, faces in pose(lion, action):
            p = p + normals*uv[:, :1]*float(options.get("nap", .60))
            p = (p-center)@spin.T
            if focus != "all" and (p[:, 1].max() < -step*.76 or p[:, 1].min() > step*.76):
                continue
            mesh = bpy.data.meshes.new(name)
            mesh.from_pydata(coords(p).tolist(), [], faces.tolist())
            for mat in mats:
                mesh.materials.append(mat)
            mesh.polygons.foreach_set("material_index", uv[faces[:, 0], 1].astype("i4"))
            mesh.polygons.foreach_set("use_smooth", np.ones(len(faces), dtype=bool))
            layer = mesh.color_attributes.new("colors", "FLOAT_COLOR", "POINT")
            visible = color[:, :3]*(.65+.35*uv2[:, :1])
            layer.data.foreach_set("color", np.column_stack((visible, np.ones(len(p)))).astype("f4").ravel())
            mesh.update()
            mesh.normals_split_custom_set_from_vertices(coords(normals@spin.T).tolist())
            obj = bpy.data.objects.new(name, mesh)
            scene.collection.objects.link(obj)
            obj.location = location
    for direction, power, tint in (((-5, -7, 7), 3.13, (1., .90, .78)),
                                  ((5, -6, 1.5), 1.54, (.68, .83, 1.)),
                                  ((2, 4, 6), 3.28, (1., .76, .52)),
                                  ((0, -1, -5), .56, (1., .60, .40))):
        lamp = bpy.data.lights.new("Soft", "SUN")
        lamp.energy, lamp.color, lamp.angle = power, tint, .48
        light = bpy.data.objects.new("Sun", lamp)
        scene.collection.objects.link(light)
        light.rotation_euler = (-Vector(direction)).to_track_quat("-Z", "Y").to_euler()
    scene.render.filepath = str(Path(options["proof"]).resolve())
    bpy.ops.render.render(write_still=True)
