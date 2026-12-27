"""Geometry checks for the actual hinge, lids and swimming poses. Run with chomper.py -- verify."""
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

from cut import HINGE
from grin import TONGUE_ROOT, lower_teeth, upper_teeth
from loom import turn, v3
from pupils import PUPIL
from swim import POSES, posed


def tree(p, faces):
    return BVHTree.FromPolygons(p.tolist(), faces)


def check_bite(toy):
    """Run the fangs past each other at one-degree steps, including the two-degree overshoot."""
    upper = [tree(q.p, q.faces) for q in upper_teeth()]
    lower = lower_teeth()
    head = toy.nodes["body"].parts[0]
    roof = tree(head.p, head.faces)
    lip = toy.nodes["jaw"].parts[0]
    tongue = toy.nodes["tongue"].parts[0]
    for angle in range(-2, 43):
        b = turn(x=angle).T
        teeth = [tree(HINGE+(q.p-HINGE)@b, q.faces) for q in lower]
        chin = tree(HINGE+lip.p@b, lip.faces)
        assert not any(q.overlap(roof) for q in teeth), ("lower vs roof", angle)
        assert not any(q.overlap(chin) for q in upper), ("upper vs chin", angle)
        assert not any(q.overlap(t) for q in upper for t in teeth), ("fangs", angle)
        for flick in (-15., 0., 5.):
            p = tongue.p@turn(x=flick).T+TONGUE_ROOT-HINGE
            tongue_tip = tree(HINGE+p@b, tongue.faces)
            assert tongue_tip.overlap(chin), ("loose tongue", angle, flick)
            assert not any(tongue_tip.overlap(t) for t in upper+teeth), ("tongue", angle, flick)


def eyelids(trees, shut):
    """Sample sightlines through the two curved lashes, from dead ahead through profile."""
    for tilt in (5., 32., 50.):
        for pan in (0., 32., 70.):
            basis = turn(y=pan)@turn(x=-tilt)
            ray = Vector(-basis[:, 2])
            shell = [trees[k] for k in ("body", "lid_L", "lower_L", "brow_L")]
            seen = []
            for u in np.linspace(-.235, .235, 13):
                for v in np.linspace(-.235, .235, 13):
                    p = Vector(PUPIL+basis@v3(u, v, 3.))
                    hit, _, _, length = trees["eye_L"].ray_cast(p, ray, 4.)
                    if hit is not None:
                        seen.append(all(o.ray_cast(p, ray, length)[0] is None for o in shell))
            assert seen
            visible = np.mean(seen)
            if shut:
                assert visible == 0., (tilt, pan, visible)
            else:
                assert visible > .34, (tilt, pan, visible)


def verify(toy):
    for node in toy.nodes.values():
        _, n, c, uv, _, f = node.arrays()
        assert np.allclose(np.linalg.norm(n, axis=1), 1., atol=1.e-4)
        assert c.min() >= 0. and c.max() < 1.00001
        assert 0. <= uv[:, 0].min() and uv[:, 0].max() <= .045
        assert np.all(np.isin(uv[:, 1], np.arange(6))) and np.all(np.ptp(uv[f, 1], axis=1) == 0.)
        if node.name == "body":
            assert c[:, 3].min() == 0. and c[:, 3].max() == 1.
        else:
            assert c[:, 3].max() == 0.
    check_bite(toy)
    for name, pose in POSES.items():
        parts = list(posed(toy, pose))
        trees = {tag: tree(p, f) for tag, p, _, _, _, _, f in parts}
        for node in toy.nodes.values():
            if node.parent:
                assert trees[node.name].overlap(trees[node.parent]), (name, node.name)
        for side in ("_L", "_R"):
            for part in ("lid", "lower", "brow"):
                assert not trees[part+side].overlap(trees["eye"+side]), (name, part, side)
        if name in ("blink", "idle"):
            eyelids(trees, name == "blink")
        if name == "idle":
            z = np.concatenate([p[:, 2] for _, p, *_ in parts])
            assert 4.25 < np.ptp(z) < 4.36
        if name in ("patrol", "lunge"):
            for tag, p, n, _, uv, _, _ in parts:
                high = p[:, 1]+n[:, 1]*uv[:, 0]*.60
                if name == "patrol" and tag != "dorsal":
                    assert high.max() < 0., (tag, high.max())
                if name == "lunge" and tag == "jaw":
                    assert high.min() > .025, high.min()
    print(f"Verified {len(POSES)} poses, blink coverage and 45 bite angles.")
