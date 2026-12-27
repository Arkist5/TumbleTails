"""The crown for Crown Rush and the balloon bomb for Tick-Tock Tail.
blender -b --factory-startup -P art/modes/build_toys.py -- modes/crown/crown.glb modes/tick/bomb.glb"""
import math
import sys

import bmesh
import bpy
from mathutils import Matrix, Vector

bpy.ops.wm.read_factory_settings(use_empty=True)
PAINT = {
    # colour, metallic, roughness, glow
    "gold": ((1.0, 0.62, 0.10), 0.75, 0.26, 0.0), "gold_deep": ((0.85, 0.40, 0.04), 0.7, 0.34, 0.0),
    "velvet": ((0.62, 0.02, 0.07), 0.0, 0.85, 0.0), "fluff": ((0.95, 0.90, 0.80), 0.0, 1.0, 0.0), "ink": ((0.02, 0.03, 0.09), 0.0, 0.6, 0.0),
    "ruby": ((0.95, 0.03, 0.12), 0.1, 0.08, 0.35), "sapphire": ((0.02, 0.28, 0.95), 0.1, 0.08, 0.35), "emerald": ((0.03, 0.75, 0.28), 0.1, 0.08, 0.35),
    "shell": ((0.045, 0.055, 0.17), 0.05, 0.38, 0.0), "face": ((0.98, 0.90, 0.70), 0.0, 0.6, 0.12), "coral": ((0.95, 0.10, 0.12), 0.05, 0.35, 0.0),
    "rope": ((0.72, 0.46, 0.20), 0.0, 0.9, 0.0), "white": ((1, 1, 1), 0.0, 0.3, 0.2), "stitch": ((0.45, 0.55, 0.95), 0.0, 0.8, 0.0),
}
MADE = {}


def paint(name):
    if name not in MADE:
        colour, metal, rough, glow = PAINT[name]
        made = bpy.data.materials.new(name)
        made.use_nodes = True
        node = made.node_tree.nodes["Principled BSDF"]
        node.inputs["Base Color"].default_value = (*colour, 1)
        node.inputs["Metallic"].default_value = metal
        node.inputs["Roughness"].default_value = rough
        if glow:
            node.inputs["Emission Color"].default_value = (*colour, 1)
            node.inputs["Emission Strength"].default_value = glow
        MADE[name] = made
    return MADE[name]


def place(bm, name, parts, smooth=True):
    mesh = bpy.data.meshes.new(name)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    for face in bm.faces:
        face.smooth = smooth
    bm.to_mesh(mesh)
    bm.free()
    mesh.materials.append(paint(name))
    part = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(part)
    parts.append(part)
    return part


def join(name, parts, parent=None, origin=(0, 0, 0)):
    bpy.ops.object.select_all(action="DESELECT")
    for part in parts:
        part.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    if len(parts) > 1:
        bpy.ops.object.join()
    whole = parts[0]
    whole.name = name
    whole.data.transform(Matrix.Translation(-Vector(origin)))
    whole.location = origin
    whole.parent = parent
    return whole


def ball(bm, at, radius, squash=(1, 1, 1), detail=3):
    bmesh.ops.create_icosphere(bm, subdivisions=detail, radius=radius, matrix=Matrix.Translation(at) @ Matrix.Diagonal((*squash, 1)))


def rod(bm, a, b, thick):
    a, b = Vector(a), Vector(b)
    along = b - a
    turn = along.to_track_quat("Z", "Y").to_matrix().to_4x4()
    bmesh.ops.create_icosphere(bm, subdivisions=2, radius=thick, matrix=Matrix.Translation((a + b) / 2) @ turn @ Matrix.Diagonal((1, 1, along.length / (2 * thick) + 0.6, 1)))


def ring(radius, height, thick, tall, around=64, corner=10, wave=None):
    """A band round Z with a rounded section."""
    bm = bmesh.new()
    rows = []
    for index in range(around):
        turn = index / around * math.tau
        row = []
        for step in range(corner):
            spin = step / corner * math.tau
            out = radius + math.copysign(abs(math.cos(spin)) ** 0.6, math.cos(spin)) * thick
            up = height + math.copysign(abs(math.sin(spin)) ** 0.6, math.sin(spin)) * tall
            if wave:
                out += wave(turn, spin)
            row.append(bm.verts.new((math.cos(turn) * out, math.sin(turn) * out, up)))
        rows.append(row)
    for index in range(around):
        a, b = rows[index], rows[(index + 1) % around]
        for step in range(corner):
            nxt = (step + 1) % corner
            bm.faces.new((a[step], b[step], b[nxt], a[nxt]))
    return bm


