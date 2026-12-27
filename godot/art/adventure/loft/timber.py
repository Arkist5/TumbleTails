"""Walkways, walnut structural arches and turned balusters around the atrium."""
import numpy as np

from workshop import (BRASS, BRONZE, CEDAR, COPPER, CREAM, DEEP, ENAMEL, GOLD, HONEY, INK, IRON,
                      Kit, MAHOGANY, METAL, MIDNIGHT, PETROL, PLUM, TEAL, WALNUT, WOOD, block,
                      color, drum, joist, noise, orb, pipe, sheet, spin, trim, turn)

LOW = -17.9
GALLERY = -7.6
CROWN = 29.4


def bays(wall):
    """The opening at the centre is wider to frame each automaton."""
    extra = 1 if wall.name in ("north","south") else 0
    return np.array([-43-extra,-27-extra,-11-extra,11+extra,27+extra,43+extra],float)


def wallboards(k,wall):
    width = wall.half+.34
    y = np.array([-27,-24,-18.7,-16.9,-13,-9.2,-6,-4.1,-.18,1.3,6.8,13.4,
                  20.4,26.9,29.2,30.8,34.9,39.2,42.1,45.9])
    x = np.linspace(-width,width,45)
    xx,yy = np.meshgrid(x,y)
    v = np.stack([xx,yy,xx*0],-1)
    tints = [INK,IRON,PETROL,INK,IRON,PLUM,MAHOGANY,IRON,MIDNIGHT,MAHOGANY,
             WALNUT,MAHOGANY,CEDAR,PLUM,MAHOGANY,INK,PETROL,DEEP,IRON,MIDNIGHT]
    c = color(tints)[:,None]
    c = c*(.9+.11*noise(v+[0,0,7],3.6,120)+.09*np.cos(7*xx))[...,None]
    sheet(k,v,c,reverse=True)
    for y,w,d,tint in [(-23.6,1.61,1.37,PETROL),(-12.91,.38,1.02,COPPER),
                       (1.344,.361,1.74,MAHOGANY),(1.44,.211,1.87,HONEY),
                       (31.2,.62,1.18,CEDAR),(40.8,1.01,1.56,MAHOGANY),
                       (42.38,2.16,2.31,WALNUT),(43.52,.38,2.53,BRASS)]:
        if wall.name=="south" and 0<y<2:
            # Leave the rear of the turntable open for the ponies.
            for s in (-1,1):
                block(k,(s*(width+8.4)*.5,y,d*.5-.01),(width-8.4,w,d),tint)
        else:
            block(k,(0,y,d*.5-.01),(width*2,w,d),tint)
    for side in (-1,1):
        x = side*(wall.half-1.41)
        block(k,(x,9.13,1.58),(4.42,71.8,4.82),MAHOGANY)
        pipe(k,[(x-side, -23.6,4.15),(x-side,42.8,4.15)],.61,n=8)
        for y in (-17.6,-8.4,1.64,16.2,27.8,37.1,42):
            drum(k,(x-side,y,4.15),.81,.54,BRONZE,8,uv=METAL)


def pier(k,x,j):
    """Deep fluted columns catch warm light on alternating enamel faces."""
    basis = turn(.15 if j%2 else -.15)
    block(k,(x,9.34,1.57),(2.55,69.48,3.22),MAHOGANY,bevel=.24)
    v = [(.98,-25.98), (1.21,-21.2), (1.18,-17.6), (.99,-11.3),
         (1.19,-9.1), (1.34,-7.9), (1.09,-7.3), (1.03,.9),
         (1.26,1.94), (1.02,2.67), (.91,11.84), (.88,23.82),
         (.91,26.7), (1.22,27.3), (1.42,28.7), (1.07,29.8),
         (.88,30.4), (.87,38.6), (1.23,40.5), (1.71,41.56)]
    paint = [INK,DEEP,IRON,PETROL,TEAL,GOLD,DEEP,PETROL,
             BRASS,TEAL,DEEP,PETROL,TEAL,BRASS,GOLD,DEEP,
             PETROL,DEEP,HONEY,WALNUT]
    spin(k,(x,0,3.18),v,paint,8,basis=basis,uv=ENAMEL)
    for y,r in [(-16.41,1.19),(-.59,1.2),(3.11,1.156),(24.3,1.11),(39.62,1.19)]:
        drum(k,(x,y,3.19),r,.354,GOLD if y>0 else BRONZE,8,uv=METAL)
    # Two fine inlays continue the loose flutes up to the rail.
    for side in (-1,1):
        block(k,(x+side*.958,14.74,3.24),(.14,23.43,.12),BRASS,uv=METAL)
    if j in (1,4):
        path = [(x,-17.6,3.81),(x,-17.6,5.74),(x,2.62,5.74),
                (x,3.58,4.8),(x,26.21,4.8),(x,26.21,3)]
        pipe(k,path,.421,fillet=2.3)
        for y in (-13.17,-4.26,.46,10.8,19.87):
            drum(k,(x,y,5.74 if y<3 else 4.8),.535,.48,BRASS,8,uv=METAL)


