"""Winter regalia along the galleries. The middle spans frame the attractions."""
import math

import numpy as np

from timber import GALLERY, bays
from workshop import (BRASS, BRONZE, CHERRY, COPPER, DEEP, ENAMEL, GILT, GOLD, HONEY, IVORY, Kit,
                      MAHOGANY, METAL, PLUM, RED, TAU, TEAL, color, cord, mix, orb, pipe, sheet,
                      spin, sunstar)


def festoon(k,a,b,side):
    """The little droplights are simple turned pears with a dark brass cap."""
    distance = abs(b-a)
    sag = 3.62 if side else 2.89

    def path(t):
        t = np.asarray(t)
        bow = 4*t*(1-t)
        return np.stack([a+(b-a)*t, 28.926-sag*bow,6.38+1.28*bow], -1)

    cord(k,path(np.linspace(0,1,17)),.075,MAHOGANY,4,False)
    for i,t in enumerate(np.linspace(.074,.926,round(distance/2))):
        lamp = path(t)
        long = (i+side)%2
        tint = "ffa856" if long else "fff2b8"
        neck = .316 if long else .168
        spin(k,lamp,[(0,-.656-neck),(.172,-.61-neck),(.249,-.432-neck),
                     (.211,-.268-neck),(.111,-.183-neck),(.158,-.169-neck),
                     (.116,.022)],
             [GILT,tint,tint,tint,tint,BRASS,BRONZE],5,
             uv=np.array([(0,.53)]*5+[METAL,METAL])[:,None,:])


def cage():
    """A gaslight hanging from a swan-neck bracket on the gallery columns."""
    k = Kit()
    pipe(k,[(0,1.06,-5.24),(0,1.06,-2.64),(0,1.83,-1.53),
            (0,1.83,0),(0,.743,0)],.17,BRASS,fillet=2.241,n=6)
    cord(k,[(0,-1.19,-5.261),(0,.638,-2.161),(0,1.273,-1.31)],
         .107,COPPER,5,False,METAL)
    spin(k,(0,0,0),[(0,-1.97),(.267,-1.74),(.587,-1.61),(.631,-1.44),
                    (.829,-.13),(.814,.04),(.86,.181),(.373,.378),(0,.38)],
         [GOLD,BRONZE,BRONZE,GILT,"ffce75",IVORY,BRASS,COPPER,BRONZE],10,
         uv=np.array([METAL]*3+[(0,.49),(0,.764),(0,.57)]+[METAL]*3)[:,None,:])
    for j in range(5):
        a = TAU*j/5
        x,z = math.sin(a),math.cos(a)
        cord(k,[(.589*x,-1.54,.589*z),(.87*x,.121,.87*z)],.071,BRONZE,4,False,METAL)
    spin(k,(0,0,0),[(.223,.08),(1.042,.057),(1.104,.173),(.682,.378),(.417,.71),
                    (.284,.897),(.286,1.053),(.094,1.063)],
         [BRONZE,GILT,GOLD,TEAL,DEEP,GOLD,BRASS,BRONZE],10,uv=ENAMEL)
    return k


def velvet(k,x0,x1,shade,sag):
    # Padded fabric is deepest red on its underside, gilt-threaded along the hem.
    t = np.linspace(0,1,25)
    u = np.array([0,.049,.138,.219,.252,.55,.87,1])
    t,v = np.meshgrid(t,u)
    curve = 4*t*(1-t)
    width = .63+.911*curve
    x = x0+(x1-x0)*t
    y = GALLERY-.79-sag*curve-(1-v)*width
    pleat = .089*np.sin(1.6*math.pi*v+.72*curve)+.086*np.cos(TAU*11*t)
    z = 9.11+.66*curve+pleat
    xyz = np.stack([x,y,z],-1)
    paint = color([MAHOGANY,PLUM,GOLD,HONEY,CHERRY,shade,shade,PLUM])[:,None]
    cloth = paint*(.879+1.27*pleat[...,None])
    sheet(k,xyz,cloth,reverse=x1>x0,back=True)


def knot(shade):
    k = Kit()
    # Two loops of pleated ribbon pin the fabric back against the posts.
    for side in (-1,1):
        t,a = np.meshgrid(np.linspace(0,1,6),np.linspace(0,TAU,11))
        h = .373+.496*t
        x = side*(.23+1.642*t-.218*np.sin(2*a)*t)
        y = -.19+.509*t+h*np.cos(a)
        z = .16+(.281+.316*t)*np.sin(a)
        glint = .143+.149*np.cos(a-TAU*.127)+.127*np.sin(5*t)
        tint = mix(shade,PLUM,.32-glint)
        tint[:,4] = mix(shade,GILT,.44)
        sheet(k,np.stack([x,y,z],-1),tint,reverse=side<0,back=True)
        # A pair of notched tails, each bent slightly with the hem.
        t,u = np.meshgrid(np.linspace(0,1,7),np.linspace(-1,1,5))
        x = side*(.241+.773*t+.476*u)
        y = -.191-2.816*t-.494*np.abs(u)*t
        z = .298+.213*np.cos(t*TAU)+.077*np.sin(4*u)
        tint = mix(shade,PLUM,.13+.089*np.cos(u*3))
        tint[:,-2] = mix(shade,GOLD,.81)
        sheet(k,np.stack([x,y,z],-1),tint,reverse=side>0,back=True)
    orb(k,(0,0,.51),(.657,.651,.512),BRONZE,8,4,uv=METAL)
    sunstar(k,(0,0,1.019),.676,GILT)
    return k


def build(hall):
    lantern = cage()
    ribbon = knot(RED)
    for wall in hall.walls:
        k = Kit()
        posts = bays(wall)
        for seq in (posts[:3],posts[3:]):
            for a,b in zip(seq,seq[1:]):
                festoon(k,a,b,int(abs(a+b)<46))
        for side in (-1,1):
            x = posts[1] if side<0 else posts[-2]
            y = 7.31 if wall in (hall.north,hall.south) else 9.381
            k.merge(lantern,at=(x,y,9.528))
            wall.lamp((x,y-.78,9.629),9.02,.769,"ffc359")
            if wall in (hall.north,hall.south):
                velvet(k,x,side*12,RED,1.894)
                velvet(k,x,side*42.861,RED,1.557)
                k.merge(ribbon,at=(x,GALLERY-.757,9.309))
        wall.add(k)
