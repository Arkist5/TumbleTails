"""Writes levels/claw/claw_layout.json. Run: python godot/art/claw/make_layout.py
A cabinet 23 by 15.4 m inside the glass, a prize chute at the front, trays that open one by one."""
import json
import os

LOW, MID, HIGH = 0.0, 1.05, 2.1


def tray(name, y, fall, poly):
    return {"id": name, "y": y, "fall": fall, "poly": poly}


def block(name, chunk, x, z, yaw, size, y, round_=False):
    return {"id": name, "chunk": chunk, "x": x, "z": z, "yaw": yaw, "size": size, "y": y, "round": round_}


layout = {
    "about": "The claw machine from above. x right, z toward the camera, metres. Written by art/claw/make_layout.py; do not edit by hand.",
    "warning": 4.0,
    "glass": {"x": 11.5, "back": -7.7, "front": 7.9, "tall": 9.5},
    "chute": {"x": 0.0, "z": 6.1, "half": [2.1, 1.8]},
    "chunks": [
        tray("core", LOW, 0, [[-4.0, -3.2], [4.0, -3.2], [4.0, 4.3], [-4.0, 4.3]]),
        tray("front_left", LOW, 58, [[-11.5, 2.3], [-4.0, 2.3], [-4.0, 4.3], [-2.1, 4.3], [-2.1, 7.9], [-11.5, 7.9]]),
        tray("front_right", LOW, 38, [[4.0, 2.3], [11.5, 2.3], [11.5, 7.9], [2.1, 7.9], [2.1, 4.3], [4.0, 4.3]]),
        tray("west", MID, 0, [[-11.5, -3.2], [-4.0, -3.2], [-4.0, 2.3], [-11.5, 2.3]]),
        tray("east", MID, 72, [[4.0, -3.2], [11.5, -3.2], [11.5, 2.3], [4.0, 2.3]]),
        tray("back_left", HIGH, 28, [[-11.5, -7.7], [-2.2, -7.7], [-2.2, -3.2], [-11.5, -3.2]]),
        tray("back_right", HIGH, 50, [[2.2, -7.7], [11.5, -7.7], [11.5, -3.2], [2.2, -3.2]]),
    ],
    "blocks": [
        block("present", "core", -1.5, -1.5, 0.12, [1.7, 1.15, 1.7], LOW),
        block("bricks", "front_left", -8.3, 4.6, -0.1, [2.0, 1.0, 1.1], LOW),
        block("duck", "east", 7.9, -0.9, 0.0, [1.9, 1.05, 1.9], MID, True),
        block("cake", "west", -8.2, -0.8, 0.0, [1.8, 1.0, 1.8], MID, True),
        block("dice", "front_right", 8.0, 4.8, 0.35, [1.3, 1.3, 1.3], LOW),
    ],
    "spawns": [[-2.6, LOW, 1.9], [2.6, LOW, 1.9], [-6.1, LOW, 4.4], [6.1, LOW, 4.4], [-6.0, MID, -1.3], [6.0, MID, 0.9], [-5.2, HIGH, -4.9], [5.2, HIGH, -4.9]],
    "props": [
        {"kind": "capsule", "at": [1.9, LOW, -2.2], "dye": 0},
        {"kind": "capsule", "at": [-5.3, LOW, 6.2], "dye": 1},
        {"kind": "capsule", "at": [9.7, MID, 1.5], "dye": 2},
        {"kind": "capsule", "at": [-9.5, HIGH, -4.4], "dye": 3},
        {"kind": "capsule", "at": [9.4, HIGH, -6.0], "dye": 1},
        {"kind": "capsule", "at": [-9.7, MID, 1.5], "dye": 0},
        {"kind": "beach", "at": [5.4, LOW, 6.3], "dye": 0},
        {"kind": "beach", "at": [-3.2, LOW, -2.4], "dye": 2},
        {"kind": "beach", "at": [3.1, HIGH, -6.1], "dye": 3},
        {"kind": "bear", "at": [3.3, LOW, 0.3], "dye": 0},
        {"kind": "bear", "at": [-9.6, LOW, 6.2], "dye": 1},
        {"kind": "bear", "at": [-3.1, HIGH, -6.0], "dye": 2},
        {"kind": "bear", "at": [9.6, MID, -2.4], "dye": 3},
    ],
}
HERE = os.path.dirname(os.path.abspath(__file__))
# A low guard round the chute, with a gap at the lip where the claw lets go.
json.dump({"about": "Made by art/claw/make_layout.py. Do not edit by hand.", "worn_from": 45, "runs": [
    {"chunk": "core", "y": LOW, "from": [-2.0, 4.18], "to": [-0.75, 4.18], "out": [0, 1]},
    {"chunk": "core", "y": LOW, "from": [0.75, 4.18], "to": [2.0, 4.18], "out": [0, 1]},
    {"chunk": "front_left", "y": LOW, "from": [-2.22, 4.6], "to": [-2.22, 7.2], "out": [1, 0]},
    {"chunk": "front_right", "y": LOW, "from": [2.22, 4.6], "to": [2.22, 7.2], "out": [-1, 0]},
]}, open(os.path.join(HERE, "../../levels/claw/railings.json"), "w"), indent=1)
out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../levels/claw/claw_layout.json")
json.dump(layout, open(out, "w"), indent=1)
print({c["id"]: c["fall"] for c in layout["chunks"]})
