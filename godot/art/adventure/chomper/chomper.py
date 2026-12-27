"""Build a little pod's worth of trouble. See NOTES.md for the pivot and shader conventions."""
from pathlib import Path
import sys

HERE = Path(__file__).resolve().parent
OUTPUT = HERE.parents[2]/"adventure"/"bay"/"chomper.glb"
sys.dont_write_bytecode = True
sys.path[:0] = [str(HERE), str(HERE.parent/"bobbin")]

from loom import Lion as Toy, ZERO  # noqa: E402
from package import export, shade  # noqa: E402
from studio import preview  # noqa: E402
from cut import body  # noqa: E402
from embroidery import stitch  # noqa: E402
from grin import attach_jaw, upper_teeth  # noqa: E402
from pupils import sockets, watch  # noqa: E402
from sails import pelvic, steer  # noqa: E402
from swim import proof_model, report, waterline  # noqa: E402


def make():
    shark = Toy()
    skin = body()
    shark.add("body", "", ZERO, [skin]+upper_teeth()+sockets()+stitch(skin)+pelvic())
    attach_jaw(shark)
    watch(shark)
    steer(shark)
    return shark


def inspect(shark, options):
    view = options.get("focus", "whole")
    center, step = {
        "whole": ("0,.21,-.21", "5.18"),
        "face": ("0,-.02,1.24", "2.86"),
        "eyes": ("0,.38,1.384", "2.11"),
        "level": ("0,.53,.0", "5.53")
    }[view]
    spec = {"views": "idle@0,gape@-42,idle@90", "center": center, "step": step, **options}
    spec["focus"] = "all"
    preview(shark, spec, pose=waterline if view == "level" else proof_model)


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else []
    options = {arg.partition("=")[0]: arg.partition("=")[2] for arg in args}
    toy = make()
    counts, problems = toy.check("details" in options)
    if "measure" in options:
        report(toy, options["measure"] or "idle")
    if "export" in options or "verify" in options:
        assert not problems and len(counts) <= 16 and sum(counts.values()) <= 36000
        from mechanics import verify
        verify(toy)
    if "shade" in options or "export" in options:
        rays = 12 if "export" in options else int(options.get("shade") or 6)
        shade(toy, rays, independent=tuple(toy.nodes))
    if "export" in options:
        export(toy, output=OUTPUT, label="Chomper", material="Reef plush")
    if "proof" in options:
        inspect(toy, options)
