"""At the dessert pavilion, the porcelain teacups make one long curtsy around the room."""
import math

import numpy as np

from embroidery import pendant, ports, star
from silks import (BRASS, BRICK, BRONZE, CARAMEL, CHERRY, CHINA, CRIMSON, DEEP, GILT, GLOW, GOLD,
                   HONEY, INDIGO, IRIS, JADE, Kit, MAUVE, METAL, NAVY, PARCHMENT, PATINA, PEARL,
                   PLUM, PORT, ROSE, RUBY, SATIN, SHELL, TAU, TEAL, UP, WALNUT, WARM, WOOD, ZERO,
                   arch, archivolt, block, cord, drum, hoop, mix, orb, outline, pane, polar,
                   sheet, smooth, spin, tones, turn)

VANILLA = "fff6de"
JAM = "af193f"
SHORTBREAD = "efad62"
SUGAR = "ff708c"
SPRIG = "4fb477"
LEAF = "9ad87c"


def stand(k):
    # The gilded spun foot turns out into a china plate with a fluted rim.
    spin(k,ZERO,[(0,-12.73),(6.469,-12.127),(7.862,-11.512),(7.613,-10.431),
                 (5.284,-9.681),(4.781,-7.943),(5.247,-6.493),(8.619,-5.134),
                 (13.144,-4.291),(18.617,-3.848),(20.11,-3.212),(21.813,-2.046),
                 (21.914,-1.617),(21.661,-1.229),(18.936,-.807),(9.33,-.817),(0,-.817)],
         [PLUM,INDIGO,BRASS,GOLD,JADE,PATINA,TEAL,BRASS,PEARL,PARCHMENT,
          RUBY,CRIMSON,GOLD,PEARL,SHELL,ROSE,MAUVE],40,uv=CHINA)
    a = np.arange(120)*TAU/120
    r = 22.041+.11*np.cos(20*a)
    v = polar(a,r,-1.427+.387*np.cos(20*a))
    sheet(k,np.stack([polar(a,21.64,-1.821),v,polar(a,21.412,-1.278)]),
          [BRICK,HONEY,BRASS],METAL,wrap=True,reverse=True)
    cord(k,np.vstack([v,v[0]]),.236,HONEY,5,False,METAL)
    # A delicate, milled gold line follows the orbit of the tea service.
    for r in (13.321,19.464):
        hoop(k,(0,-.717,0),r,.123,HONEY,42,sides=4,uv=METAL)


def canopy(k):
    a = np.arange(29)*TAU/28
    for i,(s,t) in enumerate(zip(a,a[1:])):
        c = ROSE if i%2 else VANILLA
        q = np.linspace(s,t,5)
        h = .719*np.sin(np.linspace(0,math.pi,5))
        y = np.array([8.241,8.923,9.614,10.373,10.932,11.137])[:,None]-np.array([
            1,.12,0,0,0,0])[:,None]*h
        r = np.array([12.331,12.584,12.377,11.662,10.618,9.21])[:,None]+h*.27
        v = polar(q,r,y)
        dye = tones(HONEY,c,c,mix(c,PEARL,.128),c,BRICK)
        sheet(k,v,dye,SATIN,reverse=True,back=True)
    drum(k,(0,10.769,0),9.412,.926,WALNUT,28,uv=WOOD)


