"""Check the exported ship, including the vertex motion data as read by the game.
python -B godot/art/adventure/frigate/verify_ship.py
Run the same script in Blender's background mode to sweep the real sails through wind.
Pass -- source=qa/study.glb to check a full study instead.
"""
import struct
import sys
import json
from itertools import combinations
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from build_ship import (ARGS, BUDGET, DUCK, FINISHES, GROUPS, LAMP, NAMES, OUT, PIVOTS,
                        SAILS, ZERO, np)
from islander import (BAY, BOW, GUNS, HELM, HELM_HALF, KEEL, LEVEL, MASTS, OPENING,
                      height, layout, width)


def load(file):
    """Read the raw glTF buffers, including their stored colour range and UV orientation."""
    data = file.read_bytes()
    magic, version, total, size, fmt = struct.unpack_from("<4sIII4s", data)
    assert magic == b"glTF" and version == 2 and total == len(data) and fmt == b"JSON"
    doc = json.loads(data[20:20 + size])
    assert not doc.get("images") and len(doc["buffers"]) == 1

    def read(index):
        a = doc["accessors"][index]
        view = doc["bufferViews"][a["bufferView"]]
        dims = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[a["type"]]
        dt = np.dtype({5126: "<f4", 5125: "<u4", 5123: "<u2", 5121: "u1"}[a["componentType"]])
        offset = 28 + size + view.get("byteOffset", 0) + a.get("byteOffset", 0)
        stride = view.get("byteStride", dims * dt.itemsize)
        b = np.ndarray((a["count"], dims), dt, data, offset, strides=(stride, dt.itemsize))
        if a.get("normalized", False):
            b = b / np.iinfo(dt).max
        assert np.isfinite(b).all()
        return b

    assert len(doc["meshes"]) == len(doc["nodes"]) == len(NAMES)
    assert set(doc["scenes"][doc["scene"]]["nodes"]) == set(range(len(NAMES)))
    assert {m["name"] for m in doc["materials"]} == set(FINISHES)
    for finish in doc["materials"]:
        name = finish["name"]
        pbr = finish["pbrMetallicRoughness"]
        assert np.allclose([pbr["roughnessFactor"], pbr["metallicFactor"]], FINISHES[name])
        assert ("emissiveFactor" in finish) == (name == LAMP)
        assert finish.get("alphaMode", "OPAQUE") == "OPAQUE"
    pieces = {}
    count = surfaces = 0
    for node in doc["nodes"]:
        name = node["name"]
        mesh = doc["meshes"][node["mesh"]]
        assert name == mesh["name"] and name in NAMES and name not in pieces
        assert not set(node).intersection(("children", "rotation", "matrix", "scale"))
        assert np.allclose(node.get("translation", ZERO), PIVOTS.get(name, ZERO), atol=.000002, rtol=0.)
        coords, tris, wind = [], [], []
        n = 0
        for part in mesh["primitives"]:
            material = doc["materials"][part["material"]]["name"]
            assert (material == DUCK) == (name in SAILS)
            attrs = {k: read(v) for k, v in part["attributes"].items()}
            v, norm, col = (attrs[k] for k in ("POSITION", "NORMAL", "COLOR_0"))
            assert len(v) == len(norm) == len(col)
            assert col.min() >= 0. and col.max() <= 1.
            if col.shape[1] == 4:
                assert col[:, 3].min() == 1.
            assert np.min(np.linalg.norm(norm, axis=1)) > .998, name
            f = read(part["indices"]).astype("i4").reshape(-1, 3)
            assert f.max() < len(v) and f.min() >= 0
            assert (name in SAILS) == ("TEXCOORD_0" in attrs)
            if name in SAILS:
                uv = attrs["TEXCOORD_0"]
                assert uv.min() >= .0 and uv.max() <= 1.
                assert uv[:, 0].min() < .001 and uv[:, 0].max() > .4
                wind.append(uv)
            coords.append(v + np.asarray(PIVOTS.get(name, ZERO)))
            tris.append(f + n)
            n += len(v)
            count += len(f)
            surfaces += 1
        v, f = np.vstack(coords), np.vstack(tris)
        area = np.linalg.norm(np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]]), axis=1)
        assert area.min() > 1.e-9, name
        assert v[:, 1].min() >= KEEL and np.abs(v[:, 0]).max() <= 16.
        assert np.abs(v[:, 2]).max() <= 7.2
        assert (np.abs(v[v[:, 1] < 5., 2]) <= 6.).all()
        pieces[name] = v, f, np.vstack(wind) if wind else None
    assert count <= BUDGET
    print(f"{total:,} bytes, {len(pieces)} independent roots, {surfaces} surfaces, {count:,} triangles")
    return pieces


