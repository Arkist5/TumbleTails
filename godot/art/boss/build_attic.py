"""The clockmaker's loft beyond Grumblegear's table. One opaque mesh and one floor mask.

blender --background --factory-startup --threads 2 -P godot/art/boss/build_attic.py
The existing toys, play surface and collision in toybox.glb stay independent.
Coordinates are Godot metres. Local +Z faces the viewer, Y=0 is the fighting surface.
"""
import json
import math
import struct
import sys
import zlib
from pathlib import Path

import numpy as np

HERE = Path(__file__).resolve().parent
OUT = HERE.parents[1] / "modes/boss/meshes"
sys.path.insert(0, str(HERE.parent / "arena"))
from kit import Kit, TAU, export, lathe, to_object, tube, turn

FLOOR = -8.0
# UV.x selects the paint in loft.gdshader. Only the sails and the mobile move.
WOOD, GLASS, SKY, SAIL, MOBILE, LANTERN = range(6)


def ink(hex_value):
    s = np.array(list(bytes.fromhex(hex_value))) / 255.0
    return np.where(s <= 0.04045, s / 12.92, ((s + 0.055) / 1.055) ** 2.4)


NAVY, BERRY, TEAL, PLUM = map(ink, ("364476", "b34c60", "399698", "775483"))
GOLD, CHALK, OAK, WALNUT = map(ink, ("edad50", "ffe4b9", "ae7051", "613953"))
MIDNIGHT, BEAM, EDGE = map(ink, ("292444", "654669", "936476"))
LAMPS = list(map(ink, ("ffb867", "ffd18a", "ff9351", "ffcf78")))


def box(kit, at, size, paint, spin=None, kind=WOOD):
    # Square stock for the joinery. Round turned parts and raised mouldings live on top.
    v = np.array([(-1, -1, -1), (1, -1, -1), (1, 1, -1), (-1, 1, -1),
                  (-1, -1, 1), (1, -1, 1), (1, 1, 1), (-1, 1, 1)]) * np.array(size) * 0.5
    faces = [(0, 3, 2, 1), (4, 5, 6, 7), (0, 4, 7, 3),
             (1, 2, 6, 5), (3, 7, 6, 2), (0, 1, 5, 4)]
    tris = [(a, b, c) for a, b, c, d in faces] + [(a, c, d) for a, b, c, d in faces]
    kit.add((v if spin is None else v @ spin.T) + at, tris, paint, (kind, 0))


def plank(kit, a, b, width, depth, paint, kind=WOOD):
    # A piece cut to length in a facade's XY plane.
    d = np.subtract(b, a)
    box(kit, np.add(a, b) / 2, (np.linalg.norm(d), width, depth), paint,
        turn(roll=math.atan2(d[1], d[0])), kind)


def panel(kit, at, width, height, paint, kind=WOOD):
    xy = np.array([(-1, -1, 0), (1, -1, 0), (1, 1, 0), (-1, 1, 0)]) * 0.5
    kit.add(xy * (width, height, 0) + at, [(0, 1, 2), (0, 2, 3)], paint, (kind, 0))


def disc(kit, at, radius, paint, kind=WOOD, count=20, inside=0, arc=TAU):
    a = np.linspace(0, arc, count + 1)
    unit = np.stack((np.cos(a), np.sin(a), np.zeros_like(a)), -1)
    if inside:
        v = np.vstack((unit * radius, unit * inside))
        n = count + 1
        tris = [(i, i + 1, n + i) for i in range(count)]
        tris += [(i + 1, n + i + 1, n + i) for i in range(count)]
    else:
        v = np.vstack((unit * radius, (0, 0, 0)))
        tris = [(i, i + 1, count + 1) for i in range(count)]
        if kind == GLASS:
            paint = np.vstack((np.tile(paint * (0.66, 0.49, 0.38), (count+1, 1)), ink("ffefba")))
    kit.add(v + at, tris, paint, (kind, 0))


def star(kit, at, radius, paint, kind=WOOD, points=5, roll=0.0):
    a = np.arange(points * 2) * math.pi / points + roll + math.pi * 0.5
    r = np.tile([radius, radius * (0.46 if points == 5 else 0.28)], points)
    v = np.stack((np.cos(a) * r, np.sin(a) * r, np.zeros_like(a)), -1)
    kit.add(np.vstack((v, [0, 0, radius * 0.22])) + at,
            [(i, (i + 1) % len(a), len(a)) for i in range(len(a))], paint, (kind, 0))


def turned(kit, at, profile, paint, sides=12, kind=WOOD):
    lathe(kit, profile, sides, paint, (kind, 0), lambda p, a, k: p + at)


