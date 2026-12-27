"""Assembly frames, materials and pivots for the automaton hall.

All geometry is in Godot metres. Each local wall faces +Z into the building.
The origin of a wall is on its inner surface, at the height of the game deck.
"""
import math
import sys
from pathlib import Path

import numpy as np

GODOT = Path(__file__).resolve().parents[3]
# Share the NumPy modelling primitives and their Godot-to-Blender conversion.
_original_imports = sys.path[:]
sys.path.insert(0, str(GODOT / "art/adventure/cays"))
from trade import (Kit, TAU, block, clean, color, cord, drum, face, hoop, joist, mix,
                   noise, orb, rng, sheet, smooth, spin, turn, unit, vertex_normals)
sys.path[:] = _original_imports

# Lacquered wood, iron, blue enamel, brass and velvet.
INK = "1c1d33"
IRON = "343247"
STEEL = "535575"
MIDNIGHT = "283450"
MAHOGANY = "532d39"
WALNUT = "733a35"
CEDAR = "9e513a"
HONEY = "c87b45"
PLUM = "6e3349"
CHERRY = "a2363f"
RED = "dc5144"
ROSE = "f08365"
PETROL = "10465a"
DEEP = "195964"
TEAL = "208785"
MINT = "56b9a2"
COPPER = "ae5736"
BRONZE = "945130"
BRASS = "cd853f"
GOLD = "ecaa4e"
GILT = "ffd57b"
CREAM = "f4cb92"
IVORY = "ffe2ac"
GLOW = "ffae51"
MILK = "fff0bf"
# Author-only gloss weight (u) and emitted light (v). The bake replaces u
# with a daylight mask. No renderer-specific material data in the glTF.
WOOD = (.19, 0)
ENAMEL = (.61, 0)
METAL = (1, 0)
HOT = (0, 1)
FRONT = turn(pitch=math.pi/2)
SIDE = turn(roll=-math.pi/2)
IDENTITY = np.eye(3)
ZERO = (0, 0, 0)
UP = (0, 1, 0)
OUT = (0, 0, 1)
AX = 52.0
AZ = 47.0
FLOOR = -26.0
TOP = 44.8


def tones(*values):
    return np.stack([color(v) for v in values])


def number_list(v):
    """JSON pivots stay exact on orthogonal walls."""
    return np.round(np.asarray(v), 6).tolist()


class Hall:
    def __init__(self):
        self.parts = {}
        self.motion = {"spin": [], "swing": []}
        self.lamps = []
        self.sun = []
        self.north = Wall(self, "north", (0, 0, -AZ), 0, AX)
        self.south = Wall(self, "south", (0, 0, AZ), math.pi, AX)
        self.west = Wall(self, "west", (-AX, 0, 0), math.pi/2, AZ)
        self.east = Wall(self, "east", (AX, 0, 0), -math.pi/2, AZ)
        self.walls = (self.north, self.south, self.west, self.east)

    def add(self, name, model, at=ZERO, basis=IDENTITY):
        self.parts.setdefault(name, Kit()).merge(model, basis, at)

    def lamp(self, at, radius=6, power=.46, tint=GLOW):
        self.lamps.append((np.array(at), radius, power*color(tint)))

    def motor(self, name, pivot, axis, speed=0, amplitude=0, period=0):
        entry = dict(name=name, pivot=number_list(pivot), axis=number_list(axis))
        if period:
            self.motion["swing"].append(dict(entry, amplitude=amplitude, period=period))
        else:
            self.motion["spin"].append(dict(entry, speed=speed))

    def moving(self):
        return {m["name"]: m for motors in self.motion.values() for m in motors}


class Wall:
    def __init__(self, hall, name, origin, yaw, width):
        self.hall = hall
        self.name = name
        self.origin = np.asarray(origin)
        self.yaw = yaw
        self.basis = np.rint(turn(yaw))
        self.half = width

    def point(self, pos):
        return self.origin + self.basis @ pos

    def add(self, model, name=None, at=ZERO, basis=IDENTITY):
        self.hall.add(name or self.name, model, self.point(at), self.basis @ basis)

    def lamp(self, pos, radius=6, power=.46, tint=GLOW):
        self.hall.lamp(self.point(pos), radius, power, tint)

    def moving(self, model, name, pivot, basis=IDENTITY, **settings):
        self.add(model, name, pivot, basis)
        self.hall.motor(name, self.point(pivot), self.basis @ OUT, **settings)

    def shaft(self, start, end, width, tint):
        self.hall.sun.append((self.point(start), self.point(end), self.basis[:, 0], width, tint))


def outline(k, center, xy, paint, uv=(0, 0), back=False):
    pts = np.column_stack([xy, np.zeros(len(xy))])
    face(k, pts+center, paint, uv, back=back)


