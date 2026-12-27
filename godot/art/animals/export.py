"""Turns a finished Animal into Blender objects on the shared rig and writes the GLB."""
import numpy as np
import bmesh
import bpy

import build_rig
import face
from sdf import FAR, Sculpt, gradient, snap, step


def to_blender(p):
    return np.stack([p[:, 0], -p[:, 2], p[:, 1]], -1)


def shape(p):
    """The last change to every point, set to the animal's own while it is written."""
    return p


def make_object(name, rig, p, n, faces, weights, uvs=(), color=None, keys=None):
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(to_blender(shape(p)).tolist(), [], [tuple(int(i) for i in f) for f in faces])
    mesh.validate()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    mesh.polygons.foreach_set("use_smooth", np.ones(len(mesh.polygons), dtype=bool))
    loops = np.empty(len(mesh.loops), dtype=np.int32)
    mesh.loops.foreach_get("vertex_index", loops)
    for i, uv in enumerate(uvs):
        layer = mesh.uv_layers.new(name="uv%d" % i)
        # glTF counts v downward and the exporter flips it, so flip first.
        layer.data.foreach_set("uv", np.stack([uv[loops, 0], 1 - uv[loops, 1]], -1).astype(np.float32).ravel())
    if color is not None:
        layer = mesh.color_attributes.new("tint", "FLOAT_COLOR", "POINT")
        layer.data.foreach_set("color", np.asarray(color, dtype=np.float32).ravel())
        mesh.color_attributes.active_color = layer
        mesh.color_attributes.render_color_index = 0
    names, w = weights
    for i, bone in enumerate(names):
        group = obj.vertex_groups.new(name=bone)
        value = np.round(w[:, i], 3)
        for level in np.unique(value[value > 0]):
            group.add(np.nonzero(value == level)[0].tolist(), float(level), "REPLACE")
    mesh.normals_split_custom_set_from_vertices(to_blender(n).tolist())
    if keys:
        obj.shape_key_add(name="Basis", from_mix=False)
        for key, moved in keys.items():
            block = obj.shape_key_add(name=key, from_mix=False)
            block.data.foreach_set("co", to_blender(shape(moved)).astype(np.float32).ravel())
    paint = bpy.data.materials.new(name)
    mesh.materials.append(paint)
    obj.parent = rig
    obj.modifiers.new("Armature", "ARMATURE").object = rig
    return obj


def thin(p, faces, count, longest=None):
    """Collapse to about count triangles, keeping shape. Edges over longest are split again, because
    markings are stored per point and slivers along a limb would smear them."""
    mesh = bpy.data.meshes.new("thin")
    mesh.from_pydata(p.tolist(), [], faces.tolist())
    obj = bpy.data.objects.new("thin", mesh)
    bpy.context.collection.objects.link(obj)
    mod = obj.modifiers.new("thin", "DECIMATE")
    mod.ratio = min(1.0, count / (len(faces) * 2))
    done = obj.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh()
    done.calc_loop_triangles()
    points = np.empty(len(done.vertices) * 3)
    done.vertices.foreach_get("co", points)
    tris = np.empty(len(done.loop_triangles) * 3, dtype=np.int32)
    done.loop_triangles.foreach_get("vertices", tris)
    bpy.data.objects.remove(obj)
    points, tris = points.reshape(-1, 3), tris.reshape(-1, 3)
    if longest:
        bm = bmesh.new()
        verts = [bm.verts.new(q) for q in points]
        # Collapsing can leave the same triangle twice.
        for t in {frozenset(t): t for t in tris.tolist()}.values():
            bm.faces.new([verts[i] for i in t])
        for _ in range(1):
            bmesh.ops.subdivide_edges(bm, edges=[e for e in bm.edges if e.calc_length() > longest], cuts=1)
            bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 3])
        bm.verts.index_update()
        points = np.array([v.co for v in bm.verts])
        tris = np.array([[v.index for v in f.verts] for f in bm.faces])
        bm.free()
    return points, tris


def coat(a, name, rig, p, faces, keys=True):
    n = gradient(a.clay, p, 0.003)
    marks = np.stack([a.light(p), a.dark(p), a.third(p)], -1)
    seam = np.full(len(p), 0.2)
    for field, keep in a.seams:
        near = np.abs(field(p))
        seam = np.minimum(seam, np.where(keep(p), near, 0.2) if keep else near)
    blush = np.zeros(len(p))
    if a.blush:
        for s in (1, -1):
            c = face.cast(face.head_of(a), s * a.blush["x"], a.blush["y"]).reshape(1, 3)
            blush += np.exp(-(((p - c) / (a.blush["r"], a.blush["r"] * 0.72, a.blush["r"])) ** 2).sum(-1) * 1.4)
    pile = a.pile_at(p)
    color = np.stack([np.clip(blush, 0, 1), a.shade(p, n), pile, face.lip_room(a, p)], -1)
    uvs = [p[:, :2], np.stack([p[:, 2], pile], -1), marks[:, :2], np.stack([marks[:, 2], seam], -1)]
    shapes = {"jaw": p + face.jaw(a, p), "cheeks": p + face.cheeks(a, p)} if keys else None
    return make_object(name, rig, p, n, faces, a.weights(p), uvs, color, shapes)