def pedestal(room):
    """A veneer over the unlit tapered foot in build_boss.table, below the skirt.
    Every horizontal section follows the same eight mitres and taper as the original.
    """
    layout = json.loads((OUT.parent / "boss_layout.json").read_text())
    outline = np.array(layout["chunks"][0]["poly"], float)
    edge = np.roll(outline, -1, axis=0) - outline
    outward = np.column_stack((edge[:, 1], -edge[:, 0])) / np.linalg.norm(edge, axis=1)[:, None]
    previous = np.roll(outward, 1, axis=0)
    mitre = (outward + previous) / (1 + np.sum(outward * previous, axis=1))[:, None]
    rim = outline - mitre * 0.5
    center = rim.mean(0)

    def ring(y, lip):
        p = center + (rim - center) * (1 + (y + 0.4) / 15.2) + mitre * lip
        return np.column_stack((p[:, 0], np.full(len(p), y), p[:, 1]))

    brass, wine, blue = ink("c59658"), ink("744359"), ink("534d77")
    panel_top = -2.52
    profile = [(-0.58, 0.07, MIDNIGHT), (-1.89, 0.07, wine), (-2.09, 0.24, brass),
               (-2.21, 0.24, wine), (-2.46, 0.2, brass), (panel_top, 0.11, blue),
               (-6.63, 0.11, brass), (-6.69, 0.21, wine), (-7.24, 0.25, brass),
               (-7.34, 0.29, WALNUT), (-7.76, 0.32, MIDNIGHT), (-8, 0.43, MIDNIGHT)]
    for (y, lip, paint), (h, lip_end, _) in zip(profile, profile[1:]):
        top, bottom = ring(y, lip), ring(h, lip_end)
        for i in range(len(outline)):
            a, b, c, d = top[i-1], top[i], bottom[i], bottom[i-1]
            room.add([a, b, c, d], [(0, 1, 2), (0, 2, 3)],
                     [paint*0.85, paint*0.72, paint*1.04, paint], (WOOD, 0))
            if y != panel_top:
                continue
            # A pin and a raised star on each dark panel, tipped to match its slope.
            right = (a - b) / np.linalg.norm(a - b)
            normal = np.cross(b - a, d - a)
            normal /= np.linalg.norm(normal)
            basis = np.column_stack((right, np.cross(normal, right), normal))
            badge = Kit()
            big = np.linalg.norm(b - a) > 5.0
            r = 1.24 if big else 0.78
            disc(badge, (0, 0, 0.03), r, MIDNIGHT, count=24)
            disc(badge, (0, 0, 0.055), r*0.9, brass, inside=r*0.84, count=24)
            star(badge, (0, 0, 0.09), r*0.67, brass)
            if big:
                span = np.linalg.norm(c - d) / 2 - 0.28
                for s in (-1, 1):
                    panel(badge, (s*(span+r)/2, 0, 0.045), span-r, 0.068, OAK)
                    disc(badge, (s*span, 0, 0.09), 0.13, brass, count=10)
            room.merge(badge, basis, (a+b+c+d)/4)


