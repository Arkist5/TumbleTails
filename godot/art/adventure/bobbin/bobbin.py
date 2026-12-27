"""Build the throne-room lion offline with Blender. See NOTES.md for pivot and cloth information.

blender -b --factory-startup -t 2 -P godot/art/adventure/bobbin/bobbin.py -- export
blender -b --factory-startup -t 2 -P godot/art/adventure/bobbin/bobbin.py -- proof=qa/king.png
"""
from pathlib import Path
import sys
sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))

from loom import Lion  # noqa: E402
from limbs import tailor_body  # noqa: E402
from monarch import make_face  # noqa: E402
from ringlets import coiffure  # noqa: E402
from heart_crown import coronation  # noqa: E402
from robes import dress  # noqa: E402
from package import export, shade  # noqa: E402
from studio import preview, report  # noqa: E402


def make():
    lion = Lion()
    tailor_body(lion)
    make_face(lion)
    coiffure(lion)
    coronation(lion)
    dress(lion)
    return lion


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else []
    options = {arg.partition("=")[0]: arg.partition("=")[2] for arg in args}
    king = make()
    table, issues = king.check("details" in options)
    if "measure" in options:
        report(king, options["measure"] or "bow", "details" in options)
    if "export" in options or "verify" in options:
        assert not issues
        assert len(table) <= 60 and sum(table.values()) <= 220000
        from verify import verify
        verify(king)
    if "export" in options:
        shade(king)
        export(king)
    elif "shade" in options:
        shade(king, int(options["shade"] or 6))
    if "proof" in options:
        preview(king, options)
