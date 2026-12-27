"""CPU proof assembly. Pivots and strokes are in the same units as Trinkets.prop."""
import math
from pathlib import Path

import numpy as np

from bench import BROW, I, JAW, SIDES, Y, ZERO, angles, rot, turn
from talon import HINGE
from hoist import ROPE_RADIUS, WINCH

HEADS = ("ram", "boar", "owl")
TRAVEL = {"down": 0., "extend": 1.33, "half": 2.275, "up": 4.55}


def head(name, pose):
    y = TRAVEL.get(pose, .0)
    origin = y*Y
    strain = {"angry": 13., "gasp": -17., "down": 12., "half": 12., "up": -7.}.get(pose, 0.)
    gape = {"angry": 15., "gasp": 33., "down": 0., "half": 10., "up": 5.}.get(pose, 0.)
    if pose == "sole":
        yield "press_"+name, ZERO, rot(x=-90)
        return
    yield "press_"+name, origin, I
    yield "press_signal", origin, I
    yield name+"_jaw", origin+JAW, rot(x=gape)
    for side, tag in SIDES:
        yield name+"_"+tag, origin+BROW*(side, 1., 1.), rot(z=side*strain)
    if pose in TRAVEL:
        yield "press_rod", origin, I
        yield "press_slide", Y*(5.12+y*.5), I
        yield "press_mount", Y*7.47, I


def trolley(base, length):
    yield "carriage", base, I
    yield "winch", base+WINCH, turn(pitch=length/ROPE_RADIUS)


def hoist(pose, rig=False):
    amount = {"open": 1., "closing": .5, "hold": .0}.get(pose, .0)
    yield "claw", ZERO, turn(math.pi/3)
    for a in angles(3, math.pi/3):
        yield "claw_talon", turn(a)@HINGE, turn(a)@rot(x=-30.*amount)
    length = 4.31 if rig else .86
    yield "claw_cable", Y*.49, np.diag((1., length, 1.))
    if rig:
        yield from trolley(Y*(length+.49), length)


def assembly(label):
    name, _, pose = label.partition("_")
    if name in HEADS:
        yield from head(name, pose)
    elif name in ("claw", "lift") and pose in ("", "open", "closing", "hold"):
        yield from hoist(pose, name == "lift")
    elif name == "crane":
        for tag, at, basis in hoist(pose, True):
            yield tag, at+3.2*Y, basis
    elif name == "trolley":
        yield from trolley(ZERO, .79)
        yield "claw_cable", -.79*Y, np.diag((1., .79, 1.))
    else:
        yield label, ZERO, I


def render(objects, samples, options):
    """Warm overhead light, a cool fill and a raking edge on the brass. CPU only."""
    import bpy
    from mathutils import Matrix, Vector
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.render.threads_mode, scene.render.threads = "FIXED", 2
    scene.cycles.samples = int(options.get("samples", 5))
    scene.cycles.use_denoising = True
    scene.cycles.max_bounces = 3
    scene.view_settings.view_transform = "AgX"
    scene.view_settings.look = "AgX - Medium High Contrast"
    scene.world = bpy.data.worlds.new("Factory midnight")
    if scene.world.node_tree is None:
        scene.world.use_nodes = True
    scene.world.node_tree.nodes["Background"].inputs["Color"].default_value = (.019, .036, .069, 1.)
    for template in objects.values():
        template.hide_render = True

    framing = options.get("focus", "head")
    cx, cy, cz, step, high = {
        "head": (0., 1.49, .0, 5.27, 5.28),
        "sole": (0., .0, .0, 5.25, 5.25),
        "face": (0., 1.65, 1.16, 4.43, 3.42),
        "column": (0., 5., .0, 5.92, 11.55),
        "grip": (0., -.499, .0, 4.41, 4.41),
        "lift": (0., 2.29, .0, 4.76, 9.82),
        "trolley": (0., .808, -.076, 3.59, 3.28),
    }[framing]
    step = float(options.get("step", step))
    high = float(options.get("high", high))
    center = np.array([cx, cy, cz])
    if "center" in options:
        center = np.array([float(a) for a in options["center"].split(",")])
    cols = int(options.get("cols", len(samples)))
    rows = math.ceil(len(samples)/cols)
    camera = bpy.data.objects.new("Lens", bpy.data.cameras.new("Orthographic"))
    scene.collection.objects.link(camera)
    scene.camera = camera
    camera.location = (0., -22., 22.*math.tan(math.radians(float(options.get("rise", 13)))))
    camera.rotation_euler = (-camera.location).to_track_quat("-Z", "Y").to_euler()
    up = camera.rotation_euler.to_matrix()@Vector((.0, 1., .0))
    camera.data.type = "ORTHO"
    camera.data.ortho_scale = max(step*cols, high*rows)
    px = float(options.get("px", 425))/step
    scene.render.resolution_percentage = 100
    scene.render.resolution_x = int(px*cols*step+.5)
    scene.render.resolution_y = int(px*rows*high+.5)

    # Convert Godot coordinates to Blender's Z up in one place.
    c = np.array(((1., 0., 0.), (.0, .0, -1.), (.0, 1., .0)))
    for i, (label, yaw) in enumerate(samples):
        row, col = divmod(i, cols)
        shift = Vector((step*(col-(cols-1.)/2), 0, 0))+up*(high*((rows-1.)/2-row))
        spin = rot(y=yaw)
        for name, at, basis in assembly(label):
            mesh = objects[name].data
            copy = bpy.data.objects.new(name, mesh)
            scene.collection.objects.link(copy)
            matrix = Matrix(c@spin@basis@c.T).to_4x4()
            matrix.translation = Vector(c@spin@(at-center))+shift
            copy.matrix_world = matrix
    for vec, power, color in [((-4., -7., 6.), 3.22, (1., .901, .781)),
                              ((4.3, -5., 2.), 1.683, (.645, .821, 1.)),
                              ((1., 4., 6.3), 3.58, (1., .779, .560)),
                              ((0., .0, -4.), .635, (1., .641, .482))]:
        lamp = bpy.data.lights.new("Sun", "SUN")
        lamp.energy, lamp.color, lamp.angle = power, color, .505
        light = bpy.data.objects.new("Key", lamp)
        scene.collection.objects.link(light)
        light.rotation_euler = (-Vector(vec)).to_track_quat("-Z", "Y").to_euler()
    scene.render.filepath = str(Path(options["proof"]).resolve())
    bpy.ops.render.render(write_still=True)
