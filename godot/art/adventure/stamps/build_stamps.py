"""Original workshop presses and crane. See NOTES.md. Coordinates are in Godot metres."""
from pathlib import Path
import sys

import numpy as np

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
from bench import ENAMEL, GLASS  # noqa: E402
from works import ambient, clean, make_object, stock, tree_of, vertex_normals  # noqa: E402
from drums import socket_lights  # noqa: E402
from ram import ram  # noqa: E402
from boar import boar  # noqa: E402
from owl import owl  # noqa: E402
from hydraulics import press_rod, press_slide, press_mount  # noqa: E402
from bell import claw, claw_cable  # noqa: E402
from talon import claw_talon  # noqa: E402
from hoist import carriage, winch  # noqa: E402
from studio_press import assembly, render  # noqa: E402
from checks import check_cast, check_file, validate  # noqa: E402

OUT = HERE.parents[2]/"adventure"/"factory"/"stamps.glb"


def collect(wanted=None):
    models = {}
    for factory in (ram, boar, owl):
        if not wanted or "press_"+factory.__name__ in wanted:
            models.update(factory())
    if not wanted or "press_signal" in wanted:
        models["press_signal"] = socket_lights()
    for factory in (press_rod, press_slide, press_mount, claw, claw_talon, claw_cable, carriage, winch):
        if not wanted or factory.__name__ in wanted:
            models[factory.__name__] = factory()
    return {k: clean(m) for k, m in models.items() if not wanted or k in wanted}


def materials():
    surface = stock()
    surface.extend([surface[ENAMEL].copy(), surface[ENAMEL].copy()])
    for m, (name, rough, metal) in zip(surface, (
            ("Buffer & stitched leather", .683, .016), ("Baked enamel", .338, .107),
            ("Aged brass & steel", .306, .588), ("Glass optics", .168, .056),
            ("Attention lantern", .237, .121))):
        m.name = name
        shader = m.node_tree.nodes["Principled BSDF"]
        shader.inputs["Roughness"].default_value = rough
        shader.inputs["Metallic"].default_value = metal
    return surface


def dimensions(objects):
    total = draws = 0
    for name, model in objects.items():
        p, f, c, uv = model.arrays()
        finish = uv[:, 1]
        assert np.all(np.isfinite(c)) and np.all(np.isfinite(p))
        assert np.all(finish[f] == finish[f[:, :1]])
        assert .0 <= c.min() and c.max() <= 1.00001
        count = len(np.unique(finish))
        total += len(f)
        draws += count
        print(f"{name:15} {len(f):6} tris {count} surfaces {p.min(0).round(3)} to {p.max(0).round(3)}")
    print(f"{total:,} triangles in {len(objects)} meshes, {draws} surfaces.", flush=True)


def bake(objects, rays):
    finishes = materials()
    result = {}
    for name, model in objects.items():
        if rays:
            p, f, c, uv = model.arrays()
            ao = ambient(p, vertex_normals(p, f), tree_of([model]), rays=rays, reach=.363)
            darkness = (1.-ao)*np.where(uv[:, 1] >= GLASS, .193, .495)
            model.c[0] *= 1.-darkness[:, None]*(.91, .99, 1.)
        result[name] = make_object(name, model, finishes, 0)
    return result


def main():
    args = sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else []
    opts = {s.partition("=")[0]: s.partition("=")[2] for s in args}
    samples = [s.partition("@") for s in opts.get("views", "ram@0").split(",")]
    samples = [(name, float(a or 0.)) for name, _, a in samples]
    preview = "proof" in opts
    export = "export" in opts
    assert not (preview and ({"verify", "export", "cast"} & opts.keys()))
    load = preview and opts.get("source") == "glb"
    if not load:
        wanted = {tag for label, _ in samples for tag, *_ in assembly(label)} if preview else None
        source = collect(wanted)
        dimensions(source)
        if export or "verify" in opts:
            validate(source)
        if "cast" in opts:
            check_cast(source, HERE.parents[2]/"animals"/"models")
        if not (preview or export):
            return
    import bpy
    bpy.ops.wm.read_factory_settings(use_empty=True)
    if load:
        bpy.ops.import_scene.gltf(filepath=str(OUT))
        made = {obj.name: obj for obj in bpy.context.scene.objects if obj.type == "MESH"}
    else:
        made = bake(source, 14 if export else int(opts.get("rays", 5)))
    if preview:
        render(made, samples, opts)
    if export:
        OUT.parent.mkdir(exist_ok=True, parents=True)
        bpy.ops.export_scene.gltf(filepath=str(OUT), export_format="GLB", export_yup=True,
                                  export_materials="EXPORT", export_animations=False,
                                  export_cameras=False, export_lights=False, export_texcoords=False,
                                  export_tangents=False, export_apply=False, export_extras=False,
                                  export_vertex_color="ACTIVE", export_all_vertex_colors=False)
        check_file(source, OUT)


if __name__ == "__main__":
    main()
