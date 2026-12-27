"""Props for the menu diorama: felt trees, stuffed clouds, a stitched rainbow, stands and a podium.
blender -b --factory-startup -P front/art/build_set.py -- front/stage/set.glb
Each prop is one object standing on z = 0 at the origin. The front end places and colours them;
material names say which felt to use."""
import math
import random
import sys

import bmesh
import bpy
from mathutils import Matrix, Vector

random.seed(7)
bpy.ops.wm.read_factory_settings(use_empty=True)
MATERIALS = {}


def material(name):
    if name not in MATERIALS:
        MATERIALS[name] = bpy.data.materials.new(name)
    return MATERIALS[name]


class Prop:
    """Gathers pieces into one mesh, one material slot per felt colour."""

    def __init__(self, name):
        self.name = name
        self.parts = []

    def add(self, bm, felt, smooth=True):
        mesh = bpy.data.meshes.new(felt)
        for face in bm.faces:
            face.smooth = smooth
        bm.to_mesh(mesh)
        bm.free()
        mesh.materials.append(material(felt))
        part = bpy.data.objects.new(felt, mesh)
        bpy.context.collection.objects.link(part)
        self.parts.append(part)
        return part

    def soften(self, part, size, quality=2):
        """Melt overlapping lumps into one stuffed shape."""
        bpy.context.view_layer.objects.active = part
        remesh = part.modifiers.new("melt", "REMESH")
        remesh.mode = "VOXEL"
        remesh.voxel_size = size
        remesh.use_smooth_shade = True
        smooth = part.modifiers.new("smooth", "SMOOTH")
        smooth.iterations = 9
        smooth.factor = 0.6
        reduce = part.modifiers.new("reduce", "DECIMATE")
        reduce.ratio = 0.5 / quality
        for modifier in list(part.modifiers):
            apply(part, modifier)

    def done(self):
        bpy.ops.object.select_all(action="DESELECT")
        for part in self.parts:
            part.select_set(True)
        bpy.context.view_layer.objects.active = self.parts[0]
        if len(self.parts) > 1:
            bpy.ops.object.join()
        self.parts[0].name = self.name
        self.parts[0].data.name = self.name


def apply(part, modifier):
    bpy.ops.object.select_all(action="DESELECT")
    part.select_set(True)
    bpy.context.view_layer.objects.active = part
    bpy.ops.object.modifier_apply(modifier=modifier.name)


def ball(bm, at, radius, squash=(1, 1, 1), detail=3):
    matrix = Matrix.Translation(at) @ Matrix.Diagonal((*squash, 1))
    bmesh.ops.create_icosphere(bm, subdivisions=detail, radius=radius, matrix=matrix)


def lathe(profile, around=48):
    """Spin (radius, height) points round Z."""
    bm = bmesh.new()
    rings = []
    for radius, height in profile:
        ring = []
        for index in range(around):
            turn = index / around * math.tau
            ring.append(bm.verts.new((math.cos(turn) * radius, math.sin(turn) * radius, height)))
        rings.append(ring)
    for low, high in zip(rings, rings[1:]):
        for index in range(around):
            nxt = (index + 1) % around
            bm.faces.new((low[index], low[nxt], high[nxt], high[index]))
    bm.faces.new(rings[-1])
    return bm


def rounded(profile, radius, steps=5):
    """Round the corners of a lathe profile."""
    out = [profile[0]]
    for before, corner, after in zip(profile, profile[1:], profile[2:]):
        a, b, c = Vector(before), Vector(corner), Vector(after)
        cut = min(radius, (a - b).length * 0.49, (c - b).length * 0.49)
        start, end = b + (a - b).normalized() * cut, b + (c - b).normalized() * cut
        for step in range(steps + 1):
            t = step / steps
            out.append(tuple(start * (1 - t) ** 2 + b * 2 * t * (1 - t) + end * t ** 2))
    out.append(profile[-1])
    return out


def box(size, bevel, at=(0, 0, 0), segments=5):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1, matrix=Matrix.Translation(Vector(at) + Vector((0, 0, size[2] / 2))) @ Matrix.Diagonal((*size, 1)))
    bmesh.ops.bevel(bm, geom=list(bm.edges), offset=bevel, segments=segments, profile=0.5, affect="EDGES")
    return bm


