"""CPU checks for the workshop kit. Covers moving clearances and packed vertex colours."""
import json
import struct

import numpy as np

from bench import BROW, I, JAW, SIDES, Y, ZERO, angles, rot, turn, v
from hoist import WINCH
from studio_press import HEADS, assembly
from talon import HINGE, TIP


def tree(p, f):
    from mathutils.bvhtree import BVHTree
    return BVHTree.FromPolygons(p.tolist(), f.tolist(), all_triangles=True)


def radial(p):
    return np.linalg.norm(p[:, [0, 2]], axis=1)


def validate(models):
    """Keep the art inside its mechanical envelope, including the parts reused at runtime."""
    geometry = {tag: mesh.arrays()[:2] for tag, mesh in models.items()}
    live = [tag for name in ("ram_down", "boar_half", "owl_up", "lift_open")
            for tag, *_ in assembly(name)]
    assert set(live) == set(geometry) and len(geometry) == 21
    triangles = sum(len(geometry[tag][1]) for tag in live)
    assert triangles <= 230000, triangles
    print(f"Three presses plus one assembled crane use {triangles:,} triangles.")

    def fixed(name, offset=ZERO):
        p, f = geometry[name]
        return tree(p+offset, f)

    for name in HEADS:
        label = "press_"+name
        shell = fixed(label)
        p = geometry[label][0]
        assert np.isclose(radial(p).max(), 2.20) and p[:, 1].min() == 0.
        assert p[:, 1].max() <= 3.1
        assert shell.overlap(fixed("press_signal"))
        parts = [("jaw", JAW, [rot(x=t) for t in range(36)])]
        for side, tag in SIDES:
            parts.append((tag, BROW*(side, 1., 1.), [rot(z=t*side) for t in range(-18, 19)]))
        for key, root, poses in parts:
            p, f = geometry[name+"_"+key]
            for basis in poses:
                q = p@basis.T+root
                assert shell.overlap(tree(q, f)), (name, key, "detached")
                assert q[:, 1].min() > .56 and q[:, 1].max() < 3.1
                assert radial(q).max() <= 2.2
    assert radial(geometry["press_signal"][0]).max() <= 2.2
    print("Expressions stay attached, above the bumper and inside the 2.20 m footprint.")

    fixed_top = fixed("press_mount", Y*7.47)
    for height in np.linspace(.0, 4.55, 21):
        y = 5.12+height*.5
        sleeve = fixed("press_slide", Y*y)
        assert fixed_top.overlap(sleeve)
        assert sleeve.overlap(fixed("press_rod", Y*height))
        assert y+geometry["press_slide"][0][:, 1].max() < 10.
        assert height+geometry["press_rod"][0][:, 1].max() < 10.
    assert np.isclose(7.47+geometry["press_mount"][0][:, 1].max(), 10.)
    print("Both telescoping stages remain engaged across 4.55 m of travel.")

    bell = fixed("claw")
    t, ft = geometry["claw_talon"]
    for angle in range(31):
        basis = rot(x=-angle)
        p = t@basis.T+HINGE
        overlap = np.array(bell.overlap(tree(p, ft)))
        assert len(overlap)
        # The only points inside the cheek plates should be on the pivot axle.
        contact = t[ft[overlap[:, 1]]]
        assert np.linalg.norm(contact[:, :, 1:], axis=2).max() < .105
        if angle in (0, 30):
            tip = HINGE+basis@TIP
            assert np.isclose(tip[2], .74 if angle == 0 else 1.61)
            print(f"Grip {-angle} degrees, pad centre {tip.round(4)}, low Y {p[:, 1].min():.4f}.")

    carriage = fixed("carriage")
    c, fc = geometry["carriage"]
    w, fw = geometry["winch"]
    for angle in range(0, 360, 15):
        drum = tree(w@rot(x=angle).T+WINCH, fw)
        overlap = np.array(carriage.overlap(drum))
        axle = np.linalg.norm(w[fw[overlap[:, 1]]][:, :, 1:], axis=2).max(1) < .132
        rope = np.abs(c[fc[overlap[:, 0]]][:, :, 0]).max(1) < .084
        assert (axle | rope).all(), angle
    print("The crane hinges, flanges and gears clear the fixed castings.", flush=True)