class Pools:
    """Static window warmth, soft contact shadows and projected moonlight, packed into RGB.
    A 20 cm texel in the original floor's space. No light probes or runtime point lights.
    """
    def __init__(self):
        # Four samples per texel keep the angled window bars smooth at grazing angles.
        self.rgb = np.zeros((1024, 1024, 3), dtype=float)
        self.axis = (np.arange(1024) + 0.5) * (100.0 / 1024) - 50

    def pool(self, channel, at, radii, strength, yaw=0, square=False):
        x, z = at
        span = np.linalg.norm(radii) * 1.7
        a, b = np.searchsorted(self.axis, [x - span, x + span])
        c, d = np.searchsorted(self.axis, [z - span + 5, z + span + 5])
        dx = self.axis[None, a:b] - x
        dz = self.axis[c:d, None] - z - 5
        si, co = math.sin(yaw), math.cos(yaw)
        u = (dx * co - dz * si) / radii[0]
        v = (dx * si + dz * co) / radii[1]
        if square:
            weight = np.clip((1.2 - np.maximum(np.abs(u), np.abs(v))) / 0.4, 0, 1)
            weight = weight * weight * (3 - 2 * weight)
        else:
            weight = np.maximum(0, 1 - (u * u + v * v) * 0.45) ** 2
        self.rgb[c:d, a:b, channel] += weight * strength

    def ground(self, x, z, w, d, yaw, warmth=0, round_base=False):
        self.pool(1, (x + 0.18, z + 0.28), (w * 0.74, d * 0.83), 0.68, yaw)
        if round_base:
            self.pool(1, (x, z), (w * 0.57, d * 0.57), 1.46)
        else:
            self.pool(1, (x, z), (w * 0.56, d * 0.59), 1.0, yaw, True)
        if warmth:
            for s in (-1, 1):
                p = turn(yaw) @ (w * 0.26 * s, 0, d * 0.5 + 1.35)
                self.pool(0, (x + p[0], z + p[2]), (w * 0.39, 3.3), warmth * 0.5, yaw)
                # Two soft bars of amber light within the wider pool.
                for mullion in (-1, 1):
                    q = p + turn(yaw) @ (mullion*0.36, 0, 0.54)
                    self.pool(0, (x + q[0], z + q[2]), (0.28, 1.42), warmth*0.35, yaw, True)

    def finish(self):
        # Match the existing props in build_boss.attic. Movable toys never touch this floor.
        for obj in [(-15, -14, 7, 5, 0.4), (15.5, -13, 6, 5, -0.3),
                    (-17, 4, 6, 4.5, 1.2), (18, 3, 5, 6, 0.3),
                    (-10.5, -20, 3.4, 3.4, 0.5), (11.5, -21, 3.4, 3.4, -0.3),
                    (14.2, -19.5, 2.6, 2.6, 0.9), (-25.5, -36, 7.3, 4.7, 0.45, 1.0)]:
            self.ground(*obj)
        for x, z, r in [(-20.5, -7, 3.8), (19.5, -6, 3.1), (25, -36, 5.0)]:
            self.pool(1, (x, z), (r, r), 1.35)
        # Retain the two original bands of moonlight beside the toybox.
        dx = self.axis[None, :]
        dz = self.axis[:, None] - 5
        for x, z, height, value in [(-19, -17, 2.6, 1.0), (-19, -11, 2.6, 1.0), (10, -19, 3.4, 0.8)]:
            for i in range(2):
                edge = np.maximum(abs(dx + 0.45 * dz - x - 6.6 * i) - 2.9, abs(dz - z) - height)
                self.rgb[:, :, 2] += np.clip(0.5 - edge / 0.7, 0, 1) * value
        for side in (-1, 1):
            for step in (-1, 1):
                for k in (-1, 1):
                    self.pool(2, (23 * side, 17 * step + k * 2.3), (4.6, 1.9), 0.43, 0.35 * side, True)
        # The round window above the station has a wooden cross in it.
        u = (dx - 8 + (dz - 20) * 0.28) / 7.2
        v = (dz - 20) / 5.3
        outer = np.clip((1 - u*u - v*v) * 5, 0, 1)
        bars = np.clip(np.minimum(np.abs(u), np.abs(v)) * 13 - 0.15, 0, 1)
        self.rgb[:, :, 2] += outer * (0.15 + 0.55 * bars)
        # A soft line in the dust below each railway sleeper.
        track = np.hypot(dx, (dz + 2) / 0.72)
        self.rgb[:, :, 1] += np.clip(1.4 - abs(track - 13.8), 0, 1) * 0.55
        self.pool(1, (0, -0.4), (7.5, 5.6), 1.4)
        wall = np.maximum(np.abs(dx), np.abs(dz + 5))
        self.rgb[:, :, 1] += np.clip((wall - 33) / 11, 0, 1) ** 2

    def save(self, path):
        # Store data values exactly, with no display transform or colour profile.
        def chunk(tag, data):
            return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data))
        light = np.clip(self.rgb, 0, 1).reshape(512, 2, 512, 2, 3).mean(axis=(1, 3))
        warm = light[:, :, 0]
        for axis in (0, 1):
            warm[:] = warm * 0.58 + (np.roll(warm, 1, axis) + np.roll(warm, -1, axis)) * 0.21
        rows = np.rint(light * 255).astype("uint8")
        payload = b"".join(b"\0" + row.tobytes() for row in rows)
        header = struct.pack(">2I5B", 512, 512, 8, 2, 0, 0, 0)
        path.write_bytes(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", header)
                         + chunk(b"IDAT", zlib.compress(payload, 9)) + chunk(b"IEND", b""))


