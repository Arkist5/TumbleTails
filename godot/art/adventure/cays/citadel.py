"""Giltspur Fort. Honey-stone ramparts, the King's colours and a tiny ferry landing."""
import math

import numpy as np

from trade import (BAMBOO, CHESTNUT, CORAL, CORD, GOLD, HONEY, HOT, IVORY, LEMON, PITCH, TAU,
                   WINE, Kit, block, color, drum, face, hoop, joist, mix, orb, rng, sheet, spin,
                   turn)
from islets import pennant
from palms import palm, thicket
from shoals import LIME, RED, REEF, Shore, mound, rock, scree
from treasure import FRONT
from verandas import pane

SAND = "efc189"
STONE = "d89461"
HEWN = "a35948"
SHADE = "653c4e"
CORNICE = "ffe0a6"


def crown(k, at, scale=1):
    """A stylised crown patch with three embroidered points."""
    x,y,z = at
    def edge(points):
        return np.asarray(points)*[scale,scale,0]+at
    face(k,edge([(-.68,-.38,0),(.68,-.38,0),(.84,.04,0),(-.84,.04,0)]),LEMON)
    for s in (-1,0,1):
        px,py = (.94*s,.55 if s else .87)
        face(k,edge([(.51*s-.29,0,0),(.51*s+.29,0,0),(px,py,0)]),LEMON)
        orb(k,(x+scale*px,y+scale*py,z),(.13*scale,)*3,LEMON,6,3)
    pane(k,x,y-.58*scale,z,1.32*scale,.19*scale,GOLD)


def colours(k,x,y,z,scale=1):
    """A gold-fringed tabard hangs out below a stone ledge."""
    m=Kit()
    rod=turn(roll=math.pi/2)
    drum(m,(0,0,0),.143,3.32,HONEY,7,rod)
    for i in (-1,1):
        orb(m,(1.67*i,0,0),(.194,)*3,GOLD,6,4)
    xz=np.linspace(-1,1,9)
    # All folds share their meeting edges, including the dovetailed fringe.
    knots=np.array([0,.29,.73,.89,.95,1])[:,None]
    xx=1.31*xz[None,:]+knots*.096
    yy=knots*(-5.26+1.06*np.abs(xz))
    zz=.14+.083*np.cos(5.3*xz)+knots*knots*.23
    uv=np.stack([np.broadcast_to(knots**4*.22,xx.shape),xx*0],-1)
    v=np.stack([xx,yy,zz],-1)
    c=mix(CORAL,WINE,.45-.34*np.cos(5.3*xz))
    sheet(m,v[:5],c[None,:,:],uv[:5],back=True)
    sheet(m,v[4:],GOLD,uv[4:],back=True)
    crown(m,(0,-2.14,.32),.91)
    k.merge(m,np.eye(3)*scale,(x,y,z))


def arch(k,x,base,z,w,wall,trim,ink,bars=False):
    """Arched wooden doors or a warm light in a sentry window."""
    half=w/2
    def curved(radius):
        arc=np.linspace(0,math.pi,13)
        xx=np.r_[1,np.cos(arc),-1]
        yy=np.r_[-wall,radius*np.sin(arc),-wall]
        return np.stack([x+xx*radius,base+wall+yy,np.full_like(xx,z)],-1)
    outer=curved(half*1.28)
    inner=curved(half)
    face(k,outer,trim)
    face(k,inner+[0,0,.047],ink,(0,0) if bars else (0,.39))
    if bars:
        for t in np.linspace(-.8,.8,6):
            h=wall+half*math.sqrt(1-t*t)
            pane(k,x+t*half,base+h*.5,z+.069,.085,h,mix(ink,"4b2540",.68))
        for i in (0,1):
            yy=base+wall*(.19+.78*i)
            block(k,(x,yy,z+.18),(w*.96,.24,.21),SHADE)
            for side in (-1,1):
                drum(k,(x+side*half*.78,yy,z+.317),.106,.1,GOLD,7,FRONT)
        hoop(k,(x,base+wall*.54,z+.27),.354,.099,GOLD,10,FRONT,5)
        drum(k,(x,base+wall*.54+.33,z+.267),.174,.27,GOLD,8,FRONT)
        for i in range(1,12,2):
            face(k,np.array([inner[i],outer[i],outer[i+1],inner[i+1]])+[0,0,.087],SAND)
        block(k,(x,base+wall+half*1.18,z+.14),(.63,.84,.29),CORNICE)
    else:
        pane(k,x,base+wall*.59,z+.085,.119,wall+half*.56,HEWN)
        pane(k,x,base+wall*.95,z+.081,w,.13,HEWN)
        block(k,(x,base-.072,z+.02),(w*1.46,.22,.31),CORNICE)


