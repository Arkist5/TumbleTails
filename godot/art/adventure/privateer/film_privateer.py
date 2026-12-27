"""Two-thread CPU proof rig for the exported pieces and their real pivots.
Use -- out=qa/... shots=dog,fire,handle or shots=deck with optional
yaw=38 pitch=31 kick=.22 pump=1 crank=120 warning=1 wind=1.41.
"""
from pathlib import Path
import sys

import bpy
from mathutils import Matrix

sys.path.insert(0, str(Path(__file__).resolve().parent))
from build_privateer import *  # noqa: F403
from film_ship import studio, vector  # noqa: E402
from islander import layout  # noqa: E402

FILE = Path(ARGS.get("source", OUT)).resolve()
FOLDER = Path(ARGS["out"]).resolve()
VIEWS = {
    # camera target, camera offset, horizontal size, aspect
    "dog": ((.0, .906, .326), (2.33, 1.474, 3.542), 3.057, 1.159),
    "aft": ((.0, .867, .059), (-2.743, 2.627, -3.243), 3.128, 1.192),
    "fire": ((.0, 1.182, .316), (2.616, 1.889, 5.113), 3.238, 1.06),
    "muzzle": ((.0, 1.207, 1.167), (.172, .0, 4.958), 1.789, 1.087),
    "profile": ((.0, 1.114, .354), (4.624, .217, .0), 3.292, 1.188),
    "officer": ((.0, .948, .074), (-.841, 3.037, -2.083), 3.066, 1.218),
    "ball": ((.0, .392, .0), (.442, .411, 1.098), .986, 1.),
    "nozzle": ((.0, .544, .0), (-.762, .393, -2.632), 1.432, 1.),
    "handle": ((.0, .579, .0), (2.232, 1.693, -3.171), 1.742, 1.084),
    "valve": ((.0, .583, .0), (-2.838, 1.363, 1.291), 1.691, 1.045),
    "crew": ((.0, .557, .0), (-.523, 3.203, -1.675), 1.694, 1.132),
    "deck": ((.0, .537, .0), (4.61, 26., 14.1), 25.43, 1.62),
    "battery": ((3.533, .81, 4.452), (-3.227, 4.611, -4.466), 12.431, 1.612),
    "rail": ((-3.631, .842, 4.701), (-2.276, 2.041, 4.612), 9.653, 1.688),
    "mission": ((-3.499, .839, 4.437), (-1.483, 3.776, -4.365), 6.636, 1.556),
    "pressure": ((.0, .641, 4.866), (.963, 1.226, -2.797), 3.203, 1.271),
    "ship": ((.0, 6.172, .0), (26., 14.67, 36.), 42., 1.34),
    "rival": ((.0, 6.347, .0), (.0, 1.894, 38.), 35.4, 1.27),
    "foe": ((.0, 6.271, .0), (-22., 10.1, -38.), 38.51, 1.283),
    "bones": ((-4.454, 9.83, .0), (8.126, .19, 11.813), 15.041, 1.54),
    "clash": ((.0, 5.084, 36.), (2.361, -2.641, -37.673), -48., 1.734),
    "counter": ((.0, 5.7, -36.), (1.311, -.843, 39.271), -49., 1.778),
    "transom": ((-14.44, 1.256, .0), (-12.47, 2.11, .427), 14.012, 1.521),
    "ports": ((.0, -1.237, 4.23), (2.217, 2.85, 11.938), 17.733, 2.001),
    "head": ((13.81, 1.563, .0), (3.764, 1.618, 11.794), 7.367, 1.269),
    "gallows": ((-12.553, 1.587, .0), (-12.927, 3.24, 12.), 14.92, 1.49),
    "flank": ((.0, .274, .0), (1.871, 6.867, 36.), 35.117, 2.406),
}
ENEMY = ("ship", "rival", "foe", "bones", "clash", "counter", "ports", "head", "gallows", "flank", "transom")
MOUNTED = ("deck", "battery", "rail", "mission", "pressure", "clash", "counter")
PUMPS = ("nozzle", "handle", "valve", "crew")
FRAME = to_blender(I).T


def place(obj, position, basis=I):
    obj.matrix_world = Matrix(FRAME @ basis @ FRAME.T).to_4x4()
    obj.location = vector(position)


def pose(group, p, side, yaw, pitch, kick, angle, stroke):
    # Parent is rotated towards the sea. Local Z always points out of the ship.
    base = turn(.0 if side > 0 else pi)
    cradle = base @ turn(yaw=yaw)
    barrel = cradle @ turn(pitch=-pitch)
    for name, obj in group.items():
        point = PIVOTS.get(name, ZERO)
        rot = base
        if name == "cannon_carriage":
            rot = cradle
        elif name == "cannon_barrel":
            point = turn(yaw=yaw) @ (AXLE - turn(pitch=-pitch) @ Z * kick)
            rot = barrel
        elif name == "pump_wheel":
            rot = base @ turn(roll=angle)
        elif name == "pump_plunger":
            point = point + Y * stroke * LIFT
        elif name == "cannonball":
            point = Y * .38
        place(obj, np.asarray(p) + base @ point, rot)


