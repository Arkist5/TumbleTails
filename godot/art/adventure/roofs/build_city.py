"""The Great Bakery Heist. Bake the city once, then render it with unshaded COLOR.rgb.
From the project root:
  python godot/art/adventure/roofs/build_city.py
  blender -b --factory-startup -t 2 -P godot/art/adventure/roofs/build_city.py
Use -- out=/absolute/path.glb for a study, optionally -- select=north,square.
Omitting -- out= always builds and checks the complete game asset.
"""
import importlib
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from brick import *  # noqa: F403

OUTPUT = Path(__file__).resolve().parents[3] / "adventure/bakery/city.glb"
OPTIONS = dict(s.split("=", 1) for s in sys.argv[sys.argv.index("--") + 1:] if "=" in s) if "--" in sys.argv else {}
SIDES_OF_TOWN = ("north", "east", "south", "west")
NAMES = ("square", *SIDES_OF_TOWN, "clouds", "wheel", "carriages", "balloon_0", "balloon_1", "balloon_2")
BREEZE = ("clouds", "wheel", "carriages", "balloon")
BUDGET = 270000


def contents(name):
    if name == "square":
        yield "promenade", "square", ()
    elif name == "clouds":
        yield "skyline", "clouds", ()
    elif name in ("wheel", "carriages"):
        yield "landmarks", "ride", (name,)
    elif name.startswith("balloon"):
        yield "skyline", "balloon", (int(name[-1]),)
    else:
        index = SIDES_OF_TOWN.index(name)
        yield "district", "street", (index,)
        yield "landmarks", "feature", (index,)
        yield "skyline", "ridge", (index,)


def construct(name):
    model.start()
    tally = []
    mounts = None
    for module, part, args in contents(name):
        begin = len(model.f)
        mounts = getattr(importlib.import_module(module), part)(*args)
        tally.append(f"{part} {sum(len(f) for f in model.f[begin:])}")
    v, f, c = np.vstack(model.v), np.vstack(model.f), np.vstack(model.c)
    tags = np.zeros(len(v), np.uint8)
    finishes = np.concatenate(model.m)
    for finish, slot in model.slots.items():
        mask = finishes == slot
        tags[f[mask].ravel()] = finish
    # Collapse the zero-radius end triangles from the lathed shapes before baking normals.
    area = np.linalg.norm(np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]]), axis=1)
    f = f[area > 1.e-8]
    which, f = np.unique(f, return_inverse=True)
    v, f, c, tags = v[which], f.reshape(-1, 3), c[which], tags[which]
    if mounts is not None:
        mounts = mounts[which]
    print(f"{name:12s} {len(f):6d} triangles  {len(v):6d} vertices  {', '.join(tally)}", flush=True)
    return v, f, c, tags, mounts


def check(name, points):
    v, f, c, _, uv = points
    assert np.isfinite(v).all() and np.isfinite(c).all()
    # Keep every surface within 16-bit indices. Recheck after narrowing to glTF floats.
    assert len(v) < 65535
    _, corners = np.unique(v.astype(np.float32), axis=0, return_inverse=True)
    triangles = np.sort(corners.ravel()[f], axis=1)
    assert (np.diff(triangles, axis=1) > 0).all() and len(np.unique(triangles, axis=0)) == len(f)
    if name == "carriages":
        from landmarks import GONDOLAS, HUB_HEIGHT, RIDE_RADIUS, SITES
        mounts = 2. * uv - 1.
        assert len(np.unique(mounts, axis=0)) == GONDOLAS
        assert np.max(np.abs(np.linalg.norm(mounts, axis=1) - 1.)) < .00001
        assert np.max(np.ptp(uv[f], axis=1)) == 0.
        # In the hub's frame every cup translates on a circle and stays upright.
        # Bound the entire revolution against its neighbours, rims and the platform.
        x, base, z, *_ = SITES[2]
        delta = (v - (x, base + HUB_HEIGHT, z)) @ toward(x, z)
        delta[:, :2] -= RIDE_RADIUS * mounts
        assert delta[:, 1].min() + HUB_HEIGHT - RIDE_RADIUS > .1665
        assert np.max(np.abs(delta[:, 2])) < 1.058
        extent = np.linalg.norm(delta[:, :2] - [.0, -.84], axis=1)
        assert extent.max() < RIDE_RADIUS * sin(pi / GONDOLAS)
    else:
        assert uv is None
    # Conservative projected distance for every triangle, including long cables.
    lo = v[f].min(1)
    hi = v[f].max(1)
    away = np.maximum(0., np.maximum(lo[:, ::2], -hi[:, ::2]) - [20.4, 9.4])
    depth = np.linalg.norm(away, axis=1)
    clear = (hi[:, 1] <= -5.0) | (away[:, 0] > 2.6) | (away[:, 1] > 2.6)
    orbit = (hi[:, 1] <= -2.4) | (depth >= 16.1)
    if not (clear & orbit).all():
        spans = np.flatnonzero(~(clear & orbit))
        raise AssertionError(f"{name} enters camera clearance at {v[f[spans[0]]]}, {len(spans)} triangles")


