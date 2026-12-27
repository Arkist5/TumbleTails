"""Builds the one shared skeleton every animal uses, plus a plain capsule body for testing.
Run: blender -b --factory-startup -P godot/art/build_rig.py -- godot/animals/dummy.glb
Positions are in Godot axes: +Y up, +Z forward, +X the animal's own left. Metres."""
import sys

import bpy
import bmesh
from mathutils import Matrix, Vector

# name: (parent, head, tail)
BONES = {
    "root": (None, (0, 0, 0), (0, 0.12, 0)),
    "hips": ("root", (0, 0.50, 0), (0, 0.64, 0)),
    "spine": ("hips", (0, 0.64, 0), (0, 0.78, 0)),
    "chest": ("spine", (0, 0.78, 0), (0, 1.00, 0)),
    "head": ("chest", (0, 1.00, 0), (0, 1.60, 0)),
    "ear_L1": ("head", (0.20, 1.48, 0), (0.25, 1.64, 0)),
    "ear_L2": ("ear_L1", (0.25, 1.64, 0), (0.29, 1.80, 0)),
    "upper_arm_L": ("chest", (0.25, 0.90, 0), (0.45, 0.77, 0)),
    "forearm_L": ("upper_arm_L", (0.45, 0.77, 0), (0.62, 0.66, 0)),
    "hand_L": ("forearm_L", (0.62, 0.66, 0), (0.75, 0.575, 0)),
    "thigh_L": ("hips", (0.145, 0.46, 0), (0.15, 0.27, 0.015)),
    "shin_L": ("thigh_L", (0.15, 0.27, 0.015), (0.15, 0.09, 0)),
    "foot_L": ("shin_L", (0.15, 0.09, 0), (0.15, 0.05, 0.17)),
    "tail1": ("hips", (0, 0.50, -0.24), (0, 0.55, -0.40)),
    "tail2": ("tail1", (0, 0.55, -0.40), (0, 0.65, -0.54)),
    "tail3": ("tail2", (0, 0.65, -0.54), (0, 0.78, -0.62)),
}
for name, (parent, a, b) in list(BONES.items()):
    if "_L" in name:
        flip = lambda p: (-p[0], p[1], p[2])
        BONES[name.replace("_L", "_R")] = (parent.replace("_L", "_R"), flip(a), flip(b))


def to_blender(p):
    return Vector((p[0], -p[2], p[1]))


def make_armature():
    data = bpy.data.armatures.new("rig")
    rig = bpy.data.objects.new("rig", data)
    bpy.context.collection.objects.link(rig)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode="EDIT")
    for name, (parent, a, b) in BONES.items():
        bone = data.edit_bones.new(name)
        bone.head, bone.tail = to_blender(a), to_blender(b)
        bone.roll = 0
        if parent:
            bone.parent = data.edit_bones[parent]
        bone.use_deform = name != "root"
    bpy.ops.object.mode_set(mode="OBJECT")
    return rig


def export(path):
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_yup=True, export_animations=True,
                              export_apply=False, export_skins=True, export_def_bones=False)


# bone: (centre, half size) of the plain test body
SHAPES = {
    "hips": ((0, 0.52, 0), (0.27, 0.22, 0.24)),
    "chest": ((0, 0.80, 0), (0.25, 0.22, 0.21)),
    "head": ((0, 1.29, 0.02), (0.40, 0.34, 0.36)),
}
for s, k in (("L", 1), ("R", -1)):
    SHAPES["upper_arm_" + s] = ((0.35 * k, 0.835, 0), (0.15, 0.11, 0.10))
    SHAPES["forearm_" + s] = ((0.53 * k, 0.715, 0), (0.13, 0.10, 0.10))
    SHAPES["hand_" + s] = ((0.67 * k, 0.625, 0), (0.12, 0.12, 0.12))
    SHAPES["thigh_" + s] = ((0.15 * k, 0.36, 0), (0.115, 0.14, 0.12))
    SHAPES["shin_" + s] = ((0.15 * k, 0.18, 0), (0.105, 0.12, 0.105))
    SHAPES["foot_" + s] = ((0.15 * k, 0.09, 0.05), (0.12, 0.09, 0.17))
    SHAPES["ear_%s1" % s] = ((0.22 * k, 1.60, 0), (0.09, 0.14, 0.05))


def dummy(rig):
    mesh = bpy.data.meshes.new("body")
    body = bpy.data.objects.new("body", mesh)
    bpy.context.collection.objects.link(body)
    bm = bmesh.new()
    layer = bm.verts.layers.deform.verify()
    for index, (bone, (c, r)) in enumerate(SHAPES.items()):
        body.vertex_groups.new(name=bone)
        fit = Matrix.Translation(to_blender(c)) @ Matrix.Diagonal((r[0], r[2], r[1], 1))
        made = bmesh.ops.create_uvsphere(bm, u_segments=20, v_segments=12, radius=1, matrix=fit)
        for v in made["verts"]:
            v[layer][index] = 1.0
    for f in bm.faces:
        f.smooth = True
    bm.to_mesh(mesh)
    bm.free()
    paint = bpy.data.materials.new("coat")
    paint.use_nodes = True
    paint.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.9, 0.35, 0.05, 1)
    mesh.materials.append(paint)
    body.parent = rig
    body.modifiers.new("Armature", "ARMATURE").object = rig


if __name__ == "__main__":
    bpy.ops.wm.read_factory_settings(use_empty=True)
    dummy(make_armature())
    export(sys.argv[sys.argv.index("--") + 1])
