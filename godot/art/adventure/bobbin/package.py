"""Deterministic glTF 2.0 packaging. The cloth shader gets a single surface per rigid pivot."""
import json
import math
import struct

import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

from loom import HERE, unit

MODEL = HERE.parents[2]/"adventure"/"throne"/"bobbin.glb"


def shade(lion, rays=12, *, independent=("arm_", "paw_", "foot_", "lid_", "lower_", "eye_",
                                         "petal_", "gem", "tail", "mantle", "crown")):
    """Short-range contact shade. Moving paws and eyelids cannot leave baked shadows behind."""
    groups = {}
    for node in lion.nodes.values():
        owner = node
        while owner.parent and owner.name != "head" and not owner.name.startswith(independent):
            owner = lion.nodes[owner.parent]
        groups.setdefault(owner.name, []).append(node)

    rng = np.random.default_rng(101)
    directions = unit(rng.normal(size=(rays, 3)))
    for group in groups.values():
        shapes = [(q, q.p@node.axes.T+node.pos, q.n@node.axes.T)
                  for node in group for q in node.parts]
        points, faces = [], []
        for q, p, _ in shapes:
            start = len(points)
            points.extend(p.tolist())
            faces.extend(tuple(k+start for k in f) for f in q.faces)
        tree = BVHTree.FromPolygons(points, faces)
        for q, p, normals in shapes:
            reach = .36 if q.kind in (0, 1, 4) else .19
            for i, (point, n) in enumerate(zip(p, normals)):
                hemisphere = np.where((directions@n)[:, None] < 0, -directions, directions)+n*.32
                start = Vector(point+.008*n)
                hits = 0.
                for direction in hemisphere:
                    hit = tree.ray_cast(start, Vector(direction), reach)
                    if hit[0] is not None:
                        hits += 1.-hit[3]/reach
                q.dark[i] = max(.19, 1.-hits/rays*1.07)


def export(lion, *, output=MODEL, label="Bobbin", material="Royal plush"):
    doc = {
        "asset": {"version": "2.0", "generator": "Tumble Tails / "+label},
        "scene": 0, "scenes": [{"name": label, "nodes": []}],
        "nodes": [], "meshes": [], "accessors": [], "bufferViews": [],
        "materials": [{"name": material, "alphaMode": "OPAQUE",
                       "pbrMetallicRoughness": {"roughnessFactor": .72, "metallicFactor": .05}}],
    }
    raw = bytearray()

    def add(values, length=0, vertex=False, normalized=False, bounds=False):
        packed = np.ascontiguousarray(values)
        assert np.isfinite(packed).all()
        view = {"buffer": 0, "byteLength": packed.nbytes, "byteOffset": len(raw),
                "target": 34962 if vertex else 34963}
        raw.extend(packed.tobytes())
        raw.extend(b"\0"*(-len(raw) % 4))
        index = len(doc["bufferViews"])
        doc["bufferViews"].append(view)
        attr = {"bufferView": index, "componentType": 5123 if values.dtype.kind == "u" else 5126,
                "type": "VEC"+str(length) if length else "SCALAR", "count": len(packed)}
        if normalized:
            attr["normalized"] = True
        if bounds:
            attr.update(min=packed.min(0).tolist(), max=packed.max(0).tolist())
        doc["accessors"].append(attr)
        return index

    slots = {k: i for i, k in enumerate(lion.nodes)}
    for index, node in enumerate(lion.nodes.values()):
        p, n, color, uv, uv2, f = node.arrays()
        assert len(p) < 65535 and f.min() >= 0 and f.max() < len(p)
        attrs = {
            "POSITION": add(p.astype("<f4"), 3, True, bounds=True),
            "NORMAL": add(n.astype("<f4"), 3, True),
            "COLOR_0": add(np.rint(np.clip(color, 0., 1.)*65535).astype("<u2"), 4, True, True),
            "TEXCOORD_0": add(uv.astype("<f4"), 2, True),
            "TEXCOORD_1": add(uv2.astype("<f4"), 2, True)
        }
        indices = add(f.astype("<u2").ravel())
        primitive = {"attributes": attrs, "indices": indices, "mode": 4, "material": 0}
        doc["meshes"].append({"name": node.name, "primitives": [primitive]})
        item = {"name": node.name, "mesh": index, "translation": node.at.tolist()}
        if node.yaw:
            theta = math.radians(node.yaw)*.5
            item["rotation"] = [0., math.sin(theta), 0., math.cos(theta)]
        doc["nodes"].append(item)
        if node.parent:
            doc["nodes"][slots[node.parent]].setdefault("children", []).append(index)
        else:
            doc["scenes"][0]["nodes"].append(index)
    doc["buffers"] = [{"byteLength": len(raw)}]
    data = json.dumps(doc, separators=(",", ":"), allow_nan=False).encode("utf8")
    data += b" "*(-len(data) % 4)
    head = struct.pack("<4s4I", b"glTF", 2, 28+len(data)+len(raw), len(data), 0x4e4f534a)
    blob = head + data + struct.pack("<II", len(raw), 0x004e4942) + raw
    check(blob, lion)
    output.write_bytes(blob)
    print(label, "exported", len(blob), "bytes")


def check(blob, lion):
    """Round trip the actual buffer rather than the artist's high precision data."""
    magic, version, count, size, tag = struct.unpack_from("<4s4I", blob)
    assert magic == b"glTF" and version == 2 and len(blob) == count and tag == 0x4e4f534a
    doc = json.loads(blob[20:20+size])
    data = memoryview(blob)[28+size:]
    assert len(data) == doc["buffers"][0]["byteLength"]

    def read(index):
        acc = doc["accessors"][index]
        view = doc["bufferViews"][acc["bufferView"]]
        width = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[acc["type"]]
        array = np.frombuffer(data, "<f4" if acc["componentType"] == 5126 else "<u2",
                              acc["count"]*width, view["byteOffset"]).reshape(-1, width)
        return array/65535. if acc.get("normalized", False) else array

    visited = set()
    def visit(index, pos, basis):
        item = doc["nodes"][index]
        node = lion.nodes[item["name"]]
        assert item["name"] not in visited
        visited.add(item["name"])
        at = pos+basis@item["translation"]
        _, v, _, w = item.get("rotation", [0., 0., 0., 1.])
        c, s = 1.-2*v*v, 2.*v*w
        rot = basis@np.array([(c, 0., s), (0., 1., 0.), (-s, 0., c)])
        assert np.allclose(at, node.pos) and np.allclose(rot, node.axes)
        primitives = doc["meshes"][item["mesh"]]["primitives"]
        assert len(primitives) == 1
        p, n, color, uv, uv2, f = node.arrays()
        for key, expected in zip(("POSITION", "NORMAL", "COLOR_0", "TEXCOORD_0", "TEXCOORD_1"),
                                 (p, n, color, uv, uv2)):
            restored = read(primitives[0]["attributes"][key])
            assert np.allclose(restored, expected, atol=8.e-6), (item["name"], key)
        assert np.array_equal(read(primitives[0]["indices"]).reshape(-1, 3), f)
        for child in item.get("children", []):
            visit(child, at, rot)

    for index in doc["scenes"][0]["nodes"]:
        visit(index, np.zeros(3), np.eye(3))
    assert visited == set(lion.nodes)