def crown():
    parts = []
    count, base, flare = 6, 0.235, 0.075
    place(ring(base + 0.006, 0.045, 0.046, 0.05, 84, 12, lambda t, s: 0.007 * math.sin(t * 28) * math.sin(s * 3 + 1)), "fluff", parts)
    spots = bmesh.new()
    for index in range(12):
        turn = (index + 0.5) / 12 * math.tau
        ball(spots, (math.cos(turn) * (base + 0.05), math.sin(turn) * (base + 0.05), 0.045 + 0.016 * (-1) ** index), 0.012, (1, 1, 1.5), 2)
    place(spots, "ink", parts)
    # The gold wall: tall at the points, low between, leaning outward, with real thickness.
    bm = bmesh.new()
    around, levels = 144, 10
    def edge(turn):
        t = (turn / math.tau * count) % 1.0
        return 0.155 + 0.17 * abs(2 * t - 1) ** 1.35
    skins = []
    for depth in (0.0, -0.022):
        rows = []
        for level in range(levels + 1):
            row = []
            for index in range(around):
                turn = index / around * math.tau
                high = 0.07 + (edge(turn) - 0.07 + (0.0 if depth == 0 else -0.004)) * level / levels
                out = base + flare * (high / 0.32) ** 1.4 + depth
                row.append(bm.verts.new((math.cos(turn) * out, math.sin(turn) * out, high)))
            rows.append(row)
        skins.append(rows)
    for rows in skins:
        for level in range(levels):
            for index in range(around):
                nxt = (index + 1) % around
                bm.faces.new((rows[level][index], rows[level][nxt], rows[level + 1][nxt], rows[level + 1][index]))
    for index in range(around):
        nxt = (index + 1) % around
        bm.faces.new((skins[0][levels][index], skins[0][levels][nxt], skins[1][levels][nxt], skins[1][levels][index]))
        bm.faces.new((skins[0][0][index], skins[0][0][nxt], skins[1][0][nxt], skins[1][0][index]))
    place(bm, "gold", parts)
    place(ring(base + 0.012, 0.105, 0.014, 0.012, 72, 8), "gold_deep", parts)
    knobs = bmesh.new()
    for index in range(count):
        turn = index / count * math.tau
        out = base + flare * 1.05
        ball(knobs, (math.cos(turn) * out, math.sin(turn) * out, 0.345), 0.038, (1, 1, 1))
    place(knobs, "gold", parts)
    for index in range(count):
        turn = index / count * math.tau
        out = base + 0.03
        for kind, size, high, spin in (("ruby", 0.036, 0.185, 0.0), ("sapphire", 0.022, 0.14, 0.5), ("emerald", 0.022, 0.14, -0.5)):
            if spin and (index % 2 == 0) != (kind == "sapphire"):
                continue
            t = turn + spin / count * math.tau
            gem = bmesh.new()
            r = out + (0.012 if not spin else -0.004)
            bmesh.ops.create_icosphere(gem, subdivisions=2, radius=size, matrix=Matrix.Translation((math.cos(t) * r, math.sin(t) * r, high)) @ Matrix.Rotation(t, 4, "Z") @ Matrix.Diagonal((0.55, 1, 1.25 if not spin else 1, 1)))
            place(gem, kind, parts, not spin)
    cap = bmesh.new()
    ball(cap, (0, 0, 0.10), 0.215, (1, 1, 0.72), 4)
    for vert in cap.verts:
        flat = math.hypot(vert.co.x, vert.co.y)
        vert.co.z -= 0.016 * (1 - abs(math.sin(math.atan2(vert.co.y, vert.co.x) * 3)) ** 0.5) * min(1, flat / 0.12)
        vert.co.z = max(vert.co.z, 0.05)
    place(cap, "velvet", parts)
    top = bmesh.new()
    ball(top, (0, 0, 0.265), 0.03)
    place(top, "gold", parts)
    join("crown", parts)


def press(bm):
    """Lay the drawing on the domed dial: each point keeps its depth over a flat plate."""
    for vert in bm.verts:
        flat = min(math.hypot(vert.co.x, vert.co.z) / 0.285, 0.999)
        surface = 0.352 + 0.285 * 0.34 * math.sqrt(1 - flat * flat)
        vert.co.y = -surface - (-vert.co.y - 0.436) * 0.6 - 0.002


