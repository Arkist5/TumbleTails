"""The Royal Rosette, a collapsing sewing box. See NOTES.md for the game rig."""
from pathlib import Path
import sys

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))

from velvet import Box, Piece, CENTRE, MIDDLE, PERIMETER, THRONE  # noqa: E402
from brocade import hub, middle, outer  # noqa: E402
from cabinet import base, lining  # noqa: E402
from clasps import hardware  # noqa: E402
from valance import skirt  # noqa: E402
from spindle import spindle  # noqa: E402
from package import export  # noqa: E402

OUTPUT = THRONE/"rosette.glb"


def build(rays=0, details=False):
    box = Box()
    for cut, style in ((CENTRE, 0), (MIDDLE, 0), (PERIMETER, 0), (PERIMETER, 1)):
        tile = Piece(cut)
        if cut == CENTRE:
            hub(tile)
        elif cut == MIDDLE:
            middle(tile)
        else:
            outer(tile, style == 0)
        base(tile)
        lining(tile)
        if cut == CENTRE:
            spindle(tile)
        else:
            hardware(tile, style)
            skirt(tile, style)
        step = 2 if cut == PERIMETER else 1
        box.repeat(tile, range(style, cut.count, step), rays, details)
    triangles = sum(len(section.arrays()[-1]) for section in box.nodes.values())
    print(len(box.nodes), "parts,", triangles, "triangles.", flush=True)
    return box


def main():
    parts = sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else []
    opts = {s.partition("=")[0]: s.partition("=")[2] for s in parts}
    final = "export" in opts
    loaded = opts.get("source") == "glb" or ("verify" in opts and "proof" not in opts)
    if "proof" in opts and not (loaded or final):
        output = Path(opts["proof"]).with_suffix(".glb")
    else:
        output = OUTPUT
    if final or not loaded:
        rays = 12 if final else int(opts.get("rays", 3))
        box = build(rays, "details" in opts)
        if final or "proof" in opts:
            export(box, output=output, label="Royal Rosette", material="Palace tapestry")
        del box
    if final or "verify" in opts:
        from seams import verify
        verify(output)
    if "proof" in opts:
        from tableau import preview
        preview(output, opts)


if __name__ == "__main__":
    main()
