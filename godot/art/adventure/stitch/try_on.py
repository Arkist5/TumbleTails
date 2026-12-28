"""Offline fitting room for adventure costumes. Reads the shipped GLBs, never the Godot cache.

    python godot/art/adventure/stitch/try_on.py
    blender -b --factory-startup -t 2 -P godot/art/adventure/stitch/try_on.py -- proof=qa/looks.png
    ... -- proof=qa/rewards.png actors=mochi,pip,sprout,mango,maple turn=-12,160 cols=5
    ... -- proof=qa/bay.png sets=reef actors=all cols=6 px=172 turn=155

The measurement pass applies Wardrobe.place to all twelve fits. The optional CPU sheet uses
the original skin weights, approximating a settled idle pose. It cannot check live cloth
motion or the exact fur shader. Use animals/dressing.gd for the final in-game test.
"""
import json
import math
from pathlib import Path
import re
import struct
import sys

import numpy as np

ROOT = Path(__file__).resolve().parents[3]
ANIMALS = ROOT/"animals"
WARDROBE = ANIMALS/"wardrobe"
FITS = json.loads((WARDROBE/"fits.json").read_text())
CAST = tuple(FITS)
SETS = {"shortcake": ("roulade", "neck"), "conductor": ("whistle", "neck"),
        "reef": ("loot", "back"), "tinbot": ("winch", "back"), "majesty": ("mantle", "neck"),
        "yeti": ("snowdome", "back")}
EARS = {"shortcake": (.62, .94, .85), "conductor": (.75, .90, .95), "reef": (0, .02, 0),
        "tinbot": (0, .02, 0), "majesty": (.65, .94, .91), "yeti": (0, .02, 0)}
REST = np.array((.416, .333, .372))
ARGS = {k: v for k, v in (arg.split("=", 1) for arg in sys.argv if "=" in arg)}
LOOKS = [s for s in (ANIMALS/"looks.gd").read_text().splitlines() if "{light = " in s]
ROSTER = [s for s in (ROOT/"core"/"roster.gd").read_text().splitlines() if "{name = " in s]
assert len(CAST) == len(LOOKS) == len(ROSTER) == 12


def tail_table(key):
    # Keep the sheet in step with the two per-animal fits in Wardrobe.
    source = (ANIMALS/"wardrobe.gd").read_text(encoding="utf8")
    values = re.search(rf"const {key} := \[([^\]]+)", source)[1]
    return dict(zip(CAST, map(float, values.split(",")), strict=True))


TAIL = tail_table("TAIL")
TUCK = tail_table("TAIL_TUCK")


def glb(file):
    blob = file.read_bytes()
    assert struct.unpack_from("<4sII", blob) == (b"glTF", 2, len(blob))
    size = struct.unpack_from("<I", blob, 12)[0]
    d = json.loads(blob[20:20+size])
    data = memoryview(blob)[28+size:]

    def get(idx):
        a = d["accessors"][idx]
        buf = d["bufferViews"][a["bufferView"]]
        fmt = np.dtype({5126: "<f4", 5125: "<u4", 5123: "<u2", 5121: "u1"}[a["componentType"]])
        n = {"VEC3": 3, "VEC2": 2, "VEC4": 4, "SCALAR": 1, "MAT4": 16}[a["type"]]
        start = buf.get("byteOffset", 0)+a.get("byteOffset", 0)
        stride = buf.get("byteStride", fmt.itemsize*n)
        array = np.ndarray((a["count"], n), fmt, data, offset=start, strides=(stride, fmt.itemsize))
        return array/np.iinfo(fmt).max if a.get("normalized") else array

    meshes = {}
    for mesh in d["meshes"]:
        assert len(mesh["primitives"]) == 1
        primitive = mesh["primitives"][0]
        attrs = {k: get(i) for k, i in primitive["attributes"].items()}
        attrs["f"] = get(primitive["indices"]).reshape(-1, 3)
        meshes[mesh["name"]] = attrs
    if "skins" in d:
        skin = d["skins"][0]
        inverse = get(skin["inverseBindMatrices"]).reshape(-1, 4, 4).transpose(0, 2, 1)
        joints = [d["nodes"][i]["name"] for i in skin["joints"]]
        meshes["rig"] = joints, np.linalg.inv(inverse)
    else:
        assert len(d["nodes"]) == len(meshes) == 1
        assert d["nodes"][0]["name"] == next(iter(meshes))
    return meshes


