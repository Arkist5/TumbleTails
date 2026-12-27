"""Authoritative rest coordinates for the Islander. Godot metres, +X towards the prow.
Run with Python to regenerate just the game layout, without opening Blender.
"""
from pathlib import Path
import json
import numpy as np

BAY = Path(__file__).resolve().parents[3] / "adventure/bay"
DECK = np.array([
    [-15.25, 3.45, 1.], [-14., 4.69, 1.], [-11., 5.31, 1.], [-8., 5.69, .0],
    [-4., 5.76, .0], [4., 5.76, .0], [8., 5.52, .0], [10.7, 4.79, .85],
    [12.4, 3.93, .85], [13.8, 2.39, .85], [14.55, .78, .85],
])
STERN = DECK[0, 0]
BOW = DECK[-1, 0]
WATERLINE = -3.25
KEEL = -5.9
MASTS = ((-4.9, .52), (5.4, .46))
HELM = (-12.55, 1., .0)
HELM_HALF = (.61, 1.22)
GUNS = (-3.65, 3.65)
OPENING = 2.15
PATCHES = (-6.95, .0, 6.95)
SIDES = (-1, 1)  # port, starboard
LEVEL = 2.37  # upper mast cutaway
JOURNAL = (-12.764, 2.238, .0)
TILLER = (-15.095, -2.38, .0)
LIGHTS = {
    "lantern_aft_port": (-15.499, 3.233, -3.489),
    "lantern_aft_starboard": (-15.499, 3.233, 3.489),
    "lantern_fore_port": (12.609, 2.657, -4.277),
    "lantern_fore_starboard": (12.609, 2.657, 4.277),
}
PIVOTS = {"wheel": JOURNAL, "rudder": TILLER, **LIGHTS}
GROUPS = {
    "fixed": ["hull", "deck", "rudder"],
    "rails": ["port", "starboard"],
    "stern": ["helm", "wheel", "lantern_aft_port", "lantern_aft_starboard"],
    "bow": ["figurehead", "lantern_fore_port", "lantern_fore_starboard"],
    "feet": ["main_foot", "fore_foot"],
    "upper": ["main_mast", "fore_mast"],
    "rigging": ["port_lines", "starboard_lines", "stays"],
    "sails": ["mainsail", "foresail", "jib"],
    "flags": ["pennants"],
}
NAMES = tuple(name for group in GROUPS.values() for name in group)


def width(x):
    return np.interp(x, DECK[:, 0], DECK[:, 1])


def height(x):
    return np.interp(x, DECK[:, 0], DECK[:, 2])


def layout():
    return {
        "deck": DECK.tolist(), "waterline": WATERLINE, "keel": KEEL,
        "masts": [{"at": [x, .0, .0], "radius": r} for x, r in MASTS],
        "helm": {"at": HELM, "half": HELM_HALF},
        "cannons": [[x, .0, s * 4.5] for s in SIDES for x in GUNS], "opening": OPENING,
        "repairs": [[x, .0, round(s * (width(x) - .83), 6)] for s in SIDES for x in PATCHES],
        "pivots": PIVOTS, "groups": GROUPS,
    }


def save_layout():
    BAY.mkdir(exist_ok=True, parents=True)
    lines = json.dumps(layout(), indent=2, ensure_ascii=False)
    # Keep coordinates on a single line, including all deck stations and pivot positions.
    import re
    lines = re.sub(r"\[\s*[-0-9.]+(?:,\s*[-0-9.]+)+\s*\]",
                   lambda match: json.dumps(json.loads(match.group())), lines)
    (BAY / "islander.json").write_text(lines + "\n", encoding="utf-8", newline="\n")


if __name__ == "__main__":
    save_layout()
