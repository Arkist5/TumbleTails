"""Eyes, mouth, brows, nose, beans and stitches, laid on the sculpted surface, and the face shapes."""
import math

import numpy as np

from anatomy import ARM, HAND, PALM, mirror
from parts import Mesh, beads, blob, contour, cord, frame, lattice
from sdf import cast, gradient, snap, step, turn, unit, v3

MOUTHS = ("m_open", "m_oh", "m_frown", "m_wave", "m_grit", "m_smirk", "m_sleep")
BROWS = ("b_up", "b_angry", "b_sad")


def head_of(a):
    return lambda p: a.clay(p, ["head"])


def land(field, p, n):
    """Drop points onto the surface along -n."""
    p = np.atleast_2d(np.asarray(p, dtype=np.float64)) + np.asarray(n) * 0.25
    for _ in range(50):
        p = p - np.clip(field(p), -0.02, 0.2)[:, None] * 0.75 * n
    return p


def jaw(a, p):
    """How far the open mouth pulls each point of the lower face."""
    m = a.mouth
    z = m["z"]
    q = p - v3(0, m["y"] - 0.045, z - 0.03)
    w = np.exp(-(q[:, 0] / (m["w"] * 1.25)) ** 2 - (q[:, 1] / 0.075) ** 2 - (q[:, 2] / 0.13) ** 2)
    w *= step(m["y"] + 0.004, m["y"] - 0.035, p[:, 1])
    return w[:, None] * v3(0, -m.get("drop", 0.056), -0.012)


def cheeks(a, p):
    out = np.zeros_like(p)
    for s in (1, -1):
        b = a.blush
        q = p - v3(s * b["x"] * 0.93, b["y"] - 0.005, a.mouth["z"] - 0.10)
        w = np.exp(-(q ** 2).sum(-1) / 0.10 ** 2)
        out += w[:, None] * v3(s * 0.012, 0.024, 0.020)
    return out


def eyes(a):
    mesh = Mesh()
    e = a.eye
    rings, around = 15, 36
    field = head_of(a)
    a.eye_at = []
    for s in (1, -1):
        hit = cast(field, s * e["x"], e["y"]).reshape(1, 3)
        n = gradient(field, hit, 0.02)[0]
        n = unit(n * 0.55 + unit(v3(s * 0.28, 0.02, 1)) * 0.45)
        m = frame(n) @ turn(z=s * e["tilt"])
        c = hit[0] - n * e["sink"]
        polar = np.linspace(0.0, math.radians(108), rings)[:, None]
        b = np.linspace(0, 2 * math.pi, around, endpoint=False)[None]
        q = np.stack([np.sin(polar) * np.cos(b), np.sin(polar) * np.sin(b), np.cos(polar) * np.ones_like(b)], -1).reshape(-1, 3)
        r = v3(e["rx"], e["ry"], e["depth"])
        reach = np.where(q[:, 2] >= 0, 1, 2 - np.hypot(q[:, 0], q[:, 1]))
        mesh.put((q * r) @ m.T + c, (q / r) @ m.T, lattice(rings, around, True), uv=q[:, :2] * reach[:, None], uv2=(s, 0),
                 color=(1, 1, 1, 1))
        a.eye_at.append((c, n, m))
    return mesh


def near_eyes(a, p, grow=1.0):
    """Distance outside the eye openings in metres, ignoring depth a little."""
    d = np.full(len(p), 1.0)
    for c, n, m in a.eye_at:
        q = (p - c) @ m
        r = np.hypot(q[:, 0] / (a.eye["rx"] * grow), q[:, 1] / (a.eye["ry"] * grow))
        d = np.minimum(d, np.maximum((r - 1) * a.eye["rx"], np.abs(q[:, 2]) - 0.09))
    return d


def near_line(a, p):
    """Distance from the shut mouth's line."""
    m = a.mouth
    s = np.clip(p[:, 0] / m["w"], -1, 1)
    _, _, top, low = lips(a, None, s)
    d = np.hypot(p[:, 1] - m["y"] - (top + low) / 2, p[:, 0] - s * m["w"]) - 0.008
    return np.where(p[:, 2] > 0.1, d, 1.0)


def lip_room(a, p):
    """0 where the open mouth will lie, so the fur there can get out of its way."""
    m = a.mouth
    if m["kind"] == "none":
        return np.ones(len(p))
    s = np.clip(p[:, 0] / (m["w"] * 1.12), -1, 1)
    _, _, top, low = lips(a, "m_open", s)
    y = p[:, 1] - m["y"]
    d = np.maximum(np.maximum(y - top, low - y), np.abs(p[:, 0]) - m["w"] * 1.12)
    return np.where(p[:, 2] > 0.1, step(0.0, 0.022, d), 1.0)