def boutique(k):
    spin(k,ZERO,[(10.937,-.921),(11.337,.147),(10.161,.837),(9.771,1.114),
                 (9.463,1.626),(9.386,10.642),(9.829,11.736),(0,11.724)],
         [BRICK,BRASS,HONEY,WALNUT,PEARL,SHELL,CARAMEL,BRICK],28,uv=SATIN)
    for i in (-1,1):
        ports(k,(0,2.124,0),9.556,np.array([.664,1.066,1.468,1.87])*i,
              1.832,4.603,rich=True,energy=.587)
        for a in np.linspace(.466,2.091,5):
            drum(k,polar(a*i,9.473,5.392),.327,8.571,CRIMSON,7,uv=WOOD)
        pendant(k,(i*3.824,7.683,9.282),.743,GLOW,.497)
    p = (0,.499,9.657)
    arch(k,p,2.681,3.483,JADE,CHINA)
    archivolt(k,p,2.779,3.736,.43,.676,BRASS,12,METAL)
    pane(k,0,2.321,9.711,.166,3.66,DEEP)
    tile = np.array([[0,-1.173],[1.097,-.293],[1.263,.351],[.816,.998],[.368,.926],
                     [0,.693],[-.368,.926],[-.816,.998],[-1.263,.351],[-1.097,-.293]])
    outline(k,(0,4.699,9.774),tile,PEARL,(0,.614))
    for j in range(4):
        block(k,(0,.357-j*.347,10.19+j*.667),(6.336+j*.287,.512,.896),
              HONEY if j%2 else CARAMEL)
    canopy(k)


def buttercream(k):
    def scallop(v,a):
        fringe = (1.149+.374*np.sin(5*a+.741))*(.5+.5*np.cos(14*a))
        v[...,1] -= fringe*np.array([1,1,.971,.486,.13,0,0,0])[:,None]
        return v
    spin(k,(0,18.341,0),[(10.829,-.627),(11.931,-.969),(12.23,-.681),
                         (12.31,.136),(12.206,.78),(11.516,1.283),(10.297,1.431),
                         (0,1.453)],
         [PARCHMENT,SHELL,PEARL,VANILLA,VANILLA,SHELL,VANILLA,PEARL],70,
         uv=SATIN,warp=scallop)
    for i,a in enumerate(np.arange(13)*TAU/13):
        def pipe(v,t):
            v[...,::2] *= (1+.261*np.cos(5*t-.869*np.arange(len(v))[:,None]))[...,None]
            return v
        p = polar(a,9.254,19.689)
        spin(k,p,[(1.411,.027),(1.937,.414),(1.711,.976),
                  (1.197,1.446),(.641,1.863),(0,2.331)],
             [SHELL,VANILLA,VANILLA,PEARL,VANILLA,SHELL],15,uv=SATIN,warp=pipe)
        if i%2==0:
            orb(k,p+[0,2.216,0],(.839,.824,.869),SUGAR,8,4,uv=CHINA)


def strawberry(k):
    # An oversized patchwork strawberry, as on the little keepsake map.
    levels = np.array([(0,.016),(2.728,.917),(4.497,3.17),(5.884,5.945),
                       (6.173,8.66),(5.416,10.838),(4.046,12.063),(2.131,12.796),
                       (0,12.817)])
    spin(k,ZERO,levels,[PORT,CRIMSON,RUBY,"fa435c","ff526d",ROSE,RUBY,CRIMSON,PORT],
         22,scale=(1,1,.837),uv=(.573,.163))
    for j,(y,count) in enumerate([(2.569,6),(4.431,8),(6.547,8),(8.702,9),(10.313,8)]):
        for a in np.linspace(-2.14,2.14,count)+.139*(j%2):
            r = np.interp(y,levels[:,1],levels[:,0])
            p = polar(a,r-.012,y)*[1,1,.837]
            tilt = turn(a,pitch=(6.994-y)*.122,roll=.147*math.sin(j+a))
            orb(k,p,(.201,.437,.273),GOLD,6,3,tilt,(.391,.266))
    for j,a in enumerate(np.arange(7)*TAU/7):
        x = np.array([-1,-.369,0,.369,1])
        width = np.array([.137,1.284,1.679,1.24,.16])[:,None]
        spine = np.array([12.753,13.229,13.083,12.629,11.567])[:,None]
        y = spine-.417*np.abs(x)-.173
        z = np.array([0,1.286,3.073,4.212,5.758])[:,None]+.186*x*x
        v = np.stack([x*width,y,z],-1)
        sheet(k,v @ turn(a).T,[JADE,LEAF,SPRIG,PATINA,JADE],SATIN,back=True)
    cord(k,[(0,12.281,0),(.273,14.303,0),(1.194,15.718,-.317),
            (2.491,16.599,-.389)],.436,SPRIG,7,True,SATIN)