def check_balloons(scene):
    """Conservative triangle bounds across the full drift and bob in rooftops.gdshader."""
    # The two motion cycles use different periods. Test the entire envelope, plus 2 cm.
    travel = np.array([1.82, 1.14, 1.52])
    buildings = np.vstack([v[f] for name, (v, f, *_) in scene.items() if name in SIDES_OF_TOWN])
    lower, upper = buildings.min(1), buildings.max(1)
    for name, (v, f, *_) in scene.items():
        if not name.startswith("balloon_"):
            continue
        close = ((upper > v.min(0) - travel) & (lower < v.max(0) + travel)).all(axis=1)
        bottom = v[f].min(1) - travel
        top = v[f].max(1) + travel
        for lo, hi in zip(lower[close], upper[close]):
            assert not ((top > lo) & (bottom < hi)).all(axis=1).any(), f"{name} near roof at {lo}"


def sunlight(all_pieces):
    """Bake form, ambient occlusion, direct sun, warm reflected light and window glow.
    Midground depth haze comes from Godot. Only the very last ridge gets extra mist.
    """
    from mathutils import Vector
    from mathutils.bvhtree import BVHTree
    parts = [value for name, value in all_pieces.items() if not name.startswith(BREEZE)]
    vv, ff, offset = [], [], 0
    for v, f, *_ in parts:
        vv.append(v)
        ff.append(f + offset)
        offset += len(v)
    tree = None
    if vv:
        tree = BVHTree.FromPolygons(np.vstack(vv).tolist(), np.vstack(ff).tolist(), all_triangles=True)
    rays = int(OPTIONS.get("rays", 7))
    for name, (v, f, c, tag, uv) in all_pieces.items():
        n = vertex_normals(v, f)
        sun = np.maximum(0., n @ SUN)
        distance = np.linalg.norm(v[:, ::2], axis=1)
        shade = np.ones(len(v))
        if tree is not None and not name.startswith(BREEZE) and rays:
            selected = (tag != FAR) & (distance < 75.) & (tag != WARM) & (tag != GLASS)
            shade[selected] = ambient(v[selected], n[selected], tree, rays=rays, reach=2.24)
            source = Vector(SUN)
            for i in np.flatnonzero((sun > .02) & (distance < 82.)):
                if tree.ray_cast(Vector(v[i] + .063 * SUN + .009 * n[i]), source, 38.)[0] is not None:
                    sun[i] *= .30 if tag[i] == PAVING else .21
        fill = (.31 + .69 * shade[:, None]) * [.46, .484, .689]
        rose = np.maximum(0., n @ [.68, .17, -.67])
        light = fill + sun[:, None] * [1.253, 1.012, .74] + rose[:, None] ** 2 * [.366, .223, .19]
        view = unit(np.array([0., 4., 0.]) - v)
        half = unit(view + SUN)
        spec = np.maximum(0., np.sum(n * half, axis=1)) ** 13
        lit = c * light
        gloss = tag == SHINE
        lit[gloss] += (.38 * spec[gloss, None]) * [1., .84, .52]
        lit[tag == WARM] = c[tag == WARM]
        glass = tag == GLASS
        lit[glass] = c[glass] * (.67 + .32 * light[glass])
        lit[glass] += .35 * spec[glass, None] * [.82, .91, 1.]
        green = tag == FLOWER
        lit[green] = c[green] * (.105 + .90 * light[green])
        clouds = tag == AIR
        lit[clouds] = c[clouds] * (.67 + .36 * light[clouds])
        if name in ("wheel", "carriages"):
            lit = lit * .45 + c * .537
        # Keep the foreground readable. A touch of violet cools the lanes, the last
        # roofs dissolve into the apricot over the hills.
        low = .047 + .083 * smooth(1., 13., -v[:, 1])
        lit = mix(lit, "9484aa", low * (~clouds))
        haze = .026 * smooth(31., 65., distance) + .43 * smooth(75., 146., distance)
        lit = mix(lit, "f9c5b8", haze * np.where(clouds, .05, 1.))
        # Soft highlight roll-off keeps cloud and gilding detail in vertex colours.
        lit = np.where(lit > .78, .78 + .219 * (1. - np.exp(-np.maximum(lit - .78, 0.) / .219)), lit)
        all_pieces[name] = v, f, np.clip(lit, .0, 1.), tag, uv