def near_paws(a, p):
    """Fingers and toes wear short pile."""
    x = np.stack([np.abs(p[:, 0]), p[:, 1], p[:, 2]], -1)
    hand = (0.075 - 0.02) * a.paw - (x - HAND) @ ARM
    foot = np.where(p[:, 1] < 0.16, 0.12 - p[:, 2], 1.0)
    return np.minimum(np.where(x[:, 0] > 0.5, hand, 1.0), foot)


def lips(a, name, s):
    """Half width, sideways shift, and the upper and lower lip heights for one mouth shape."""
    m = a.mouth
    w, dip, line = m["w"], m["dip"], 0.0062
    x = np.abs(s)
    taper = np.sqrt(np.clip(1 - x ** 5, 0, 1)) * 0.75 + 0.25
    rest = -dip * np.sin(np.pi * x ** 0.85) + dip * 0.5 * x ** 4 if m["kind"] == "w" else dip * (x ** 2 * 1.5 - 1)
    if name == "m_open":
        top = rest * 0.55 + dip * 0.35
        low = top - m["open"] * np.clip(1 - x ** 2.6, 0, 1) ** 0.6
        return w * 1.12, 0, top + line * 0.6, low - line * 0.6
    if name == "m_oh":
        bow = np.sqrt(np.clip(1 - s * s, 0, 1))
        return w * 0.52, 0, bow * 0.026 - 0.012 + line * 0.3, -bow * 0.036 - 0.012 - line * 0.3
    if name == "m_sleep":
        bow = np.sqrt(np.clip(1 - s * s, 0, 1))
        return w * 0.30, 0, bow * 0.010 - 0.012, -bow * 0.014 - 0.012
    if name == "m_grit":
        bow = np.clip(1 - x ** 6, 0, 1) ** 0.5
        return w * 0.98, 0, bow * 0.017 + 0.004 * x - 0.008, -bow * 0.021 + 0.004 * x - 0.008
    if name == "m_frown":
        rest = dip * (0.35 - 1.45 * s * s)
        w *= 0.86
    elif name == "m_wave":
        rest = 0.011 * np.sin(s * np.pi * 2.5) - 0.008
        w *= 1.02
        line *= 1.15
    elif name == "m_smirk":
        rest = dip * (1.1 * s + 0.75 * s * s + 0.05)
        return w * 0.9, w * 0.16, rest + line * taper, rest - line * taper
    return w, 0, rest + line * taper, rest - line * taper


def mouth(a):
    mesh = Mesh()
    if a.mouth["kind"] == "none":
        return mesh
    field = head_of(a)
    cols, rows = 33, 11
    s = np.linspace(-1, 1, cols)[None]
    t = np.linspace(0, 1, rows)[:, None]

    def shape(name):
        w, shift, top, low = lips(a, name, s)
        x = np.broadcast_to(s * w + shift, (rows, cols))
        y = a.mouth["y"] + low + (top - low) * t
        p = cast(field, x, y).reshape(-1, 3)
        n = gradient(field, p, 0.012)
        p = p + n * (0.0055 if name else 0.0045)
        pull = {"m_open": 1.0, "m_oh": 0.55, "m_sleep": 0.0}.get(name, 0.0)
        return p + jaw(a, p) * pull, n

    p, n = shape(None)
    uv = np.stack(np.broadcast_arrays(s, t), -1).reshape(-1, 2)
    mesh.put(p, n, lattice(rows, cols), uv=uv, keys={name: shape(name)[0] for name in MOUTHS})
    return mesh


def brows(a, mesh):
    b, e, field = a.brow, a.eye, head_of(a)
    if not b:
        return
    t = np.linspace(-1, 1, 11)
    moves = {None: (0, 0, 0), "b_up": (0.032, 0.0, 0.008), "b_angry": (-0.030, 0.030, -0.006), "b_sad": (0.010, -0.032, 0.0)}
    for s in (1, -1):
        def stroke(name):
            lift, slant, arch = moves[name]
            x = s * (e["x"] * 1.04 + t * b["w"])
            y = e["y"] + b["y"] + lift + t * (slant + b["lift"]) + (1 - t * t) * (0.014 + arch)
            p = cast(field, x, y).reshape(-1, 3)
            n = gradient(field, p, 0.02)
            r = b["r"] * (0.45 + 0.55 * np.sqrt(np.clip(1 - np.abs(t * 0.96 + 0.12) ** 3, 0, 1)))
            if name is None:
                a.bare += [(q, b["r"]) for q in p]
            return cord(p + n * (0.022 if name in ("b_up", "b_sad") else 0.013), r, 10, 0.7, n)
        p, n, faces = stroke(None)
        mesh.put(p, n, faces, a.palette["brow"] + (0.0,), keys={k: stroke(k)[0] for k in BROWS})


