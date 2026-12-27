"""The royal palace and its six gilded leaves, facing the arena from the north."""
import math

import numpy as np

from embroidery import cushion, dome, festoon, gem, heart, ports, ribbon, star, swallow, window
from silks import (AMETHYST, BRASS, BRONZE, CHINA, CRIMSON, FRONT, GILT, GLOW, GOLD, HONEY,
                   INDIGO, IRIS, JADE, Kit, LILAC, LIT, MAUVE, METAL, NAVY, PARCHMENT, PEARL,
                   PLUM, PORT, RUBY, SATIN, TAU, TEAL, VIOLET, WARM, WISTERIA, WOOD, ZERO, arch,
                   archivolt, block, color, cord, drum, mix, orb, pane, plaque, polar, ring,
                   sheet, spin, tones, turn)

BEARING = 16.
DISTANCE = 139.
BASE = -28.86


def paw(k, p, r):
    seal = Kit()
    drum(seal,ZERO,1,.166,PLUM,18,FRONT,CHINA)
    ring(seal,(0,0,.083),1.075,.167,.217,GOLD,20)
    orb(seal,(0,-.187,.174),(.446,.319,.114),GILT,9,4,uv=WARM)
    for j in (-1,1):
        for x,y in [(.503,.174),(.188,.397)]:
            orb(seal,(j*x,y,.217),(.159,.212,.096),PEARL,6,3,turn(roll=-j*.326),WARM)
    k.merge(seal,np.eye(3)*r,p)


def leaf(height):
    k = Kit()
    u,t = np.meshgrid(np.linspace(-1,1,11),np.linspace(0,1,8))
    a = u*(.493-.453*t**1.43)
    r = 10.133+2.88*t**2+.277*np.cos(math.pi*.5*u)
    y = t*height+.149*u*u
    v = polar(a,r,y)
    c = mix(HONEY,GILT,.79*t+.208*(1-u*u))
    c[:,[0,-1]] = color(BRASS)
    sheet(k,v,c,(.825,.318),reverse=True,back=True)
    for line in (v[:,0], v[:,-1]):
        cord(k,line,.239,GOLD,5,False,(.73,.229))
    # The gems sit in deep enamel bezels in the leaves.
    y = height*.398
    relief = Kit()
    plaque(relief,[(0,-1.54),(1.284,0),(0,1.611),(-1.284,0)],ZERO,.381,BRONZE,GOLD)
    gem(relief,(0,0,.23),2.114,2.668,RUBY,(.37,.209))
    if height<7:
        k.merge(relief,turn(pitch=-.308),(0,y,10.825))
    orb(k,v[-1,5],(.793,.939,.793),GILT,10,5,uv=(.68,.338))
    return k


def crown(k):
    spin(k,ZERO,[(8.21,-1.51),(10.37,-.827),(10.81,-.436),(10.81,.274),(10.43,.462),
                 (10.52,2.21),(10.93,2.42),(10.92,2.897),(9.66,3.27),(0,3.27)],
         [PLUM,BRASS,GILT,HONEY,CRIMSON,PORT,BRASS,GOLD,HONEY,PLUM],36,uv=METAL)
    for j,a in enumerate(np.arange(18)*TAU/18):
        p = polar(a,10.59,1.356)
        orb(k,p,(.429,.585,.481),TEAL if j%3==0 else GILT,
            7,4,uv=(.423,.262))
    for j in range(6):
        h = 8.317 if j in (1,4) else 5.617
        k.merge(leaf(h),turn(TAU*(j+.5)/6),(0,2.64,0))
    # A sea-glass heart rises from a plush cap against the disc of the moon.
    orb(k,(0,3.172,0),(9.186,2.496,9.186),CRIMSON,24,8,uv=SATIN)
    heart(k,(0,10.877,0),5.11)