def cloth(name, anchor):
    n = "hat" if anchor == "skull" else name+"-at-"+anchor
    part = glb(WARDROBE/(name+".glb"))[n]
    p = part["POSITION"]
    f = part["f"]
    assert 0 < len(f) <= 12000 and f.max() < len(p)
    assert all(np.isfinite(value).all() for value in part.values())
    assert np.allclose(np.linalg.norm(part["NORMAL"], axis=1), 1, atol=.005)
    normals = np.cross(p[f[:, 1]]-p[f[:, 0]], p[f[:, 2]]-p[f[:, 0]])
    assert np.linalg.norm(normals, axis=1).min() > 1.e-10, (name, "collapsed triangle")
    # The normals either side of a hard fold can approach a right angle to the hem.
    agreement = np.sum(unit(normals)*part["NORMAL"][f].mean(1), axis=1)
    assert agreement.min() > -.08, (name, "reversed winding")
    assert set(part) == {"f", "POSITION", "NORMAL", "COLOR_0", *("TEXCOORD_"+str(i) for i in range(4))}
    k = part["TEXCOORD_0"][:, 1]
    assert ((0 <= k) & (k <= 5) & (k == np.round(k))).all()
    assert (np.ptp(k[f], axis=1) == 0).all()
    assert np.ptp(part["COLOR_0"][:, 3]) > .15 or name in ("majesty", "conductor", "loot")
    print(f"{name:<11} {len(f):5} tris, {anchor:>5}, extent {np.ptp(p, axis=0).round(3)}, "
          f"local y {p[:, 1].min():+.3f} to {p[:, 1].max():+.3f}", flush=True)
    return part


def transform(animal, anchor):
    fit = FITS[animal]
    if anchor == "skull":
        return np.array(fit["skull"]), fit["size"]/REST
    if anchor == "neck":
        return np.array([0, .955, 0]), np.array([fit["neck"][0]/.2153, 1,
                                                 max(fit["neck"][1]/.1789, fit["chest"][1]/.2856)])
    return np.array([0, .86, .03-fit["back"][1]]), np.ones(3)


def placed(animal, part, anchor, cape=False):
    shift, scale = transform(animal, anchor)
    p = part["POSITION"].copy()
    if cape:
        # Tail adjustment before spring and wind in Worn._swing.
        p += part["COLOR_0"][:, 3:4] * np.array([0., .66, -1.])*TAIL[animal]
    return shift+p*scale, unit(part["NORMAL"]/scale)


def clearance(hat, eye, angle):
    # Conservative gap across the full width of an eye for near-level views.
    axis = np.array([0, math.cos(angle), -math.sin(angle)])
    low, high = np.abs(eye[:, 0]).min(), np.abs(eye[:, 0]).max()
    mask = (np.abs(hat[:, 0]) >= low-.01) & (np.abs(hat[:, 0]) <= high+.01)
    points = hat[mask & (hat[:, 2] > .10)]
    return (points @ axis).min() - (eye @ axis).max()


def fight_gap(hat, eye):
    # At the fight camera's 31 degrees, compare the visor and eyes in narrow
    # matching columns so the inner tip of a peak isn't compared with the outer iris.
    angle = math.radians(31)
    axis = np.array([0., math.cos(angle), -math.sin(angle)])
    hat = hat[hat[:, 2] > .1]
    gaps = []
    for x in np.linspace(.048, .320, 28):
        brow = eye[np.abs(eye[:, 0]-x) < .006]
        shade = hat[np.abs(np.abs(hat[:, 0])-x) < .015]
        if len(brow) and len(shade):
            gaps.append((shade @ axis).min() - (brow @ axis).max())
    return min(gaps)


