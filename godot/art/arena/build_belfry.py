"""Lantern road behind Mossbell Ruins.
blender -b --factory-startup -P godot/art/arena/build_belfry.py -- godot/arena
Y up. The three materials share the level's existing light and fog. On the
pavilions UV.x is reserved for the amber parts that answer the real bell.
"""
import os
import sys
import math
import bpy
import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import Kit, TAU, ambient, cliff, export, lathe, rng, to_object, tree_of, turn, tube, vertex_normals
from ruins_parts import CORAL, tree

PINE = np.array([[.052, .14, .12], [.108, .217, .133], [.266, .295, .105]])
TEAL = (.046, .16, .185)
RUBY = (.49, .105, .047)
GOLD = (.84, .402, .062)
BEAM = (.152, .067, .039)
BRICK = (.54, .347, .237)
PLUM = (.255, .107, .085)
LIGHT = (.98, .457, .068)


def move(kit, shape, center, scale=1., yaw=0.):
    v, f, c, uv = shape.arrays()
    kit.add((v * scale) @ turn(yaw).T + np.asarray(center), f, c, uv)


def spin(kit, at, profile, colour, sides=12, light=0.):
    lathe(kit, profile, sides, colour, (light, 0), lambda v, a, k: v + np.array(at))


def eaves(kit, level, radius):
    """Six upturned corners. Bent sheet, raised ridges and small brass chimes."""
    def corner(a):
        return (.5 + .5*np.cos(6*a))**6

    def lift(v, a, k):
        r = np.linalg.norm(v[:, ::2], axis=1)
        # Flat faces between the ridges of the hip roof.
        flat = math.cos(math.pi/6) / np.cos((a % (TAU/6)) - math.pi/6)
        v[:, ::2] *= flat[:, None]
        v[:, 1] += corner(a) * r*r * .22
        return v * radius + [0, level, 0]

    profile = [(.23, .01), (.91, -.095), (1., -.075), (1., -.02), (.85, .01), (.58, .093),
               (.37, .20), (.22, .33), (.13, .47), (.06, .59), (.0, .61)]
    lathe(kit, profile, 36, TEAL, shape=lift)
    lathe(kit, [(1.004, -.072), (1.008, -.042), (1.002, -.015)], 36, GOLD, shape=lift)
    for a in np.linspace(0., TAU, 6, endpoint=False):
        ridge = np.array([[math.cos(a)*r, y+.015, math.sin(a)*r] for r,y in profile[3:-1]])
        path = lift(ridge, np.full(len(ridge), a), 0)
        tube(kit, path, .024*radius, 5, GOLD)
        point = path[0]
        spin(kit, point, [(.0, -.95), (.12, -.74), (.09, -.60), (.035, -.55), (.024, .01)], GOLD, 7, .22)
    spin(kit, [0, level+.55*radius, 0], [(.31, 0), (.28,.26), (.36,.41), (.15,.69), (.0,1.32)], GOLD)


def pavilion():
    kit = Kit()
    spin(kit, [0, 0, 0], [(3.9, -.48), (3.9, .14), (3.5, .29), (3.5, .63), (3.3, .78), (0,.78)], BRICK, 12)
    for a in np.linspace(0., TAU, 6, endpoint=False):
        foot = np.array([math.cos(a)*2.77, 0, math.sin(a)*2.77])
        spin(kit, foot, [(.39,.68), (.39, .94), (.29, 1.12), (.23, 4.6), (.32, 4.89), (.44, 5.02)], RUBY, 10)
        for y in [1.11, 4.35]:
            spin(kit, foot + [0, y, 0], [(.34, -.09), (.34, .09), (.22, .132)], GOLD, 10)
        for side in [-1,1]:
            tube(kit, [foot + [0, 3.56, 0], foot + [0, 4.9, 0] + turn(-a) @ [-.56, 0, side*1.08]], .15, 6, RUBY)
    spin(kit, [0, 0, 0], [(0,4.69), (3.37,4.69), (3.64,4.96), (3.64,5.26), (0,5.26)], PLUM, 6)
    eaves(kit, 5.5, 4.85)
    return kit


