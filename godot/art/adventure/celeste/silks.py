"""World frames, wind, lights and dyes for the last kingdom, in Godot metres."""
import math
from pathlib import Path
import sys

import numpy as np

HERE = Path(__file__).resolve().parent
# Use the atrium's joinery and the cays' geometric primitives unchanged.
_original = sys.path[:]
sys.path.insert(0, str(HERE.parent/"loft"))
from workshop import (GODOT, FRONT, IDENTITY, UP, OUT, ZERO, TAU, Kit, arch, arch_outline,
                      archivolt, block, clean, color, cord, drum, face, hoop, joist, mix, noise,
                      number_list, orb, outline, pane, plaque, ring, rng, sheet, smooth, spin,
                      sunstar, tones, turn, unit, vertex_normals)
sys.path[:] = _original

# The moonlit side of the same colours used on the throne box and mantle.
INK = "1c183c"
BLACKBERRY = "241a45"
NAVY = "25305d"
INDIGO = "38457f"
WISTERIA = "7975b5"
LILAC = "ad97d4"
BLUE = "648bc3"
PLUM = "522868"
PORT = "681f49"
AMETHYST = "8354a5"
IRIS = "9771c4"
MAUVE = "ae77aa"
VIOLET = "713b9b"
SHELL = "efd7d0"
PEARL = "ffeaba"
PARCHMENT = "d7b0a8"
PINK = "f49b9e"
CORAL = "f47274"
RUBY = "df3054"
CRIMSON = "ae244e"
ROSE = "eb5d79"
CHERRY = "8a2a4e"
WALNUT = "5f3047"
BRICK = "934345"
CARAMEL = "d1774d"
COPPER = "be5d4f"
BRONZE = "9e5743"
BRASS = "d3844c"
HONEY = "f4ad54"
GOLD = "ffca6a"
GILT = "ffe195"
LIGHT = "fff4c1"
GLOW = "ffad61"
DEEP = "20355e"
JADE = "217b87"
PATINA = "36a69f"
TEAL = "39ccc0"
MINT = "9bf1d2"
ICE = "ccfff1"

# U carries positive gloss or negative free cloth displacement during
# modelling. On export U holds only the cloth weight, V is lamp energy.
WOOD = (.166,0)
SATIN = (.357,0)
CHINA = (.651,0)
METAL = (1,0)
WARM = (0,.423)
LIT = (0,.627)
HOT = (0,.86)


def polar(angle, radius=1, y=0):
    """Around a local tower. Zero faces the camera, positive turns right."""
    a,r,h = np.broadcast_arrays(angle,radius,y)
    return np.stack([r*np.sin(a),h,r*np.cos(a)],-1)


def compass(bearing, radius=1, y=0):
    """World bearing in degrees, north at −Z and east at +X."""
    a,r,h = np.broadcast_arrays(np.radians(bearing),radius,y)
    return np.stack([r*np.sin(a),h,-r*np.cos(a)],-1)


def breeze(weight):
    w = np.asarray(weight)
    return np.stack([-np.clip(w,0,1),0*w],-1)


def lathe(radius, y):
    return np.stack(np.broadcast_arrays(radius,y),-1)


def walkway(k,path,width,height,pigment):
    """Contiguous timber segments fitted to the grade of a suspension deck."""
    side = unit(np.cross(path[-1]-path[0],UP))*(width/2)
    high = np.array([0,height/2,0])
    for j,(p,q) in enumerate(zip(path,path[1:])):
        dye = pigment[j%len(pigment)]
        top = np.array([p-side,p+side,q+side,q-side])+high
        bottom = top-2*high
        face(k,top,dye,WOOD)
        face(k,bottom[::-1],dye,WOOD)
        for a,b in ((1,2),(3,0)):
            face(k,[top[b],top[a],bottom[a],bottom[b]],dye,WOOD)
        if j==0:
            face(k,[top[1],top[0],bottom[0],bottom[1]],dye,WOOD)
        if j==len(path)-2:
            face(k,[top[3],top[2],bottom[2],bottom[3]],dye,WOOD)


class Sky:
    def __init__(self):
        self.parts = {}
        self.lights = []
        self.motion = {"spin":[],"swing":[]}

    def add(self, name, model, pos=ZERO, basis=IDENTITY):
        self.parts.setdefault(name, Kit()).merge(model,basis,pos)

    def site(self, name, bearing, radius, y=0, yaw=0):
        return Site(self,name,compass(bearing,radius,y),turn(math.radians(yaw-bearing)))

    def light(self, p, spread=7, power=.63, paint=GLOW):
        self.lights.append((np.array(p),spread,power*color(paint)))

    def motor(self, name, pivot, axis, speed=0, amplitude=0, period=0):
        data = dict(name=name,pivot=number_list(pivot),axis=number_list(unit(np.array(axis))))
        if period:
            self.motion["swing"].append(dict(data,amplitude=amplitude,period=period))
        else:
            self.motion["spin"].append(dict(data,speed=speed))

    def moving(self):
        return {m["name"]:m for family in self.motion.values() for m in family}


class Site:
    """A group facing inwards, with all moving parts exported at their neutral positions."""
    def __init__(self, sky, name, position, basis):
        self.sky = sky
        self.name = name
        self.position = position
        self.basis = basis

    def at(self, offset):
        return self.position+np.asarray(offset) @ self.basis.T

    def add(self, k, pos=ZERO, basis=IDENTITY, name=None):
        self.sky.add(name or self.name,k,self.at(pos),self.basis @ basis)

    def light(self, p, spread=7, power=.63, paint=GLOW):
        self.sky.light(self.at(p),spread,power,paint)

    def moving(self, name, k, pos, axis=UP, basis=IDENTITY, hinge=ZERO, **timing):
        self.add(k,pos,basis,name)
        self.sky.motor(name,self.at(np.add(pos,hinge)),self.basis @ axis,**timing)