def night_window(kit, x, y, radius, seed, round_top=False):
    """Blue through a cut in the wood. A crescent above the station, pines to the sides."""
    rng = np.random.default_rng(seed)
    r = radius
    arch = TAU if round_top else math.pi
    sill = -r if round_top else -1.45 * r
    # The sky is inset within the frame. Hand-paint the colour falloff on its vertices.
    sky = Kit()
    for i in range(6):
        disc(sky, (0, 0, 0), r * (i + 1) / 6, NAVY, count=36, inside=r * i / 6, arc=arch)
    if not round_top:
        panel(sky, (0, sill * 0.5, 0), 2 * r, -sill, NAVY)
    v, f, _, _ = sky.arrays()
    uv = v[:, :2] / r
    top = np.clip((uv[:, 1] + 1) * 0.5, 0, 1)[:, None]
    paint = (1 - top) * ink("5997c7") + top * ink("1e326e")
    if round_top:
        paint += ink("adc9ee") * (0.43 * np.exp(-np.sum((uv - (-0.27, 0.31))**2, axis=1) * 9))[:, None]
    kit.add(v + (x, y, 0.47), f, paint, (SKY, 0))
    for i in range(22):
        u, h = rng.uniform(-0.98, 0.98), rng.uniform(-0.75, 0.95)
        if math.hypot(u, h) < 0.94 and (not round_top or math.hypot(u + 0.27, h - 0.31) > 0.28):
            star(kit, (x + u*r, y + h*r, 0.51), r * rng.uniform(0.01, 0.034), CHALK, SKY, 4)
    if round_top:
        # Two arcs meeting at their tips, with no painted disc covering the glow.
        t = np.linspace(-1, 1, 21)
        a = 2.00 * t
        b = 1.36 * t
        outer = np.stack((-np.cos(a), np.sin(a)), -1)
        inner = np.stack((outer[0, 0] - 0.93 * (np.cos(b) - np.cos(b[0])),
                          np.sin(b) * np.sin(2.0) / np.sin(1.36)), -1)
        p = np.vstack((outer, inner)) * r * 0.235
        moon = np.column_stack((p, np.zeros(len(p)))) @ turn(roll=0.38).T
        n = len(t)
        tris = [(i, i + n, i + 1) for i in range(1, n - 1)]
        tris += [(n + i, n + i + 1, i + 1) for i in range(n - 2)]
        kit.add(moon + (x - 0.27*r, y + 0.31*r, 0.55), tris, ink("fff2c8"), (GLASS, 0))
    else:
        # A succession of little pines cut from two sheets of tinted card.
        for k in range(10):
            u = rng.uniform(-0.79, 0.79)
            h = rng.uniform(0.39, 1.09)
            z = 0.54 + k * 0.007
            pine_paint = ink("284376" if k < 5 else "17284e")
            for base, peak, spread in [(0, 0.52, 0.2), (0.31, 0.73, 0.16), (0.58, 1, 0.115)]:
                p = np.array([(u - spread, sill/r + h*base, 0), (u + spread, sill/r + h*base, 0),
                              (u, sill/r + h*peak, 0)])
                kit.add(p * r + (x, y, z), [(0, 1, 2)], pine_paint, (SKY, 0))
    # Turned wood, a raised lip and a fine brass reveal.
    for z, outer, inner, paint in [(0.70, 1.16, 0.99, MIDNIGHT), (0.78, 1.12, 1.01, EDGE),
                                    (0.84, 1.03, 0.993, OAK), (0.90, 1.10, 1.08, GOLD)]:
        disc(kit, (x, y, z), outer*r, paint, count=40, inside=inner*r, arc=arch)
    if not round_top:
        for sign in (-1, 1):
            box(kit, (x + sign * 1.067*r, y + sill/2, 0.67), (0.16*r, -sill, 0.64), EDGE)
            box(kit, (x + sign * 0.995*r, y + sill/2, 0.91), (0.04*r, -sill, 0.16), OAK)
        box(kit, (x, y + sill, 0.7), (2.46*r, 0.45, 1.5), EDGE)
    box(kit, (x, y + (sill + r)/2, 0.84), (0.25, r - sill, 0.24), MIDNIGHT)
    box(kit, (x, y, 0.84), (2*r, 0.23, 0.25), MIDNIGHT)
    box(kit, (x, y, 0.995), (2*r, 0.055, 0.075), OAK)
    if round_top:
        for sign in (-1, 1):
            box(kit, (x + sign * r * 0.61, y, 0.82), (0.15, 1.6*r, 0.2), MIDNIGHT)
        disc(kit, (x, y, 1.07), 0.55, OAK, inside=0.31)
        star(kit, (x, y, 1.11), 0.72, GOLD)


def timber(room):
    # Four continuous walls. The two gables meet the underside of the ridge.
    for end in (-1, 1):
        for side in (False, True):
            wall = Kit()
            for i in range(20):
                tint = (0.91, 1.04, 0.87, 0.97, 1.0)[i % 5]
                panel(wall, ((i - 9.5)*4.4, 0, 0), 4.41, 16.2, ink("504263") * tint)
                box(wall, ((i - 10)*4.4, 0.0, 0.07), (0.085, 16.2, 0.1), MIDNIGHT)
            for h, w, depth, paint in [(-7.35, 1.55, 1.27, BEAM), (-6.5, 0.2, 1.5, EDGE),
                                       (-3.4, 0.34, 0.66, BEAM), (7.7, 1.0, 1.32, BEAM),
                                       (7.23, 0.13, 1.4, EDGE)]:
                box(wall, (0, h, -0.35), (88, w, depth), paint)
            if side:
                for sign in (-1, 1):
                    night_window(wall, sign * 17, 1.4, 4.9, 82 + sign + 7 * end)
                posts = (-43, -30, -8, 8, 30, 43)
            else:
                wall.add([(-44, 8, 0), (44, 8, 0), (0, 33, 0)], [(0, 1, 2)], ink("463961"))
                if end == 1:
                    night_window(wall, -8, 4.5, 6.75, 311, True)
                    posts = (-43, -26, -17, 2, 20, 33, 43)
                else:
                    night_window(wall, 0, 3.5, 5.65, 722)
                    posts = (-43, -31, -14, 14, 31, 43)
            for x in posts:
                top = 8 if side else 33 - abs(x) * 25 / 44
                box(wall, (x, (top + FLOOR) / 2, 0.6), (1.04, top - FLOOR, 0.96), BEAM)
                box(wall, (x - 0.39, (top + FLOOR) / 2, 1.095), (0.09, top - FLOOR, 0.075), EDGE)
                for sign in (-1, 1):
                    plank(wall, (x, 3.1, 0.1), (x + sign * 4.1, 7.6, 0.1), 0.65, 0.64, BEAM)
                box(wall, (x, 3.35, 1.06), (1.26, 0.55, 0.18), MIDNIGHT)
                disc(wall, (x, 3.35, 1.18), 0.135, OAK, count=8)
            if side:
                room.merge(wall, turn(-end * math.pi/2), (end * 44, 0, -5))
            else:
                room.merge(wall, turn(0 if end < 0 else math.pi), (0, 0, -5 + end*44))
    for sign in (-1, 1):
        a, b = (sign*44.5, 7.8, -5), (0, 33, -5)
        plank(room, a, b, 0.65, 88.5, ink("382f52"))
        for z in (-48, -35, -23, -13, 3, 13, 25, 38):
            plank(room, (sign*44, 7.7, z), (0, 32, z), 1.4, 1.1, BEAM)
            plank(room, (sign*44, 7.0, z), (0, 31.3, z), 0.14, 1.15, EDGE)
            if z not in (-23, 13):  # Brace against the timber uprights, never the glass.
                plank(room, (sign*43.3, 1.85, z), (sign*34, 13.2, z), 0.73, 0.72, BEAM)
    box(room, (0, 31.3, -5), (2, 2.7, 88), BEAM)


