"""Two-thread CPU inspection of the exported Islander, using the actual GLB materials.
From the project root:
blender -b --factory-startup -t 2 -P godot/art/adventure/frigate/film_ship.py -- out=qa/... shots=beauty,deck
For the camera test, use shots=walk,helm,repair with optional cut=1 and sea=1.
Optional spin=degrees and wind=radians exercise the wheel, lanterns and sails.
"""
from pathlib import Path
import sys

import bpy
from mathutils import Vector

sys.path.insert(0, str(Path(__file__).resolve().parent))
from build_ship import ARGS, OUT, PIVOTS, SAILS, to_blender
from dock import np, math, radians, sin, rgb
from islander import GROUPS, NAMES, WATERLINE, KEEL

FOLDER = Path(ARGS["out"]).resolve()
FILE = Path(ARGS.get("source", OUT)).resolve()
VIEWS = {
    # Target and vector from the target to the eye, in Godot coordinates.
    # Positive size = orthographic width. Negative = vertical perspective field of view.
    "beauty": ((.0, 6.06, .0), (26., 15.1, 37.), 41., 1.32),
    "stern": ((-.6, 6.8, .0), (-34., 12.9, -28.), 39., 1.25),
    "broad": ((.0, 6.53, .0), (.0, 3.11, 43.), 36., 1.24),
    "front": ((1., 6.578, .0), (48., 3., 7.), 21.5, .75),
    "waterline": ((.0, .77, .0), (10., 4.5, 39.), 37., 2.36),
    "plan": ((-.31, .33, .0), (.0, 42., .01), 34.5, 1.97),
    "deck": ((.0, .74, .0), (4., 26., 16.), 35.6, 1.78),
    "detail": ((.0, .0, .0), (1.74, 7.55, 3.41), 9.15, 1.56),
    "bow": ((12.83, .4, .0), (12., 4.54, 12.), 11.85, 1.4),
    "hound": ((14.92, 1.238, .0), (6.5, 1.172, 3.46), 4.957, 1.),
    "gallery": ((-13.42, -.721, .0), (-18., 2.07, 9.8), 13.24, 1.44),
    "transom": ((-13.57, -1.27, .0), (-24., .86, .0), 12.11, 1.25),
    "wheel": ((-12.76, 2.161, .0), (-7.871, 1.263, 2.818), 4.37, 1.23),
    "rail": ((-4.2, .2, 4.29), (3.89, 4.511, 6.276), 9.4, 1.6),
    "sternlight": ((-15.422, 2.354, 3.34), (-3.311, 1.016, 3.256), 2.684, 1.),
    "porthole": ((1., -1.072, 5.49), (2.699, .987, 7.61), 7.24, 1.63),
    "sail": ((-4.707, 9.1, .0), (19., 1.431, 10.), 16.12, 1.47),
    "crest": ((-4.707, 9.1, .0), (11., -.6, 4.55), 7.94, 1.),
    "flags": ((-6.7, 16.7, .0), (5.3, -.95, 10.), 13.9, 1.5),
    "ensign": ((-7.666, 17.744, .0), (2.1, -.57, 11.), 6.512, 1.82),
    "jib": ((8.612, 8.044, 1.154), (5.6, 1.7, 13.), 11.535, 1.04),
    "colors": ((4.138, 14.362, .0), (1.5, 1.2, 7.), 9.547, 1.819),
    "nest": ((-4.91, 12.42, .0), (-4., 2., 7.), 7.86, 1.43),
    "walk": ((1.44, 1.23, .41), (-8.14, 3.74, 2.052), -49., .889),
    "helm": ((-12.8, 1.84, .0), (6.88, 3.374, 2.975), -52., .889),
    "repair": ((-6.976, .996, 4.487), (.827, 3.98, -8.19), -50., .889),
}


def vector(p):
    return Vector(tuple(to_blender(p)))


def pose(obj):
    spin = radians(float(ARGS.get("spin", 0.)))
    if obj.name == "wheel":
        obj.rotation_euler.x = spin
    elif obj.name == "rudder":
        obj.rotation_euler.z = spin * .35
    elif obj.name.startswith("lantern_"):
        obj.rotation_euler.x = .18 * sin(spin)
    if "wind" not in ARGS or obj.name not in SAILS:
        return
    # The export uses glTF V. Restore it from Blender's bottom-left origin.
    mesh = obj.data
    i = np.zeros(len(mesh.loops), np.int32)
    mesh.loops.foreach_get("vertex_index", i)
    v = np.zeros((len(mesh.vertices), 3), np.float32)
    mesh.vertices.foreach_get("co", v.ravel())
    uv = np.zeros((len(mesh.loops), 2), np.float32)
    mesh.uv_layers[0].data.foreach_get("uv", uv.ravel())
    uv[:, 1] = 1. - uv[:, 1]
    weights = np.zeros((len(v), 2))
    weights[i] = uv
    phase = float(ARGS["wind"]) + weights[:, 1] * math.tau
    wave = np.sin(phase) * weights[:, 0]
    if obj.name in ("jib", "pennants"):
        v[:, 1] -= .341 * wave
    else:
        v[:, 0] += .265 * wave
    mesh.vertices.foreach_set("co", v.ravel())
    mesh.update()