def echo_bell():
    kit = Kit()
    spin(kit, [0,0,0], [(1.1,-3.16), (1.45,-3.16), (1.49,-3.07), (1.48,-2.94), (1.31,-2.83),
                        (.98,-1.12), (.93,-.95), (.76,-.71), (.47,-.61), (.22,-.61), (.14,.02)], GOLD, 24, .17)
    for y,r in [(-1.2,1.04),(-2.37,1.27),(-2.75,1.34)]:
        spin(kit, [0,y,0], [(r-.04, -.082), (r, -.054), (r, .047), (r-.075, .082)], LIGHT, 24, .38)
    spin(kit, [0,0,0], [(0,-3.67), (.17,-3.61), (.21,-3.49), (.108,-3.29), (.08,-2.4)], BEAM)
    for a in np.linspace(0., TAU, 12, endpoint=False):
        at = [1.11 * math.cos(a), -1.78, 1.11 * math.sin(a)]
        spin(kit, at, [(0,-.134),(.155,0),(0,.148)], GOLD, 7)
    return kit


def pagoda(storeys):
    kit = Kit()
    spin(kit, [0,0,0], [(3.75,-.42), (3.75,.14), (3.5,.34), (3.28,.88), (0,.88)], BRICK, 8)
    for floor in range(storeys):
        foot = .88 + floor * 2.93
        radius = 2.24 - floor * .27
        spin(kit, [0,foot,0], [(radius,0), (radius,2.74), (radius*1.34,3.0)], RUBY, 6)
        for a in np.linspace(0., TAU, 6, endpoint=False):
            x = math.cos(a) * radius
            z = math.sin(a) * radius
            spin(kit, [x,foot,z], [(.19,.0), (.15,2.82), (.29,3.05)], GOLD, 7)
            p = np.array([math.cos(a+TAU/12),0,math.sin(a+TAU/12)]) * (.87 * radius)
            tube(kit, [p+[0,.77,0], p+[0,2.1,0]], .35, 5, LIGHT, (.45,0), squash=.65)
        eaves(kit, foot + 3.26, 4.18 - floor * .48)
    return kit


def waystone():
    kit = Kit()
    spin(kit, [0,0,0], [(.9,-.32),(.85,.23),(.58,.29),(.28,.67),(.21,1.25),
                        (.52,1.49),(.65,1.58),(.64,1.7),(.0,1.7)], BRICK, 8)
    for a in np.linspace(.5, TAU+.5, 4, endpoint=False):
        v = [.514*math.cos(a), 1.64, .514*math.sin(a)]
        spin(kit, v, [(.085,0),(.075,.95)], PLUM, 6)
    spin(kit, [0,0,0], [(.0,1.6),(.265,1.75),(.31,2.05),(.17,2.47),(.0,2.56)], LIGHT, 9, 1.)
    spin(kit, [0,0,0], [(0,2.44),(1.04,2.46),(1.02,2.61),(.63,2.7),(.2,3.02),
                        (.16,3.18),(.25,3.3),(0,3.61)], TEAL, 8)
    return kit


def lantern():
    kit = Kit()
    spin(kit, [0,0,0], [(.016, -1.4), (.055, -1.24), (.036, -1.08), (.207,-1.02),
                        (.217, -.97), (.164,-.93), (.16,-.32), (.23,-.26), (.204,-.19), (.023,-.19), (.023,0)], BEAM, 8)
    spin(kit, [0,0,0], [(.19,-.98),(.32,-.86),(.351,-.65),(.327,-.386),(.195,-.26)], LIGHT, 9, .81)
    return kit


def road(works, posts):
    light = lantern()
    for x,z,top,height in posts:
        spin(works, [x,top,z], [(.8,-.46),(.76,.26),(.5,.42),(.33,height-.6),(.74,height-.3),
                                (.71,height-.12),(.29,height),(.21,height+.26),(0,height+.42)], PLUM, 8)
        spin(works, [x,top+height,z], [(.57,-.39),(.81,-.27),(.76,-.16),(.43,-.11)], GOLD, 8)
    for i in range(1, len(posts)):
        first, second = [np.array([x,top+height-.53,z]) for x,z,top,height in posts[i-1:i+1]]
        distance = np.linalg.norm(first-second)
        sag = distance*.116
        def at(t):
            return (1-t)*first + t*second - np.array([0,4*sag*t*(1-t),0])
        tube(works, [at(t) for t in np.linspace(0,1,31)], .053, 5, BEAM)
        count = max(3, round(distance/2.68))
        for j in range(1, count):
            move(works, light, at(j/count), 1.18 if j%2 else .9)


