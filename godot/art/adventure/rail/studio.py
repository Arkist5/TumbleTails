"""CPU-only fixture for checking the forms at platform height and from above."""
import math
from pathlib import Path

import bpy
import numpy as np
from mathutils import Vector

from works import CAR_AXLES, DRIVERS, TWINS, rgb


def lighting(scene, night):
    scene.world = bpy.data.worlds.new("Night run")
    if scene.world.node_tree is None:
        scene.world.use_nodes = True
    w = scene.world.node_tree
    sky = w.nodes["Background"]
    sky.inputs[0].default_value = (0.51, 0.67, 1.0, 1)
    sky.inputs[1].default_value = 0.32 if night else 0.66
    paper = w.nodes.new("ShaderNodeBackground")
    paper.inputs[0].default_value = (*rgb("283552" if night else "98b4c4"), 1)
    mix = w.nodes.new("ShaderNodeMixShader")
    w.links.new(w.nodes.new("ShaderNodeLightPath").outputs["Is Camera Ray"], mix.inputs[0])
    w.links.new(sky.outputs[0], mix.inputs[1])
    w.links.new(paper.outputs[0], mix.inputs[2])
    w.links.new(mix.outputs[0], w.nodes["World Output"].inputs[0])

    def sun(at, power, shade, size):
        lamp = bpy.data.lights.new("Key", "SUN")
        lamp.energy, lamp.angle, lamp.color = power, size, shade
        obj = bpy.data.objects.new("Key", lamp)
        scene.collection.objects.link(obj)
        obj.location = at
        obj.rotation_euler = (-obj.location).to_track_quat("-Z", "Y").to_euler()

    sun((0.6, -1.0, 1.3), 1.46 if night else 2.89,
        (0.58, 0.79, 1.0) if night else (1, 0.89, 0.75), 0.48)
    sun((-1, -0.3, 0.7), 0.68 if night else 1.19, (0.74, 0.86, 1.0), 0.52)
    sun((-0.55, 1.0, 0.45), 2.17 if night else 2.1,
        (1, 0.59, 0.317) if night else (1, 0.84, 0.61), 0.25)


def arrange(objects, names, gap):
    for obj in objects.values():
        obj.hide_render = True
    if names == ["wheel"]:
        objects["wheel"].hide_render = False
        return [objects["wheel"]]
    cars = [name for name in names if name != "wheel"]
    lengths = [14.4 if name == "engine" else 10.8 for name in cars]
    pos = -0.5 * (sum(lengths) + gap*(len(cars)-1))
    made = []

    def put(name, at, yaw=0):
        copy = objects[name].copy()
        bpy.context.collection.objects.link(copy)
        copy.hide_render = False
        copy.location = at
        copy.rotation_euler.z = yaw
        made.append(copy)

    for name, length in zip(cars, lengths):
        mid = pos + length*0.5
        put(name, (mid, 0, 0))
        for x in (DRIVERS if name == "engine" else CAR_AXLES):
            for side in TWINS:
                put("wheel", (mid+x, -side*3.38, -4.15), 0 if side > 0 else math.pi)
        pos += length + gap
    return made


def camera(scene, made, args):
    eye = bpy.data.objects.new("Traveller", bpy.data.cameras.new("Traveller"))
    scene.collection.objects.link(eye)
    scene.camera = eye
    view = args.get("view", "hero")
    views = {"hero": (0.72, -1, 0.665), "front": (1, -0.30, 0.36), "side": (0.015, -1, 0.14),
             "reverse": (-0.5, 1, 0.43), "back": (-1, -0.36, 0.42), "roof": (0, -0.08, 1),
             "deck": (-0.55, -0.61, 1), "belly": (0.61, -1, -0.39), "rim": (0.31, -1, 0.28)}
    if view in ("play", "arrival", "cross"):
        loc, target = {"play": ((-6.8, -4.38, 5.1), (0.61, 0, 0.45)),
                       "arrival": ((-13.2, -0.84, 5.05), (-0.83, 0, 0.29)),
                       "cross": ((-0.68, -7.86, 5.1), (0, -0.2, 0.43))}[view]
        eye.location = loc
        eye.rotation_euler = (Vector(target) - eye.location).to_track_quat("-Z", "Y").to_euler()
        eye.data.angle = math.radians(float(args.get("fov", 70)))
        return
    direction = Vector(views[view]).normalized()
    eye.rotation_euler = (-direction).to_track_quat("-Z", "Y").to_euler()
    eye.data.type = "ORTHO"
    rot = eye.rotation_euler.to_matrix()
    projected = []
    for obj in made:
        v = np.empty(len(obj.data.vertices)*3, np.float32)
        obj.data.vertices.foreach_get("co", v)
        points = v.reshape(-1, 3) @ np.array(obj.rotation_euler.to_matrix()).T + obj.location
        projected.append(points @ np.array(rot))
    points = np.vstack(projected)
    mid = (points.max(0) + points.min(0)) * 0.5
    eye.location = rot @ Vector(mid) + direction*90
    w, h = np.ptp(points[:, :2], axis=0)
    eye.data.ortho_scale = max(w, h*scene.render.resolution_x/scene.render.resolution_y) * 1.095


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
    scene.render.resolution_x = int(args.get("px", 704))
    scene.render.resolution_y = int(args.get("py", 478))
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"
    scene.render.filepath = str(Path(args["proof"]).resolve())
    lighting(scene, bool(int(args.get("night", 0))))
    made = arrange(objects, names, float(args.get("gap", 1.45)))
    camera(scene, made, args)
    bpy.ops.render.render(write_still=True)