def gate(k):
    arch(k,(0,-26.48,12.677),6.153,9.86,PORT)
    archivolt(k,(0,-26.74,12.16),6.43,10.21,.849,1.94,BRASS,16,METAL)
    archivolt(k,(0,-26.41,14.08),6.351,10.04,.336,.221,GOLD,16,METAL)
    archivolt(k,(0,-26.46,12.473),5.602,9.671,.487,1.257,PLUM,14,SATIN)
    arch(k,(0,-26.436,13.191),5.213,9.671,CRIMSON,WOOD,14)
    pane(k,0,-19.256,13.232,.211,14.231,PORT)
    for j in (-1,1):
        for y in (-24.213,-16.828):
            block(k,(j*3.611,y,13.341),(3.14,.337,.257),BRONZE)
            orb(k,(j*2.141,y,13.517),(.343,.363,.169),GOLD,6,3,uv=METAL)
        drum(k,(j*5.943,-16.372,13.438),.693,.389,GOLD,10,uv=METAL)
    paw(k,(0,-19.442,13.472),2.133)
    # A lit compass rose under the rim of the upper gallery.
    center = (0,-8.03,12.42)
    drum(k,center,3.52,1.16,PLUM,24,FRONT,SATIN)
    drum(k,(0,-8.03,12.991),3.271,.201,GLOW,24,FRONT,LIT)
    ring(k,(0,-8.03,13.133),3.576,.341,.447,GOLD,24)
    for j in range(12):
        a = j*TAU/12
        block(k,(1.833*math.cos(a),-8.03+1.833*math.sin(a),13.144),
              (2.961,.159,.212),PORT,turn(roll=a))
    drum(k,(0,-8.03,13.21),1.75,.53,JADE,15,FRONT,CHINA)
    star(k,(0,-8.03,13.53),1.542)


def keep(k):
    spin(k,ZERO,[(13.49,-29.21),(14.21,-27.11),(13.04,-24.98),(12.39,-21.82),
                 (12.24,-13.12),(12.6,-11.36),(12.973,-10.61),(12.322,-9.99),
                 (11.94,-5.31),(10.91,-2.37),(11.347,-1.94),(12.113,-1.13),
                 (11.853,-.67),(0,-.63)],
         [PORT,BRONZE,INDIGO,NAVY,VIOLET,AMETHYST,BRASS,IRIS,WISTERIA,PLUM,
          VIOLET,GOLD,HONEY,PORT],36,uv=SATIN)
    for y,r,h,paint in [(-26.73,14.41,.814,GOLD),(-24.97,13.42,.551,BRASS),
                         (-10.77,13.21,.462,GOLD),(-3.8,11.667,.354,BRASS),
                         (-1.391,12.362,.529,GILT)]:
        drum(k,(0,y,0),r,h,paint,36,uv=METAL)
    for sign in (-1,1):
        for a in [sign*.527,sign*1.301]:
            shaft = polar(a,12.18)
            spin(k,shaft,[(1.166,-25.41),(1.021,-23.18),(.824,-21.629),(.743,-11.994),
                          (.868,-11.78),(.951,-10.859),(.736,-9.982),(.564,-3.17)],
                 [BRASS,IRIS,INDIGO,WISTERIA,HONEY,GILT,LILAC,BRASS],9)
        side = Kit()
        block(side,(0,-12.417,.337),(3.423,.306,.427),BRASS,uv=METAL)
        ribbon(side,(0,-12.36,.469),3.126,11.54,RUBY,wind=.193)
        k.merge(side,turn(sign*.832),polar(sign*.832,12.641))
    ports(k,(0,-9.021,0),12.027,np.r_[[-1.369,-1.098,-.838,-.577],[.577,.838,1.098,1.369]],
          1.538,4.348,rich=True)
    gate(k)
    crown(k)


def tower(r, h, *, ink=WISTERIA, roof=INDIGO, top=2.26, shape="bell", banner=0, rich=False):
    """A round spired turret with raised ribs and three-quarter glazing."""
    k = Kit()
    n = 16 if rich else 12
    spin(k,ZERO,[(r*1.153,-.24*r),(r*1.19,.297*r),(r,.601*r),(r*.879,h*.47),
                 (r*.897,h-.951*r),(r*1.034,h-.771*r),(r*1.081,h-.578*r),
                 (r*1.163,h-.219*r),(r*1.177,h),(0,h)],
         tones(INDIGO,VIOLET,ink,mix(ink,NAVY,.36),ink,BRASS,HONEY,ink,BRASS,PORT),
         n,uv=SATIN)
    for y,rho,dh,c in [(.396,1.17,.2,BRASS),(h/r-.81,1.087,.211,BRASS),
                       (h/r-.188,1.203,.143,GOLD)]:
        drum(k,(0,y*r,0),rho*r,dh*r,c,n,uv=METAL)
    ports(k,(0,h-r*2.436,0),r*.918,np.linspace(-1.27,1.27,5),
          .325*r,1.231*r,rich=False)
    if rich:
        for a in np.linspace(-1.586,1.586,6):
            x,_,z = polar(a,.886*r)
            drum(k,(x,h*.536,z),r*.076,h-.987*r,PLUM,6,uv=SATIN)
        ports(k,(0,.867*r,0),1.006*r,[-.783,0,.783],.331*r,.811*r,energy=.427)
    dome(k,(0,h,0),r*1.105,r*top,roof,silhouette=shape,detail=int(rich))
    if banner:
        y = h+top*r
        drum(k,(0,y+.812*r,0),r*.038,r*1.77,BRASS,6,uv=METAL)
        swallow(k,(0,y+1.573*r,0),r*2.418,.864*r,banner,RUBY)
    elif rich:
        star(k,(0,h+top*r+.814*r,0),.439*r,GILT,4,(0,.486))
    return k


