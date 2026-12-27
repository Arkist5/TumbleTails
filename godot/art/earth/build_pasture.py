"""The far side of Rumblestone Rise. Y up. No collisions.
Run blender -b --factory-startup -P godot/art/earth/build_pasture.py -- godot/levels/earth
The long fields, woods and terraces share one mesh. Four stone sheep use the same
model with different transforms. UV.x marks the grass, the head and the eyelids.
"""
import math
import os
import sys
import bpy
import numpy as np

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "../arena"))
from kit import (Kit, TAU, ambient, export, fbm, lathe, noise, rng, smooth, to_object,
                 tree_of, tube, turn, vertex_normals)
from ruins_parts import leaf

PINE = np.array([.073, .24, .158])
BARK = np.array([.171, .099, .059])
GRASS = np.array([.335, .54, .067])
ROSE = np.array([.91, .50, .58])
CLIFF = np.array([.32, .23, .177])
EYE = np.array([.026, .014, .018])
WOOL = np.array([.516, .656, .176])
FACE = np.array([.412, .322, .215])
HORN = np.array([.652, .305, .051])

# x, z, top, radii, side shelves, grove (0 clear for the animals, 1 green, 2 blossom)
PASTURE = [
    (-29., -8., -2.3, 3.12, 4, 1), (-25., 5.2, -3.75, 2.96, 5, 0),
    (-28.6, 18., .06, 3.6, 6, 2), (-16.6, 26.2, -2.4, 4.5, 5, 0),
    (-8., 37.5, -1.57, 3.55, 5, 1), (1.9, 30.5, -3.25, 4., 5, 0),
    (14.5, 30., .33, 3.62, 4, 2), (23., 19.5, -2.27, 3.68, 5, 1),
    (31., 7., -.87, 4., 6, 0), (31.4, -8., -2.28, 3.67, 4, 1),
]


def ball(kit, at, size, colour, sides=10, rings=6, group=0., rotation=np.eye(3)):
    profile = [(math.cos(a), math.sin(a)) for a in np.linspace(-math.pi/2, math.pi/2, rings+1)]
    lathe(kit, profile, sides, colour, (group,0), lambda v, a, k: (v * size) @ rotation.T + np.array(at))


def hills(kit):
    # The original valley mesh finishes at z=60. The inside of the new bowl
    # runs down below it, then rolls back up into a succession of blue ridges.
    width, depth = 138, 34
    a,r = np.meshgrid(np.linspace(-2.72,2.72,width), np.linspace(17,193,depth))
    x, z = np.sin(a)*r, np.cos(a)*r
    plan = np.stack([x, r*0, z], -1)
    eroded = fbm(plan, .019, 4, 105)
    coast = np.abs(fbm(plan, .037, 3, 220))
    height = -37 + smooth(24, 68, r) * 32 + smooth(71,180,r)*18
    height += (17*eroded + 8*coast) * smooth(28,67,r)
    height -= (1 - smooth(.02, .32, np.abs(a-.27))) * 8.8
    # Sink back into the field the original camera could see. The edge of
    # the mesh must be below the valley, never drawn against the sky.
    height -= smooth(1.97,2.72,np.abs(a))*65
    height -= smooth(168,192,r)*77
    height += 7.2 * np.sin(.085*r + eroded*2.5) * smooth(45,100,r)
    v = np.stack([x, height, z], -1).reshape(-1,3)
    shade = .78 + .16*noise(v, .074, 122)
    pasture = np.array([.357,.51,.099])
    woods = np.array([.063,.221,.149])
    amount = smooth(-.14,.17,fbm(v,.053,3,312))[:,None]
    hue = pasture + (woods-pasture)*amount
    mist = smooth(63,168,r).ravel()[:,None]
    hue = hue * (1 - mist) + np.array([.157,.305,.327])*mist
    index = np.arange(len(v)).reshape(depth,width)
    a,b,c,d = index[:-1,:-1].ravel(),index[:-1,1:].ravel(),index[1:,1:].ravel(),index[1:,:-1].ravel()
    kit.add(v, np.vstack([np.stack([a,d,b],-1),np.stack([d,c,b],-1)]), hue*shade[:,None],(.57,0))
    for i, (x,y,z) in enumerate(v):
        if not (-11 < y < 8. and 49 < r.ravel()[i] < 98) or i % 2 == 0:
            continue
        pine(kit,(x,y-1.65,z),1.8 + (i%7)*.49,500+i)


def pine(kit, root, height, seed):
    rand = rng(seed)
    hue = (PINE * rand.uniform(.72,1.16)) + rand.uniform(0,.065)*np.array([1.,.92,0.])
    profile = [(.07,-.12), (.275,.12), (.137,.37), (.224,.33), (.094,.61), (.154,.56), (.003,1.)]
    def crown(v,a,k):
        v[:,1] += .05*np.sin(a*3+seed)*np.sin(k*1.7)
        return v*[1.,1.,1.]*height + root
    lathe(kit,profile,6,hue,(0,0),crown)