def nose(a, mesh):
    m, field = a.nose, head_of(a)
    if m:
        hit = cast(field, 0, m["y"]).reshape(1, 3)
        n = unit(gradient(field, hit, 0.02)[0] * v3(0, 0.6, 1) + v3(0, 0.15, 0.5))

        def rounded(p):
            p[:, 0] *= 1 + 0.34 * p[:, 1] - 0.12 * p[:, 1] ** 2
            p[:, 1] -= 0.16 * np.exp(-(p[:, 0] / 0.35) ** 2) * (p[:, 1] > 0) * p[:, 1]
            return np.sign(p) * np.abs(p) ** 0.92
        p, q, faces = blob(hit[0] + n * m.get("out", 0.012), (m["w"], m["h"], m.get("d", 0.032)), frame(n), rounded, 16, 26)
        mesh.put(p, q, faces, a.palette["nose"] + (0.85,), follow=hit[0])
        if a.mouth["kind"] == "w":
            y = np.linspace(m["y"] - m["h"] * 0.6, a.mouth["y"] + 0.004, 6)
            line = cast(field, 0, y).reshape(-1, 3)
            out = gradient(field, line, 0.02)
            mesh.put(*cord(line + out * 0.003, 0.0052, 8, 0.8, out), a.palette["thread"] + (0.1,), follow=hit[0])


def bean(a, mesh, at, n, up, r, color):
    n = unit(n)
    p = land(a.clay, at, n)[0]
    out = unit(gradient(a.clay, p[None], 0.012)[0] + n * 0.6)
    a.bare.append((p, max(r[0], r[1]) * 0.95))
    mesh.put(*blob(p + out * r[2] * 0.4, r, frame(out, up), None, 9, 16), color + (0.35,), follow=p)


def beans(a, mesh):
    c = a.palette["bean"]
    spread = np.cross(ARM, PALM)
    for s in (1, -1):
        m = lambda q: mirror(q, s)
        k, f = a.paw, a.foot
        bean(a, mesh, m(HAND - ARM * 0.012), m(PALM), m(ARM), (0.046 * k, 0.038 * k, 0.017), c)
        for i in (-1, 0, 1):
            tip = HAND + (ARM * (0.074 - abs(i) * 0.012) + spread * i * 0.053) * k
            bean(a, mesh, m(tip), m(PALM), m(ARM), (0.0185 * k, 0.023 * k, 0.013), c)
        bean(a, mesh, (0.168 * s, 0.03, 0.025), v3(0, -1, 0), (0, 0, 1), (0.05 * f, 0.05 * f, 0.012), c)
        for i in (-1, 0, 1):
            bean(a, mesh, (0.168 * s + i * 0.053 * f, 0.03, 0.05 + (0.095 - abs(i) * 0.018) * f), v3(0, -0.95, 0.3), (0, 0, 1), (0.018 * f, 0.022 * f, 0.012), c)


def toes(a, mesh):
    """Embroidered lines between fingers and toes."""
    spread = np.cross(ARM, PALM)
    for s in (1, -1):
        for i in (-1, 1):
            rows = []
            t = np.linspace(0.0, 0.85, 6) * math.pi / 2
            tip = HAND + (ARM * 0.055 + spread * i * 0.029) * a.paw
            rows.append((tip + ARM * np.cos(t)[:, None] * 0.06 - PALM * np.sin(t)[:, None] * 0.06, tip))
            at = v3(0.168 + i * 0.029 * a.foot, 0.068, 0.05 + 0.085 * a.foot)
            rows.append((at + v3(0, 0, 1) * np.cos(t)[:, None] * 0.06 + v3(0, 1, 0) * np.sin(t)[:, None] * 0.05, at))
            for line, core in rows:
                n = unit(mirror(line - core, s))
                p = np.concatenate([land(a.clay, q - d * 0.17, d) for q, d in zip(mirror(line, s), n)])
                a.bare += [(q, 0.004) for q in p]
                mesh.put(*cord(p + n * 0.0015, 0.0043, 6, 1, n), a.palette["thread"] + (0.1,))


def stitches(a, mesh, points, faces):
    """Real thread along every seam."""
    a.stitch_count = 0
    for field, keep in a.seams:
        value = field(points)
        for chain in contour(points, faces, value):
            chain = chain[keep(chain)] if keep else chain
            if len(chain) < 6 or np.linalg.norm(np.diff(chain, axis=0), axis=1).max() > 0.06:
                pieces = np.split(chain, np.where(np.linalg.norm(np.diff(chain, axis=0), axis=1) > 0.06)[0] + 1) if len(chain) > 5 else []
            else:
                pieces = [chain]
            for piece in pieces:
                if len(piece) < 8:
                    continue
                spots, along = beads(piece, 0.026)
                spots = snap(a.clay, spots, 2)
                out = gradient(a.clay, spots)
                for p, d, n in zip(spots, along, out):
                    across = np.cross(n, d)
                    d = unit(d + across * 0.35)
                    line = np.stack([p + d * k * 0.0075 + n * (0.0075 - abs(k) * 0.004) for k in (-1, 0, 1)])
                    mesh.put(*cord(line, 0.0036, 5, 1, n, 1), a.palette["thread"] + (0.15,), follow=p)
                    a.stitch_count += 1
