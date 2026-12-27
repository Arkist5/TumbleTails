"""Salt-painted clapboard, scalloped canvas, lanterns and the daymark."""
import math

import numpy as np

from trade import (BAMBOO, CHESTNUT, CORAL, CORD, EBONY, GOLD, HONEY, HOT, IVORY, LAGOON, LEMON,
                   OCEAN, PITCH, TAU, WINE, Kit, block, cord, drum, face, hoop, joist, mix, orb,
                   sheet, spin, turn)
from islets import pennant
from treasure import FRONT, star

# Wall, tile, shutter, canvas stripe.
PAINT = [
    ("ec9f42", "bb3e47", "187d82", "24b1a0"),
    ("44b6b1", "d5603d", "274977", "ff5251"),
    ("e35a48", "236478", "ffad4d", "ff9e35"),
    ("fff0bb", "ad3544", "1f86a1", "398bb4"),
    ("36799c", "b44055", "efb347", "e04d4b"),
    ("eb7761", "df8435", "20758b", "21a49a"),
    ("60c68c", "c34947", "38709c", "ed4548"),
]


def pane(k,x,y,z,w,h,shade,uv=(0,0)):
    l,r,b,t = x-w/2,x+w/2,y-h/2,y+h/2
    face(k,[(l,b,z),(r,b,z),(r,t,z),(l,t,z)],shade,uv)


def bunting(k,a,b,sag,n,seed):
    t = np.linspace(0,1,2*n+1)
    v = a+np.subtract(b,a)*t[:,None]
    v[:,1] -= np.sin(t*math.pi)*sag
    cord(k,v,.055,CHESTNUT,4,False)
    for i in range(n):
        j = i*2+1
        l,r = (v[j]+v[j-1]*3)/4,(v[j]+v[j+1]*3)/4
        tint = (LEMON,CORAL,LAGOON,IVORY,WINE)[(i+seed)%5]
        pt = v[j]+[0,-.78-.16*math.sin(i),.17*math.cos(i)]
        face(k,[l,pt,r],tint,[(0,0),(.76,0),(0,0)],back=True)


def window(k,x,y,shutter,big=False):
    w,h = (1.36,1.68) if big else (1.06,1.26)
    pane(k,x,y,.032,w+.32,h+.37,EBONY)
    glow = mix("ffcb67","f48947",[0.68,0.68,0,0]) if big else mix("2d566e","78c6c5",[0,0,.78,.78])
    pane(k,x,y,.055,w,h,glow,(0,0.31) if big else (0,0))
    pane(k,x,y,.068,w,.101,CORD)
    pane(k,x,y,.069,.105,h,CORD)
    block(k,(x,y-h/2-.14,.092),(w+.53,.177,.263),IVORY)
    for sign in (-1,1):
        at=x+sign*(w*.5+.34)
        pane(k,at,y,.038,.42,h+.21,shutter)
        for i in (-1,1):
            pane(k,at,y+.36*h*i,.069,.42,.092,mix(shutter,EBONY,.29))


def awning(k,width,y,z,tint,drop):
    stripes=9
    for i in range(stripes):
        x,widths = width*((i+.5)/stripes-.50),width/stripes
        ink = tint if i%2 else IVORY
        t,u = np.meshgrid(np.array([0,.25,.62,.91,1]),np.linspace(-.5,.5,5),indexing="ij")
        v = np.stack([x+widths*u,y-drop*(t**1.45)-.081*(2*u)**2,z+1.64*t],-1)
        shade = mix(ink,EBONY,(u*2)**2*.14)
        sheet(k,v,shade,back=True)
        edge = v[-1].copy()
        edge[:,1] -= .17+.31*np.sqrt(np.abs(1-4*u[-1]**2))
        edge[:,2] -= .085
        uv = np.zeros((2,5,2))
        uv[-1,:,0] = .22
        sheet(k,np.stack([v[-1],edge]),ink,uv,back=True)
    for side in (-1,1):
        cord(k,[(side*width*.47,y-1.42,z),(side*width*.47,y-drop-.12,z+1.56)],.069,HONEY,5)