def sash(house, x, y, z, w, h, light):
    panel(house, (x, y, z), w + 0.28, h + 0.25, WALNUT)
    if light is not None:
        # A honey glow caught under the mullions, falling off towards the lintel.
        foot = light * 0.78 + CHALK * 0.22
        head = light * (0.65, 0.5, 0.32)
        panel(house, (x, y, z + 0.035), w, h, [foot, foot, head, head], GLASS)
    else:
        panel(house, (x, y, z + 0.035), w, h, NAVY)
    panel(house, (x, y, z + 0.08), 0.08, h, MIDNIGHT)
    panel(house, (x, y + 0.09, z + 0.08), w, 0.09, MIDNIGHT)
    box(house, (x, y - h/2 - 0.08, z + 0.13), (w + 0.43, 0.14, 0.37), CHALK)


def gable(kit, y, width, depth, rise, wall, roof):
    """The sawn end grain is a triangle. Two planks overhang it like the cover of a book."""
    w, d = width/2, depth/2
    for s in (-1, 1):
        kit.add([(-s*w, y, s*d), (s*w, y, s*d), (0, y + rise, s*d)],
                [(0, 1, 2)], [wall*0.66, wall*0.88, wall*0.39])
        a, b = (s*(w+0.42), y - rise*0.42/w, 0), (0, y+rise, 0)
        plank(kit, a, b, 0.28, depth + 0.74, roof)
        plank(kit, (*a[:2], d + 0.39), (*b[:2], d + 0.39), 0.16, 0.07, CHALK)
    box(kit, (0, y + rise + 0.06, 0), (0.31, 0.32, depth + 0.86), roof * 0.8)


def awning(kit, x, y, z, w, paint):
    for i in range(7):
        stripe = paint if i % 2 == 0 else CHALK
        a = x + (i - 3)*w/7
        box(kit, (a, y - 0.17, z + 0.43), (w/7, 0.12, 1.04), stripe, turn(pitch=0.41))
        panel(kit, (a, y - 0.52, z + 0.93), w/7, 0.28, stripe)


def facade(kit, width, height, z, paint):
    """Paint a little reflected light onto the wood by the windows, shade under the eaves."""
    xs = np.array([-0.5, -0.41, -0.28, -0.14, 0, 0.14, 0.28, 0.41, 0.5]) * width
    ys = [0.33, 1.69, 2.78] + ([3.14, height-1.24] if height >= 5 else []) + [height-0.28, height]
    x, y = np.meshgrid(xs, ys)
    near = np.exp(-((np.abs(x) - width*0.28)**2 + (y - 1.69)**2))
    if height >= 5:
        near += np.exp(-((np.abs(x) - width*0.24)**2 + (y - height + 1.24)**2))
    tint = np.clip(np.minimum(y * 0.9, (height - y) * 2 + 0.32), 0.39, 1)
    tint *= np.clip(1.19 - np.abs(x) / width, 0.64, 1)
    colour = tint[:, :, None] * paint + near[:, :, None] * np.array([0.28, 0.09, 0.014])
    v = np.column_stack((x.ravel(), y.ravel(), np.full(x.size, z)))
    faces = []
    n = len(xs)
    for i in range(len(ys)-1):
        for j in range(n-1):
            a = i*n+j
            faces.extend([(a, a+1, a+n+1), (a, a+n+1, a+n)])
    kit.add(v, faces, colour.reshape(-1, 3))


def cottage(room, pools, x, z, width, h, index):
    house = Kit()
    yaw = math.atan2(-x, -z) + [-0.18, 0.04, 0.19][index % 3]
    wall, roof = [(BERRY, NAVY), (TEAL, BERRY), (OAK, PLUM), (PLUM, TEAL),
                  (ink("6184b7"), WALNUT)][index % 5]
    d = 1.95
    box(house, (0, h/2, 0), (width, h, 2*d), wall)
    facade(house, width, h, d + 0.018, wall)
    box(house, (0, 0.18, 0), (width + 0.4, 0.39, 2*d + 0.4), WALNUT)
    rise = width * [0.48, 0.34, 0.61][index % 3]
    gable(house, h, width, 2*d, rise, wall, roof)
    side = -1 if index % 2 else 1
    stack = width * 0.29 * side
    box(house, (stack, h + rise*0.57, -0.72), (0.8, rise, 0.9), BERRY)
    box(house, (stack, h + rise*1.07, -0.72), (1.05, 0.35, 1.15), WALNUT)
    panel(house, (0, 1.42, d + 0.04), 1.43, 2.35, CHALK)
    panel(house, (0, 1.37, d + 0.08), 1.16, 2.18, roof)
    disc(house, (0.35, 1.28, d + 0.12), 0.09, GOLD, count=8)
    if index % 3 != 1:
        disc(house, (0, h + rise*0.34, d + 0.02), 0.62, WALNUT)
        disc(house, (0, h + rise*0.34, d + 0.055), 0.45, LAMPS[index % 4], GLASS)
    else:
        star(house, (0, h + rise*0.32, d + 0.04), 0.8, GOLD, GLASS)
    for i, s in enumerate((-1, 1)):
        sash(house, s*width*0.29, 1.69, d+0.05, width*0.18, 1.46, LAMPS[(i + index) % 4])
        if h >= 5:
            light = LAMPS[(i + index + 1) % 4] if (i + index) % 3 else None
            sash(house, s*width*0.24, h - 1.24, d+0.05, width*0.2, 1.32, light)
        side_window = Kit()
        sash(side_window, 0, 1.76, width/2+0.05, 1.15, 1.49, LAMPS[(index + 2) % 4])
        house.merge(side_window, turn(s*math.pi/2))
    if h >= 5:
        box(house, (0, 3.05, 0), (width + 0.2, 0.19, 2*d + 0.24), CHALK)
    if index % 4 == 0:
        awning(house, 0, 2.93, d, width - 0.35, roof)
    room.merge(house, turn(yaw), (x, FLOOR, z))
    pools.ground(x, z, width, 2*d, yaw, 1.0)


