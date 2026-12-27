"""Works out where railings can stand and writes one list for each arena.
An edge may be railed where nothing lies beyond it: no neighbour, no jump, no way up or down.
python art/arena/make_railings.py"""
import json
import math
import os

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
LONG = 1.3
TOO_HIGH = 1.6
# share: how much of what could be railed is. worn_from: second at which they all get rickety.
# leave: floors without any. gap: how near another floor may be before an edge counts as a way across.
PLACES = {
    "ruins": dict(layout="arena/ruins_layout.json", out="arena/ruins_railings.json", share=0.6, worn_from=46, gap=3.4, leave=[]),
    "earth": dict(layout="levels/earth/rumble_layout.json", out="levels/earth/railings.json", share=0.7, worn_from=44, gap=1.6, leave=[]),
    "wind": dict(layout="levels/wind/gale_layout.json", out="levels/wind/railings.json", share=0.62, worn_from=50, gap=3.2, leave=[]),
    "fire": dict(layout="levels/fire/fire_layout.json", out="levels/fire/railings.json", share=0.6, worn_from=48, gap=2.6, leave=[]),
    "water": dict(layout="levels/water/layout.json", out="levels/water/railings.json", share=0.5, worn_from=40, gap=2.6, leave=[]),
    "gravity": dict(layout="levels/gravity/star_layout.json", out="levels/gravity/railings.json", share=0.5, worn_from=48, gap=2.6, leave=[]),
}


def inside(p, poly):
    hit = False
    for i in range(len(poly)):
        (x1, y1), (x2, y2) = poly[i], poly[i - 1]
        if (y1 > p[1]) != (y2 > p[1]) and p[0] < (x2 - x1) * (p[1] - y1) / (y2 - y1) + x1:
            hit = not hit
    return hit


def bridge(b):
    a, c = (b["from"][0], b["from"][2]), (b["to"][0], b["to"][2])
    l = math.dist(a, c)
    ux, uy = (c[0] - a[0]) / l, (c[1] - a[1]) / l
    h = b["half"]
    a, c = (a[0] - ux * 0.6, a[1] - uy * 0.6), (c[0] + ux * 0.6, c[1] + uy * 0.6)
    return [(a[0] + uy * h, a[1] - ux * h), (c[0] + uy * h, c[1] - ux * h), (c[0] - uy * h, c[1] + ux * h), (a[0] - uy * h, a[1] + ux * h)]


def solids(data):
    """Things a railing should not run into: blocks, statues, levers. Props are light enough to move, and
    the forge's brick kerbs are what its railings stand on."""
    out = [(b["x"], b["z"], max(b["size"][0], b["size"][2]) / 2 + 0.25) for b in data.get("blocks", [])]
    for key in ("frogs", "levers"):
        out += [(f["at"][0], f["at"][2], 1.0) for f in data.get(key, [])]
    if "arch" in data:
        out.append((*data["arch"]["pier"], 1.5))
    return out


for name, place in PLACES.items():
    data = json.load(open(os.path.join(ROOT, place["layout"])))
    floors = [(c["id"], c["poly"], c["y"]) for c in data["chunks"]]
    ways = [r["poly"] for r in data.get("ramps", [])]
    spans = data.get("bridges", []) + ([data["bridge"]] if "bridge" in data else [])
    if "stairs" in data:
        ways.append(data["stairs"]["poly"])
    blocked = solids(data)
    runs = []
    for index, (chunk, poly, y) in enumerate(floors):
        if chunk in place["leave"]:
            continue
        others = [(p, h) for c, p, h in floors if c != chunk] + [(p, y) for p in ways] + [(bridge(b), min(b["from"][1], b["to"][1])) for b in spans]
        for k in range(len(poly)):
            a, b = poly[k], poly[(k + 1) % len(poly)]
            long = math.dist(a, b)
            if long < 0.5:
                continue
            ux, uz = (b[0] - a[0]) / long, (b[1] - a[1]) / long
            ox, oz = uz, -ux
            # Some terraces bend, so ask the outline itself which side is out.
            if inside(((a[0] + b[0]) / 2 + ox * 0.02, (a[1] + b[1]) / 2 + oz * 0.02), poly):
                ox, oz = -ox, -oz
            steps = max(1, int(long / 0.1))
            free = []
            for i in range(steps + 1):
                x, z = a[0] + ux * long * i / steps, a[1] + uz * long * i / steps
                ok = True
                for far in [0.15 + 0.35 * n for n in range(int(place["gap"] / 0.35) + 1)]:
                    for lean in (-0.45, 0, 0.45):
                        px = x + (ox * math.cos(lean) - oz * math.sin(lean)) * far
                        pz = z + (ox * math.sin(lean) + oz * math.cos(lean)) * far
                        # A floor far overhead across a gap is no way across.
                        if any((far < 0.6 or h - y < TOO_HIGH) and inside((px, pz), q) for q, h in others):
                            ok = False
                if any(math.dist((x, z), (sx, sz)) < r for sx, sz, r in blocked):
                    ok = False
                free.append(ok)
            # Longest stretches of free edge, trimmed to whole spans a hand inside the rim.
            i = 0
            while i <= steps:
                if not free[i]:
                    i += 1
                    continue
                j = i
                while j < steps and free[j + 1]:
                    j += 1
                stretch = (j - i) * long / steps - 0.1
                if stretch >= 1.0:
                    runs.append(dict(chunk=chunk, y=y, a=a, u=(ux, uz), o=(ox, oz), start=i * long / steps + 0.05, long=stretch))
                i = j + 1
    out = []
    total = kept = 0.0
    for n, run in enumerate(runs):
        total += run["long"]
        if run["long"] < 2.2 and len(runs) > 25 and n % 6 >= 6 * place["share"]:
            continue
        want = run["long"] * place["share"]
        count = max(1, round(want / LONG))
        size = LONG if run["long"] >= LONG else run["long"]
        while count * size > run["long"]:
            count -= 1
        if count < 1:
            continue
        # An opening at one end or the other, and in the middle of a long run.
        room = run["long"] - count * size
        parts = [(0.0, count)] if count < 4 else [(0.0, count // 2), (count // 2 * size + room, count - count // 2)]
        if len(parts) == 1:
            parts = [(room * (0.0 if n % 3 == 0 else 1.0 if n % 3 == 1 else 0.5), count)]
        for shift, number in parts:
            s = run["start"] + shift
            e = s + number * size
            put = lambda t: [round(run["a"][0] + run["u"][0] * t - run["o"][0] * 0.17, 3), round(run["a"][1] + run["u"][1] * t - run["o"][1] * 0.17, 3)]
            out.append({"chunk": run["chunk"], "y": run["y"], "from": put(s), "to": put(e), "out": [round(run["o"][0], 4), round(run["o"][1], 4)]})
            kept += number * size
    with open(os.path.join(ROOT, place["out"]), "w", newline="\n") as f:
        f.write('{\n "about": "Made by art/arena/make_railings.py. Do not edit by hand.",\n "worn_from": %s,\n "runs": [\n  ' % place["worn_from"])
        f.write(",\n  ".join(json.dumps(r) for r in out))
        f.write("\n ]\n}\n")
    print("%-8s could rail %.0f m, does %.0f m in %d runs" % (name, total, kept, len(out)))
