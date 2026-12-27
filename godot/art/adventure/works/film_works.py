"""CPU inspection for the exported toy works. From the project root run
blender -b --factory-startup -t 2 -P godot/art/adventure/works/film_works.py -- out=qa/... shots=line,run
Optional switches include travel=.57 hits=2 stroke=.7 open=1 dusk=1.
"""
from pathlib import Path
import sys

import bpy
from mathutils import Matrix

sys.path.insert(0, str(Path(__file__).resolve().parent))
from build_works import *  # noqa: F403
from film_ship import studio, vector  # noqa: E402

FILE = Path(ARGS.get("source", OUT)).resolve()
FOLDER = Path(ARGS["out"]).resolve()
VIEWS = {
    # Camera target, camera offset, ortho width or negative vertical FOV, aspect.
    "deck": ((.0, -.73, .0), (5.8, 7.61, 8.7), 10.14, 1.248),
    "press": ((.0, -.73, .0), (5.8, 7.61, 8.7), 10.14, 1.248),
    "top": ((.0, .0, .0), (.0, 8., .001), 6.87, 1.),
    "mark": ((.0, .0, .0), (.0, 8., .001), 6.87, 1.),
    "lip": ((1.871, -.616, 2.951), (2.43, 1.51, 3.372), 4.154, 1.434),
    "seams": ((.0, .0, .0), (-5.44, 5.409, 6.75), -48., 1.65),
    "brace": ((.0, -1.493, .0), (4.692, -4.162, 7.316), 9.687, 1.431),
    "belt": ((.0, -.929, .0), (7.87, 9.679, 14.31), 16.647, 1.658),
    "short": ((.0, -.929, .0), (-9.43, 8.271, -12.36), 10.391, 1.31),
    "plan": ((.0, -.529, .0), (.0, 10.812, .001), 13.994, 1.87),
    "profile": ((.0, -.997, .0), (.0, 1.675, 10.372), 13.82, 2.848),
    "drum": ((5.298, -.582, 2.146), (2.44, 1.54, 3.162), 4.78, 1.44),
    "turn": ((5.793, -.617, .311), (3.91, .817, .998), 7.018, 1.733),
    "under": ((.0, -.894, .0), (-3.861, -5.193, 11.361), 15.275, 1.874),
    "run": ((1.13, .0, .122), (-6.37, 4.887, 3.06), -47., 1.723),
    "switch": ((.0, .462, .0), (.26, 1.981, 3.652), 1.984, 1.217),
    "on": ((.0, .478, .0), (2.531, 1.823, -2.994), 1.998, 1.188),
    "key": ((.0, .501, .0), (.0, 3.751, .001), 1.798, 1.),
    "lamp": ((.0, .319, .622), (.0, .117, 1.677), 1.273, 1.795),
    "box": ((.0, .0, .0), (2.43, 2.17, 4.19), 2.266, 1.045),
    "back": ((.0, .0, .0), (-3.12, -3.84, -4.34), 2.443, 1.014),
    "open": ((.0, .0, .0), (.91, 1.47, 4.36), 4.831, 1.06),
    "floor": ((.0, -.2, .0), (15., 26., 20.), 38.46, 1.35),
    "line": ((.0, -.59, -3.2), (7.772, 10.212, 16.825), 31.247, 1.677),
    "play": ((3.346, .645, .461), (-5.153, 5.191, 7.87), -44., 1.707),
    "brawl": ((8.871, 1.032, -.151), (8.813, 6.632, -5.716), -48., 1.653),
    "split": ((-8.742, .963, .379), (-1.874, 5.976, 8.347), -51., .889),
}
FRAME = to_blender(I).T


def place(obj, position, basis=I):
    obj.matrix_world = Matrix(FRAME @ basis @ FRAME.T).to_4x4()
    obj.location = vector(position)


def adjust(obj, lit=False, green=False):
    for slot in obj.material_slots:
        material = slot.material
        if material.name not in TINT:
            continue
        override = material.copy()
        slot.link = "OBJECT"
        slot.material = override
        bsdf = override.node_tree.nodes["Principled BSDF"].inputs
        if material.name == BULB and not lit:
            bsdf["Emission Strength"].default_value = .0
            for link in list(bsdf["Base Color"].links):
                override.node_tree.links.remove(link)
            bsdf["Base Color"].default_value = (*rgb("392039"), 1.)
        if green and material.name != BULB:
            for node in override.node_tree.nodes:
                if node.type == "MIX" and node.data_type == "RGBA":
                    node.inputs[7].default_value = (*rgb("13c477"), 1.)
            bsdf["Emission Color"].default_value = (*rgb("12ff6a"), 1.)