def station(room, pools):
    """A pair of little ticket windows under a brass clock. Hands at ten past ten."""
    house = Kit()
    at = (-8, FLOOR, 29)
    yaw = math.atan2(8, -29)
    for s in (-1, 1):
        wing = Kit()
        box(wing, (0, 2.21, 0), (5.7, 4.42, 4.4), BERRY)
        facade(wing, 5.7, 4.42, 2.22, BERRY)
        box(wing, (0, 0.3, 0), (5.9, 0.62, 4.9), TEAL)
        gable(wing, 4.42, 5.7, 4.4, 1.67, BERRY, TEAL)
        star(wing, (0, 4.75, 2.24), 0.57, GOLD)
        for i in range(3):
            sash(wing, (i-1)*1.56, 1.88, 2.25, 1.14, 1.79, LAMPS[i % 2])
        awning(wing, 0, 3.68, 2.23, 5.35, BERRY)
        for i in (-1, 1):
            turned(wing, (2.34*i, 0, 3), [(0.23, 0), (0.23, 0.54), (0.13, 0.63),
                   (0.13, 2.9), (0.27, 3.21)], CHALK, 8)
        house.merge(wing, at=(s*5.1, 0, -0.42))
    box(house, (0, 5.52, 0), (4.7, 11.04, 5.28), TEAL)
    for y, w, h, paint in [(0.4, 5.28, 0.8, WALNUT), (4.45, 4.94, 0.33, CHALK),
                          (6.71, 5.1, 0.31, GOLD), (11.04, 5.27, 0.42, CHALK)]:
        box(house, (0, y, 0), (w, h, w + 0.58), paint)
    for s in (-1, 1):
        box(house, (s*2.19, 5.72, 2.67), (0.24, 10.6, 0.26), BERRY)
        panel(house, (s*0.85, 2.1, 2.7), 1.59, 3.25, WALNUT)
        sash(house, s*0.85, 2.72, 2.76, 1, 1.4, LAMPS[0])
        star(house, (s*0.85, 1.24, 2.8), 0.31, GOLD)
    for i in range(3):
        star(house, ((i-1)*1.21, 5.55, 2.7), 0.65 if i == 1 else 0.41, LAMPS[1], GLASS)
    gable(house, 11.25, 4.75, 5.28, 2.64, TEAL, BERRY)
    for i in range(3):
        box(house, (0, 11.86 + i*0.29, 2.72), (1.9 - 0.32*i, 0.17, 0.26), WALNUT)
    turned(house, (0, 13.85, 0), [(0.19, 0), (0.11, 1.09), (0.22, 1.22)], GOLD)
    star(house, (0, 15.57, 0.06), 0.85, GOLD)
    for z, r, paint, kind in [(2.69, 2.03, MIDNIGHT, WOOD), (2.75, 1.91, GOLD, WOOD),
                             (2.81, 1.72, WALNUT, WOOD), (2.86, 1.54, LAMPS[1], GLASS)]:
        disc(house, (0, 8.92, z), r, paint, kind, 32)
    for i in range(12):
        theta = i * TAU/12
        d = np.array([math.sin(theta), math.cos(theta), 0])
        p = np.array([0, 8.92, 2.94])
        plank(house, p + d * (1.1 if i % 3 == 0 else 1.22), p + d * 1.43, 0.118, 0.09, WALNUT)
    plank(house, (0, 8.92, 3.02), (-0.79, 9.54, 3.02), 0.2, 0.085, MIDNIGHT)
    plank(house, (0, 8.92, 3.03), (1.03, 9.51, 3.03), 0.13, 0.085, MIDNIGHT)
    disc(house, (0, 8.92, 3.14), 0.2, BERRY, count=12)
    box(house, (0, 0.17, 0.43), (16.77, 0.35, 6.62), OAK)
    room.merge(house, turn(yaw), at)
    pools.ground(at[0], at[2], 16.5, 6.1, yaw, 1.22)