def battery(k,at,yaw=0):
    gun=Kit()
    block(gun,(0,0,0),(2.37,2.04,.38),HEWN,bevel=.141)
    block(gun,(0,0,.09),(1.93,1.59,.42),PITCH,bevel=.122)
    # Bulb, taper and flared muzzle with a deep blue bore.
    tube=Kit()
    profile=[(.81,.07),(.81,.39),(.68,.51),(.56,1.91),(.68,2.13),
             (.67,2.41),(.61,2.51),(.42,2.51),(.39,2.24),(.39,1.99),(0,1.98)]
    spin(tube,(0,0,0),profile,[PITCH,"3b5472","345064","345064",GOLD,BAMBOO,
                               GOLD,LEMON,PITCH,"171e37","131b2f"],14,basis=FRONT)
    drum(tube,(0,0,.71),.692,.18,GOLD,10,FRONT)
    gun.merge(tube,turn(0,-.15))
    k.merge(gun,turn(yaw),at)


def masonry(k,y0,height,radius,seed,shade=SAND):
    """Uneven brick picks over a darker base and a shaded band at the top."""
    rand=rng(seed)
    n=20
    a=np.arange(n)*TAU/n
    h=np.array([0,.14,.25,.52,.78,.91,.96,1])[:,None]
    x=radius*np.cos(a)[None,:]*(1.1-.10*np.minimum(h*2,1))
    z=radius*np.sin(a)[None,:]*(1.1-.10*np.minimum(h*2,1))
    v=np.stack([x,np.broadcast_to(y0+h*height,x.shape),z],-1)
    c=color([HEWN,STONE,shade,shade,shade,STONE,HEWN,SAND])[:,None,:]
    sheet(k,v,c*rand.uniform(.94,1.06,(1,n,1)),wrap=True)
    for i in range(27):
        y=rand.uniform(.23,.883)
        r=radius*(1.1-.10*min(y*2,1))+.036
        a=rand.uniform(-1.46,1.46)
        s=rand.uniform(.134,.326)
        x,z=r*math.sin(a),r*math.cos(a)
        w=rand.uniform(.46,1.26)
        height_brick=rand.uniform(.27,.48)
        segment=np.array([[-w,-height_brick,0],[w,-height_brick,0],
                          [w,height_brick,0],[-w,height_brick,0]])*.5
        face(k,segment @ turn(a).T+[x,y0+y*height,z],
             mix(shade,HEWN if i%2 else IVORY,s))


def bastion(radius,height,seed,banner=False,lookout=False):
    k=Kit()
    masonry(k,-2.14,height+2.14,radius,seed)
    drum(k,(0,height*.24,0),radius*1.069,.54,CORNICE,20)
    drum(k,(0,height*.24-.43,0),radius*1.08,.36,HEWN,20)
    for i,a in enumerate((-.87,0,.87)):
        at=turn(a) @ [0,height*.59,radius]
        if lookout:
            casement=Kit()
            arch(casement,0,-1.04,.071,1.17,1.87,HEWN,"ffd475")
            k.merge(casement,turn(a),at)
        elif banner and i==1:
            colours(k,0,height-.54,radius+.49,1.16)
        else:
            battery(k,at,a)
    spin(k,(0,height,0),[(radius-.13,-1.01),(radius+.51,-.53),(radius+.55,-.13),
                          (radius+.55,.34),(radius+.29,.41),(0,.41)],
         [HEWN,SAND,CORNICE,CORNICE,BAMBOO,HEWN],20)
    for i in range(11):
        angle=(i+.5)*TAU/11
        x,z=(radius+.046)*math.sin(angle),(radius+.046)*math.cos(angle)
        block(k,(x,height+.86,z),(radius*.33,1.41,1.04),CORNICE if i%3 else SAND,
              turn(angle),.126)
    return k


def cupola(k,r,h,scale=1):
    """A coral-tiled little roof with a lifted brim and a gold weather knob."""
    shade=["92364c","d5414b","f06546","f75149","eb4d45"]
    for i,(a,b) in enumerate([(1.24,.83),(.945,.54),(.65,.21)]):
        spin(k,(0,h+.86*i*scale,0),[(0,-.34),(a*r,-.18),(a*r,.058),
             ((b+.09)*r,.5*scale),(b*r,1.14*scale)],shade,18)
    drum(k,(0,h+2.54*scale,0),.32*scale,1.34*scale,HEWN,9)
    orb(k,(0,h+3.46*scale,0),(.52*scale,)*3,GOLD,10,5)


def bell_tower():
    k=Kit()
    r=4.38
    masonry(k,-2.41,15.25,r,76,"ffd797")
    for y,ink,h,extra in [(3.46,STONE,.73,.19),(4.02,CORNICE,.41,.21),
                         (10.04,HEWN,.53,.1),(10.51,CORNICE,.46,.36),
                         (12.43,GOLD,.97,.21)]:
        drum(k,(0,y,0),r+extra,h,ink,20)
    for j in range(-2,3):
        a=j*.69
        faceplate=Kit()
        arch(faceplate,0,5.21,.08,1.35,2.62,HEWN,"ffb24f")
        k.merge(faceplate,turn(a),turn(a) @ [0,0,r])
    colours(k,0,10.59,r+.35,1.35)
    cupola(k,r,12.86,1.66)
    drum(k,(0,21.63,0),.168,7.36,HEWN,8)
    orb(k,(0,25.32,0),(.413,)*3,LEMON,8,4)
    # A swallowtail standard over the lookout. The flags share one wind.
    pennant(k,(0,25.18,0),7.68,3.19,CORAL,.31)
    pennant(k,(0,21.65,0),4.56,1.34,LEMON,.44)
    return k