def pose(obj, travel):
    """Move every tread vertex and its custom split normal around the two drums."""
    from conveyor import deform
    mesh = obj.data
    length = BELTS[obj.name.split("_tread")[0]]
    v = np.empty((len(mesh.vertices), 3), np.float32)
    i = np.empty(len(mesh.loops), np.int32)
    uv = np.empty((len(mesh.loops), 2), np.float32)
    normals = np.empty((len(mesh.loops), 3), np.float32)
    mesh.vertices.foreach_get("co", v.ravel())
    mesh.loops.foreach_get("vertex_index", i)
    mesh.uv_layers[0].data.foreach_get("uv", uv.ravel())
    mesh.corner_normals.foreach_get("vector", normals.ravel())
    uv[:, 1] = 1. - uv[:, 1]
    points, normal = deform(v[i] @ FRAME, normals @ FRAME, uv, length, travel)
    v[i] = points @ FRAME.T
    mesh.vertices.foreach_set("co", v.ravel())
    mesh.update()
    mesh.normals_split_custom_set((normal @ FRAME.T).tolist())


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
    travel = float(ARGS.get("travel", .0))
    hits = int(ARGS.get("hits", 3 if shot == "on" else 2))
    stroke = float(ARGS.get("stroke", 1. if shot == "on" else 0.))

    def show(group, p=ZERO, yaw=.0, progress=hits):
        for key in group:
            obj = asset[key].copy()
            obj.hide_render = False
            bpy.context.collection.objects.link(obj)
            pivot = PIVOTS.get(key, ZERO).copy()
            base, rot = turn(yaw), I
            if key.endswith("_tread") and travel:
                obj.data = asset[key].data.copy()
                pose(obj, travel)
            if key.endswith(("_left", "_right")):
                rot = turn(roll=-travel / RADIUS)
            if key.startswith("crate_"):
                opened = float(ARGS.get("open", 1.))
                pivot *= 1. + 1.149 * opened
                rot = turn(yaw=pivot[0] * .178, pitch=pivot[1] * .419, roll=pivot[2] * .427)
            if key.startswith("shutdown"):
                adjust(obj, SWITCH.index(key) <= progress + 1, progress == 3)
                if key == "shutdown_cap":
                    pivot -= Y * STROKE * stroke
            place(obj, np.asarray(p) + base @ pivot, base @ rot)

    floor = -3.91
    if shot in ("deck", "lip", "brace", "top"):
        show(TILES[:1])
        if shot == "brace":
            floor = -12.
    elif shot in ("press", "mark"):
        show(TILES[1:])
    elif shot == "seams":
        for i in range(4):
            show(TILES[:1] if i else TILES[1:],
                 [RUN * ((i % 2) - .5), .0, RUN * ((i // 2) - .5)], .5 * pi * i)
    elif shot in ("switch", "on", "key", "lamp"):
        floor = -.001
        show(SWITCH)
    elif shot in ("box", "back", "open"):
        floor = -.727 if shot == "box" else -9.
        show(PRIZE[:1] if shot != "open" else PRIZE[1:])
    elif shot in ("floor", "line", "play", "split", "brawl"):
        show(CONVEYORS[:4])
        for side in (-1., 1.):
            show(TILES[:1], X * side * 9.6)
            show(TILES[1:], X * side * 3.2 - Z * 6.4)
            show(CONVEYORS[4:], X * side * 9.6 - Z * 6.4, side * pi / 2)
            show(SWITCH, X * side * 9.6, progress=hits if side > 0 else 0)
            if shot == "floor":
                show(TILES[:1], X * side * 3.2 + Z * 6.4)
                show(TILES[1:], X * side * 9.6 + Z * 6.4)
        for x, z in ((3.67, 1.14), (-2.213, -.768), (2.468, -6.912)):
            show(PRIZE[:1], [x, HALF + .026, z], yaw=x * .312)
    else:
        show(CONVEYORS[4:] if shot == "short" else CONVEYORS[:4])
        if shot == "under":
            floor = -12.
    studio(scene)
    bpy.context.object.location.z = floor
    bsdf = bpy.data.materials["Studio"].node_tree.nodes["Principled BSDF"].inputs
    bsdf["Base Color"].default_value = (*rgb("455064"), 1.)
    return scene


def frame(shot):
    scene = rig(shot)
    lens = bpy.data.cameras.new("Inspection")
    camera = bpy.data.objects.new("Toymaker", lens)
    bpy.context.collection.objects.link(camera)
    scene.camera = camera
    focus, delta, size, aspect = VIEWS[shot]
    camera.location = vector(focus) + vector(delta)
    camera.rotation_euler = (-vector(delta)).to_track_quat("-Z", "Y").to_euler()
    if abs(delta[2]) < .01 and abs(delta[0]) < .01:
        camera.rotation_euler = (.0, .0, .0)
    if size > 0.:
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