def mill(room, pools):
    """The four sails share a pin. The shader turns just these vertices about the X axis."""
    model = Kit()
    at = (32, FLOOR, 3)
    turned(model, (0, 0, 0), [(2.91, 0), (2.8, 1.2), (2.15, 8.85), (2.15, 10.15)], CHALK, 16)
    for y, r, h in [(0, 3, 0.54), (4.3, 2.61, 0.4), (8.25, 2.31, 0.31)]:
        turned(model, (0, y, 0), [(r, 0), (r, h), (r-0.25, h)], TEAL, 16)
    turned(model, (0, 10, 0), [(2.15, 0), (2.88, 0.1), (2.68, 0.45),
           (1.35, 1.27), (0.21, 2.61), (0, 2.77)], BERRY, 16)
    turned(model, (0, 12.54, 0), [(0.15, 0), (0.4, 0.36), (0.28, 0.71), (0, 0.88)], GOLD)
    panel(model, (0, 2.04, 2.86), 1.68, 2.97, PLUM)
    box(model, (0, 0.57, 2.84), (2.05, 0.22, 0.76), OAK)
    star(model, (0, 2.24, 2.91), 0.61, GOLD, GLASS)
    for k in (-2, -1, 0, 1, 2):
        row = Kit()
        sash(row, 0, 6.36, 2.48, 0.92, 1.78, LAMPS[k % 3])
        if k:
            sash(row, 0, 2.07, 2.8, 1.1, 1.78, LAMPS[0])
        model.merge(row, turn(k * math.pi/4))
    for i in range(4):
        boom = Kit()
        box(boom, (0, 2.18, 0), (0.175, 4.44, 0.19), OAK, kind=SAIL)
        for k in range(5):
            width = 0.72 + k*0.126
            box(boom, (width*0.5, 1.34+k*0.66, 0.02), (width, 0.61, 0.1),
                BERRY if k in (0, 4) else CHALK, kind=SAIL)
        model.merge(boom, turn(roll=i*math.pi/2 + 0.43), (0, 9.5, 2.91))
    disc(model, (0, 9.5, 3.15), 0.59, GOLD, SAIL)
    star(model, (0, 9.5, 3.24), 0.44, BERRY, SAIL)
    room.merge(model, turn(-math.pi/2), at)
    pools.ground(at[0], at[2], 5.75, 5.75, -math.pi/2, 0.84, round_base=True)


def pine(room, pools, x, z, h, tone):
    """A toy tree turned from three interlocking cones, on a little wooden foot."""
    p = (x, FLOOR, z)
    turned(room, p, [(h*0.13, 0), (h*0.13, h*0.08), (h*0.06, h*0.12), (h*0.06, h*0.25)], OAK, 8)
    profile = np.array([(0.06, 0.19), (0.32, 0.19), (0.16, 0.45), (0.25, 0.45),
                        (0.12, 0.68), (0.18, 0.68), (0, 1)]) * h
    paint = (TEAL, ink("4a8595"), ink("6cb493"))[tone % 3]
    shades = np.repeat([0.25, 1.16, 0.42, 1.04, 0.51, 0.99, 1.24], 9)
    turned(room, p, profile, shades[:, None] * paint, 9)
    pools.pool(1, (x, z), (0.42*h, 0.4*h), 0.86)
    pools.pool(1, (x, z), (0.19*h, 0.18*h), 0.79)


def balloon(room):
    """A paper balloon stitched from twelve gores, with a tiny woven basket."""
    model = Kit()
    profile = [(0.72, -3.44), (0.86, -3.13), (1.53, -2.33), (2.43, -1.18),
               (2.86, 0.10), (2.62, 1.51), (1.72, 2.56), (0.78, 2.97), (0.06, 3.04)]
    for i in range(12):
        a = np.linspace(i * TAU/12, (i+1)*TAU/12, 4)
        gores = []
        for r, h in profile:
            curve = r * np.array([0.97, 1.016, 1.016, 0.97])
            gores.extend(np.stack((np.cos(a)*curve, np.full_like(a, h), np.sin(a)*curve), -1))
        tris = []
        for j in range(len(profile) - 1):
            for k in range(3):
                n = j*4 + k
                tris.extend([(n, n + 4, n + 1), (n + 1, n + 4, n + 5)])
        model.add(gores, tris, (BERRY, GOLD, TEAL, CHALK)[i % 4], (MOBILE, 0))
        strap = [(r*0.976*math.cos(a[0]), h, r*0.976*math.sin(a[0])) for r, h in profile]
        tube(model, strap, 0.034, 4, OAK, (MOBILE, 0), caps=False)
    turned(model, (0, 0, 0), [(2.931, -0.02), (2.947, 0.16)], GOLD, 36, MOBILE)
    turned(model, (0, 0, 0), [(0.8, -3.56), (0.98, -3.31), (0.85, -3.22)], GOLD, 16, MOBILE)
    turned(model, (0, 3, 0), [(0.73, 0), (0.6, 0.22), (0.1, 0.32)], OAK, 12, MOBILE)
    turned(model, (0, -5.78, 0), [(0.67, 0), (0.86, 0.95), (0.87, 1.12)], OAK, 10, MOBILE)
    for h in (-5.56, -4.8):
        turned(model, (0, h, 0), [(0.88, 0), (0.9, 0.15)], GOLD, 10, MOBILE)
    turned(model, (0, -4.67, 0), [(0.22, 0), (0.31, 0.31), (0.18, 0.62), (0, 0.89)], LAMPS[0], 8, LANTERN)
    for a in np.linspace(0, TAU, 6, endpoint=False):
        x, z = 0.74*math.cos(a), 0.74*math.sin(a)
        tube(model, [(x, -4.8, z), (x*1.1, -3.4, z*1.1)], 0.035, 4, CHALK, (MOBILE, 0), caps=False)
    tube(model, [(0, 3.22, 0), (0, 12, 0)], 0.041, 5, CHALK, (MOBILE, 0), caps=False)
    room.merge(model, at=(-30, 3.35, 1))


