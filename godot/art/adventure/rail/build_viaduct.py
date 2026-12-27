"""One repeat of the iced viaduct in Midnight Express.

blender -b -t 2 --factory-startup -P godot/art/adventure/rail/build_viaduct.py
"""
import sys
from pathlib import Path

import numpy as np

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
from works import (  # noqa: E402
    GODOT, IRON, STEEL, COCOA, SATIN, CHESTNUT, PALE, TWINS, Rail,
    clean, finish, materials, rgb, turn,
)


OUT = GODOT / "adventure/express/viaduct.glb"
FOOT, BED, TOP = -14.73, -6.07, -5.15
SNOW, FROST, SHADE = map(rgb, ("d3ebff", "aec5eb", "6675a4"))
GRAY, SLATE, INK, STONE = map(rgb, ("8485a6", "5d5b80", "353956", "8b85aa"))


def beam(b, p, size, tone):
    b.box(p, size, tone, .067, SATIN, steps=1)


def stonework(g):
    """The bridge meets itself at the top of each arch. No duplicate piers."""
    beam(g, (0, -24.32, 0), (3.53, 19.52, 7.34), SLATE)
    beam(g, (0, -15.27, 0), (4.26, 1.21, 8.05), GRAY)
    beam(g, (0, -14.90, 0), (4.56, .34, 8.46), SHADE)
    beam(g, (0, -14.67, 0), (4.63, .16, 8.56), FROST)
    beam(g, (0, -10.52, 0), (3.75, 8.52, 7.74), SLATE)
    for s in TWINS:
        beam(g, (0, -23.83, s*3.79), (2.83, 16.97, .63), GRAY)
        beam(g, (0, -23.83, s*4.09), (1.84, 14.15, .12), SLATE)
        # Diamond cornerstone set above a framed recess.
        beam(g, (0, -10.32, s*4.11), (2.3, 6.57, .9), GRAY)
        beam(g, (0, -10.47, s*4.52), (1.8, 4.94, .21), INK)
        beam(g, (0, -10.47, s*4.61), (1.40, 4.54, .14), SLATE)
        g.box((0, -9.28, s*4.74), (1.01, 1.01, .25), STONE,
              .044, SATIN, turn(roll=np.pi/4), 1)
        g.stud((0, -9.28, s*4.87), .28, PALE, SATIN, turn(np.pi) if s < 0 else np.eye(3))

        # Deep tunnel soffit, with stone voussoirs on both faces.
        arc = np.linspace(0.0, np.pi/2, 10)
        x = (9 - np.cos(arc)*7.17) * s
        y = FOOT + np.sin(arc)*7.17
        faces = [(xx, yy, -3.80) for xx, yy in zip(x, y)]
        back = [(xx, yy, 3.80) for xx, yy in zip(x, y)]
        if s < 0:
            g.patch([back, faces], INK)
        else:
            g.patch([faces, back], INK)
        for d in TWINS:
            edge = faces if d < 0 else back
            cap = [(xx, BED-.11, d*3.8) for xx in x]
            g.patch([edge, cap] if s*d > 0 else [cap, edge], SLATE)
            for i in range(len(arc)-1):
                inset = .0022 if i < 8 else 0
                points = [(s*(9-r*np.cos(a)), FOOT+r*np.sin(a))
                          for r, a in [(7.1, arc[i]+inset), (8.08, arc[i]+inset),
                                       (8.08, arc[i+1]-inset), (7.1, arc[i+1]-inset)]]
                centre = np.mean(points, axis=0)
                g.plaque((*centre, d*3.85), points - centre, .64, STONE if i%2 else GRAY, .06, SATIN)


def tracks(g):
    # Steel rails capped by the bright gleam of the wheel path. The
    # sleeping timbers repeat every 1.5m and sink into packed snow.
    beam(g, (0, BED - .31, 0), (18.0, .74, 8.52), IRON)
    beam(g, (0, BED - .69, 0), (18.0, .28, 8.93), INK)
    beam(g, (0, BED - .22, 0), (18.0, .43, 9.13), SHADE)
    beam(g, (0, BED + .065, 0), (18.0, .19, 8.81), FROST)
    for i in range(12):
        x = -8.25 + i*1.5
        beam(g, (x, BED+.2, 0), (.64, .30, 8.10), CHESTNUT if i%3 else COCOA)
        for d in TWINS:
            beam(g, (x, BED+.358, d*3.38), (.57, .16, .86), INK)
    for s in TWINS:
        beam(g, (0, BED+.18, s*4.38), (18, .31, .65), SNOW)
        beam(g, (0, TOP-.406, s*3.38), (18, .245, .45), IRON)
        beam(g, (0, TOP-.232, s*3.38), (18, .42, .161), STEEL)
        beam(g, (0, TOP-.123, s*3.38), (18, .246, .36), FROST)
        for i in (0, 1, 2):
            g.turned((.43-.38*i, BED-.22, s*4.54),
                     [(0, -.417-i*.31), (.069, -.26), (.16, .25), (0, .25)],
                     FROST if i == 0 else SNOW, SATIN, 6)


def main():
    g = Rail()
    stonework(g)
    tracks(g)
    model = clean(g)
    v, f, _, uv = model.arrays()
    print(f"Viaduct {len(f)} tris, {v.min(0)} to {v.max(0)}")
    assert len(f) <= 10500 and np.max(np.abs(v[:, 0])) < 9.00001
    assert abs(v[:, 1].max() - TOP) < .001
    assert np.all(uv[:, 1] == SATIN)
    if "--check" in sys.argv:
        return
    import bpy
    bpy.ops.wm.read_factory_settings(use_empty=True)
    finish("span", model, materials(), 18)
    bpy.ops.export_scene.gltf(filepath=str(OUT), export_format="GLB", export_yup=True,
                              export_materials="EXPORT", export_animations=False,
                              export_cameras=False, export_lights=False, export_texcoords=False,
                              export_tangents=False, export_apply=False, export_extras=False,
                              export_vertex_color="ACTIVE", export_all_vertex_colors=False)


if __name__ == "__main__":
    main()
