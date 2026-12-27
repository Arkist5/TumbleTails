"""The feast at the finish. Reuse the patisserie's little sculpture studio.
blender -b --factory-startup -t 2 -P godot/art/adventure/party/build_party.py
Optional -- proof=qa/christmas24/party.png select=express,present,flame angle=-22
"""
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path[:0] = [str(HERE), str(HERE.parent / "bakery")]
import build_bakery as studio  # noqa: E402

studio.OUT = HERE.parents[2] / "adventure/chart/supper.glb"
studio.NAMES = {name: ("party", (None, None, None)) for name in (
    "banquet", "bench", "taper", "flame", "present", "ribbon", "slinky", "hat", "balloon", "star",
    "express", "trolley", "gold_express", "gold_trolley", "wheel", "sundae", "gift")}
if __name__ == "__main__":
    if "bpy" in sys.modules:
        import bpy
        studio.bpy = bpy
        studio.build()
    else:
        names = sys.argv[1:] or studio.NAMES
        print("Triangle total", sum(len(studio.sculpt(name)[1]) for name in names))
