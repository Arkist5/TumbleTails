"""What every sweet thing in Crumblecake Castles is made with: colours, soft shapes, icing, and a preview.
Use: sys.path.insert(0, <this folder>); from sweets import *      (brings kit.py along)"""
import json
import math
import os
import re
import sys
import time

import bpy
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "arena"))
from kit import *  # noqa: F403

GAME = os.path.abspath(os.path.join(HERE, "..", ".."))
MESHES = os.path.join(GAME, "modes", "castle", "meshes")
STARTED = time.time()
ICING, CRUMB, SHINY, LIT = 0.0, 0.3, 0.6, 0.9


def say(*words):
    print("[%5.1fs]" % (time.time() - STARTED), *words, flush=True)


def castle_map():
    """The numbers of modes/castle/castle_map.gd, vectors as tuples."""
    text = open(os.path.join(GAME, "modes", "castle", "castle_map.gd"), encoding="utf8").read().replace("\r", "")
    out = {}
    for name, value in re.findall(r"^const (\w+) := (.*?)(?=\n(?:const|##|#|static|\n)|\Z)", text, re.S | re.M):
        try:
            out[name] = eval(re.sub(r"Vector[23]", "", value), {}, dict(out))
        except Exception:
            pass
    return out


def rgb(hex_, by=1.0):
    c = np.array([int(hex_[i:i + 2], 16) / 255 for i in (0, 2, 4)])
    return tuple(np.where(c < 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4) * by)


CREAM, CREAM_DARK, SPONGE, CRUST = rgb("fff4e0"), rgb("f3dcc0"), rgb("f0c27a"), rgb("c98a4b")
# Icing, light, deep, fruit: blueberry on the left, strawberry on the right. Blue against red, so nobody has to ask.
TEAM = [[rgb("5b9bff"), rgb("a9ccff"), rgb("2f62d8"), rgb("3b4fb0")], [rgb("f03a44"), rgb("ffaaa8"), rgb("bd1a30"), rgb("e3192e")]]
APRICOT = [rgb("ff9a3c"), rgb("ffd08a"), rgb("e8701a"), rgb("ff7a1f")]
PINK, ROSE, CHERRY = rgb("ff9dbb"), rgb("f0628f"), rgb("e0304e")
WAFER, WAFER_DARK = rgb("e8b46c"), rgb("b9763a")
CHOC, MILK, CHOC_DEEP = rgb("6b3d24"), rgb("8f5733"), rgb("3f2216")
MINT, LEMON, GOLD, LEAF = rgb("9fe0b8"), rgb("ffe27a"), rgb("ffc93c"), rgb("5fae4e")


def paint(kit, colour, stuff=ICING):
    """Colours whatever was added last."""
    kit.c[-1][:] = colour
    kit.uv[-1][:] = (1.0, stuff)


def pillow(kit, at, size, colour, yaw=0.0, pitch=0.0, roll=0.0, bevel=0.12, puff=0.05, step=0.2, seed=1, stuff=ICING):
    """A block with round edges and faces that swell a little."""
    half = np.asarray(size) / 2

    def swell(p):
        q = np.clip(np.abs(p) / half, 0, 1)
        out = p.copy()
        for a in range(3):
            b, c = (a + 1) % 3, (a + 2) % 3
            out[:, a] += np.sign(p[:, a]) * q[:, a] ** 3 * puff * (1 - q[:, b] ** 2) * (1 - q[:, c] ** 2)
        return out

    block(kit, at, size, turn(yaw, pitch, roll), bevel=bevel, seed=seed, step=step, chips=0, rough=0.004, warp=swell)
    paint(kit, colour, stuff)


def ball(kit, at, size, colour, stuff=ICING, basis=np.eye(3), sides=18, rows=11, shape=None):
    part = Kit()
    angles = np.linspace(-math.pi / 2, math.pi / 2, rows)
    lathe(part, [(max(math.cos(a), 0.001), math.sin(a)) for a in angles], sides)
    part.v[0] = part.v[0] * np.asarray(size)
    if shape is not None:
        part.v[0] = shape(part.v[0])
    kit.merge(part, basis, at)
    paint(kit, colour, stuff)


def rope(kit, path, radius, colour, sides=8, stuff=ICING, **more):
    tube(kit, path, radius, sides, **more)
    paint(kit, colour, stuff)


def turned(kit, at, profile, colour, sides=32, stuff=ICING, basis=np.eye(3), shape=None):
    """(radius, height) from the bottom up, turned round the upright axis."""
    part = Kit()
    lathe(part, profile, sides, shape=shape)
    kit.merge(part, basis, at)
    paint(kit, colour, stuff)


