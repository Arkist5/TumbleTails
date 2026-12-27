"""Sews the wardrobe. From the repository root:
blender -b --factory-startup -P godot/art/wardrobe/build.py -- [names, or nothing for all]
Then: godot --headless --path godot --import"""
import os
import sys
import time

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [HERE, os.path.join(HERE, "..", "animals"), os.path.dirname(HERE)]
sys.dont_write_bytecode = True

import pieces
import tailor

OUT = os.path.join(HERE, "..", "..", "animals", "wardrobe")

IMPORT = """[remap]

importer="scene"
importer_version=1
type="PackedScene"

[deps]

source_file="res://animals/wardrobe/%s.glb"

[params]

meshes/ensure_tangents=false
meshes/generate_lods=false
meshes/create_shadow_meshes=true
meshes/light_baking=0
meshes/force_disable_compression=false
animation/import=false
"""

# Stand-ins for the animal, so clothes are darker where they touch it.
HEAD = [tailor.ball((0, 0, 0), pieces.S, "ffffff"), tailor.ball((0, -0.12, 0.02), (0.45, 0.245, 0.36), "ffffff")]
FACE = [tailor.ball((0, -0.02, -0.34), (0.45, 0.33, 0.36), "ffffff")]
NECK = [tailor.ball((0, 0.33, 0), (0.44, 0.32, 0.38), "ffffff"), tailor.ball((0, -0.17, 0), (0.274, 0.235, 0.234), "ffffff"), tailor.ball((0, -0.45, 0.03), (0.33, 0.25, 0.31), "ffffff")]
BACK = [tailor.ball((0, -0.06, 0.24), (0.274, 0.26, 0.235), "ffffff")]

if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    names = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for name in names or pieces.ALL:
        start = time.time()
        nodes = pieces.ALL[name]()
        where = " ".join(nodes)
        body = NECK if "@neck" in where else (BACK if "@back" in where else (HEAD if "hat" in nodes else FACE))
        tris = tailor.write(os.path.abspath(os.path.join(OUT, name + ".glb")), {k.replace("@", "-at-"): v for k, v in nodes.items()}, body)
        note = os.path.join(OUT, name + ".glb.import")
        if not os.path.exists(note):
            with open(note, "w", newline="\n") as f:
                f.write(IMPORT % name)
        print("sewn", name, tris, "triangles %.1fs" % (time.time() - start), flush=True)