def finish(kit, rays, reach, paint):
    v, f, c, uv = kit.arrays()
    ao = ambient(v, vertex_normals(v, f), tree_of([kit]), rays, reach)
    if paint:
        c *= (.43 + .57*ao)[:, None]
    else:
        c[:,0] = .18 + .82*ao
    kit.c = [c]
    return kit


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    stone, leaf, works = Kit(), Kit(), Kit()
    # The old islands end just past either shoulder of the arena. Shelves step
    # down to open patches of mist, then up to the distant monastery.
    posts = [(-30,3,-2.5,6.), (-29,21,0.,7.1), (-14.6,31,-1.8,5.6),
             (15.4,32,-1.2,6.6), (32,19,-.25,7.2), (32,0,-2.,6.3)]
    road(works, posts)
    move(works, pavilion(), (0,-.69,43.), 1.50)
    for x, z, y, size, storeys in [(-51,-11,1,1.05,2), (47,33,3.1,1.2,2), (-39,55,6.3,1.21,1), (20,68,6.85,1.49,3)]:
        move(works, pagoda(storeys), (x,y,z), size, math.atan2(-x,-z))
    marker = waystone()
    for x,z,y in [(4.2,26.4,-4.2), (25,20.1,-4.45), (-20,17.6,-3.95)]:
        move(works, marker, (x,y,z), 1.07, math.atan2(-x,-z))
    islands = [(0,43,-.69,8.9,0),(-51,-11,1,6.45,1),(47,33,3.1,8.65,1),(-39,55,6.3,8.8,1),
               (20,68,6.85,10.3,1),(-31,34,-1.9,5.5,2),(50,2,0,6.2,3),
               (-48,12,1.3,7.3,3), (-19,67,4.5,7.4,3), (31,52,2.4,6.6,2), (52,-17,2.,6.8,1),
               (64,-5,5.4,7.2,0), (-36,0,-3.25,3,1), (4.2,26.4,-4.2,1.7,0),
               (25,20.1,-4.45,2.5,0), (-20,17.6,-3.95,1.7,0)]
    islands.extend((x,z,top,r,trees) for (x,z,top,_),r,trees in zip(posts, [2.6,4.8,3.4,3.,4.35,3.3], [0,1,0,0,1,0]))
    for i, (x,z,top,radius,trees) in enumerate(islands):
        size = max(1.,radius / 4.)
        # The mist hides the bottom. A coarser spacing still catches the
        # same strata as the existing islands, with fewer hidden faces.
        outline = rng(305+i)
        poly = [[x + math.cos(a) * radius * outline.uniform(.82, 1.15),
                 z + math.sin(a) * radius * outline.uniform(.82, 1.15)] for a in np.linspace(0, TAU, 9, endpoint=False)]
        cliff(stone,np.array(poly),top,-8.4,305+i,taper=.64,spacing=1.21*size,
              lumps=.5*size,rise=.55,inset=.05,tint=.38)
        random = rng(24233+i)
        for k in range(trees):
            a = (k + .65) * TAU / trees + random.uniform(-.6,.6)
            d = radius * random.uniform(.38 if trees>1 else .64,.78)
            at = (x+math.cos(a)*d, top-.14, z+math.sin(a)*d)
            height = random.uniform(3.81,5.25)*size**.72
            puffs = tree(Kit(),leaf,at,height,555+i*4+k,149,size=.9*size,
                         palette=PINE if (i+k)%3 == 0 else CORAL)
            # At this distance only the trunk and the main branches read.
            mid = np.asarray(at) + [.12, height*.32, .04]
            tip = np.asarray(at) + [-.10, height*.62, -.21]
            tube(works, [at,mid,tip], np.array([.122,.066,.043])*height, 7, BEAM)
            for target, _ in puffs[::2]:
                tube(works, [mid, (mid + target)*.5 + [0,.15,0], target], np.array([.043,.025,.009])*height, 5, BEAM)
    objects = [to_object("Steps", finish(stone,12,2.5,False), 49),
               to_object("Orchard", leaf, 180, False),
               to_object("Pavilions", finish(works,12,2.1,True), 41),
               to_object("Echo", finish(echo_bell(),16,1.7,True), 42)]
    for obj in objects:
        print(obj.name, len(obj.data.polygons), "triangles")
    export(os.path.join(sys.argv[sys.argv.index("--")+1], "meshes/belfry.glb"), objects)


if __name__ == "__main__":
    main()