def dollop(kit, at, size, colour, sides=20, swirls=6, twist=1.3, basis=np.eye(3)):
    """A rosette from a piping bag: size is (radius, height)."""
    rows = [(0.55, 0.0), (0.95, 0.06), (1.0, 0.22), (0.86, 0.42), (0.6, 0.6), (0.34, 0.78), (0.12, 0.93), (0.001, 1.0)]

    def ridges(v, angle, row):
        high = v[:, 1] / size[1]
        by = 1 + 0.13 * np.cos(swirls * (angle + twist * high)) * np.clip(1.15 - high, 0, 1)
        out = v.copy()
        out[:, 0] *= by
        out[:, 2] *= by
        return out

    turned(kit, at, [(r * size[0], h * size[1]) for r, h in rows], colour, sides * 2, ICING, basis, ridges)


def piping(kit, path, size, colour, space=None, seed=1):
    """A row of dollops along a line."""
    path = np.asarray(path, float)
    far = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(path, axis=0), axis=1))])
    count = max(1, int(round(far[-1] / (space or size[0] * 1.75))))
    r = rng(seed)
    for k in range(count):
        t = far[-1] * (k + 0.5) / count
        at = [np.interp(t, far, path[:, a]) for a in range(3)]
        by = r.uniform(0.94, 1.06)
        dollop(kit, at, (size[0] * by, size[1] * by), colour, 10, basis=turn(r.uniform(0, 6)))


def drips(kit, a, b, top, colour, out, thick=0.09, long=(0.2, 0.75), wide=0.26, seed=1, stuff=ICING):
    """Icing that ran over an edge from a to b, (x, z) each: a fat lip and tongues of different lengths.
    `out` is the (x, z) direction away from the wall, `top` the height of the edge."""
    a, b, out = np.asarray(a, float), np.asarray(b, float), np.asarray(out, float)
    length = np.linalg.norm(b - a)
    along = (b - a) / length
    count = max(12, int(length / 0.05))
    r = rng(seed)
    s = np.linspace(0, length, count + 1)
    low = np.full(count + 1, long[0] * 0.55)
    at = r.uniform(0, wide)
    while at < length:
        w, deep = wide * r.uniform(0.7, 1.25), r.uniform(*long)
        low = np.maximum(low, deep * np.sqrt(np.clip(1 - ((s - at) / (w * 0.62)) ** 2, 0, 1)))
        at += w * r.uniform(1.0, 1.7)
    rows = [(-0.02, 0.0, 0.0), (0.45, 0.05, 0.0), (0.9, 0.02, 0.0), (1.0, -0.06, 0.0), (0.92, 0.0, 0.35), (0.9, 0.0, 0.7), (1.12, 0.0, 0.9), (0.7, 0.0, 1.0), (0.0, 0.0, 0.97)]
    v = []
    for push, up, share in rows:
        p = a[None] + along[None] * s[:, None] + out[None] * push * thick
        v.append(np.stack([p[:, 0], top + up - low * share, p[:, 1]], -1))
    v = np.vstack(v)
    n = count + 1
    faces = []
    for k in range(len(rows) - 1):
        for i in range(count):
            p, q, u, w = k * n + i, k * n + i + 1, (k + 1) * n + i + 1, (k + 1) * n + i
            faces += [(p, q, u), (p, u, w)]
    faces = np.array(faces)
    middle = triangle_normals(v, faces)[: 2 * count * 6].mean(0)
    if middle @ np.array([out[0], 0.2, out[1]]) < 0:
        faces = faces[:, ::-1]
    kit.add(v, faces)
    paint(kit, colour, stuff)


def berry(kit, at, size, basis=np.eye(3), sides=16, rows=10, seeds=True, colour=CHERRY):
    """A strawberry, tip up. size is (radius, height)."""
    part = Kit()
    w, h = size
    profile = [(0.001, 0), (0.55, 0.02), (0.86, 0.12), (1.0, 0.3), (0.93, 0.5), (0.72, 0.7), (0.45, 0.87), (0.2, 0.97), (0.001, 1.0)]
    turned(part, (0, 0, 0), [(a * w, b * h) for a, b in profile], colour, sides, SHINY)
    if seeds:
        for k, high in enumerate((0.22, 0.42, 0.62, 0.8)):
            count = (8, 8, 6, 4)[k]
            r = np.interp(high, [b for _, b in profile], [a for a, _ in profile]) * w
            for i in range(count):
                a = (i + k % 2 * 0.5) / count * TAU
                ball(part, (math.cos(a) * r, high * h, math.sin(a) * r), (w * 0.05, w * 0.08, w * 0.05), LEMON, SHINY, sides=4, rows=3)
    for i in range(6):
        a = i / 6 * TAU
        ball(part, (math.cos(a) * w * 0.42, -0.02 * h, math.sin(a) * w * 0.42), (w * 0.42, w * 0.07, w * 0.17), LEAF, ICING, turn(-a, 0, -0.15), 6, 5)
    kit.merge(part, basis, at)


