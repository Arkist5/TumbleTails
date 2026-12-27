"""Acceptance checks on the packed, single-precision scene and proposed fall poses."""
import numpy as np
from mathutils.bvhtree import BVHTree

from velvet import (CENTRE, CLEAR, LAMP, MIDDLE, NAP, PERIMETER, area, norm, radius, tipping,
                    triangle_normals, turn)
from packed import Scene


def check_lid(cut, p, f):
    """One continuous triangulated top with just the expected circular and straight edges."""
    top = f[(p[f, 1] == .0).all(1)]
    assert len(top)
    dy = triangle_normals(p, top)[:, 1]
    outline = cut.boundary()
    assert np.min(dy) > .0 and abs(.5*dy.sum()-area(outline)) < .0001
    # Weld the colour splits before testing edge ownership.
    positions, index = np.unique(p, axis=0, return_inverse=True)
    tris = index.ravel()[top]
    edges = tris[:, ((0, 1), (1, 2), (2, 0))].reshape(-1, 2)
    pair, count = np.unique(np.sort(edges, axis=1), return_counts=True, axis=0)
    rim = pair[count == 1]
    assert count.max() == 2 and len(rim) == len(outline)
    side_faces = f[(p[f, 1] == .0).sum(1) == 2]
    lip = index.ravel()[side_faces[p[side_faces, 1] == .0]].reshape(-1, 2)
    assert np.array_equal(rim, np.unique(np.sort(lip, axis=1), axis=0))
    expected = np.column_stack((outline, np.zeros(len(outline))))[:, (0, 2, 1)]
    actual = positions[rim[:, 0]]
    other = positions[rim[:, 1]]
    # Every boundary edge must land on two consecutive points of the nominal profile.
    first = np.linalg.norm(actual[:, None, :]-expected, axis=2)
    second = np.linalg.norm(other[:, None, :]-expected, axis=2)
    delta = (first.argmin(1)-second.argmin(1)) % len(outline)
    assert max(first.min(1).max(), second.min(1).max()) < .00001
    assert np.all((delta == 1) | (delta == len(outline)-1))
    # Worst deviation along the perimeter occurs on the flat between consecutive cuts.
    midpoint = (actual+other)*.5
    error = np.abs(radius(midpoint)-cut.outside)
    if cut.inside:
        angle = np.abs(np.arctan2(midpoint[:, 0], midpoint[:, 2]))
        to_side = np.abs(radius(midpoint)*np.sin(cut.half-angle))
        error = np.minimum(error, np.minimum(np.abs(radius(midpoint)-cut.inside), to_side))
    assert error.max() < .055
    return float(error.max()), float(.5*dy.sum())


def joined(p, f, ornaments):
    """Check the closed shell, then follow intersections down to the last pendant and stitch."""
    points, index = np.unique(p, axis=0, return_inverse=True)
    tris = index.ravel()[f]
    # Label each connected group with its lowest vertex number.
    label = np.arange(len(points))
    while True:
        before = label.copy()
        np.minimum.at(label, tris, np.min(before[tris], axis=1)[:, None])
        label = label[label]
        if np.array_equal(label, before):
            break
    roots = label[tris[:, 0]]
    # The lid, all four walls and the underside have a single watertight skin.
    crown, = np.unique(label[points[:, 1] == .0])
    skin = tris[roots == crown]
    edges = skin[:, ((0, 1), (1, 2), (2, 0))].reshape(-1, 2)
    forward = edges[:, 0]*len(points)+edges[:, 1]
    backward = edges[:, 1]*len(points)+edges[:, 0]
    assert np.array_equal(np.unique(forward), np.sort(backward))
    a, b, c = points[skin].transpose(1, 0, 2)
    assert np.sum(a*np.cross(b, c)) > .0
    if not ornaments:
        return
    trees, low, high = [], [], []
    for uid in np.unique(roots):
        vertices, faces = np.unique(tris[roots == uid], return_inverse=True)
        xyz = points[vertices]
        trees.append(BVHTree.FromPolygons(xyz.tolist(), faces.reshape(-1, 3).tolist(),
                                          all_triangles=True, epsilon=.0008))
        low.append(xyz.min(0))
        high.append(xyz.max(0))
    low, high = np.array(low), np.array(high)
    near = np.all(low[:, None, :] < high[None, :, :]+.002, axis=2)
    pending, seen = [0], np.zeros(len(trees), bool)
    seen[0] = True
    while pending:
        i = pending.pop()
        for j in np.flatnonzero(near[i] & near[:, i] & ~seen):
            if trees[i].overlap(trees[j]):
                seen[j] = True
                pending.append(j)
    assert seen.all(), ("detached ornament", low[~seen], high[~seen])