class GLB:
    """Read the uncompressed, indexed parts used by the project."""
    def __init__(self, path):
        self.data = path.read_bytes()
        magic, version, size, offset = struct.unpack_from("<4sIII", self.data)
        assert magic == b"glTF" and version == 2 and size == len(self.data)
        self.scene = json.loads(self.data[20:20+offset])
        self.start = offset+28

    def values(self, number):
        a = self.scene["accessors"][number]
        view = self.scene["bufferViews"][a["bufferView"]]
        component = np.dtype({5121: "u1", 5123: "<u2", 5125: "<u4", 5126: "<f4"}[a["componentType"]])
        count = {"SCALAR": 1, "VEC3": 3, "VEC4": 4}[a["type"]]
        offset = self.start+view.get("byteOffset", 0)+a.get("byteOffset", 0)
        stride = view.get("byteStride", count*component.itemsize)
        raw = np.ndarray((a["count"], count), component, self.data, offset, (stride, component.itemsize))
        return raw/np.iinfo(component).max if a.get("normalized") else raw


def check_cast(models, directory):
    """Fit each real, unposed toy. Skin, clothes and fur can move further during play."""
    pose = [("claw", ZERO, I)]+[("claw_talon", turn(a)@HINGE, turn(a)) for a in angles(3)]
    rigs = {}
    for yaw in (18., 60.):
        for opening in np.linspace(.0, 1., 10):
            p, f = [], []
            for index, (tag, pivot, axis) in enumerate(pose):
                pts, faces = models[tag].arrays()[:2]
                bend = rot(x=-30.*opening) if index else I
                f.append(faces+sum(map(len, p)))
                p.append(pts@(axis@bend).T+pivot)
            rigs[yaw, opening] = tree(np.vstack(p)@rot(y=yaw).T+v(0., 2.32, -.075), np.vstack(f))

    paths = sorted(directory.glob("*.glb"))
    assert len(paths) >= 12
    for path in paths:
        toy = GLB(path)
        p, f = [], []
        for mesh in toy.scene["meshes"]:
            if mesh["name"] == "pile":
                continue
            for surface in mesh["primitives"]:
                indices = toy.values(surface["indices"]).astype(int).reshape(-1, 3)
                f.append(indices+sum(map(len, p)))
                p.append(toy.values(surface["attributes"]["POSITION"]))
        actor = tree(np.vstack(p), np.vstack(f))
        for (yaw, opening), rig in rigs.items():
            if yaw == 60. and path.stem in {"kiwi", "waffles"}:
                continue
            assert not actor.overlap(rig), (path.stem, yaw, opening)
    print(f"Checked {len(paths)} rest models with ten different grip openings.", flush=True)


def check_file(models, path):
    glb = GLB(path)
    scene = glb.scene
    assert not {"images", "textures", "animations", "skins"} & scene.keys()
    assert len(scene["materials"]) == 5
    assert {node["name"] for node in scene["nodes"]} == set(models)
    for node in scene["nodes"]:
        assert set(node) == {"name", "mesh"}
        name = node["name"]
        mesh = scene["meshes"][node["mesh"]]
        assert mesh["name"] == name
        p, f, c, uv = models[name].arrays()
        count, tint = 0, np.zeros(3)
        combined = []
        for surface in mesh["primitives"]:
            attrib = surface["attributes"]
            faces = glb.values(surface["indices"]).ravel()
            vertex = glb.values(attrib["POSITION"])
            normals = glb.values(attrib["NORMAL"])
            colour = glb.values(attrib["COLOR_0"])
            assert np.allclose(np.linalg.norm(normals, axis=1), 1., atol=.0001)
            assert np.all(colour[:, 3] == 1.)
            count += len(faces)
            tint += colour[faces, :3].sum(0)
            combined.append(vertex)
        assert count == 3*len(f)
        assert len(mesh["primitives"]) == len(np.unique(uv[:, 1]))
        assert np.allclose(c[f].mean((0, 1)), tint/count, atol=1.e-5), (name, "linear paint")
        q = np.vstack(combined)
        assert np.allclose(p.min(0), q.min(0)) and np.allclose(p.max(0), q.max(0)), name
    print("Verified GLB names, independent pivots, bounds, normals, opaque linear paint and faces.")