def grove(kit, at, size, pink, seed):
    rand = rng(seed)
    hue = ROSE if pink else np.array([.249,.473,.121])
    base = np.array(at)
    reach = base + np.array([.12,1.88,.03])*size
    tube(kit,[base+[0,-.08,0], base+[-.21*size,.83*size,0], reach],
         np.array([.271,.21,.11])*size,7,BARK)
    for i in range(6):
        a = i*1.22 + seed
        d = rand.uniform(.68,1.19) if i else 0.
        head = reach + np.array([math.sin(a)*d,1.46 if i==0 else rand.uniform(.18,.84),math.cos(a)*d])*size
        tube(kit, [base+[0,.92*size,0],head], np.array([.096,.055])*size,5,BARK)
        ball(kit,head,np.array([1.,.91,1.])*size*rand.uniform(.83,1.2),
             hue*rand.uniform(.68,1.13),8,4,.2)
        nest = head + np.array([math.sin(a),.12,math.cos(a)])*.63*size
        ball(kit,nest,np.array([.66,.62,.58])*size,hue*rand.uniform(.72,1.13),7,4,.2)
        # A spray of pointed leaves softens the silhouette of the crown.
        foliage = Kit()
        for _ in range(32):
            normal = rand.normal(0,1,3)
            normal /= np.linalg.norm(normal)
            position = head + normal*size*rand.uniform(.78,.96)
            direction = normal + rand.uniform(-.38,.38,3) - [0,.71,0]
            leaf(foliage,position,direction,normal,size*rand.uniform(.22,.46),size*.225,hue*rand.uniform(.65,1.27),0.,0.)
        v,f,c,_ = foliage.arrays()
        kit.add(v,f,c,(.2,0))


def meadow(kit, x,z,top,size,seed,animal=False):
    rand = rng(seed)
    # Rounded hexagons with chipped lips and the same layers of earth as the arena.
    profile, colours = [], []
    angle = math.pi/6
    heights = [top-.49]
    while heights[-1] > -14:
        heights.append(heights[-1] - rand.uniform(2.08,3.92))
    for j in reversed(range(len(heights)-1)):
        low, high = heights[j+1], heights[j]
        wide = size*rand.uniform(.89,1.04)
        hue = CLIFF * rand.uniform(.56,1.05)
        profile += [(.86*wide,low), (wide,low+.36), (wide,high-.31), (.82*wide,high+.07)]
        colours += [hue*.62, hue*.95, hue, hue*.62]
    profile += [(.96*size,top-.58), (size,top-.36), (.96*size,top-.10), (.89*size,top), (.57*size,top), (0,top+.01)]
    green = GRASS * rand.uniform(.8,1.13)
    colours += [green*.36,green*.60,green,green,green*(.85 if animal else 1.),green*(.39 if animal else 1.)]
    def bend(v,a,k):
        v = v @ turn(angle).T
        # Stacks are faceted, but their stone bands have slightly different profiles.
        v[:, ::2] *= (1.0 + .043*noise(v, .66, seed))[:,None]
        v[:,1] += noise(v,.33,seed+46)*.34*smooth(top-.38,top-1.1,v[:,1])
        return v + [x,0,z]
    lathe(kit,profile,6,np.repeat(colours,6,axis=0),(.35,0),shape=bend)
    if top > -5.8:
        for k in range(2):
            bearing = math.atan2(-x,-z) + rand.uniform(-.82,.82)
            out = np.array([math.sin(bearing),0,math.cos(bearing)])
            side = np.array([-out[2],0,out[0]])
            start = np.array([x,top-.16,z]) + size*.94*out
            fall = rand.uniform(1.48,2.92)
            path = [start + side*.11*math.sin(8*t) + [0,-fall*t,0] for t in np.linspace(0,1,7)]
            tube(kit,path,np.linspace(.18,.036,7),5,PINE)
            for j, at in enumerate(path):
                for sign in [-1,1]:
                    direction = side * sign + [0,-.84,0] + .26*out
                    size_at = .68 - .047*j
                    leaf(kit, at, direction, out, size_at, size_at*.85, PINE*rand.uniform(.92,1.71),0.,0.)
    if top > -5.:
        for i in range(5):
            a = rand.uniform(0,TAU)
            p = np.array([x,top,z]) + np.array([math.sin(a),0,math.cos(a)]) * rand.uniform(.62,.84)*size
            ball(kit,p,[.23,.112,.23],green*rand.uniform(.54,1.04),6,3)
            if i%2 == 0:
                ball(kit,p+[.05,.136,0],.109, (.91,.82,.35) if i else (1.,.71,.66),5,3)