def report(name, head, apparel, anchor):
    gaps, heights = [], []
    for animal in CAST:
        top, _ = placed(animal, head, "skull")
        other, _ = placed(animal, apparel, anchor, name == "majesty")
        fit = FITS[animal]
        eye = glb(ANIMALS/"models"/(animal+".glb"))["eyes"]["POSITION"]
        gaps.append([clearance(top, eye, math.radians(a)) for a in (0, 22)] + [fight_gap(top, eye)])
        heights.append(top[:, 1].max())
        assert np.isfinite(top).all() and np.isfinite(other).all()
        assert np.linalg.norm((top-np.array(fit["skull"]))/fit["size"], axis=1).min() < 1.10
        assert .30 < other[:, 1].min() < .83 and .78 < other[:, 1].max() < 1.24
        assert np.abs(other[:, 0]).max() < .86
    gaps = np.array(gaps)
    worst = CAST[gaps[:, 2].argmin()]
    print(f"{len(CAST)} fits, top {min(heights):.3f}..{max(heights):.3f} m, "
          f"eye gaps (level, 22, 31 deg) {gaps.min(0).round(3)} m, closest at 31 deg {worst}", flush=True)
    assert gaps[:, 0].min() > .015 and gaps[:, 1:].min() > 0, name


def rgb(s):
    value = np.array([int(s[i:i+2], 16) for i in (0, 2, 4)])/255
    return np.where(value <= .04045, value/12.92, ((value+.055)/1.055)**2.4)


def unit(v):
    return v/np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1.e-8)


def mix(c, d, value):
    return c + (d-c)*np.clip(value, 0, 1)[:, None]


def spin(x=0, y=0, z=0):
    x, y, z = np.radians((x, y, z))
    cx, sx, cy, sy, cz, sz = math.cos(x), math.sin(x), math.cos(y), math.sin(y), math.cos(z), math.sin(z)
    rx = np.array([[1, 0, 0], [0, cx, -sx], [0, sx, cx]])
    ry = np.array([[cy, 0, sy], [0, 1, 0], [-sy, 0, cy]])
    rz = np.array([[cz, -sz, 0], [sz, cz, 0], [0, 0, 1]])
    return ry @ rx @ rz


def align(a, b):
    """Shortest turn between two unit vectors, as in Springs._swing."""
    x, y, z = np.cross(a, b)
    cross = np.array([[0, -z, y], [z, 0, -x], [-y, x, 0]])
    return np.eye(3) + cross + cross@cross/(1. + a@b)


def pose(animal, rig, head):
    """Skeleton targets with tucked ears and tail. Pose the arms as in Poses.idle."""
    bones, rest = rig
    movement = np.repeat(np.eye(4)[None], len(rest), axis=0)

    def apply(key, r, parent):
        i, j = bones.index(key), bones.index(parent)
        center = rest[i, :3, 3]
        move = np.eye(4)
        move[:3, :3] = r
        move[:3, 3] = center-r@center
        movement[i] = movement[j] @ move
    lean, size, bunny = EARS[head]
    if animal == "mochi":
        lean, size = bunny, 1. if bunny else size
    for s, k in ((1, "L"), (-1, "R")):
        apply("upper_arm_"+k, spin(y=-12*s, z=-34*s), "chest")
        apply("forearm_"+k, spin(y=-28*s), "upper_arm_"+k)
        apply("hand_"+k, np.eye(3), "forearm_"+k)
        apply("ear_"+k+"1", spin(z=-math.degrees(lean)*s)*size, "head")
        tip = rest[bones.index("ear_"+k+"1"), :3, :3]
        apply("ear_"+k+"2", tip @ spin(z=-math.degrees(lean)*s) @ tip.T, "ear_"+k+"1")
    if head in ("reef", "tinbot", "majesty"):
        # Gravity matters here. A long tail can pass completely through the floor
        # with the same nominal lean as a short one. Settle the three links in turn.
        settings = re.search(r"tail = \[([^\]]+)", LOOKS[CAST.index(animal)])[1]
        stiff, _, droop, *_ = map(float, settings.split(","))
        lengths = np.linalg.norm(np.diff([rest[bones.index("tail"+str(j)), :3, 3]
                                          for j in (1, 2, 3)], axis=0), axis=1)
        for i, fraction in enumerate((1, .45, .2)):
            k = "hips" if not i else "tail"+str(i)
            name = "tail"+str(i+1)
            parent = rest[bones.index(k), :3, :3]
            along = rest[bones.index(name), :3, 1]
            way = parent @ spin(x=-math.degrees(TUCK[animal])*fraction) @ parent.T @ along
            down = movement[bones.index(k), :3, :3].T @ np.array([0., -9.8*droop, 0.])
            aim = way*lengths[min(i, 1)] + down/(stiff*(1.+.4*i))
            apply(name, align(along, unit(aim)), k)
    return movement


