"""Writes levels/fire/fire_layout.json. Run: python godot/art/fire/make_layout.py
Drowning times come from the lava curve, so floors, bots and lava never disagree."""
import json
import os

LAVA = [[0, -2.0], [18, -2.0], [32, -0.15], [38, 0.05], [47, 0.35], [56, 0.35], [74, 0.7], [90, 0.7]]
HIGH, TOP, CORE = 2.5, 3.4, 1.1


def drowns(y):
    for (t0, y0), (t1, y1) in zip(LAVA, LAVA[1:]):
        if y0 < y <= y1:
            return round(t0 + (t1 - t0) * (y - y0) / (y1 - y0), 2)
    return 0


def low(name, y, poly):
    return {"id": name, "y": y, "fall": drowns(y), "drowns": True, "poly": poly}


def hung(name, y, fall, poly):
    return {"id": name, "y": y, "fall": fall, "drowns": False, "poly": poly}


layout = {
    "about": "Emberforge from above. x right, z toward the camera, metres. Written by art/fire/make_layout.py; do not edit by hand.",
    "warning": 4.0,
    "lava": LAVA,
    "chunks": [
        hung("core", CORE, 0, [[-2.4, -4.0], [2.4, -4.0], [4.3, -2.2], [4.3, 1.4], [2.6, 3.3], [-2.6, 3.3], [-4.3, 1.4], [-4.3, -2.2]]),
        low("front", -0.15, [[-2.6, 3.3], [2.6, 3.3], [3.8, 7.0], [-3.8, 7.0]]),
        low("front_left", 0.05, [[-9.9, 1.7], [-4.3, 1.4], [-3.3, 2.518], [-4.8, 6.6], [-9.2, 6.9]]),
        low("front_right", 0.35, [[4.3, 1.4], [9.9, 1.0], [9.9, 5.9], [5.1, 6.5], [3.5, 2.294]]),
        hung("west", HIGH, 66, [[-7.4, -5.6], [-4.6, -5.6], [-4.3, -2.2], [-4.3, 1.0], [-7.4, 1.3]]),
        hung("west_outer", HIGH, 27, [[-10.6, -4.8], [-7.4, -5.6], [-7.4, 1.3], [-10.2, 1.0]]),
        hung("east", HIGH, 77, [[4.3, -2.2], [4.6, -5.6], [7.2, -5.8], [7.6, 0.7], [4.3, 1.0]]),
        hung("east_outer", TOP, 56, [[7.2, -5.8], [10.4, -5.2], [10.6, -0.2], [7.6, 0.7]]),
        hung("catwalk", HIGH, 50, [[-6.4, -7.2], [6.4, -7.2], [6.4, -5.75], [-6.4, -5.6]]),
    ],
    "blocks": [
        {"id": "anvil", "chunk": "core", "x": 0.0, "z": -1.3, "yaw": 0.0, "size": [2.9, 0.95, 1.45], "y": CORE},
        {"id": "crate", "chunk": "front_left", "x": -6.5, "z": 2.3, "yaw": 0.08, "size": [1.4, 1.15, 1.2], "y": 0.05},
        {"id": "ingots", "chunk": "front_right", "x": 6.6, "z": 1.85, "yaw": -0.1, "size": [1.7, 1.05, 1.1], "y": 0.35},
    ],
    # Low kerbs on the outward edges: a shove slides you into one, a proper blow takes you over it.
    "rails": [
        {"chunk": "front", "x": 0.0, "z": 6.83, "yaw": 0.0, "size": [4.6, 0.5, 0.26], "y": -0.15},
        {"chunk": "front_left", "x": -7.0, "z": 6.57, "yaw": 0.068, "size": [3.2, 0.5, 0.26], "y": 0.05},
        {"chunk": "front_left", "x": -9.36, "z": 4.3, "yaw": 0.134, "size": [0.26, 0.5, 3.2], "y": 0.05},
        {"chunk": "front_right", "x": 7.45, "z": 6.02, "yaw": 0.124, "size": [3.2, 0.5, 0.26], "y": 0.35},
        {"chunk": "front_right", "x": 9.72, "z": 3.4, "yaw": 0.0, "size": [0.26, 0.5, 3.2], "y": 0.35},
        {"chunk": "west_outer", "x": -10.2, "z": -1.9, "yaw": 0.069, "size": [0.26, 0.5, 3.6], "y": HIGH},
        {"chunk": "east_outer", "x": 10.3, "z": -2.7, "yaw": 0.04, "size": [0.26, 0.5, 3.2], "y": TOP},
    ],
    "hammer": {"x": 0.0, "z": -1.3, "radius": 1.35, "first": 9.0, "beat": 8.0, "last_beat": 5.0},
    "levers": [
        {"side": "west", "at": [-6.55, HIGH, -4.55], "fires": "east"},
        {"side": "east", "at": [6.2, HIGH, -4.75], "fires": "west"},
    ],
    "grates": [
        {"id": "w_core", "side": "west", "chunk": "core", "at": [-2.75, CORE, 0.9]},
        {"id": "w_high", "side": "west", "chunk": "west", "at": [-5.85, HIGH, -1.2]},
        {"id": "w_outer", "side": "west", "chunk": "west_outer", "at": [-8.95, HIGH, -2.6]},
        {"id": "w_low", "side": "west", "chunk": "front_left", "at": [-5.6, 0.05, 4.45]},
        {"id": "e_core", "side": "east", "chunk": "core", "at": [2.75, CORE, 0.9]},
        {"id": "e_high", "side": "east", "chunk": "east", "at": [5.8, HIGH, -1.6]},
        {"id": "e_top", "side": "east", "chunk": "east_outer", "at": [9.0, TOP, -2.9]},
        {"id": "e_low", "side": "east", "chunk": "front_right", "at": [6.9, 0.35, 4.2]},
        {"id": "front", "side": "both", "chunk": "front", "at": [0.0, -0.15, 5.0]},
    ],
    "crusts": [[-4.5, 7.9, 0.74], [4.7, 7.7, 0.74], [-1.0, 8.4, 0.85], [0.6, -4.85, 0.62], [-11.1, 3.6, 0.85], [11.1, 3.0, 0.85], [7.5, 7.6, 0.8], [-7.2, 8.2, 0.8]],
    "spawns": [[-5.0, CORE - 1.05, 2.9], [5.4, 0.35, 3.0], [-8.9, HIGH, -0.4], [8.9, TOP, -0.9], [-1.1, -0.15, 4.2], [-5.6, HIGH, 0.3], [5.7, HIGH, 0.1], [1.5, CORE, 2.4]],
    "props": [
        {"kind": "barrel", "at": [-8.0, 0.05, 5.4]},
        {"kind": "barrel", "at": [-9.6, HIGH, -4.2]},
        {"kind": "barrel", "at": [9.6, TOP, -4.6]},
        {"kind": "barrel", "at": [8.3, 0.35, 5.0]},
        {"kind": "coal", "at": [1.7, -0.15, 5.9]},
        {"kind": "coal", "at": [-3.4, CORE, -1.9]},
        {"kind": "coal", "at": [3.4, CORE, -1.9]},
        {"kind": "coal", "at": [5.3, HIGH, -0.2]},
        {"kind": "pot", "at": [-1.8, -0.15, 6.0]},
        {"kind": "pot", "at": [-6.9, HIGH, 0.7]},
        {"kind": "pot", "at": [10.0, TOP, -0.7]},
        {"kind": "pot", "at": [-1.9, CORE, 2.7]},
        {"kind": "pot", "at": [8.4, 0.35, 1.7]},
    ],
}
out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../levels/fire/fire_layout.json")
json.dump(layout, open(out, "w"), indent=1)
print({c["id"]: c["fall"] for c in layout["chunks"]})