def tiles(k,top,w,d,paint):
    x = np.linspace(-w,w,15)
    z = np.linspace(-d,d,17)
    xx,zz = np.meshgrid(x,z)
    slope = np.abs(xx)/w
    y = top + 2.85 - 3.04*slope + .21*slope*slope + .063*np.cos(zz*math.pi*8/d)
    v = np.stack([xx,y,zz],-1)
    c = mix(paint, "f6be78", .08+.08*np.cos(zz*math.pi*8/d))
    for s in (-1,1):
        # Each half has its own ridge normal. The cornice hides the ends.
        columns = slice(0,8) if s<0 else slice(7,15)
        sheet(k,v[:,columns],c[:,columns],back=True)
        block(k,(s*w,top-.085,0),(.26,.41,2*d+.18),mix(paint,EBONY,.56))
        tilt = turn(roll=-s*math.atan(2.89/w))
        for sign in (-1,1):
            block(k,(s*w*.5,top+1.351,sign*(d+.04)),(math.hypot(w,2.89),.37,.22),
                  mix(paint,EBONY,.47),tilt)
        block(k,(s*w*.504,top+1.41,d+.154),(math.hypot(w,2.89),.149,.092),IVORY,tilt)
    cord(k,[(0,top+2.86,-d-.16),(0,top+2.86,d+.16)],.16,paint,8)


def loft(k,style,top,shutter):
    """A different gable sign or opening for each building along the quay."""
    y=top+1.14
    if style==4:
        # The tide clock is the only dial in the row. No lettering.
        drum(k,(0,y,.086),1.09,.152,EBONY,18,FRONT)
        drum(k,(0,y,.188),.955,.113,"fbe0a3",18,FRONT)
        hoop(k,(0,y,.242),.926,.119,GOLD,18,FRONT,5)
        for j in range(4):
            a=j*TAU*.25
            pane(k,.72*math.sin(a),y+.72*math.cos(a),.282,.11,.11,CHESTNUT)
        joist(k,(0,y,.316),(-.21,y+.546,.316),.136,.12,PITCH)
        joist(k,(0,y,.314),(.456,y-.031,.314),.124,.12,PITCH)
        drum(k,(0,y,.39),.129,.079,WINE,8,FRONT)
    elif style==1:
        # A weathered copper fish over the stripey fish stall.
        block(k,(0,y,.105),(2.83,1.071,.204),OCEAN,bevel=.081)
        orb(k,(.24,y,.182),(.82,.397,.141),IVORY,10,4,turn(roll=.104))
        face(k,[(-1.01,y+.33,.27),(-1.01,y-.52,.27),(-.32,y-.02,.27)],GOLD)
        drum(k,(.65,y+.12,.326),.094,.12,PITCH,7,FRONT)
    elif style==3:
        # The oar-maker's crossed paddles and a small buoy.
        drum(k,(0,y,.083),.82,.165,"216a82",12,FRONT)
        for sign in (-1,1):
            tilt=turn(0,0,.70*sign)
            block(k,(0,y,.221),(.118,2.41,.109),BAMBOO,tilt)
            at=tilt @ [0,-1.021,0]+[0,y,.233]
            block(k,at,(.319,.734,.161),CORD,tilt,.045)
        hoop(k,(0,y,.306),.428,.125,CORAL,12,FRONT,5)
    elif style in (2,5):
        # Attic vents with a sun-bleached sill.
        pane(k,0,y,.021,1.85,1.21,EBONY)
        for i in range(4):
            pane(k,0,y-.41+.269*i,.064,1.67,.174,shutter)
        block(k,(0,y-.644,.104),(2.17,.164,.29),IVORY)
    elif style==6:
        pane(k,0,y,.038,1.22,1.35,EBONY)
        pane(k,0,y,.072,1.03,1.14,"ffb451",(0,.39))
        pane(k,0,y,.092,.099,1.31,CORD)
        pane(k,0,y,.091,1.18,.091,CORD)
        for side in (-1,1):
            block(k,(side*.87,y,.139),(.513,1.337,.177),shutter,turn(.23*side))
    else:
        drum(k,(0,y,.089),.736,.205,CHESTNUT,12,FRONT)
        drum(k,(0,y,.211),.563,.096,"245066",12,FRONT)
        star(k,(0,y,.289),.451,LEMON)


def chimneypot(k,top,x,tint):
    block(k,(x,top+2.27,-.75),(.919,3.54,.92),tint,bevel=.081)
    for yy in (3.02,3.44):
        block(k,(x,top+yy,-.75),(.96,.082,.937),CHESTNUT)
    block(k,(x,top+3.93,-.75),(1.157,.362,1.16),mix(CHESTNUT,EBONY,.42),bevel=.069)
    for side in (-1,1):
        drum(k,(x,top+4.37,-.75+.24*side),.192,.639,HONEY,7)
        drum(k,(x,top+4.69,-.75+.24*side),.234,.111,CORAL,7)