def string(room, a, b, sag):
    cord = np.linspace(a, b, 15)
    cord[:, 1] -= sag * (1 - np.linspace(-1, 1, len(cord)) ** 2)
    tube(room, cord, 0.046, 4, WALNUT, caps=False)
    for i, p in enumerate(cord[1:-1:2]):
        paint = (LAMPS[0], ink("68d5c1"), LAMPS[1], ink("e67988"))[i % 4]
        turned(room, p, [(0, -0.48), (0.17, -0.29), (0.12, -0.08), (0, 0)], paint, 6, GLASS)


def mobiles(room):
    for side in (-1, 1):
        x = side*42.69
        for start, end in [(-35, -13), (-13, 3), (3, 25)]:
            string(room, (x, 6.9, start), (x, 6.9, end), 2.43)
        for i, z in enumerate((-23, -11, 13, 25)):
            x = side * (31 + (i % 2) * 2.3)
            height = (4.5, 2.4, 4.6, 2.35)[i]
            mobile = Kit()
            for j, (dx, dy, r) in enumerate([(-1.65, 1.65, 0.58), (0, 0, 1.14), (1.66, 1.1, 0.36)]):
                # Each thread is pinned to the same rafter, high above the cameras.
                tube(mobile, [(dx, dy + r * 0.73, 0), (dx, 15.3 - height, 0)],
                     0.03, 4, OAK, (MOBILE, 0), caps=False)
                star(mobile, (dx, dy, 0), r, GOLD if j == 1 else CHALK, MOBILE, roll=(i-2)*0.12)
            room.merge(mobile, turn(math.atan2(-x, -z)), (x, height, z))
    for start, end in [(-43, -33), (-33, -20), (-20, -2), (17, 26), (26, 43)]:
        string(room, (start, 6.8, 37.7), (end, 6.8, 37.7), 2.4)
    balloon(room)


def build():
    room, pools = Kit(), Pools()
    timber(room)
    station(room, pools)
    mill(room, pools)
    mobiles(room)
    # Leave breaks in the street so the projected window light can fall between the houses.
    for i, house in enumerate([
        (-33, -27, 5.4, 6.25), (-35, -18, 5.8, 4.33), (-32, -10, 5.3, 5.43),
        (-32, 8, 6.07, 5.8), (-34, 17, 5.1, 4.0), (-24, 29, 6.2, 6.25),
        (14, 31, 5.2, 4.63), (21, 29, 5.4, 6.21), (31, 24, 5.83, 6.0),
        (33, 16, 5.7, 4.8), (30, -9, 5.9, 5.36), (33, -18, 5.9, 6.4),
        (34, -28, 5.28, 4.2), (-13.5, -39, 5.1, 4.1), (13, -38, 5.9, 5.82)
    ]):
        cottage(room, pools, *house, i)
    for i, tree in enumerate([
        (-28, -19, 7.4), (-26, -15, 4.5), (-34, -3, 5.1), (-28, 15, 5.5), (-29, 22, 7.7),
        (-20, 24, 4.1), (-18, 26, 3.1), (4, 29, 4.1), (6, 32, 6.65), (17, 25, 3.0),
        (26, 16, 6.8), (24, 14, 3.9), (28, -3, 4.8), (28, -22, 6.5), (32, -35, 7.2),
        (-19, -32, 5.3), (-7, -37, 4.3), (6, -34, 5.52), (19, -35, 4.2)
    ]):
        pine(room, pools, *tree, i)
    pools.finish()
    # Keep the skyline beyond every camera boom. Only the trim beneath the stage comes closer.
    near = room.arrays()[0]
    assert np.linalg.norm(near[near[:, 1] < 10][:, [0, 2]], axis=1).min() > 23
    pedestal(room)
    # Remove the collapsed triangles at the north and south poles of turned pieces.
    v, f, c, uv = room.arrays()
    area = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])
    f = f[np.linalg.norm(area, axis=1) > 1e-7]
    assert np.all(np.isfinite(v)) and len(f) < 30000
    assert v[len(near):, 1].max() < -0.5
    clean = Kit()
    clean.add(v, f, c, uv)
    print(f"Loft: {len(v):,} vertices, {len(f):,} triangles, one surface.")
    return clean, pools


if __name__ == "__main__":
    import bpy
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mesh, light = build()
    export(str(OUT / "loft.glb"), [to_object("Loft", mesh, sharp=39, weighted=False)])
    light.save(OUT / "loft_light.png")