def clone(asset, names):
    group = {}
    for name in names:
        obj = asset[name].copy()
        obj.data = asset[name].data
        bpy.context.collection.objects.link(obj)
        group[name] = obj
    return group


def alert():
    lamp = bpy.data.materials[BEACON].node_tree.nodes["Principled BSDF"].inputs
    lamp["Emission Color"].default_value = (*rgb("ff1114"), 1.)


def rig(shot):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(FILE))
    scene = bpy.context.scene
    asset = {obj.name: obj for obj in scene.objects}
    if FILE == OUT:
        assert set(asset) == set(NAMES)
    for name, obj in asset.items():
        assert obj.type == "MESH" and obj.parent is None and obj.data.name == name
        assert (obj.location - vector(PIVOTS.get(name, ZERO))).length < .00001
        assert obj.rotation_euler.to_quaternion().angle < .00001
        obj.hide_render = True
    angle = radians(float(ARGS.get("crank", 0.)))
    yaw = radians(float(ARGS.get("yaw", 0.)))
    pitch = radians(float(ARGS.get("pitch", 32. if shot == "fire" else .0)))
    kick = float(ARGS.get("kick", .22 if shot == "fire" else .0))
    stroke = float(ARGS.get("pump", 0.))
    if int(ARGS.get("warning", 0)):
        alert()
    if shot in MOUNTED:
        for station, names in (("cannons", GUN[:2]), ("repairs", PUMP)):
            for i, p in enumerate(layout()[station]):
                group = clone(asset, names)
                t = 1. if i % 2 else -1.
                pose(group, p, np.sign(p[2]), yaw * t, pitch, kick, angle + i, stroke)
                for obj in group.values():
                    obj.hide_render = False
        bpy.ops.import_scene.gltf(filepath=str(BAY / "islander.glb"))
        for obj in bpy.context.selected_objects:
            obj.hide_render = obj.name in ("mainsail", "foresail", "jib", "pennants", "main_mast",
                                           "fore_mast", "stays", "port_lines", "starboard_lines")
    elif shot not in ENEMY:
        names = PUMP if shot in PUMPS else (GUN[-1:] if shot == "ball" else GUN[:2])
        group = {k: asset[k] for k in names}
        pose(group, ZERO, 1., yaw, pitch, kick, angle, stroke)
        for obj in group.values():
            obj.hide_render = False
    if shot in ENEMY:
        for key in RIVAL:
            if key not in asset:
                continue
            obj = asset[key]
            obj.hide_render = False
            if shot in ("clash", "counter"):
                place(obj, Z * (36. if shot == "clash" else -36.), turn(radians(float(ARGS.get("heading", 0.)))))
        if "wind" in ARGS and "enemy_sails" in asset:
            m = asset["enemy_sails"].data
            xy = np.empty((len(m.loops), 2), np.float32)
            m.uv_layers[0].data.foreach_get("uv", xy.ravel())
            i = np.empty(len(m.loops), np.int32)
            m.loops.foreach_get("vertex_index", i)
            xyz = np.empty((len(m.vertices), 3), np.float32)
            m.vertices.foreach_get("co", xyz.ravel())
            xyz[i, 0] += .265 * xy[:, 0] * np.sin(float(ARGS["wind"]) + tau * (1. - xy[:, 1]))
            m.vertices.foreach_set("co", xyz.ravel())
            m.update()
    studio(scene)
    floor = bpy.context.object
    floor.location.z = -3.25 if shot in MOUNTED or shot in ENEMY else -.001
    return scene


def frame(shot):
    scene = rig(shot)
    lens = bpy.data.cameras.new("Inspection")
    camera = bpy.data.objects.new("Lookout", lens)
    bpy.context.collection.objects.link(camera)
    scene.camera = camera
    focus, delta, size, aspect = VIEWS[shot]
    camera.location = vector(focus) + vector(delta)
    camera.rotation_euler = (-vector(delta)).to_track_quat("-Z", "Y").to_euler()
    if size > 0.:
        if shot in ENEMY and delta[1] > .0:
            scale = max(1., (-2. + .52 * size / aspect - focus[1]) / delta[1])
            camera.location = vector(focus) + vector(delta) * scale
        lens.type = "ORTHO"
        lens.sensor_fit = "HORIZONTAL"
        lens.ortho_scale = size
        lens.clip_end = 612.
    else:
        lens.type = "PERSP"
        lens.sensor_fit = "VERTICAL"
        lens.lens = lens.sensor_height / (2. * math.tan(radians(-size) * .5))
    px = int(ARGS.get("px", 700))
    scene.render.resolution_x = px
    scene.render.resolution_y = round(px / aspect)
    scene.render.filepath = str(FOLDER / (shot + ".png"))
    bpy.ops.render.render(write_still=True)


if __name__ == "__main__":
    FOLDER.mkdir(exist_ok=True, parents=True)
    for shot in ARGS["shots"].split(","):
        frame(shot)