def terrace(kit, index, land):
    x,z,top,size,sides,trees = land
    random = rng(186+index)
    meadow(kit,x,z,top,size,1028+index,not trees)
    if trees:
        grove(kit,(x,top-.04,z),random.uniform(1.3,1.86),trees==2,610+index)
    for j in range(sides):
        a = j*TAU/6 + index * math.pi/3
        d = size*1.62
        cx,cz = x + d*math.sin(a), z + d*math.cos(a)
        rise = random.uniform(2.1,6.3)
        radius = random.uniform(.69,.97)*size
        meadow(kit,cx,cz,top-rise,radius,1113+index*6+j)
        if j%2 == 0:
            for k in range(3):
                dx,dz = math.sin(k*2.) * radius*.36, math.cos(k*2.) * radius*.36
                pine(kit,(cx+dx,top-rise-.12,cz+dz),random.uniform(2.,4.12),1221+index*18+3*j+k)
        elif j == 1 and top-rise > -4:
            grove(kit,(cx,top-rise-.04,cz),1.02,trees==1,731+index)


def ram():
    kit = Kit()
    # The head nods around the base of the neck, independently of the fleece.
    for side in [-1,1]:
        for front in [-1,1]:
            point = (side*.39,0.,front*.62)
            lathe(kit,[(.115,-.04),(.181,.03),(.187,.51),(.114,.75)],8,FACE,shape=lambda v,a,k: v+point)
            lathe(kit,[(.19,.0),(.2,.12),(.165,.19)],8,EYE,shape=lambda v,a,k: v+point)
    ball(kit,[0,1.03,-.21],[.91,.87,1.34],WOOL*.85,14,9)
    for i in range(9):
        a = i*TAU/9
        p = np.array([math.sin(a)*.667,1.04+math.cos(a*3)*.11,math.cos(a)*.88-.25])
        ball(kit,p,[.381,.51,.506],WOOL*(.76+.11*math.sin(a*2)),8,5)
        ball(kit,p*[.72,.31,.71]+[0,1.12,-.1],[.412,.434,.50],WOOL*(.92+.14*math.sin(a*3)),8,5)
    ball(kit,[0,1.46,-.19],[.69,.54,1.08],WOOL,10,6)
    ball(kit,[0,1.46,.99],[.725,.715,.62],FACE,16,10,1.)
    ball(kit,[0,1.28,1.45],[.54,.352,.317],(.69,.497,.32),12,8,1.)
    ball(kit,[0,1.37,1.746],[.136,.074,.075],EYE,8,5,1.)
    for s in [-1,1]:
        # Curled strata of sandstone just behind the ears.
        path, thick = [], []
        for a in np.linspace(-.35,5.72,26):
            r = .60 - a*.072
            path.append([s*(.776+math.sin(a)*r), 1.771+math.cos(a)*r, .93+.123*a])
            thick.append(.209-.024*(a+.45))
        tube(kit,path,thick,8,HORN,(1.,0.))
        ball(kit,path[0],.191,HORN,8,5,1.)
        ball(kit,path[-1],.066,HORN,7,4,1.)
        ear = turn(.18*s,0,s*.43)
        ball(kit,[s*.84,1.34,1.015],[.34,.167,.18],FACE,9,6,1.,ear)
        ball(kit,[s*.339,1.619,1.558],[.108,.132,.078],EYE,10,6,2.)
        ball(kit,[s*.315,1.659,1.628],[.038,.038,.025],(.95,.95,.78),7,4,2.)
        lid = [(s*(.34+.14*t),1.605+.057*t*t,1.594-.05*t) for t in np.linspace(-1.,1.,7)]
        tube(kit,lid,[.014,.022,.034,.037,.033,.022,.014],6,EYE,(3.,0.))
        ball(kit,[s*.49,1.40,1.425],[.12,.06,.055],(.665,.29,.20),8,5,1.)
        ball(kit,[s*.31,2.006,1.102],[.36,.26,.358],WOOL,10,6,1.)
    ball(kit,[0,2.105,1.23],[.365,.268,.392],WOOL*1.07,10,6,1.)
    tube(kit, [(t*.138,1.168+.058*t*t,1.755-.01*t*t) for t in np.linspace(-1.,1.,7)], .017,6,EYE,(1.,0.))
    return kit


def shade(kit, reach, rays=10):
    v,f,c,uv = kit.arrays()
    ao = ambient(v,vertex_normals(v,f),tree_of([kit]),rays,reach)
    c *= (.38+.62*ao)[:,None]
    kit.c = [c]
    return kit


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    village = Kit()
    for i, patch in enumerate(PASTURE):
        terrace(village,i,patch)
    v,_,_,_ = village.arrays()
    # A stray branch or misplaced pine must never reach into a camera path.
    assert np.linalg.norm(v[:,::2],axis=1).min() > 16.4
    shade(village,2.13)
    hills(village)
    objects = [to_object("Terraces",village,45),to_object("Baa",shade(ram(),.52,16),61)]
    for obj in objects:
        print(obj.name,len(obj.data.polygons),"triangles")
    export(os.path.join(sys.argv[sys.argv.index("--")+1],"meshes/pasture.glb"),objects)


if __name__ == "__main__":
    main()
