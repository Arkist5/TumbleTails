"""Read the game's uncompressed GLBs for the CPU studio. The rest transforms are preserved."""
import json
import struct
from types import SimpleNamespace

import numpy as np

from velvet import GODOT, THRONE, FELT, ENAMEL, blend, rgb, smooth


class Scene:
    def __init__(self, path):
        self.data = path.read_bytes()
        magic, version, size, length = struct.unpack_from("<4sIII", self.data)
        assert magic == b"glTF" and version == 2 and size == len(self.data)
        self.doc = json.loads(self.data[20:20+length])
        self.start = length+28

    def read(self, index):
        a = self.doc["accessors"][index]
        view = self.doc["bufferViews"][a["bufferView"]]
        component = np.dtype({5121: "u1", 5123: "<u2", 5125: "<u4", 5126: "<f4"}[a["componentType"]])
        width = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[a["type"]]
        offset = self.start+view.get("byteOffset", 0)+a.get("byteOffset", 0)
        stride = view.get("byteStride", width*component.itemsize)
        raw = np.ndarray((a["count"], width), component, self.data, offset, (stride, component.itemsize))
        return raw/np.iinfo(component).max if a.get("normalized") else raw

    def model(self):
        nodes = {}
        contents = self.doc["nodes"]
        parents = {i: n["name"] for n in contents for i in n.get("children", [])}
        for i, node in enumerate(contents):
            name = node["name"]
            surf, = self.doc["meshes"][node["mesh"]]["primitives"]
            data = [self.read(surf["attributes"][key]) for key in
                    ("POSITION", "NORMAL", "COLOR_0", "TEXCOORD_0", "TEXCOORD_1")]
            data.append(self.read(surf["indices"]).reshape(-1, 3))
            at = np.array(node["translation"])
            yaw = 0.
            if "rotation" in node:
                _, y, _, w = node["rotation"]
                yaw = np.rad2deg(2*np.arctan2(y, w))
            nodes[name] = SimpleNamespace(name=name, at=at, parent=parents.get(i), yaw=yaw,
                                          arrays=lambda data=data: [x.copy() for x in data])
        return SimpleNamespace(nodes=nodes)


def king(action):
    from studio import model
    royal = Scene(THRONE/"bobbin.glb").model()
    for name, p, n, c, uv, uv2, f in model(royal, action):
        # A slight bulk approximates the game shells on the actual posed surface.
        yield name, p+n*uv[:, :1]*.52, n, c, uv, uv2, f


# Approximate the roster shader's masks on actual unposed player meshes. The local UVs
# carry distances to the three markings as well as the iris coordinates.
COATS = {
    "biscuit": ("f49a38", "a34925", "fffaec", "f7a08c", "f0603f", "8a4a1c"),
    "maple": ("ef6330", "683244", "fffaec", "ffb7a0", "ff5a4a", "c98a12"),
    "mochi": ("cf9df4", "f99daa", "fff3f4", "f99daa", "ff6f9a", "a33a86"),
    "sprout": ("47c9a5", "155969", "f2ffe9", "ffb59a", "ff9a6a", "c07a16"),
}


def player(actor):
    model = Scene(GODOT/"animals"/"models"/(actor+".glb"))
    base, dark, light, third, blush, iris = [rgb(dye) for dye in COATS[actor]]
    for mesh in model.doc["meshes"]:
        name = mesh["name"]
        if name == "pile":
            continue
        surface, = mesh["primitives"]
        def data(attribute):
            return model.read(surface["attributes"][attribute])
        p, n = data("POSITION"), data("NORMAL")
        c = data("COLOR_0")[:, :3]
        kind = FELT
        if name == "coat":
            edge = np.column_stack((data("TEXCOORD_2"), data("TEXCOORD_3")[:, 0]))
            t = smooth((edge+.004)/.008)
            tone = blend(base, dark, t[:, 1])
            tone = blend(tone, light, t[:, 0])
            tone = blend(tone, third, t[:, 2])
            c = blend(tone, blush, .63*c[:, 0]*(1.-t[:, 1]))
            p = p+n*.016
        if name == "eyes":
            uv = data("TEXCOORD_0")
            r = np.linalg.norm(uv*(1., .94), axis=1)
            c = blend(rgb("211823"), iris, smooth((r-.44)/.18))
            c = blend(c, rgb("fff6ec"), smooth((r-.763)/.117))
            glint = np.linalg.norm((uv+(.267, -.377))*(1., .86), axis=1)
            c = blend(c, np.ones(3), 1.-smooth((glint-.17)/.12))
            kind = ENAMEL
        if name == "mouth":
            c = np.broadcast_to(rgb("532537"), p.shape)
        count = len(p)
        yield (name, p, n, np.column_stack((c, np.ones(count))),
               np.tile([.0, kind], (count, 1)), np.tile([1., .0], (count, 1)),
               model.read(surface["indices"]).reshape(-1, 3))
