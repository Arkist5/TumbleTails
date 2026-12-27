"""Offline mechanical checks for the Bobbin mesh and the poses in studio.py."""
from itertools import combinations

import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

from loom import turn, v3
from studio import model, stage


def bvh(p, faces):
    return BVHTree.FromPolygons(p.tolist(), faces.tolist(), all_triangles=True)


def check_attachment(parts, action):
    """A folded body must still meet its feet, and a raised glove must meet its sleeve."""
    trees = {name: (p.min(0), p.max(0), bvh(p, f)) for name, p, _, _, _, _, f in parts}
    touching = {name: name for name in trees}
    for a, b in combinations(trees, 2):
        if touching[a] == touching[b]:
            continue
        low, high, first = trees[a]
        lo, hi, second = trees[b]
        if np.all(lo <= high) and np.all(low <= hi) and first.overlap(second):
            joint = touching[b]
            for k, label in touching.items():
                if label == joint:
                    touching[k] = touching[a]
    detached = [k for k, v in touching.items() if v != touching["body"]]
    assert not detached, (action, detached)
    if action == "bow":
        for name in ("paw_L", "paw_R", "foot_L", "foot_R"):
            assert abs(trees[name][0][1]) < .07, (name, trees[name][0][1])
        assert trees["petal_0"][0][1] < 0. < trees["petal_0"][1][1]
        assert trees["gem"][0][1] > .28 and trees["gem"][1][1] < 1.65


def check_sight(parts, center):
    """Measure how much of the exposed heart survives the lion's own silhouette."""
    points, faces = [], []
    for name, p, n, _, uv, _, f in parts:
        if name == "gem":
            stone = bvh(p, f)
        else:
            faces.extend((f+len(points)).tolist())
            points.extend((p+n*uv[:, :1]*.80).tolist())
    world = BVHTree.FromPolygons(points, faces, all_triangles=True)
    for tilt in (6, 22, 38):
        visible = []
        for pan in range(-60, 61, 15):
            basis = turn(y=pan)@turn(x=-tilt)
            along = Vector(-basis[:, 2])
            hits = []
            for u in np.linspace(-.77, .77, 19):
                for v in np.linspace(-.77, .77, 19):
                    start = Vector(center+basis@v3(u, v, 20.))
                    point, _, _, dist = stone.ray_cast(start, along, 24.)
                    if point is not None:
                        hits.append(world.ray_cast(start, along, dist)[0] is None)
            assert hits
            visible.append(np.mean(hits))
        print(f"Heart, {tilt} degrees up, +/-60 degrees around, minimum visible {min(visible):.1%}")
        assert min(visible) > .88


def check_petals(lion):
    """The six hinges must clear both the lion and each other throughout the opening."""
    leaves, obstacles = {}, {}
    for name, n in lion.nodes.items():
        if name.startswith("petal_"):
            p, *_, faces = n.arrays()
            leaves[name] = p, faces, n
        elif name in ("head", "mane", "quiff", "gem", "ear_L", "ear_R"):
            p, *_, faces = n.arrays()
            obstacles[name] = bvh(p@n.axes.T+n.pos, faces)
    assert len(leaves) == 6
    for degrees in (*range(0, 97, 6), 77, 98):
        other = obstacles.copy()
        for name, (p, f, n) in leaves.items():
            leaf = bvh(p@(n.axes@turn(x=degrees)).T+n.pos, f)
            for key, tree in other.items():
                assert not leaf.overlap(tree), (name, key, degrees)
            other[name] = leaf


def verify(lion):
    for node in lion.nodes.values():
        _, n, color, uv, _, f = node.arrays()
        assert np.allclose(np.linalg.norm(n, axis=1), 1., atol=1.e-4)
        assert np.isfinite(color).all() and color.min() >= 0. and color.max() <= 1.00001
        assert 0. <= uv[:, 0].min() and uv[:, 0].max() <= .085
        assert np.all(np.isin(uv[:, 1], np.arange(6)))
        assert np.all(np.ptp(uv[f, 1], axis=1) == 0.)
    check_petals(lion)
    for action in ("idle", "regal", "blink", "glare", "laugh", "slam", "open", "bow"):
        parts = list(model(lion, action))
        check_attachment(parts, action)
        if action == "bow":
            check_sight(parts, stage(lion, action)["gem"][0])
    print("Bobbin checks passed for all eight poses.")