def coat_surface(part, look):
    pile = float(re.search(r"pile = ([\d.]+)", look)[1])
    fur = unit(part["NORMAL"]-(0, .17, 0))*pile*part["TEXCOORD_1"][:, 1:2]*.67
    return part["POSITION"]+fur


def check_tails():
    """Back accessories share the same tuck. Check the long tails against the floor."""
    clearance = {}
    for i, animal in enumerate(CAST):
        model = glb(ANIMALS/"models"/(animal+".glb"))
        part, rig = model["coat"], model["rig"]
        motion = pose(animal, rig, "reef")
        tail = np.array([name.startswith("tail") for name in rig[0]])[part["JOINTS_0"]]
        used = np.sum(tail*part["WEIGHTS_0"], axis=1) > .45
        skin = motion[part["JOINTS_0"][used], 1]
        y = np.sum(skin*part["WEIGHTS_0"][used, :, None], axis=1)
        world = np.sum(coat_surface(part, LOOKS[i])[used]*y[:, :3], axis=1)+y[:, 3]
        clearance[animal] = world.min()
    closest = min(clearance, key=clearance.get)
    print(f"Settled tails, closest to floor {closest} at {clearance[closest]:.3f} m")
    assert clearance[closest] > 0., (closest, "tail passes through the floor")


def dressed(animal, pieces, head):
    fit, index = FITS[animal], CAST.index(animal)
    look = LOOKS[index]
    tints = dict(re.findall(r'(\w+) = "([0-9a-f]{6})"', ROSTER[index]+look))
    model = glb(ANIMALS/"models"/(animal+".glb"))
    motion = pose(animal, model["rig"], head)
    for name in ("coat", "eyes", "mouth", "bits"):
        if name not in model:
            continue
        part = model[name]
        weights = part["WEIGHTS_0"]
        skin = np.sum(motion[part["JOINTS_0"]]*weights[:, :, None, None], axis=1)
        p = part["POSITION"].copy()
        normals = part["NORMAL"]
        faces = part["f"]
        uv, uv2 = part["TEXCOORD_0"], part["TEXCOORD_1"]
        color = part["COLOR_0"][:, :3].copy()
        kind = 0
        if name == "coat":
            marks = np.hstack([part["TEXCOORD_2"], part["TEXCOORD_3"][:, :1]])
            tint = rgb(tints["coat"])
            for k, channel in (("ear", 1), ("light", 0), ("third", 2)):
                tint = mix(tint, rgb(tints.get(k, "fffaec")), marks[:, channel]/.015+.5)
            tint = mix(tint, rgb(tints["blush"]), color[:, 0]*.65)
            color = tint*(.7+.30*color[:, 1:2])
            p = coat_surface(part, look)
            crest = re.search(r"crest = Vector2\(([^,]+), ([^)]+)", look)
            if crest:
                rest = np.column_stack([uv, uv2[:, 0]])
                neck = np.array([0, .985, 0])
                center = neck+(np.array(fit["skull"])-neck)/1.11
                delta = (rest-center)/np.array(fit["size"])*1.11
                cut = (np.abs(rest[:, 0]) < float(crest[1])) & (rest[:, 2] > float(crest[2]))
                cut &= (rest[:, 1] > center[1]+.2) & (np.linalg.norm(delta, axis=1) > 1.045)
                faces = faces[~cut[faces].any(axis=1)]
        elif name == "eyes":
            radius = np.linalg.norm(uv, axis=1)
            iris = rgb(tints["iris"])*(.8-.65*uv[:, 1:2])
            color = mix(rgb("1a1326"), iris, (radius-.49)*14)
            color = mix(color, rgb("fff6ea"), (radius-.757)*16)
            for here, r in (((-.27, .4), .24), ((.30, -.36), .116)):
                color = mix(color, rgb("ffffff"), (r-np.linalg.norm(uv-here, axis=1))*37+.43)
            kind = 2
        elif name == "mouth":
            color[:] = rgb("572031")
        p = (skin[:, :3, :3] @ p[..., None]).squeeze(-1)+skin[:, :3, 3]
        normals = unit((skin[:, :3, :3] @ normals[..., None]).squeeze(-1))
        yield p, normals, faces, kind, color, color, np.zeros(len(p))
    for garment, anchor in zip(pieces, ("skull", SETS[head][1])):
        p, normals = placed(animal, garment, anchor, anchor == "neck" and head == "majesty")
        trim, kind = garment["TEXCOORD_0"].T
        ao, grain = garment["TEXCOORD_1"].T
        accent = np.column_stack([garment["TEXCOORD_2"], garment["TEXCOORD_3"][:, 0]])
        stripe = garment["TEXCOORD_3"][:, 1]
        into = trim.copy()
        keep = stripe > .001
        into[keep] = stripe[keep]*.21 - abs(np.mod(grain[keep], stripe[keep])-stripe[keep]*.5)
        shade = .62+.38*ao[:, None]
        yield p, normals, garment["f"], kind, garment["COLOR_0"][:, :3]*shade, accent*shade, into