def pane(k, x, y, z, w, h, paint, uv=(0, 0)):
    a, b = w*.5, h*.5
    face(k, [(x-a,y-b,z), (x+a,y-b,z), (x+a,y+b,z), (x-a,y+b,z)], paint, uv)


def plaque(k, xy, center, depth, paint, sides=None, uv=WOOD):
    """A convex vertical plaque. The XY outline is counterclockwise."""
    x, y, z = center
    pts = np.column_stack([xy, np.zeros(len(xy))]) + [x,y,z-depth/2]
    front = pts + [0,0,depth]
    face(k, front, paint, uv)
    face(k, pts[::-1], paint, uv)
    sheet(k, np.stack([pts,front]), paint if sides is None else sides, uv, wrap=True, reverse=True)


def ring(k, at, radius, width, depth, paint, n=32, basis=FRONT, uv=METAL):
    h, r = depth*.5, radius-width
    spin(k, at, [(radius,-h), (radius,h), (r,h), (r,-h), (radius,-h)],
         paint, n, basis=basis, uv=uv)


def rim(k, at, radius, width, depth, paint=GOLD, n=32, basis=FRONT):
    """A chamfered metal ring with a dark rebate and a rubbed gold lip."""
    h, w, r = depth*.5, width, radius
    spin(k, at, [(r,-h), (r,h*.36), (r-w*.24,h), (r-w*.76,h),
                 (r-w,h*.4), (r-w,-h), (r,-h)],
         tones(BRONZE, paint, mix(paint,MILK,.29), paint, BRASS, BRONZE, BRONZE),
         n, basis=basis, uv=METAL)


def sunstar(k, at, radius, paint=GILT, peaks=5, inner=.47, uv=METAL, phase=0):
    a = np.arange(2*peaks)*math.pi/peaks + phase
    r = np.tile([radius, radius*inner], peaks)
    v = np.stack([-r*np.sin(a), r*np.cos(a), np.zeros_like(a)], -1)
    pts = np.vstack([v,[0,0,radius*.26]])
    tri = np.array([(i,(i+1)%(2*peaks),2*peaks) for i in range(2*peaks)])
    c = mix(paint, MILK, np.r_[np.tile([.2,0],peaks),.33])
    k.add(pts+at, tri, c, uv)


def tube_axis(vec):
    y = unit(np.array(vec, float))
    hint = [1,0,0] if abs(y[0])<.91 else [0,0,1]
    z = unit(np.cross(hint, y))
    return np.stack([np.cross(y,z), y, z], -1)


def collar(k, at, axis, r, length, paint=BRASS, n=9, uv=METAL):
    drum(k, at, r, length, paint, n, tube_axis(axis), uv)


def tube_path(path, radius, steps=4):
    points = np.asarray(path, float)
    out = [points[0]]
    for a,p,b in zip(points,points[1:],points[2:]):
        reach = min(np.linalg.norm(a-p)*.45, np.linalg.norm(b-p)*.45, radius)
        left, right = reach*unit(a-p), reach*unit(b-p)
        for t in np.linspace(0,1,steps+1):
            out.append(p+left*(1-t)**2+right*t*t)
    out.append(points[-1])
    return np.asarray(out)


def pipe(k, path, radius, paint=COPPER, *, fillet=2.66, n=8, couplings=True):
    p = tube_path(path, radius*fillet)
    cord(k, p, radius, paint, n, False, METAL)
    if couplings:
        for i,j in [(0,1),(-1,-2)]:
            axis = unit(p[j]-p[i])
            collar(k, p[i]+axis*radius*.4, axis, radius*1.31, radius*.84, GOLD, n)


def arc(k, at, radius, thickness, a, b, paint, n=16, sides=6, uv=METAL):
    t = np.linspace(a, b, n+1)
    v = np.stack([np.cos(t), np.sin(t), np.zeros_like(t)], -1)
    cord(k, v*radius+at, thickness, paint, sides, False, uv)


def arch_outline(r, h, n=18):
    """Counterclockwise, sill at y=0 and springing line at y=h."""
    a = np.linspace(0, math.pi, n+1)
    return np.column_stack([np.r_[r,r*np.cos(a),-r], np.r_[0,h+r*np.sin(a),0]])


def arch(k, at, r, h, paint, uv=(0,0), n=18):
    outline(k, at, arch_outline(r,h,n), paint, uv)


def archivolt(k, at, r, h, width, depth, paint, n=20, uv=WOOD):
    """A curved casing continuing down both jambs."""
    inner = arch_outline(r-width,h,n)
    outer = arch_outline(r,h,n)
    profiles = [(outer,0), (outer,depth), (inner,depth), (inner,0)]
    v = np.stack([np.column_stack([pts,np.full(len(pts),z)]) for pts,z in profiles])
    sheet(k, v+at, paint, uv, reverse=True)


def trim(k, at, dims, paint=GOLD, uv=METAL):
    block(k, at, dims, paint, uv=uv)