def bomb():
    """Faces +Y in Blender, which is -Z in the game; the hand is a part of its own."""
    front = Vector((0, -1, 0))
    root = bpy.data.objects.new("bomb", None)
    bpy.context.collection.objects.link(root)
    parts = []
    shell = bmesh.new()
    ball(shell, (0, 0, 0), 0.42, (1, 1, 0.97), 5)
    place(shell, "shell", parts)
    seams = bmesh.new()
    for turn in (math.pi / 2, math.pi):
        for index in range(28):
            a, b = index / 28 * math.tau, (index + 0.5) / 28 * math.tau
            spots = [Matrix.Rotation(turn, 3, "Z") @ Vector((0.424 * math.sin(t), 0, 0.412 * math.cos(t))) for t in (a, b)]
            if all((s.normalized() - front).length > 0.95 for s in spots):
                rod(seams, spots[0], spots[1], 0.009)
    place(seams, "stitch", parts)
    turn = Matrix.Rotation(math.pi / 2, 4, "X")
    def facing(bm, far):
        bmesh.ops.transform(bm, matrix=Matrix.Translation((0, -far, 0)) @ turn, verts=bm.verts)
        return bm
    place(facing(ring(0.292, 0, 0.034, 0.045, 72, 12), 0.35), "gold", parts)
    dial = bmesh.new()
    ball(dial, (0, -0.352, 0), 0.285, (1, 0.34, 1), 4)
    place(dial, "face", parts)
    marks = bmesh.new()
    for index in range(12):
        t = index / 12 * math.tau
        far = -0.352 if index % 3 else -0.35
        a, b = (0.238, 0.215) if index % 3 else (0.24, 0.19)
        rod(marks, (math.sin(t) * a, far, math.cos(t) * a), (math.sin(t) * b, far - 0.006, math.cos(t) * b), 0.008 if index % 3 else 0.013)
    # A cheeky face on the dial.
    for side in (-1, 1):
        ball(marks, (side * 0.082, -0.365, 0.045), 0.040, (1, 0.35, 1.35))
        rod(marks, (side * 0.135, -0.366, 0.135), (side * 0.055, -0.372, 0.105), 0.013)
    last = None
    for step in range(13):
        t = -1 + step / 6
        here = Vector((t * 0.105, -0.366, -0.105 + 0.055 * t * t))
        if last:
            rod(marks, last, here, 0.012)
        last = here
    bmesh.ops.transform(marks, matrix=Matrix.Translation((0, -0.07, 0)), verts=marks.verts)
    press(marks)
    place(marks, "ink", parts)
    shine = bmesh.new()
    for side in (-1, 1):
        ball(shine, (side * 0.082 + 0.012, -0.378, 0.066), 0.012, (1, 0.5, 1), 2)
    bmesh.ops.transform(shine, matrix=Matrix.Translation((0, -0.082, 0)), verts=shine.verts)
    place(shine, "white", parts)
    bells = bmesh.new()
    metal = bmesh.new()
    for side in (-1, 1):
        lean = Matrix.Translation((side * 0.235, 0, 0.425)) @ Matrix.Rotation(side * 0.52, 4, "Y")
        dome = bmesh.new()
        bmesh.ops.create_icosphere(dome, subdivisions=4, radius=0.135)
        bmesh.ops.bisect_plane(dome, geom=list(dome.verts) + list(dome.edges) + list(dome.faces), plane_co=(0, 0, 0), plane_no=(0, 0, 1), clear_inner=True)
        bmesh.ops.holes_fill(dome, edges=[e for e in dome.edges if e.is_boundary])
        bmesh.ops.transform(dome, matrix=lean, verts=dome.verts)
        place(dome, "coral", parts)
        rod(metal, lean @ Vector((0, 0, -0.06)), lean @ Vector((0, 0, 0.01)), 0.026)
        ball(metal, lean @ Vector((0, 0, 0.142)), 0.027)
    bells.free()
    place(metal, "gold", parts)
    # The knot the string hangs from.
    knot = bmesh.new()
    ball(knot, (0, 0, -0.425), 0.05, (1, 1, 0.8))
    place(knot, "gold", parts)
    join("shell", parts, root)
    parts = []
    hammer = bmesh.new()
    rod(hammer, (0, 0, 0.39), (0, 0, 0.53), 0.016)
    ball(hammer, (0, 0, 0.555), 0.045, (1.35, 1, 1))
    place(hammer, "gold", parts)
    join("hammer", parts, root, (0, 0, 0.39))
    parts = []
    hand = bmesh.new()
    rod(hand, (0, -0.475, -0.02), (0, -0.468, 0.185), 0.0135)
    ball(hand, (0, -0.475, 0.0), 0.03, (1, 0.6, 1), 2)
    place(hand, "coral", parts)
    join("hand", parts, root, (0, -0.475, 0))
    return root


def save(path):
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_yup=True, export_apply=True, export_animations=False)
    for thing in list(bpy.data.objects):
        bpy.data.objects.remove(thing)


paths = sys.argv[sys.argv.index("--") + 1:]
crown()
save(paths[0])
bomb()
save(paths[1])
