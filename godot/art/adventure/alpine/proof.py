"""CPU colour proof with the same light mask and side mist as the train."""
from pathlib import Path

import bpy
import numpy as np
from mathutils import Vector

from enamel import TAU, Kit, mix, rgb, smooth, surface, unit
from kit import to_object


def paint(obj, mist):
    mat = bpy.data.materials.new("Moonwash")
    if mat.node_tree is None:
        mat.use_nodes = True
    nodes, links = mat.node_tree.nodes, mat.node_tree.links
    nodes.clear()

    def node(kind, **settings):
        n = nodes.new("ShaderNode"+kind)
        for name, value in settings.items():
            setattr(n, name, value)
        return n

    geo = node("NewGeometry")
    colours = node("VertexColor", layer_name=obj.data.color_attributes.active_color.name)
    texture = node("SeparateXYZ")
    links.new(node("TexCoord").outputs["UV"], texture.inputs[0])
    light = node("Math", operation="MULTIPLY_ADD")
    light.inputs[1].default_value = 0.6
    light.inputs[2].default_value = 1
    links.new(texture.outputs[0], light.inputs[0])
    ink = node("VectorMath", operation="SCALE")
    links.new(colours.outputs[0], ink.inputs[0])
    links.new(light.outputs[0], ink.inputs["Scale"])
    c = ink.outputs[0]
    if mist:
        p = node("SeparateXYZ")
        links.new(geo.outputs["Position"], p.inputs[0])
        flat = node("CombineXYZ")
        links.new(p.outputs[0], flat.inputs[0])
        links.new(p.outputs[1], flat.inputs[1])
        distance = node("VectorMath", operation="LENGTH")
        links.new(flat.outputs[0], distance.inputs[0])
        amount = node("MapRange", interpolation_type="SMOOTHSTEP")
        amount.inputs[1].default_value = 68
        amount.inputs[2].default_value = 108
        links.new(distance.outputs["Value"], amount.inputs[0])
        blend = node("MixRGB")
        blend.inputs[2].default_value = (*rgb("435383"), 1)
        links.new(amount.outputs[0], blend.inputs[0])
        links.new(c, blend.inputs[1])
        c = blend.outputs[0]
    wash = node("Emission")
    links.new(c, wash.inputs[0])
    face = node("MixShader")
    links.new(geo.outputs["Backfacing"], face.inputs[0])
    links.new(wash.outputs[0], face.inputs[1])
    links.new(node("BsdfTransparent").outputs[0], face.inputs[2])
    links.new(face.outputs[0], node("OutputMaterial").inputs[0])
    obj.data.materials.clear()
    obj.data.materials.append(mat)


def gradient():
    # Approximate the moon's angular size and the bright pass so a backlit
    # peak can be checked from either end of the moving train.
    a, h = np.meshgrid(np.arange(128)*TAU/128, np.linspace(-1.57, 1.57, 68))
    pos = np.stack((np.sin(a)*np.cos(h), np.sin(h), np.cos(a)*np.cos(h)), -1)
    c = mix("666bb5", "0b143b", smooth(-0.035, 0.73, np.maximum(0, np.sin(h))**0.62))
    moon = unit(np.array([-0.39, 0.32, -1]))
    glow = 0.018 / (np.sum((pos-moon)**2, axis=-1)*9+0.023)
    c += glow[..., None]*np.array([0.51, 0.68, 1.0])
    sky = Kit()
    surface(sky, pos*464, c, wrap=True)
    across = unit(np.cross(moon, [0.0, 1.0, 0.0]))
    up = unit(np.cross(across, moon))
    t = np.arange(64)*(TAU/64)
    v = 420*(moon+0.056*(np.outer(np.cos(t), across)+np.outer(np.sin(t), up)))
    sky.add(np.vstack((v, 420*moon)), [(i, (i+1)%64, 64) for i in range(64)], np.ones(3))
    obj = to_object("Sky proof", sky, sharp=180, weighted=False)
    paint(obj, False)
    return obj


def proof(objects, args):
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.render.threads_mode = "FIXED"
    scene.render.threads = 2
    scene.cycles.samples = int(args.get("samples", 3))
    scene.cycles.max_bounces = 0
    scene.cycles.transparent_max_bounces = 12
    scene.cycles.use_adaptive_sampling = False
    scene.cycles.use_denoising = False
    scene.view_settings.view_transform = "Standard"
    scene.render.resolution_x = int(args.get("px", 1024))
    scene.render.resolution_y = int(args.get("py", 576))
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"
    sky = gradient()
    for name, obj in objects.items():
        moving = name.startswith("loop_")
        paint(obj, moving)
        if moving:
            off = float(args.get("slide", 0))
            obj.location.x = off
            tiles = [obj]
            for sign in (-1, 1):
                other = obj.copy()
                other.data = obj.data.copy()
                other.location.x = off + sign*144
                scene.collection.objects.link(other)
                tiles.append(other)
            for tile in tiles:
                v = np.empty((len(tile.data.vertices), 3), np.float32)
                tile.data.vertices.foreach_get("co", v.ravel())
                tuck = smooth(92, 116, np.hypot(v[:, 0]+tile.location.x, v[:, 1]))
                v[:, 2] -= np.maximum(0, v[:, 2]+13)*tuck
                tile.data.vertices.foreach_set("co", v.ravel())
                tile.data.update()

    cam = bpy.data.objects.new("Sleeper", bpy.data.cameras.new("Sleeper"))
    scene.collection.objects.link(cam)
    scene.camera = cam
    cam.data.clip_end = 720
    views = {
        "town": ((-23, 5, -4), (-25, -5, 41)),
        "pond": ((21, 4, -4), (19, -7, 39)),
        "river": ((-7, 5, 2), (1, -23, 12)),
        "mill": ((-30, 6, 2), (-26, -9, -29)),
        "gorge": ((40, 8, 0), (35, -10, -41)),
        "horizon": ((0, 4.8, 0), (0, 6.2, 40)),
        "front": ((40, 10, 8), (75, 4, 9)),
        "low": ((34, -4, -13), (74, -8, -15)),
        "rear": ((-52, 17, -14), (-87, 8, -19)),
        "top": ((3, 155, 8), (3, 0, 0)),
    }
    jobs = args.get("views", "town").split(",")
    path = Path(args["proof"]).resolve()
    for job in jobs:
        if job in views:
            eye, target = views[job]
            aim = np.subtract(target, eye)
        else:
            a = np.radians(float(job))
            pitch = np.radians(float(args.get("pitch", 11)))
            eye = tuple(float(args.get(k, d)) for k, d in zip("xyz", (0, 5, 0)))
            aim = (np.sin(a), -np.tan(pitch), np.cos(a))
        cam.location = (eye[0], -eye[2], eye[1])
        sky.location = cam.location
        cam.rotation_euler = Vector((aim[0], -aim[2], aim[1])).to_track_quat("-Z", "Y").to_euler()
        cam.data.angle = np.radians(float(args.get("fov", 79)))
        scene.render.filepath = str(path.with_name(f"{path.stem}_{job}.png") if len(jobs)>1 else path)
        bpy.ops.render.render(write_still=True)