def falls(cut, node, p):
    """Stay clear of both neighbouring wedges and everything still standing inward."""
    local = turn(np.arctan2(node.at[0], node.at[2]))
    for angle in np.deg2rad(np.arange(.0, 112.1, .5)):
        for roll in (-.18, .0, .18):
            spin, offset = tipping(node.at, angle, roll)
            x, _, z = ((p@spin.T+node.at+offset)@local).T
            margin = z*np.sin(cut.half)-np.abs(x)*np.cos(cut.half)
            assert np.min(margin) > CLEAR-.00001
            assert np.hypot(x, z).min() > cut.start-.00001


def verify(path):
    scene = Scene(path)
    doc = scene.doc
    assert len(doc["materials"]) == 1 and doc["materials"][0]["alphaMode"] == "OPAQUE"
    assert len(doc["nodes"]) == len(doc["meshes"]) == 25
    assert sorted(doc["scenes"][0]["nodes"]) == list(range(25))
    assert not any(set(item) & {"matrix", "scale", "rotation", "children"} for item in doc["nodes"])
    box = scene.model()
    assert len(box.nodes) == 25
    vertices, triangles, deck, worst = 0, 0, .0, .0
    for cut in (CENTRE, MIDDLE, PERIMETER):
        for i in range(cut.count):
            node = box.nodes[cut.id(i)]
            assert np.allclose(node.at, cut.pivot(i))
            p, n, c, uv, aux, f = node.arrays()
            assert all(np.isfinite(data).all() for data in (p, n, c, uv, aux))
            p, f = p.astype(float), f.astype(int)
            assert np.allclose(np.linalg.norm(n, axis=1), 1.)
            assert np.max(p[:, 1]) == .0
            assert len(p) < 65535 and f.min() >= 0 and f.max() < len(p)
            assert np.all(np.abs(uv[:, 1]-np.rint(uv[:, 1])) < .0001)
            kind = uv[:, 1].astype(int)
            assert kind.min() >= 0 and kind.max() == LAMP
            assert np.allclose(uv[:, 0], NAP[kind])
            assert np.all(np.ptp(kind[f], axis=1) == 0)
            assert np.all(c[kind == LAMP, 3] == 1.)
            assert np.all((aux[:, 0] >= 0.) & (aux[:, 0] <= 1.))
            assert np.max(np.ptp(aux[f, 1], axis=1)) < .5
            # Check winding under an extra 16-bit per-axis position quantisation too.
            bounds = np.ptp(p, axis=0)
            q = np.rint((p-p.min(0))/bounds*65535.)*bounds/65535.
            for points in (p, q):
                normal = norm(triangle_normals(points, f))
                assert np.all((normal*n[f].mean(1)).sum(1) > .0)
            canonical = (p+node.at)@turn(i*2*cut.half)
            assert cut.distance(canonical).min() > -.00001
            error, footprint = check_lid(cut, canonical, f)
            worst = max(worst, error)
            deck += footprint
            unique = i == 0 or (cut == PERIMETER and i == 1)
            joined(p, f, unique)
            if cut.inside and unique:
                falls(cut, node, p)
            vertices += len(p)
            triangles += len(f)
    assert triangles <= 300000
    print(f"Packed rig verified. 25 roots, {vertices} vertices, {triangles} triangles, "
          f"{deck:.3f} m2 flat top, {worst*1000:.2f} mm maximum seam deviation.", flush=True)