def arcade(k,side):
    # Connected roofs keep the sky visible between the tall spires.
    block(k,(side*24,-22.43,-.43),(31.441,14.77,12.81),AMETHYST,bevel=.62)
    for y,h,d,c in [(-25.36,.657,13.57,PORT),(-16.19,.963,13.7,BRASS),
                    (-14.73,1.394,14.146,VIOLET),(-13.908,.431,14.342,GOLD)]:
        block(k,(side*24,y,-.43),(30.472+.093*d,h,d),c,uv=SATIN)
    for j in range(7):
        x = side*(12.941+3.977*j)
        window(k,(x,-23.937,6.116),1.711,6.514,rich=True)
        block(k,(x,-12.917,5.531),(2.236,2.046,1.84),WISTERIA,bevel=.24)
        block(k,(x,-11.87,5.54),(2.439,.241,2.131),HONEY,uv=METAL)


def terrace(k):
    cushion(k,(0,-29.351,0),49.28,22.73,12.861,PLUM,BRASS,24)
    # A satin skirt with gathered hems falls over the lip of the island.
    frill = Kit()
    festoon(frill,ZERO,1,25,.169,RUBY,segments=6)
    k.merge(frill,np.diag([49.23,32.54,22.63]),(0,-29.123,0))
    for y,r,dh,tint in [(-29.193,49.321,.341,GOLD),(-28.846,48.906,.371,PORT)]:
        spin(k,(0,y,0),[(r,-dh),(r,dh),(0,dh)],tint,64,(1,1,.447),uv=METAL)
    for j in range(8):
        z = 13.49+j*1.232
        y = -25.441-.469*j
        width = 11.77+j*.53
        block(k,(0,y-.481,z),(width,.962,1.414),PARCHMENT,uv=WOOD)
        block(k,(0,y-.066,z),(width*.479,.271,1.498),RUBY)
        for s in (-1,1):
            block(k,(s*width*.227,y+.073,z),(.214,.107,1.481),HONEY)
    for side in (-1,1):
        arcade(k,side)
        for j,x in enumerate((16.48,24.34,31.61)):
            z = (20.94,18.46,15.38)[j]
            y = -28.369
            orb(k,(side*x,y,z),(.884,.873,.857),GILT,8,4,uv=(.211,.467))


def build(sky):
    site = sky.site("royal_court",BEARING,DISTANCE)
    k = Kit()
    terrace(k)
    for side in (-1,1):
        k.merge(tower(5.31,25.34,ink=LILAC,roof=INDIGO,shape="onion",top=1.892,rich=True),
                at=(side*20.26,BASE,.347))
        k.merge(tower(3.49,29.434+side*1.873,ink=WISTERIA,roof=VIOLET,shape="spire",
                      top=2.431,banner=1,rich=True),at=(side*31.49,BASE,-10.153))
        k.merge(tower(4.128,17.89-side*1.219,ink=MAUVE,roof=NAVY,shape="onion",top=1.629),
                at=(side*40.93,BASE,1.693))
        k.merge(tower(3.194,15.613,ink=IRIS,roof=JADE,shape="round",top=1.211),
                at=(side*29.364,BASE,10.417))
        k.merge(tower(2.387,21.147,ink=LILAC,roof=PLUM,shape="bell",top=3.717,
                      rich=True),at=(side*12.59,BASE,8.34))
        # Two split heraldic standards run from the arcade down to the stairs.
        x = side*29.364
        block(k,(x,-18.032,13.62),(3.91,.334,.374),BRASS,uv=METAL)
        ribbon(k,(x,-18.131,13.736),3.38,8.911,CRIMSON,wind=.277)
        star(k,(x,-20.461,14.354),1.018,GILT,4,WARM)
    site.add(k)
    k = Kit()
    keep(k)
    site.add(k,name="diadem")
    site.light((0,-19.267,16.34),12.748,.933)
    site.light((0,10.69,2),13.77,1.37,TEAL)
    for s in (-1,1):
        site.light((s*16.31,-7.318,7.061),17.68,.841,"ffab71")
