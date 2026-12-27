"""Writes levels/gravity/star_layout.json, the one truth about the observatory's floors.
Angles are degrees clockwise seen from above: 0 right, 90 toward the camera, 270 the back."""
import json
import math
import os

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "../../levels/gravity/star_layout.json")
R_CORE, R_MID, R_RING, R_DAIS, R_APRON = 4.9, 7.6, 10.8, 11.3, 9.9
RING, DAIS = 1.3, 2.5


def at(angle, r):
    a = math.radians(angle)
    return [round(math.cos(a) * r, 4), round(math.sin(a) * r, 4)]


def sector(a0, a1, r0, r1, step=10):
    angles = [a0 + step * i for i in range(round((a1 - a0) / step) + 1)]
    return [at(a, r0) for a in reversed(angles)] + [at(a, r1) for a in angles]


def wedges(a0, a1, r0, r1, step=10):
    return [sector(a, a + step, r0, r1) for a in range(a0, a1, step)]


chunks = [{"id": "core", "y": 0.0, "fall": 0, "kind": "core", "middle": 90, "poly": [at(a, R_CORE) for a in range(0, 360, 10)],
           "pieces": [[at(a, R_CORE) for a in range(0, 360, 10)]]}]


def add(name, kind, a0, a1, r0, r1, y, fall):
    chunks.append({"id": name, "y": y, "fall": fall, "kind": kind, "middle": (a0 + a1) / 2, "from": a0, "to": a1, "r0": r0, "r1": r1,
                   "poly": sector(a0, a1, r0, r1), "pieces": wedges(a0, a1, r0, r1)})
    return chunks[-1]


# The inlaid floor round the middle goes last, one side after the other.
for i, fall in enumerate([80.0, 66.0, 74.0, 84.0, 62.0, 70.0]):
    add("mid%d" % i, "mid", 30 + 60 * i, 90 + 60 * i, R_CORE, R_MID, 0.0, fall)
for name, a0, a1, fall in [("apron_right", 40, 70, 50.0), ("apron", 70, 110, 30.0), ("apron_left", 110, 140, 42.0)]:
    add(name, "apron", a0, a1, R_MID, R_APRON, 0.0, fall)
for name, a0, a1, fall in [("west_front", 140, 180, 26.0), ("west", 180, 220, 54.0), ("west_back", 220, 250, 38.0),
                           ("east_back", 290, 320, 46.0), ("east", 320, 360, 57.0), ("east_front", 0, 40, 34.0)]:
    add(name, "ring", a0, a1, R_MID, R_RING, RING, fall)
add("dais", "dais", 250, 290, R_MID, R_DAIS, DAIS, 59.0)

TOP = 9.35
stairs = []
for name in ("west", "east"):
    c = next(c for c in chunks if c["id"] == name)
    a0, a1 = c["from"], c["to"]
    s0, s1 = a0 + 10, a1 - 10
    c["poly"] = [at(a, R_RING) for a in range(a0, a1 + 1, 10)] + [at(a1, R_MID), at(s1, R_MID), at(s1, TOP), at(s1 - 10, TOP), at(s0, TOP), at(s0, R_MID), at(a0, R_MID)]
    c["pieces"] = wedges(a0, s0, R_MID, R_RING) + wedges(s0, s1, TOP, R_RING) + wedges(s1, a1, R_MID, R_RING)
    way = at(c["middle"], 1.0)
    slope = RING / (TOP - 0.1 - 7.52)
    stairs.append({"id": "steps_" + name, "chunk": name, "from": s0, "to": s1, "r0": R_MID, "r1": TOP, "poly": sector(s0, s1, R_MID, TOP),
                   "a": -slope * 7.52, "b": slope * way[0], "c": slope * way[1], "top": RING, "steps": 5})


def block(name, chunk, angle, r, size, y, yaw=0.0, round_=False, kind=""):
    x, z = at(angle, r)
    return {"id": name, "chunk": chunk, "x": x, "z": z, "yaw": yaw, "size": size, "y": y, "round": round_, "kind": kind}


blocks = [
    block("dial", "core", 0, 0, [2.0, 0.8, 2.0], 0.0, 0.0, True, "dial"),
    block("books_left", "mid1", 128, 6.25, [1.6, 0.72, 1.15], 0.0, 0.5, False, "books"),
    block("books_right", "mid5", 338, 6.3, [1.5, 0.72, 1.1], 0.0, -0.7, False, "books"),
    block("drum_right", "mid0", 46, 6.4, [1.3, 0.7, 1.3], 0.0, 0.0, True, "drum"),
    block("drum_back", "mid3", 236, 6.2, [1.3, 0.7, 1.3], 0.0, 0.0, True, "drum"),
    block("mount", "dais", 270, 10.1, [1.5, 0.75, 1.5], DAIS, 0.0, True, "mount"),
]


def prop(kind, angle, r, y, yaw=0.0):
    x, z = at(angle, r)
    return {"kind": kind, "at": [x, y, z], "yaw": yaw}


props = [
    prop("globe", 150, 9.3, RING), prop("globe", 305, 9.3, RING), prop("globe", 64, 8.6, 0.0),
    prop("scope", 24, 9.2, RING, 0.6), prop("scope", 232, 9.4, RING, 2.2),
    prop("pot", 172, 9.9, RING), prop("pot", 352, 9.9, RING), prop("pot", 122, 8.9, 0.0), prop("pot", 286, 10.4, DAIS), prop("pot", 210, 6.6, 0.0),
    prop("book", 84, 8.8, 0.0, 0.4), prop("book", 256, 8.6, DAIS, 1.0), prop("book", 312, 6.4, 0.0, 2.0),
]
spawns = [at(a, r) + [y] for a, r, y in [(70, 6.3, 0), (104, 6.3, 0), (160, 6.3, 0), (22, 6.3, 0), (258, 6.3, 0), (290, 6.3, 0), (187, 6.3, 0), (357, 6.3, 0)]]
data = {"about": "Starfall Observatory from above. Made by art/gravity/make_layout.py; fall is the second a piece comes loose and floats off, 0 never.",
        "warning": 4.0, "chunks": chunks, "ramps": stairs, "blocks": blocks, "props": props, "spawns": spawns,
        "orbit": {"radius": 13.1, "size": 1.7, "speed": 0.17}}
json.dump(data, open(OUT, "w"), indent=1)
print("written", len(chunks), "chunks")