def shade(kits, solids, rays=10, reach=1.4):
    """Bakes how open to the sky everything is into uv.x."""
    tree = tree_of(solids)
    for kit in kits:
        v, f, c, uv = kit.arrays()
        uv[:, 0] = ambient(v, vertex_normals(v, f), tree, rays, reach)
        kit.v, kit.f, kit.c, kit.uv = [v], [f], [c], [uv]


def save(name, made, sharp=60, order=None):
    """made: {node name: Kit}. Writes meshes/<name>.glb and says how many triangles there are."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    objects = [to_object(key, kit, sharp if not isinstance(sharp, dict) else sharp.get(key, 60), False) for key, kit in made.items()]
    say("triangles", {o.name: len(o.data.polygons) for o in objects}, "sum", sum(len(o.data.polygons) for o in objects))
    os.makedirs(MESHES, exist_ok=True)
    export(os.path.join(MESHES, name + ".glb"), objects)
    return objects


def picture(path, objects, at, look, lens=50, size=(1280, 720), spread=None):
    """A quick look at it without opening a window. `at` and `look` in the game's coordinates (y up).
    spread: puts the objects next to each other, that many metres apart."""
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_EEVEE"
    scene.eevee.taa_render_samples = 16
    scene.render.resolution_x, scene.render.resolution_y = size
    scene.view_settings.view_transform = "AgX"
    look_ = bpy.data.materials.get("preview") or bpy.data.materials.new("preview")
    look_.use_nodes = True
    nodes, links = look_.node_tree.nodes, look_.node_tree.links
    nodes.clear()
    out, skin, colour, uv, split, times, rough = (nodes.new("ShaderNode" + n) for n in ("OutputMaterial", "BsdfPrincipled", "Attribute", "UVMap", "SeparateXYZ", "MixRGB", "MapRange"))
    colour.attribute_name = "Col"
    times.blend_type = "MULTIPLY"
    times.inputs[0].default_value = 0.6
    links.new(uv.outputs[0], split.inputs[0])
    links.new(colour.outputs[0], times.inputs[1])
    links.new(split.outputs[0], times.inputs[2])
    links.new(times.outputs[0], skin.inputs["Base Color"])
    links.new(split.outputs[1], rough.inputs[0])
    rough.inputs[1].default_value, rough.inputs[2].default_value, rough.inputs[3].default_value, rough.inputs[4].default_value = 0.4, 0.5, 0.8, 0.22
    links.new(rough.outputs[0], skin.inputs["Roughness"])
    links.new(skin.outputs[0], out.inputs[0])
    for index, obj in enumerate(objects):
        obj.data.materials.clear()
        obj.data.materials.append(look_)
        if spread:
            obj.location.x = index * spread
    if "sun" not in bpy.data.objects:
        sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
        sun.data.energy = 4.0
        sun.data.color = (1, 0.9, 0.75)
        sun.data.angle = 0.05
        sun.rotation_euler = (0.7, -0.35, 0)
        scene.collection.objects.link(sun)
        world = bpy.data.worlds.new("world")
        world.use_nodes = True
        world.node_tree.nodes["Background"].inputs[0].default_value = (0.55, 0.75, 1.0, 1)
        world.node_tree.nodes["Background"].inputs[1].default_value = 0.7
        scene.world = world
        scene.collection.objects.link(bpy.data.objects.new("camera", bpy.data.cameras.new("camera")))
    camera = bpy.data.objects["camera"]
    scene.camera = camera
    camera.data.lens = lens
    there, target = Vector((at[0], -at[2], at[1])), Vector((look[0], -look[2], look[1]))
    camera.location = there
    camera.rotation_euler = (target - there).to_track_quat("-Z", "Y").to_euler()
    scene.render.filepath = path
    scene.render.image_settings.file_format = "PNG"
    bpy.ops.render.render(write_still=True)
    say("picture", path)