def studio(scene):
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = int(ARGS.get("samples", 4))
    scene.cycles.use_adaptive_sampling = False
    scene.cycles.max_bounces = 2
    scene.cycles.use_denoising = bool(int(ARGS.get("denoise", 1)))
    scene.cycles.denoiser = "OPENIMAGEDENOISE"
    if hasattr(scene.cycles, "denoising_use_gpu"):
        scene.cycles.denoising_use_gpu = False
    scene.render.threads_mode = "FIXED"
    scene.render.threads = 2
    scene.view_settings.view_transform = "AgX"
    scene.view_settings.look = "AgX - Medium High Contrast"
    scene.render.image_settings.file_format = "PNG"
    scene.render.resolution_percentage = 100
    dusk = int(ARGS.get("dusk", .0))
    scene.world = bpy.data.worlds.new("Harbour")
    if not scene.world.node_tree:
        scene.world.use_nodes = True
    world = scene.world.node_tree.nodes["Background"].inputs
    world["Color"].default_value = (.55, .69, .91, 1) if not dusk else (.23, .27, .43, 1)
    world["Strength"].default_value = .813 if not dusk else .537
    for i, (location, energy, colour, kind) in enumerate((
            ((-6., 9., 5.6), 2.493 if not dusk else .756, (1., .839, .614), "SUN"),
            ((12., 9., -15.), 1.227 if not dusk else .807, (1., .884, .792), "SUN"),
            ((21., 12., 11.), 2414., (.71, .89, 1.), "AREA"))):
        light = bpy.data.lights.new("Sky", type=kind)
        light.energy = energy * (.34 if i == 2 and dusk else 1.)
        light.color = colour
        if kind == "SUN":
            light.angle = .224 if i else .127
        else:
            light.size = 8.
        lamp = bpy.data.objects.new("Light", light)
        scene.collection.objects.link(lamp)
        lamp.location = vector(location)
        lamp.rotation_euler = (-lamp.location).to_track_quat("-Z", "Y").to_euler()
    sea = int(ARGS.get("sea", 0))
    bpy.ops.mesh.primitive_plane_add(size=3200., location=(0., 0., WATERLINE if sea else KEEL - .06))
    floor = bpy.data.materials.new("Studio")
    if not floor.node_tree:
        floor.use_nodes = True
    surface = floor.node_tree.nodes["Principled BSDF"].inputs
    surface["Base Color"].default_value = (*rgb("217992" if sea else "b4c2cd"), 1)
    surface["Roughness"].default_value = .251 if sea else .873
    bpy.context.object.data.materials.append(floor)


def frame(scene, camera, shot):
    if shot == "custom":
        focus = list(map(float, ARGS["focus"].split(",")))
        delta = list(map(float, ARGS["delta"].split(",")))
        extent = float(ARGS.get("extent", 14.))
        aspect = float(ARGS.get("aspect", 1.6))
    else:
        focus, delta, extent, aspect = VIEWS[shot]
    camera.location = vector(focus) + vector(delta)
    camera.rotation_euler = (-vector(delta)).to_track_quat("-Z", "Y").to_euler()
    view = camera.data
    if extent > 0.:
        view.type = "ORTHO"
        view.sensor_fit = "HORIZONTAL"
        view.ortho_scale = extent
        # Keep the bottom of the orthographic frustum out of the sea, even for
        # near-horizontal views of the full hull.
        if delta[1] > .01:
            retreat = (WATERLINE + 1. + .54 * extent / aspect - focus[1]) / delta[1]
            camera.location = vector(focus) + vector(delta) * max(1., retreat)
        view.clip_end = 600.
    else:
        view.type = "PERSP"
        view.sensor_fit = "VERTICAL"
        view.lens = view.sensor_height / (2. * math.tan(radians(-extent) * .5))
    size = int(ARGS.get("px", 870))
    scene.render.resolution_x = size
    scene.render.resolution_y = round(size / aspect)
    scene.render.filepath = str(FOLDER / (shot + ".png"))
    bpy.ops.render.render(write_still=True)


def film():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(FILE))
    scene = bpy.context.scene
    if FILE == OUT:
        assert set(obj.name for obj in scene.objects) == set(NAMES)
    hidden = set(ARGS.get("hide", "").split(","))
    if int(ARGS.get("cut", 0)):
        for group in ("upper", "rigging", "sails", "flags"):
            hidden.update(GROUPS[group])
    for obj in list(scene.objects):
        assert obj.type == "MESH" and obj.name == obj.data.name and obj.parent is None
        assert (obj.location - vector(PIVOTS.get(obj.name, (.0, .0, .0)))).length < .00001
        assert max(abs(s - 1) for s in obj.scale) < .00001 and obj.rotation_euler.to_quaternion().angle < .00001
        obj.hide_render = obj.name in hidden
        pose(obj)
    studio(scene)
    view = bpy.data.cameras.new("Inspection")
    camera = bpy.data.objects.new("Inspection", view)
    scene.collection.objects.link(camera)
    scene.camera = camera
    FOLDER.mkdir(exist_ok=True, parents=True)
    for shot in ARGS.get("shots", "beauty").split(","):
        frame(scene, camera, shot)


if __name__ == "__main__":
    film()
