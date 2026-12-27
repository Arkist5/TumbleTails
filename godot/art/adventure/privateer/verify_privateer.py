"""Mechanical sweep on the actual exported meshes. Run after building the two kits.
blender -b --factory-startup -t 2 -P godot/art/adventure/privateer/verify_privateer.py
"""
from dataclasses import dataclass
from pathlib import Path
import sys

import bpy
from mathutils.bvhtree import BVHTree

sys.path.insert(0, str(Path(__file__).resolve().parent))
from build_privateer import *  # noqa: F403
from islander import GROUPS, layout  # noqa: E402

FILE = Path(ARGS.get("source", OUT)).resolve()
FRAME = to_blender(I).T


@dataclass
class Part:
    v: np.ndarray
    f: np.ndarray

    def place(self, offset=ZERO, basis=I):
        return Part(self.v @ basis.T + offset, self.f)

    def tree(self):
        return BVHTree.FromPolygons(self.v.tolist(), self.f.tolist(), all_triangles=True)


def load(file, names, private=False):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(file))
    parts = {}
    for obj in bpy.context.scene.objects:
        k, mesh = obj.name, obj.data
        if k not in names:
            continue
        assert k == mesh.name and obj.parent is None and obj.type == "MESH"
        assert obj.rotation_euler.to_quaternion().angle < 1.e-5
        if private:
            assert np.allclose(np.array(obj.location) @ FRAME, PIVOTS.get(k, ZERO), atol=.000001)
            assert all(m.name in SURFACES for m in mesh.materials)
            assert (k == "enemy_sails") == bool(mesh.uv_layers)
        v = np.empty(3 * len(mesh.vertices), np.float32)
        f = np.empty(3 * len(mesh.loop_triangles), np.int32)
        mesh.vertices.foreach_get("co", v)
        mesh.loop_triangles.foreach_get("vertices", f)
        parts[k] = Part(v.reshape(-1, 3) @ FRAME, f.reshape(-1, 3))
    if file == OUT:
        assert set(parts) == set(names)
        station = {k: bpy.data.objects[k].data for k in parts}
        assert all(len(station[k].materials) == 1 for k in RIVAL)
        for k, paint in (("cannon_barrel", POWDER), ("pump_plunger", BEACON), ("enemy_lights", EMBER)):
            assert paint in station[k].materials
        assert np.isclose(np.linalg.norm(parts["cannonball"].v, axis=1).max(), .38)
        assert np.isclose(parts["cannon_barrel"].v[:, 2].max(), MUZZLE[2])
        assert all(len(mesh.color_attributes) == 1 for mesh in station.values())
        assert all(len(parts[k].f) > 0 for k in names)
    print(file.name, len(parts), "parts", sum(len(p.f) for p in parts.values()), "triangles")
    return parts


def contact(base, tree, moving):
    hits = tree.overlap(moving.tree())
    if not hits:
        return np.zeros((0, 3))
    return base.v[base.f[np.unique([i for i, _ in hits])]].reshape(-1, 3)


def machinery(parts):
    wheel, body = parts["pump_wheel"], parts["pump"].tree()
    grip = stroke = traverse = .0
    for spin in angles(32):
        p = wheel.place(HAND, turn(roll=spin))
        r = np.linalg.norm(p.v[:, [0, 2]], axis=1).max()
        assert r < .566
        q = contact(parts["pump"], body, p)
        if len(q):
            grip = max(grip, np.linalg.norm((q - HAND)[:, :2], axis=1).max())
        p = parts["pump_plunger"].place(ROD + Y * LIFT * (1. + np.cos(spin)) * .5)
        q = contact(parts["pump"], body, p)
        if len(q):
            stroke = max(stroke, np.linalg.norm((q - ROD)[:, [0, 2]], axis=1).max())
    bracket = parts["cannon_carriage"].tree()
    for pitch in np.linspace(.0, 32., 9):
        for back in np.linspace(.0, RANGE, 4):
            rot = turn(pitch=radians(-pitch))
            p = parts["cannon_barrel"].place(AXLE - rot @ Z * back, rot)
            q = contact(parts["cannon_carriage"], bracket, p)
            if len(q):
                r = np.linalg.norm((q - AXLE)[:, 1:], axis=1).max()
                traverse = max(traverse, r)
    assert grip < .084 and stroke == 0. and traverse < .154
    print("Moving pieces touch only at the crank bearing and the axle.")


