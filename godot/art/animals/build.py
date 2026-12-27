"""Builds the animals. From the repository root:
blender -b --factory-startup -P godot/art/animals/build.py -- [names, or nothing for all]"""
import os
import sys
import time

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [HERE, os.path.dirname(HERE)]
sys.dont_write_bytecode = True

import export
import species

OUT = os.path.join(HERE, "..", "..", "animals", "models")

IMPORT = """[remap]

importer="scene"
importer_version=1
type="PackedScene"

[deps]

source_file="res://animals/models/%s.glb"

[params]

meshes/ensure_tangents=false
meshes/generate_lods=true
meshes/create_shadow_meshes=true
meshes/light_baking=0
meshes/force_disable_compression=false
animation/import=false
"""

if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    names = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for name in names or species.ALL:
        start = time.time()
        animal = species.ALL[name](name)
        sizes = export.write(animal, os.path.abspath(os.path.join(OUT, name + ".glb")))
        note = os.path.join(OUT, name + ".glb.import")
        if not os.path.exists(note):
            with open(note, "w", newline="\n") as f:
                f.write(IMPORT % name)
        print("built", name, sizes, "stitches", animal.stitch_count, "%.1fs" % (time.time() - start), flush=True)