def thread(bm, a, b, thick=0.018):
    """One stitch: a short fat capsule from a to b."""
    a, b = Vector(a), Vector(b)
    along = b - a
    matrix = Matrix.Translation((a + b) / 2) @ along.to_track_quat("Z", "Y").to_matrix().to_4x4() @ Matrix.Diagonal((1, 1, along.length / (2 * thick) + 0.6, 1))
    bmesh.ops.create_icosphere(bm, subdivisions=2, radius=thick, matrix=matrix)


def stitch_circle(radius, height, count, thick=0.018, lean=0.0):
    bm = bmesh.new()
    for index in range(count):
        a = index / count * math.tau
        b = (index + 0.55) / count * math.tau
        thread(bm, (math.cos(a) * radius, math.sin(a) * radius, height), (math.cos(b) * (radius + lean), math.sin(b) * (radius + lean), height), thick)
    return bm


def stand():
    prop = Prop("stand")
    prop.add(lathe(rounded([(0.0, 0.0), (1.12, 0.0), (1.12, 0.26), (0.0, 0.26)], 0.1)), "cream")
    prop.add(lathe(rounded([(0.0, 0.24), (0.96, 0.24), (0.96, 0.42), (0.0, 0.42)], 0.08)), "seat")
    prop.add(stitch_circle(0.82, 0.422, 30), "thread")
    prop.add(stitch_circle(1.125, 0.13, 40), "thread")
    prop.done()


def podium():
    for name, height, felt in (("step1", 1.25, "gold"), ("step2", 0.85, "silver"), ("step3", 0.55, "bronze")):
        prop = Prop(name)
        prop.add(box((1.7, 1.5, height), 0.13), felt)
        prop.add(box((1.82, 1.62, 0.17), 0.08, (0, 0, height - 0.1)), "cream")
        seam = bmesh.new()
        for side in (-1, 1):
            for index in range(9):
                x = -0.72 + index * 0.17
                thread(seam, (x, side * 0.815, height - 0.02), (x + 0.09, side * 0.815, height - 0.02))
        prop.add(seam, "thread")
        prop.done()


def trees():
    prop = Prop("tree_round")
    prop.add(lathe(rounded([(0.0, 0.0), (0.2, 0.0), (0.13, 0.9), (0.0, 0.95)], 0.05), 20), "bark")
    bm = bmesh.new()
    for at, radius in (((0, 0, 1.55), 0.78), ((0.48, 0.1, 1.3), 0.5), ((-0.5, -0.05, 1.35), 0.52), ((0.1, -0.4, 1.35), 0.48), ((0.05, 0.05, 2.1), 0.5)):
        ball(bm, at, radius)
    prop.soften(prop.add(bm, "leaf"), 0.075)
    prop.done()

    prop = Prop("tree_cone")
    prop.add(lathe(rounded([(0.0, 0.0), (0.16, 0.0), (0.12, 0.6), (0.0, 0.6)], 0.04), 20), "bark")
    for level, (low, radius, tall) in enumerate(((0.45, 0.85, 0.95), (1.0, 0.68, 0.85), (1.5, 0.48, 0.85))):
        prop.add(lathe(rounded([(0.0, low + 0.08), (radius, low), (0.06, low + tall), (0.0, low + tall)], 0.11), 32), "pine")
        prop.add(stitch_circle(radius * 0.9, low + 0.13, 22 - level * 4, 0.017), "thread")
    prop.done()


def clouds():
    for name, lumps in (
        ("cloud_a", [((0, 0, 0.62), 0.72), ((0.85, 0, 0.5), 0.52), ((-0.85, 0.05, 0.48), 0.5), ((0.4, 0.1, 0.9), 0.5), ((1.35, 0, 0.36), 0.33), ((-1.3, 0, 0.34), 0.3)]),
        ("cloud_b", [((0, 0, 0.5), 0.55), ((0.62, 0, 0.42), 0.42), ((-0.6, 0, 0.4), 0.4), ((0.12, 0.05, 0.8), 0.38)]),
    ):
        prop = Prop(name)
        bm = bmesh.new()
        for at, radius in lumps:
            ball(bm, at, radius, (1, 0.8, 1))
        prop.soften(prop.add(bm, "cloud"), 0.07)
        prop.done()