def bakery(k):
    boutique(k)
    spin(k,ZERO,[(9.194,10.851),(11.654,11.141),(12.039,11.461),(11.689,11.847),
                 (11.436,12.141),(11.439,13.862),(11.736,14.109),(11.731,14.832),
                 (11.424,15.097),(11.511,17.791),(11.537,18.673)],
         [WALNUT,HONEY,BRONZE,BRICK,SHORTBREAD,"ffaa57",CRIMSON,JAM,
          HONEY,SHORTBREAD,PEARL],36,uv=WOOD)
    for h,r in [(13.971,11.639),(15.074,11.618)]:
        hoop(k,(0,h,0),r,.177,SHORTBREAD,36,sides=4,uv=SATIN)
    for j,a in enumerate(np.arange(36)*TAU/36):
        orb(k,polar(a,11.423,12.837),(.273,.267,.272),SHELL if j%2 else GILT,
            6,3,uv=(.321,.141))
    buttercream(k)
    fruit = Kit()
    strawberry(fruit)
    k.merge(fruit,turn(.289,0,.197),(0,19.241,0))
    # A striped wafer chimney peeps over the fruit.
    x = 7.738
    t = np.linspace(17.199,30.214,21)[:,None]
    a = np.arange(14)*TAU/14
    sweep = polar(a+t*.549,1.584,t)+[x,0,-3.84]
    c = mix(PEARL,BRICK,smooth(-.297,.389,np.cos(a*2)))
    sheet(k,sweep,c[None],WOOD,wrap=True,reverse=True)
    drum(k,(x,30.146,-3.84),1.652,.683,HONEY,14,uv=WOOD)
    drum(k,(x,30.534,-3.84),1.141,.113,PORT,12,uv=WOOD)
    for x,y,r in [(7.831,31.849,.761),(8.314,33.038,.924),(9.796,34.251,1.314),
                  (11.573,34.738,1.061),(12.789,35.611,.667),(14.191,36.621,.26)]:
        orb(k,(x,y,-3.84),(r,r,r*.91),SHELL,9,4,uv=(.113,.194))


def teacup(tint, details):
    k = Kit()
    spin(k,ZERO,[(0,-.541),(2.196,-.427),(2.781,-.267),(2.903,-.128),
                 (2.686,.086),(1.469,.134),(0,.116)],
         [NAVY,tint,BRASS,HONEY,PEARL,SHELL,PARCHMENT],14,uv=CHINA)
    spin(k,ZERO,[(1.258,.111),(1.371,.499),(1.013,.669),(1.646,1.141),
                 (2.183,2.173),(2.217,2.843),(2.141,3.293),(1.971,3.317),
                 (1.899,3.046),(1.861,2.644),(0,2.627)],
         [BRASS,GOLD,tint,tint,tint,PEARL,GOLD,HONEY,SHELL,WALNUT,CHERRY],14,uv=CHINA)
    cord(k,[(1.886,2.554,0),(2.713,2.853,0),(3.296,2.611,0),(3.333,2.059,0),
            (2.879,1.633,0),(1.741,1.391,0)],.226,HONEY,6,False,METAL)
    star(k,(0,1.989,2.121),.641,GILT,5,WARM)
    if details:
        for x,z in [(-.649,-.247),(.483,-.651),(.213,.761)]:
            block(k,(x,2.977,z),(.748,.676,.791),VANILLA,
                  turn(x*.784,.376*z,.439*x),bevel=.145,uv=SATIN)
    return k


def service():
    k = Kit()
    for j,tint in enumerate([TEAL,RUBY,IRIS,JADE,SUGAR]):
        a = (j+.548)*TAU/5
        k.merge(teacup(tint,j%2==0),turn(a),polar(a,16.214,-.136))
    return k


def build(sky):
    site = sky.site("gateau",-54.763,110,-22.637)
    k = Kit()
    stand(k)
    bakery(k)
    site.add(k)
    site.light((0,5.618,12.692),10.77,.864)
    site.light((4.94,27.714,8.217),15.369,.81,"ffc27e")
    site.moving("teacups",service(),ZERO,UP,speed=-.117)