def wall(k):
    block(k,(0,9.82,3.41),(26.56,10.28,5.21),SAND,bevel=.19)
    block(k,(0,14.18,3.39),(26.69,.39,5.46),HEWN)
    block(k,(0,14.76,3.49),(26.83,.65,5.89),CORNICE)
    for x in np.arange(-9.1,10.2,2.56):
        block(k,(x,15.59,5.81),(1.31,1.67,1.06),SAND,bevel=.13)
    for x in (-6.61,2.21,5.26):
        battery(k,(x,12.29,6.091))
    colours(k,8.43,14.63,6.49,1.02)
    arch(k,-2.01,6.84,6.09,4.58,3.96,CORNICE,"ac4940",True)
    for side in (-1,1):
        x=-2.01+3.24*side
        block(k,(x,9.27,6.37),(.23,.91,.83),CHESTNUT)
        drum(k,(x,9.98,6.67),.39,1.22,"ffc864",7,uv=HOT,bevel=.117)
        for y in (9.37,10.62):
            drum(k,(x,y,6.67),.49,.21,HEWN,7)


def landing(k):
    for i in range(11):
        x,y,z=-2.01,6.64-.432*i,6.95+.63*i
        block(k,(x,y-.68,z),(4.93,1.225,.73),STONE)
        block(k,(x,y,z),(5.22,.27,.79),CORNICE)
    for side in (-1,1):
        x=-2.01+side*2.54
        joist(k,(x,7.13,6.52),(x,2.39,13.51),.72,.46,SAND)
        for y,z in [(2.88,13.37),(7.11,6.51)]:
            block(k,(x,y-.71,z),(.69,2.32,.72),HEWN)
            orb(k,(x,y+.49,z),(.46,)*3,GOLD,8,4)
    block(k,(-2.01,1.74,15.37),(7.01,.56,4.41),SHADE)
    for j in range(8):
        block(k,(-2.01,2.05,13.51+.54*j),(7.27,.182,.49),HONEY if j%3 else BAMBOO)
    for x in (-5.27,1.29):
        for z in (13.6,15.71,17.41):
            drum(k,(x,.66,z),.296,4.45,CHESTNUT,7)
            drum(k,(x,2.67,z),.318,.27,CORD,7)


def build(bay):
    k,foam=Kit(),Kit()
    bank=Shore((0,-.41),(21.58,12.62),1.73,18,92,REEF,.73)
    scree(k,bank,39,18,RED,span=(2.1,7.42),size=(1.04,2.28))
    bank.sand(k)
    bank.breakers(foam,2.65)
    mound(k,(0,0,-2.72),(18.07,11.79,7.52),RED,4)
    terraces=[(-15.76,-1.67,9.23,4.61,4.91),(-12.61,3.62,7.44,6.23,6.01),
              (-7.16,5.61,6.05,4.42,4.92),(-7.13,-5.02,11.98,6.73,5.51),
              (2.01,-4.37,13.65,6.36,7.23),(12.47,-1.57,10.24,7.21,7.24),
              (12.41,4.67,7.96,5.24,5.31),(5.41,5.47,6.31,6.14,5.93),
              (17.42,2.09,5.42,4.86,4.63),(-18.96,2.62,4.89,3.13,3.92),
              (-12.24,8.91,4.16,3.42,3.1),(11.03,8.63,3.88,3.94,2.72)]
    for i,(x,z,h,w,d) in enumerate(terraces):
        rock(k,(x,0,z),(w,h,d),762+i,RED if i%3 else LIME,10,.9)
        if i in (0,6,7,8,9,10,11):
            thicket(k,(x,h*.84,z+1.39),1.71,431+i,5,i%2)
    for i,(x,z,h,dx,y) in enumerate([(-18.64,-.14,9.19,-2.71,3.93),
                                      (-15.99,-3.41,9.62,-2.34,7.14),
                                      (18.2,3.11,9.06,3.61,4.26),
                                      (14.52,8.49,5.62,1.3,2.51)]):
        palm(k,(x,y,z),h,(dx,.63),43+i,1)
    wall(k)
    k.merge(bastion(4.21,12.18,81,True),turn(-.18),(-12.4,6.42,4.56))
    k.merge(bastion(4.56,13.26,53),turn(.19),(12.44,7.61,2.46))
    k.merge(bell_tower(),turn(-.19),(2.21,12.21,-3.31))
    lookout=bastion(3.21,8.36,96,lookout=True)
    cupola(lookout,3.19,9.95,1.13)
    k.merge(lookout,turn(.14),(-7.24,11.18,-3.82))
    landing(k)
    bay.add("harbor",249,95,k)
    bay.add("surf",249,95,foam)