def house(index,upper=False,shop=False):
    tint,roof,shutter,stripe=PAINT[index%len(PAINT)]
    top = 5.91 if upper else 3.62
    k=Kit()
    block(k,(0,(top-.13)/2,0),(6.03,top+1.25,4.93),tint)
    for y in ([.06,3.16,top-.06] if upper else [.06,top-.06]):
        block(k,(0,y,0),(6.29,.273,5.12),CHESTNUT)
    for side in (-1,1):
        for layer in (-1,1):
            block(k,(side*2.91,top*.5,layer*2.426),(.288,top+.2,.291),HONEY)
        tri = [(-3.015,top+.49,2.48*side),(3.015,top+.49,2.48*side),(0,top+2.85,2.48*side)]
        face(k,tri[::side],mix(tint,CHESTNUT,.09))
        wall=Kit()
        for count in range(1+int(upper)):
            window(wall,0,1.76+count*2.71,shutter)
        k.merge(wall, turn(side*math.pi/2), (3.015*side,0,0))
    facade=Kit()
    pane(facade,0,1.29,.045,1.37,2.5,CHESTNUT)
    pane(facade,0,1.29,.073,1.07,2.25,shutter)
    pane(facade,0,1.78,.082,.76,.78,"ffcf69",(0,.33))
    for s in (-1,1):
        window(facade,s*1.819,1.68,shutter,True)
        if upper:
            window(facade,s*1.49,4.58,shutter)
    loft(facade,index,top,shutter)
    if shop:
        awning(facade,6.41,3.13,.12,stripe,.71)
    elif upper:
        block(facade,(0,3.09,.66),(6.21,.29,1.49),CHESTNUT)
        block(facade,(0,4.14,1.25),(6.22,.157,.172),CORD)
        for x in np.linspace(-2.89,2.89,9):
            block(facade,(x,3.66,1.25),(.11,1.17,.14),IVORY)
    k.merge(facade,at=(0,0,2.465))
    tiles(k,top,3.74,3.08,roof)
    if index in (4,5):
        chimneypot(k,top,1.68 if index==4 else -1.78,mix("a4493e",tint,.31))
    if index==6:
        drum(k,(0,top+4.19,-.81),.12,3.13,CHESTNUT,7)
        orb(k,(0,top+5.71,-.81),(.256,)*3,LEMON,7,4)
        pennant(k,(0,top+5.55,-.81),2.97,1.15,LAGOON,.4)
    return k


def daymark():
    k = Kit()
    # Painted white and scarlet rings on a flared coral-stone foundation.
    spin(k,(0,0,0),[(3.77,-1.87),(3.94,.36),(3.61,.73),(3.49,1.11),(3.15,1.26)],
         ["75515d",CHESTNUT,HONEY,CHESTNUT,CORD],18)
    levels = [1.24,3.32,5.41,7.5,9.59,11.68,12.08]
    radii = [3.15,2.92,2.69,2.46,2.25,2.08,2.041]
    for i in range(6):
        spin(k,(0,0,0),list(zip(radii[i:i+2],levels[i:i+2])),[IVORY,CORAL][i%2],20)
    for i in range(5):
        yaw = i*.63-.89
        c = Kit()
        drum(c,(0,0,0),.584,.36,EBONY,14,FRONT)
        hoop(c,(0,0,.204),.48,.094,GOLD,14,FRONT,5)
        block(c,(0,0,.226),(.88,.127,.077),BAMBOO)
        block(c,(0,0,.223),(.114,.81,.073),BAMBOO)
        k.merge(c,turn(yaw,-.094),turn(yaw) @ [0,levels[i]+1.06,radii[i]-.12])
    spin(k,(0,0,0),[(2,11.7),(3.21,12.53),(3.41,12.63),(3.41,12.92),(0,12.92)],
         ["324668",OCEAN,GOLD,BAMBOO,EBONY],20)
    for i in range(14):
        a = i*TAU/14
        x,z=math.cos(a),math.sin(a)
        drum(k,(3.08*x,13.51,3.08*z),.076,1.29,IVORY,5)
        if i%2==0:
            drum(k,(1.717*x,14.37,1.717*z),.135,3.1,EBONY,6)
    hoop(k,(0,14.11,0),3.08,.097,GOLD,28,sides=5)
    drum(k,(0,14.42,0),1.68,3.18,"ffd376",14,uv=HOT)
    for y in (13.28,15.51):
        hoop(k,(0,y,0),1.72,.107,CHESTNUT,20,sides=5)
    spin(k,(0,0,0),[(1.66,15.9),(2.41,16.03),(2.46,16.35),(1.91,16.49),
                     (1.11,17.43),(.42,18.17),(0,18.33)],
         [EBONY,OCEAN,GOLD,LAGOON,OCEAN,"294e6e",PITCH],18)
    drum(k,(0,19.19,0),.112,2.17,CHESTNUT,7)
    orb(k,(0,20.33,0),(.33,.33,.33),GOLD,8,4)
    pennant(k,(0,20.13,0),3.49,1.51,CORAL,.46)
    return k