def rainbow():
    prop = Prop("rainbow")
    for index, felt in enumerate(("coral", "orange", "gold", "mint", "sky", "lilac")):
        radius = 4.6 - index * 0.44
        bm = bmesh.new()
        around, along = 14, 56
        rings = []
        for step in range(along + 1):
            turn = step / along * math.pi
            middle = Vector((math.cos(turn) * radius, 0, math.sin(turn) * radius))
            out = middle.normalized()
            ring = []
            for corner in range(around):
                spin = corner / around * math.tau
                ring.append(bm.verts.new(middle + out * math.cos(spin) * 0.235 + Vector((0, 1, 0)) * math.sin(spin) * 0.3))
            rings.append(ring)
        for low, high in zip(rings, rings[1:]):
            for corner in range(around):
                nxt = (corner + 1) % around
                bm.faces.new((low[corner], low[nxt], high[nxt], high[corner]))
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        prop.add(bm, felt)
    prop.done()


def small_things():
    prop = Prop("mushroom")
    prop.add(lathe(rounded([(0.0, 0.0), (0.17, 0.0), (0.12, 0.4), (0.0, 0.42)], 0.05), 24), "cream")
    prop.add(lathe(rounded([(0.0, 0.33), (0.42, 0.3), (0.3, 0.6), (0.0, 0.7)], 0.13), 36), "coral")
    dots = bmesh.new()
    for turn, up in ((0.3, 0.52), (1.5, 0.55), (2.8, 0.5), (4.0, 0.55), (5.2, 0.5), (0.9, 0.66)):
        far = 0.34 if up < 0.6 else 0.12
        ball(dots, (math.cos(turn) * far, math.sin(turn) * far, up), 0.062, (1, 1, 0.6), 2)
    prop.add(dots, "cream")
    prop.done()

    prop = Prop("button")
    prop.add(lathe(rounded([(0.0, 0.0), (0.5, 0.0), (0.5, 0.16), (0.38, 0.16), (0.34, 0.1), (0.0, 0.1)], 0.05), 40), "button")
    holes = bmesh.new()
    for x in (-0.12, 0.12):
        for y in (-0.12, 0.12):
            ball(holes, (x, y, 0.1), 0.06, (1, 1, 0.25), 2)
    prop.add(holes, "ink")
    cross = bmesh.new()
    thread(cross, (-0.12, -0.12, 0.13), (0.12, 0.12, 0.13), 0.028)
    thread(cross, (-0.12, 0.12, 0.13), (0.12, -0.12, 0.13), 0.028)
    prop.add(cross, "thread")
    prop.done()

    prop = Prop("flower")
    prop.add(lathe([(0.0, 0.0), (0.025, 0.0), (0.02, 0.42), (0.0, 0.42)], 10), "pine")
    petals = bmesh.new()
    for index in range(6):
        turn = index / 6 * math.tau
        ball(petals, (math.cos(turn) * 0.12, math.sin(turn) * 0.12, 0.45), 0.085, (1, 1, 0.5), 2)
    prop.add(petals, "petal")
    heart = bmesh.new()
    ball(heart, (0, 0, 0.47), 0.075, (1, 1, 0.7), 2)
    prop.add(heart, "gold")
    prop.done()


def bunting():
    """Seven flags on a sagging string, 6 m wide, hung from its ends at z = 0."""
    prop = Prop("bunting")
    string = bmesh.new()

    def sag(x):
        return -0.55 * (1 - (x / 3.0) ** 2)

    points = [Vector((x * 0.15 - 3.0, 0, sag(x * 0.15 - 3.0))) for x in range(41)]
    for a, b in zip(points, points[1:]):
        thread(string, a, b, 0.02)
    prop.add(string, "cream")
    felts = ("coral", "gold", "mint", "sky", "lilac", "orange", "coral")
    for index, felt in enumerate(felts):
        x = -2.52 + index * 0.84
        z = sag(x)
        bm = bmesh.new()
        front = [Vector((x - 0.3, -0.025, z)), Vector((x + 0.3, -0.025, z)), Vector((x, -0.025, z - 0.62))]
        a = [bm.verts.new(p) for p in front]
        b = [bm.verts.new(p + Vector((0, 0.05, 0))) for p in front]
        bm.faces.new(a)
        bm.faces.new(reversed(b))
        for i in range(3):
            j = (i + 1) % 3
            bm.faces.new((a[j], a[i], b[i], b[j]))
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        bmesh.ops.bevel(bm, geom=list(bm.edges), offset=0.018, segments=2, affect="EDGES")
        prop.add(bm, felt)
    prop.done()


stand()
podium()
trees()
clouds()
rainbow()
small_things()
bunting()
out = sys.argv[sys.argv.index("--") + 1]
bpy.ops.export_scene.gltf(filepath=out, export_format="GLB", export_yup=True, export_apply=True, export_animations=False)
print("built", len(bpy.data.objects), "props")
