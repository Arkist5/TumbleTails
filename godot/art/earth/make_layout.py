"""Writes levels/earth/rumble_layout.json: the hexagonal columns, their height patterns, runes, falls and props.
Run: python godot/art/earth/make_layout.py"""
import json
import math
import os

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../levels/earth/rumble_layout.json")
R = 1.85
WIDE = R * math.sqrt(3)
STEP = 1.0
SHIFT = -0.6
PODIUM = 0.6

# Rows run from the back of the mountain to the front, left to right. Numbers are giant's steps.
# The front stays low, so nothing tall stands between the camera and a fight.
# The first one is where every round begins: a bowl, whose raised rim keeps early fights on the mountain.
PATTERNS = {
    "bowl": [[2, 2, 2, 2], [3, 1, 1, 1, 3], [2, 1, 0, 0, 1, 2], [2, 1, 0, 0, 0, 1, 2], [2, 0, 0, 0, 0, 2], [1, 0, 0, 0, 1], [1, 1, 1, 1]],
    "staircase": [[2, 2, 3, 3], [1, 1, 2, 2, 3], [2, 1, 1, 2, 2, 3], [1, 0, 0, 1, 1, 2, 3], [1, 0, 0, 0, 1, 2], [1, 0, 0, 0, 1], [1, 0, 0, 1]],
    "crown": [[2, 1, 1, 2], [1, 1, 1, 1, 1], [1, 1, 2, 2, 1, 1], [2, 1, 2, 3, 2, 1, 2], [1, 0, 2, 2, 0, 1], [1, 0, 1, 0, 1], [1, 0, 0, 1]],
    "ridge": [[3, 2, 1, 2], [2, 3, 1, 1, 2], [1, 2, 3, 2, 1, 1], [1, 1, 1, 1, 2, 1, 1], [1, 0, 1, 2, 2, 1], [1, 0, 1, 2, 1], [1, 0, 1, 1]],
}
RUNES = [(0, 0), (2, -2), (0, 2), (-2, 0)]
# The rim goes a few columns at a time, then the second ring, then half of what is left.
FALLS = [
    (34.0, [(-3, 0), (3, 0), (-3, 1)]), (38.0, [(0, 3), (-1, 3), (3, -3)]), (42.0, [(0, -3), (1, -3), (3, -1)]),
    (46.0, [(-3, 3), (-3, 2), (3, -2)]), (50.0, [(-2, 3), (2, 1), (1, 2)]), (55.0, [(2, -3), (-1, -2), (-2, -1)]),
    (61.0, [(0, -2), (1, 1), (-2, 1)]), (67.0, [(1, -2), (2, 0), (-2, 2)]), (73.0, [(-1, -1), (-1, 2), (2, -1)]),
    (79.0, [(-2, 0), (0, 2), (2, -2)]), (86.0, [(0, -1), (1, 0), (-1, 1)]),
]
SPAWNS = [(-2, 1), (2, 0), (-1, -1), (1, 1), (0, -2), (-2, 2), (2, -1), (-1, 2)]
PROPS = [("pot", (-1, 3), 0.5, 0.4), ("pot", (3, -3), 0.4, 0.2), ("pot", (-3, 0), -0.5, 0.3), ("pot", (1, -3), -0.3, -0.5), ("pot", (3, -1), 0.6, 0.1), ("pot", (-1, 0), -0.6, 0.4),
         ("ball", (1, -1), 0.4, -0.3), ("ball", (-1, 1), 0.0, 0.3), ("ball", (2, 1), 0.4, 0.3)]


def cells():
    for r in range(-3, 4):
        for k, q in enumerate(range(max(-3, -3 - r), min(3, 3 - r) + 1)):
            yield q, r, k


def main():
    falls = {cell: at for at, group in FALLS for cell in group}
    where = {}
    chunks = []
    for q, r, k in cells():
        x, z = WIDE * (q + r / 2), 1.5 * R * r + SHIFT
        steps = [PATTERNS[name][r + 3][k] for name in PATTERNS]
        # Columns of one step differ by less than a kerb, so the floor looks grown, not poured.
        jitter = ((q * 37 + r * 91) % 5) * 0.055
        # A rune is a low podium: you hop up onto it, and the hop is what sets it off.
        lift = PODIUM if (q, r) in RUNES else jitter
        heights = [round(s * STEP + lift, 3) for s in steps]
        where[(q, r)] = (x, z, heights[0])
        chunks.append({"id": "c%d_%d" % (q, r), "q": q, "r": r, "x": round(x, 4), "z": round(z, 4), "y": heights[0], "heights": heights, "fall": falls.get((q, r), 0.0),
                       "rune": (q, r) in RUNES, "poly": [[round(x + R * math.sin(math.tau * i / 6), 4), round(z - R * math.cos(math.tau * i / 6), 4)] for i in range(6)]})
    for name, rows in PATTERNS.items():
        assert [len(row) for row in rows] == [4, 5, 6, 7, 6, 5, 4], name
    spawns = [[round(where[c][0], 3), where[c][2], round(where[c][1], 3)] for c in SPAWNS]
    props = [{"kind": kind, "at": [round(where[c][0] + dx, 3), where[c][2], round(where[c][1] + dz, 3)]} for kind, c, dx, dz in PROPS]
    data = {"about": "Made by art/earth/make_layout.py. Do not edit by hand.", "radius": R, "warning": 4.0, "patterns": list(PATTERNS), "rumbles": [24.0, 42.0, 59.0, 75.0], "chunks": chunks, "spawns": spawns, "props": props}
    json.dump(data, open(OUT, "w"), indent=1)


main()
