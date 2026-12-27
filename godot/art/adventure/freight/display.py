"""Render the cargo under the same daylight and moonlight as the train."""
import math
from pathlib import Path

import bpy
import numpy as np
from mathutils import Vector

from studio import arrange, camera, lighting
from works import CAR_AXLES, GODOT, TWINS


def gallery(scene, objects, names, args):
    eye = bpy.data.objects.new("Traveller", bpy.data.cameras.new("Traveller"))
    scene.collection.objects.link(eye)
    scene.camera = eye
    views = {"hero": (0.49, -1, 0.53), "front": (0.013, -1, 0.074),
             "back": (-0.29, 1, 0.37), "top": (0, -0.06, 1),
             "play": (-0.94, -0.58, 0.98), "angle": (1, -0.21, 0.59),
             "reverse": (0.43, 1, 0.68), "bottom": (0.61, -1, -0.56)}
    eye.location = Vector(views[args.get("view", "hero")]).normalized()*22
    eye.rotation_euler = (-eye.location).to_track_quat("-Z", "Y").to_euler()
    eye.data.type = "ORTHO"
    rotation = eye.rotation_euler.to_matrix()
    cols = min(len(names), int(args.get("cols", 3)))
    rows = math.ceil(len(names)/cols)
    tile = int(args.get("px", 360))
    scene.render.resolution_x = tile*cols
    scene.render.resolution_y = tile*rows
    eye.data.ortho_scale = max(cols, rows)
    for key, obj in objects.items():
        obj.hide_render = key not in names
    for i, name in enumerate(names):
        obj = objects[name]
        v = np.empty(len(obj.data.vertices)*3, np.float32)
        obj.data.vertices.foreach_get("co", v)
        p = v.reshape(-1, 3) @ np.array(rotation)
        centre = (p.max(0) + p.min(0))*0.5
        factor = 0.87 / np.ptp(p[:, :2], axis=0).max()
        pos = np.array([i%cols-(cols-1)/2, (rows-1)/2-i//cols, 0]) - centre*factor
        obj.scale = (factor,)*3
        obj.location = rotation @ Vector(pos)


def installed(scene, objects, args):
    """Check the overlap of the bridge and the clearance to all twelve wheels."""
    bpy.ops.import_scene.gltf(filepath=str(GODOT / "adventure/express/ironhorse.glb"))
    train = {key: bpy.data.objects[key] for key in ("wheel", "coach", "wagon", "engine")}
    made = arrange(train, ["coach", "wagon"], 1.1)
    for obj in objects.values():
        obj.hide_render = True

    def put(name, x, y, z, yaw=0):
        copy = objects[name].copy()
        scene.collection.objects.link(copy)
        copy.hide_render = False
        copy.location = (x, -z, y)
        copy.rotation_euler.z = yaw
        made.append(copy)

    put("coupler", 0, 0, 0)
    for car in (-5.95, 5.95):
        for side in TWINS:
            for x in CAR_AXLES[:2]:
                put("piston", car+x+1.86, -4.15, side*3.66, math.pi if side < 0 else 0)
    put("cases", -7.87, 0, -2.34, 0.15)
    put("post", -4.58, 0, 2.54)
    put("bumper", -1.14, 0, -2.58, math.pi/2)
    put("dining", 4.87, 0, -1.35, 0.21)
    put("lamp", 1.12, 0, -3.37)
    put("lamp", 1.12, 0, 3.37)
    put("punch", 8.56, 0, 2.37)
    put("ticket", 8.56, 1.54, 2.37)
    scene.render.resolution_x = int(args.get("px", 1088))
    scene.render.resolution_y = int(args.get("py", 510))
    camera(scene, made, args)


def proof(objects, names, args):
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.render.threads_mode = "FIXED"
    scene.render.threads = 2
    scene.cycles.samples = int(args.get("samples", 6))
    scene.cycles.max_bounces = 2
    scene.cycles.use_adaptive_sampling = False
    scene.cycles.use_denoising = True
    scene.view_settings.view_transform = "AgX"
    scene.view_settings.look = "AgX - Medium High Contrast"
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"
    scene.render.filepath = str(Path(args["proof"]).resolve())
    lighting(scene, bool(int(args.get("night", 0))))
    if args.get("train"):
        installed(scene, objects, args)
    else:
        gallery(scene, objects, names, args)
    bpy.ops.render.render(write_still=True)