def studio(sheet):
    import bpy
    from mathutils import Vector

    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.render.threads_mode, scene.render.threads = "FIXED", 2
    scene.cycles.samples = int(ARGS.get("samples", 4))
    scene.cycles.use_denoising = True
    scene.cycles.max_bounces = 2
    scene.view_settings.view_transform = "AgX"
    scene.view_settings.look = "AgX - Medium High Contrast"

    def paint(kind):
        material = bpy.data.materials.new("Cloth"+str(kind))
        if material.node_tree is None:
            material.use_nodes = True
        tree = material.node_tree
        shader = tree.nodes.get("Principled BSDF").inputs
        shader["Roughness"].default_value = (.84, .94, .26, .32, .99, .24)[kind]
        shader["Metallic"].default_value = .58 if kind == 3 else 0
        mix_node = tree.nodes.new("ShaderNodeMixRGB")
        for i, layer in enumerate(("base", "trim")):
            vert = tree.nodes.new("ShaderNodeVertexColor")
            vert.layer_name = layer
            tree.links.new(vert.outputs["Color"], mix_node.inputs[i+1])
        test = tree.nodes.new("ShaderNodeMath")
        test.operation = "GREATER_THAN"
        test.inputs[1].default_value = 0.
        attr = tree.nodes.new("ShaderNodeAttribute")
        attr.attribute_name = "mask"
        tree.links.new(attr.outputs["Fac"], test.inputs[0])
        tree.links.new(test.outputs[0], mix_node.inputs[0])
        tree.links.new(mix_node.outputs[0], shader["Base Color"])
        if kind == 5:
            tree.links.new(mix_node.outputs[0], shader["Emission Color"])
            shader["Emission Strength"].default_value = .43
        return material

    mats = list(map(paint, range(6)))
    cam = bpy.data.cameras.new("Camera")
    camera = bpy.data.objects.new("Camera", cam)
    scene.collection.objects.link(camera)
    scene.camera = camera
    camera.location = (0, -15, float(ARGS.get("rise", 2.76)))
    camera.rotation_euler = (-camera.location).to_track_quat("-Z", "Y").to_euler()
    up = camera.rotation_euler.to_matrix() @ Vector((0, 1, 0))
    cols = int(ARGS.get("cols", min(len(sheet), 5)))
    rows = math.ceil(len(sheet)/cols)
    cam.type = "ORTHO"
    step = float(ARGS.get("step", 2.36))
    cam.ortho_scale = step*max(rows, cols)
    px = int(ARGS.get("px", 314))
    scene.render.resolution_x, scene.render.resolution_y = cols*px, rows*px
    scene.render.resolution_percentage = 100

    def blender(p):
        return np.ascontiguousarray(p[:, [0, 2, 1]] * (1, -1, 1), dtype="f4")

    for i, (outfit, pieces, animal, yaw) in enumerate(sheet):
        row, col = divmod(i, cols)
        location = Vector((col-(cols-1)/2, 0, 0))*step + up*((rows-1)/2-row)*step
        location.z -= float(ARGS.get("center", 1.065))
        for p, n, f, k, base, trim, mask in dressed(animal, pieces, outfit):
            mesh = bpy.data.meshes.new(animal)
            mesh.from_pydata(blender(p).tolist(), [], f.tolist())
            for mat in mats:
                mesh.materials.append(mat)
            ids = np.broadcast_to(np.asarray(k), len(p))[f[:, 0]].astype("i4")
            mesh.polygons.foreach_set("material_index", ids)
            mesh.polygons.foreach_set("use_smooth", np.ones(len(f), dtype=bool))
            for label, c in (("base", base), ("trim", trim)):
                layer = mesh.color_attributes.new(label, "FLOAT_COLOR", "POINT")
                layer.data.foreach_set("color", np.column_stack([c, np.ones(len(c))]).astype("f4").ravel())
            layer = mesh.attributes.new("mask", "FLOAT", "POINT")
            layer.data.foreach_set("value", np.asarray(mask, dtype="f4").ravel())
            mesh.update()
            mesh.normals_split_custom_set_from_vertices(blender(n).tolist())
            obj = bpy.data.objects.new(animal, mesh)
            scene.collection.objects.link(obj)
            obj.location = location
            obj.rotation_euler.z = math.radians(yaw)
    scene.world = bpy.data.worlds.new("Soft boxes")
    if scene.world.node_tree is None:
        scene.world.use_nodes = True
    scene.world.node_tree.nodes["Background"].inputs["Color"].default_value = (.021, .034, .087, 1.)
    for direction, power, tint in (((-5, -7, 6), 3.1, (1, .90, .78)),
                                  ((6, -6, 1), 1.48, (.72, .84, 1)), ((3, 4, 6), 3.4, (1, .82, .63))):
        lamp = bpy.data.lights.new("soft", "SUN")
        lamp.energy, lamp.color, lamp.angle = power, tint, .42
        light = bpy.data.objects.new("sun", lamp)
        scene.collection.objects.link(light)
        light.rotation_euler = (-Vector(direction)).to_track_quat("-Z", "Y").to_euler()
    scene.render.filepath = str(Path(ARGS["proof"]).resolve())
    bpy.ops.render.render(write_still=True)


if __name__ == "__main__":
    selections = ARGS.get("sets", ",".join(SETS)).split(",")
    actors = ARGS.get("actors", "mochi,biscuit,maple,sprout,kiwi")
    cast = list(CAST) if actors == "all" else actors.split(",")
    views = [float(v) for v in ARGS.get("turn", "-16").split(",")]
    gallery = []
    for j, hat in enumerate(selections):
        bottom, anchor = SETS[hat]
        items = cloth(hat, "skull"), cloth(bottom, anchor)
        if "proof" not in ARGS:
            report(hat, *items, anchor)
        else:
            for animal in cast if len(selections) == 1 or actors == "all" else [cast[j % len(cast)]]:
                for turn in views:
                    gallery.append((hat, items, animal, turn))
    if gallery:
        if len(selections) > 1 and len(views) > 1:
            gallery.sort(key=lambda item: views.index(item[-1]))
        studio(gallery)
    elif set(selections) & {"reef", "tinbot", "majesty"}:
        check_tails()