def balusters(k,a,b,y,z):
    # Slender waists and cuffs keep the cream rail legible from far below.
    n = round((b-a)/1.43)
    for j,x in enumerate(np.linspace(a,b,n+1)):
        if j in (0,n) or j==n//2:
            block(k,(x,y+1.01,z),(.424,2.14,.413),PETROL)
            trim(k,(x,y+1.93,z),(.54,.23,.55),BRASS)
            orb(k,(x,y+2.25,z),(.249,.304,.249),GOLD,6,3,uv=METAL)
        else:
            spin(k,(x,y,z),[(.158,.27),(.22,.51),(.102,.82),(.191,1.39),(.107,1.72)],
                 [HONEY,CREAM,CREAM,CREAM,HONEY],5)
    block(k,((a+b)/2,y+1.756,z),(b-a,.26,.34),CREAM,uv=WOOD)
    block(k,((a+b)/2,y+.259,z),(b-a,.218,.24),HONEY)


def balcony(k,wall,level):
    upper, main = level==CROWN, level==GALLERY
    edge = 8.81 if main else (5.83 if upper else 6.74)
    posts = bays(wall)
    end = posts[-1]+1.74
    beam = 1.66 if main else 1.12
    for y,d,height,shade in [(-beam*.48,edge,beam,MAHOGANY),
                             (-beam*.72,.33,.26,BRONZE if upper else CEDAR),
                             (-.496,.23,.64,DEEP if main else WALNUT),
                             (-.18,.44,.16,GOLD)]:
        front = d<1
        z = edge-.07 if front else edge*.5-.11
        block(k,(0,level+y,z),(end*2,height,d),shade,uv=METAL if shade==GOLD else WOOD)
    for j,(a,b) in enumerate(zip(posts,posts[1:])):
        if main and j!=2:
            balusters(k,a+.45,b-.45,level,edge-.31)
        elif upper:
            trim(k,((a+b)/2,level+1.47,edge-.13),(b-a,.247,.264),BRASS)
            for x in np.linspace(a,b,7,endpoint=False):
                drum(k,(x,level+.765,edge-.13),.108,1.54,TEAL,5,uv=ENAMEL)
        else:
            # A low tread at the loading bay. A clear view of the pendulum.
            trim(k,((a+b)/2,level+.16,edge-.51),(b-a,.32,.76),PETROL,ENAMEL)
    for x in posts:
        block(k,(x,level-beam*.69,(edge+2.41)*.5),(1.18,beam*.9,edge-1.92),WALNUT)
        joist(k,(x,level-beam-3.74,3.65),(x,level-beam+.16,edge-.28),.82,.87,CEDAR)
        if main:
            # Large through-bolts against the dark face of the balcony.
            block(k,(x,level-.87,edge-.09),(1.59,1.67,.84),DEEP,bevel=.12,uv=ENAMEL)
            orb(k,(x,level-.81,edge+.32),(.441,.441,.25),BRASS,8,3,uv=METAL)


def build(hall):
    for wall in hall.walls:
        k = Kit()
        wallboards(k,wall)
        for j,x in enumerate(bays(wall)):
            pier(k,x,j)
        for level in (LOW,GALLERY,CROWN):
            balcony(k,wall,level)
        wall.add(k)