def clearance(parts):
    blockers = GROUPS["rails"] + GROUPS["rigging"] + GROUPS["feet"]
    reference = load(BAY / "islander.glb", blockers)
    trees = {k: part.tree() for k, part in reference.items()}
    collisions = {}
    checks = 0

    def test(label, part, where):
        nonlocal checks
        checks += 1
        tree = part.tree()
        for k, fixed in trees.items():
            hits = fixed.overlap(tree)
            if hits:
                points = part.v[part.f[[j for _, j in hits]]].mean(1)
                collisions.setdefault((label, k), []).append((where, points))

    for root in layout()["cannons"]:
        face = .0 if root[2] > 0 else pi
        for yaw in (-42., -25., .0, 25., 42.):
            cradle = turn(yaw=face + radians(yaw))
            test("carriage", parts["cannon_carriage"].place(root, cradle), (root, yaw))
            for pitch in (.0, 16., 32.):
                aim = cradle @ turn(pitch=-radians(pitch))
                for back in (.0, RANGE):
                    pivot = root + cradle @ AXLE - aim @ Z * back
                    test("barrel", parts["cannon_barrel"].place(pivot, aim), (root, yaw, pitch, back))
    for root in layout()["repairs"]:
        face = turn(.0 if root[2] > 0 else pi)
        test("body", parts["pump"].place(root, face), root)
        for a in angles(4):
            test("wheel", parts["pump_wheel"].place(root + face @ HAND, face @ turn(roll=a)), root)
        for h in (.0, LIFT):
            test("plunger", parts["pump_plunger"].place(root + face @ (ROD + Y * h), face), root)
    for key, records in collisions.items():
        hit = np.vstack([p for _, p in records])
        print(key, len(records), "contacts", records[0][0], hit.min(0), hit.max(0))
    assert not collisions
    print(f"{checks} station configurations clear the masts, rails and rigging.")


def broadside(parts):
    """The animated canvas must remain on the far side of the stays and shrouds."""
    key = "enemy_sails"
    cloth = parts[key]
    hull = parts["enemy"].tree()
    m = bpy.data.objects[key].data
    xy = np.empty((len(m.loops), 2), np.float32)
    m.uv_layers[0].data.foreach_get("uv", xy.ravel())
    i = np.empty(len(m.loops), np.int32)
    m.loops.foreach_get("vertex_index", i)
    uv = np.empty((len(cloth.v), 2), np.float32)
    uv[i] = xy
    uv[:, 1] = 1. - uv[:, 1]
    assert np.all(np.isfinite(uv)) and uv.min() >= .0 and uv.max() <= 1.
    assert uv[:, 0].max() > .87 and uv[:, 0].min() == .0
    weights = np.mean(uv[cloth.f, 0], axis=1)
    touched = {}
    for phase in angles(int(ARGS.get("frames", 12))):
        moving = Part(cloth.v.copy(), cloth.f)
        moving.v[:, 0] += .265 * uv[:, 0] * np.sin(phase + tau * uv[:, 1])
        touched.update((i, j) for j, i in hull.overlap(moving.tree()))
    hits = np.array(sorted(touched))
    free = hits[weights[hits] > .245]
    assert not len(free), f"Free canvas touched the rig at {cloth.v[cloth.f[free[0]]].mean(0)}"
    print("Rival canvas clears the hull and rigging outside the attachment zones.")


if __name__ == "__main__":
    parts = load(FILE, NAMES, private=True)
    if set(RIVAL) <= parts.keys():
        broadside(parts)
    if set(GUN + PUMP) <= parts.keys():
        machinery(parts)
        clearance(parts)