def export(scene, target):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    for name, (v, f, c, _, uv) in scene.items():
        mesh = bpy.data.meshes.new(name)
        mesh.from_pydata((v * [1., 1., -1.])[:, [0, 2, 1]].tolist(), [], f.tolist())
        mesh.polygons.foreach_set("use_smooth", np.ones(len(f), bool))
        color = mesh.color_attributes.new("Morning", "FLOAT_COLOR", "POINT")
        color.data.foreach_set("color", np.column_stack([c, np.ones(len(v))]).astype(np.float32).ravel())
        mesh.color_attributes.active_color = color
        if uv is not None:
            layer = mesh.uv_layers.new(name="Mount")
            # Blender's exporter inverts V on the way to glTF.
            coords = uv[f.ravel()].astype(np.float32)
            coords[:, 1] = 1. - coords[:, 1]
            layer.data.foreach_set("uv", coords.ravel())
        mesh.update()
        assert not mesh.validate(verbose=True)
        bpy.context.collection.objects.link(bpy.data.objects.new(name, mesh))
    target.parent.mkdir(exist_ok=True, parents=True)
    bpy.ops.export_scene.gltf(filepath=str(target), export_format="GLB", export_yup=True, export_animations=False,
                              export_cameras=False, export_lights=False, export_materials="NONE",
                              export_texcoords=True, export_tangents=False, export_vertex_color="ACTIVE",
                              export_active_vertex_color_when_no_material=True,
                              export_all_vertex_colors=False, export_apply=False, export_extras=False)


def build(names):
    scene = {name: construct(name) for name in names}
    for name, piece in scene.items():
        check(name, piece)
    if set(scene) == set(NAMES):
        check_balloons(scene)
    total = sum(len(piece[1]) for piece in scene.values())
    print(f"{len(scene)} pieces, {total:,} triangles", flush=True)
    assert total <= BUDGET
    if "bpy" not in sys.modules:
        return
    target = Path(OPTIONS["out"]).resolve() if "out" in OPTIONS else OUTPUT
    if target == OUTPUT:
        assert set(scene) == set(NAMES)
    sunlight(scene)
    export(scene, target)


if __name__ == "__main__":
    if "bpy" in sys.modules:
        import bpy
        build(OPTIONS["select"].split(",") if "select" in OPTIONS else NAMES)
    else:
        build(sys.argv[1:] or NAMES)