def deck(pieces):
    # Mast pillars, tiller cabinet and full-turn steering ring all stay inside their blockers.
    for (x, r), name in zip(MASTS, GROUPS["feet"]):
        v = pieces[name][0]
        assert np.max(np.linalg.norm(v[:, [0, 2]] - [x, .0], axis=1)) <= r + .000001
        assert np.isclose(v[:, 1].max(), LEVEL)
    for name in ("helm", "wheel"):
        v = pieces[name][0]
        assert (np.abs(v[:, [0, 2]] - [HELM[0], HELM[2]]) < HELM_HALF).all()
    q = pieces["wheel"][0] - PIVOTS["wheel"]
    r = np.linalg.norm(q[:, 1:], axis=1)
    assert PIVOTS["wheel"][1] - r.max() > 1.107
    assert pieces["figurehead"][0][:, 0].min() > BOW
    # Project the open gun ports and the rail attachments onto the actual deck.
    for key in GROUPS["rails"] + GROUPS["rigging"]:
        v, f, _ = pieces[key]
        # A long rope can cross player height between its endpoints.
        paths = v[f]
        long = paths[np.ptp(paths[:, :, 1], axis=1) > .236]
        t = np.linspace(.0, 1., 81)[:, None, None]
        samples = np.vstack([a * t + b * (1. - t) for a, b in zip(
            np.moveaxis(long, 1, 0), np.roll(np.moveaxis(long, 1, 0), 1, 0))])
        v = np.vstack([v, samples.reshape(-1, 3)])
        low = v[v[:, 1] < height(v[:, 0]) + 1.714]
        for x in GUNS:
            assert np.min(np.abs(low[:, 0] - x)) >= OPENING * .5 - .0001, key
        if key in GROUPS["rigging"]:
            inward = width(low[:, 0]) - np.abs(low[:, 2])
            assert np.max(inward) < .28, (key, low[np.argmax(inward)])


def collisions(pieces):
    from mathutils.bvhtree import BVHTree
    from canvas import Canvas
    from spars import SETS

    def tree(key, phase):
        v, f, uv = pieces[key]
        if uv is not None:
            v = v.copy()
            wave = np.sin(phase + 2. * np.pi * uv[:, 1]) * uv[:, 0]
            if key in ("jib", "pennants"):
                v[:, 2] += .341 * wave
            else:
                v[:, 0] += .265 * wave
        return BVHTree.FromPolygons(v.tolist(), f.tolist(), all_triangles=True), v

    fixed = GROUPS["upper"] + GROUPS["rigging"]
    trees = {k: tree(k, 0.) for k in fixed}
    summary = {}
    for phase in np.linspace(.0, 2. * np.pi, int(ARGS.get("frames", 12)), endpoint=False):
        trees.update((k, tree(k, phase)) for k in SAILS)
        for a, b in combinations(SAILS + fixed, 2):
            if a not in SAILS:
                continue
            hits = trees[a][0].overlap(trees[b][0])
            if not hits:
                continue
            faces = pieces[a][1][np.unique([i for i, _ in hits])]
            coords = trees[a][1][faces].mean(1)
            summary.setdefault((a, b), []).append(coords)
    # The boltrope belongs around the spar. Sheets tie on at the rolled foot.
    # The only other contacts should be the fore stay and the halyards.
    for (a, b), coords in summary.items():
        p = np.vstack(coords)
        if ARGS.get("inspect") == a + ":" + b:
            print(np.unique(np.round(p, 2), axis=0)[:20])
        if a in ("mainsail", "foresail"):
            i = int(a == "foresail")
            if b == GROUPS["upper"][i]:
                gap = np.min([np.abs(p[:, 1] - yard.center) for yard in SETS[i]], 0)
            elif b in ("port_lines", "starboard_lines"):
                sign = 1. if b.startswith("port") else -1.
                anchors = [c.project(np.array([[sign * c.w, -c.h, .0]]))[0][0]
                           for c in map(Canvas, SETS[i])]
                gap = np.min([np.linalg.norm(p - q, axis=1) for q in anchors], 0)
            else:
                raise AssertionError((a, b, p.min(0), p.max(0)))
            assert max(gap) < .425, (a, b, max(gap))
        elif a == "jib":
            assert b == "stays", (a, b)
        else:
            assert b in ("main_mast", "fore_mast", "stays")
            assert np.max(np.abs(p[:, 2])) < .18
    print("Wind sweep passed. Cloth touches only at the spars, clews and stays.")


def steering(pieces):
    """Sweep a full turn of the wheel and the lanterns' gimbals."""
    from mathutils.bvhtree import BVHTree
    from dock import turn

    for name in ("wheel", *GROUPS["stern"][2:], *GROUPS["bow"][1:]):
        pivot = np.array(PIVOTS[name])
        v, f, _ = pieces[name]
        target = "helm" if name == "wheel" else name.split("_")[-1]
        base, faces, _ = pieces[target]
        fixed = BVHTree.FromPolygons(base.tolist(), faces.tolist(), all_triangles=True)
        if name == "wheel":
            rotations = [turn(pitch=t) for t in np.linspace(.0, 2. * np.pi, 24, endpoint=False)]
        else:
            rotations = [turn(pitch=t, roll=r) for t in (-.18, .0, .18) for r in (-.146, .0, .146)]
        peak = .0
        for rot in rotations:
            q = (v - pivot) @ rot.T
            part = BVHTree.FromPolygons((q + pivot).tolist(), f.tolist(), all_triangles=True)
            hits = fixed.overlap(part)
            if hits:
                triangles = q[f[np.unique([j for _, j in hits])]]
                if name == "wheel":
                    triangles = triangles[:, :, 1:]
                peak = max(peak, np.linalg.norm(triangles, axis=2).max())
        assert peak < (.298 if name == "wheel" else .167), (name, peak)
    print("Helm and four lanterns swing clear.")


if __name__ == "__main__":
    file = Path(ARGS.get("source", OUT)).resolve()
    if file == OUT:
        assert json.loads((BAY / "islander.json").read_text()) == json.loads(json.dumps(layout()))
    pieces = load(file)
    deck(pieces)
    if "bpy" in sys.modules:
        collisions(pieces)
        steering(pieces)