def loose(a, name, rig, mesh, uvs=None):
    p = mesh.points()
    keys = {k: mesh.key_points(k) for k in mesh.keys}
    uvs = [np.concatenate(mesh.uv), np.concatenate(mesh.uv2)] if uvs is None else uvs
    return make_object(name, rig, p, mesh.normals(), mesh.faces, a.weights(np.concatenate(mesh.follow)), uvs,
                       np.concatenate(mesh.color), keys)


def write(a, path, tris=20000, pile_tris=9500):
    global shape
    shape = a.grow
    plump(a)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    build_rig.BONES.clear()
    build_rig.BONES.update({n: (up, tuple(a.grow(q)), tuple(a.grow(r))) if n[:3] in ("ear", "tai") else (up, q, r)
                            for n, (up, q, r) in a.bones.items()})
    rig = build_rig.make_armature()
    p, faces = a.clay.mesh(0.0115)
    hit = face.cast(face.head_of(a), 0, a.mouth["y"]).reshape(3)
    a.mouth.setdefault("z", float(hit[2]))
    eye_mesh = face.eyes(a)
    a.pile.append((lambda q: face.near_eyes(a, q), 0.034, 0.04))
    if a.mouth["kind"] != "none":
        a.pile.append((lambda q: near_mouth(a, q), 0.10, 0.20))
        a.pile.append((lambda q: face.near_line(a, q), 0.02, 0.0))
    if a.wear:
        a.pile.append((lambda q: a.wear(q) - 0.004, 0.03, 0.02))
    mouth_mesh = face.mouth(a)
    face.brows(a, a.bits)
    face.nose(a, a.bits)
    for extra in a.extras:
        extra(a, a.bits)
    if a.toes:
        face.toes(a, a.bits)
    if a.beans:
        face.beans(a, a.bits)
    face.stitches(a, a.bits, p, faces)
    a.pile.append((lambda q: face.near_paws(a, q), 0.05, 0.30))
    if a.bare:
        spots, sizes = np.array([b[0] for b in a.bare]), np.array([b[1] for b in a.bare])
        a.pile.append((lambda q: (np.linalg.norm(q[:, None] - spots, axis=-1) - sizes).min(-1), 0.02, 0.0))
    for name, count, longest in (("coat", tris, 0.032), ("pile", pile_tris, 0.040)):
        q, f = thin(p, faces, count, longest)
        coat(a, name, rig, snap(a.clay, q, 2), f)
    loose(a, "eyes", rig, eye_mesh)
    if mouth_mesh.count:
        loose(a, "mouth", rig, mouth_mesh)
    loose(a, "bits", rig, a.bits)
    if a.wear:
        q, f = a.wear.mesh(0.007, 2)
        q, f = thin(q, f, a.wear_tris)
        q = snap(a.wear, q, 2)
        uvs = [q[:, :2], np.stack([q[:, 2], np.zeros(len(q))], -1), np.stack([a.wear_trim(q), a.wear_spot(q)], -1), np.zeros((len(q), 2))]
        tint = np.concatenate([a.wear_paint(q), a.wear_sway(q)[:, None]], 1)
        make_object("wear", rig, q, gradient(a.wear, q, 0.003), f, a.wear_weights(q), uvs, tint)
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_yup=True, export_animations=False,
                              export_apply=False, export_skins=True, export_def_bones=False, export_morph=True,
                              export_morph_normal=False, export_morph_tangent=False, export_tangents=False,
                              export_vertex_color="ACTIVE", export_all_vertex_colors=False, export_try_sparse_sk=True)
    return {o.name: (len(o.data.vertices), sum(len(f.vertices) - 2 for f in o.data.polygons)) for o in bpy.data.objects if o.type == "MESH"}


def plump(a):
    """Spread the torso's markings to suit the stuffed body."""
    def wider(field):
        def spread(p):
            share = step(0.40, 0.34, np.abs(p[:, 0])) * step(0.28, 0.36, p[:, 1]) * step(0.97, 0.90, p[:, 1])
            return field(p / (1 + 0.20 * share[:, None] * np.array([1, 0, 1])))
        return spread
    a.light, a.dark, a.third = wider(a.light), wider(a.dark), wider(a.third)


def near_mouth(a, p):
    m = a.mouth
    q = p - np.array([0, m["y"] - 0.02, m["z"]])
    return np.sqrt((q[:, 0] / 1.35) ** 2 + (q[:, 1]) ** 2 + (q[:, 2] / 1.2) ** 2) - 0.035
