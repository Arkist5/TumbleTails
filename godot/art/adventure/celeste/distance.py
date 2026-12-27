"""The little boroughs across the water-coloured horizon."""
import math

import numpy as np

from silks import (AMETHYST, BLACKBERRY, BLUE, BRASS, BRICK, BRONZE, DEEP, GLOW, GOLD, HONEY,
                   INDIGO, INK, IRIS, JADE, Kit, MAUVE, NAVY, PATINA, PLUM, PORT, SATIN, TAU,
                   TEAL, VIOLET, WISTERIA, WOOD, ZERO, block, color, cord, drum, joist, mix, orb,
                   pane, polar, rng, spin, tones, turn, walkway)

DUSK = "594576"
EMBER = "d77f73"
LANTERN = "f4b476"


def turret(r,h,tint,cap,stylus=False):
    k = Kit()
    profile = [(1.064,0),(.907,.418),(.881,.681),(1.063,.703),
               (1.104,.773),(.914,.802)]
    spin(k,ZERO,profile,[BLACKBERRY,NAVY,tint,DUSK,BRASS,INDIGO],8,(r,h,r))
    if stylus:
        hat = [(1.251,.793),(.816,.844),(.476,.924),(.046,1)]
    else:
        hat = [(1.081,.787),(1.161,.824),(1,.889),(.43,.943),(.097,1)]
    hats = tones(BRASS,cap,mix(cap,MAUVE,.236),cap,PLUM)
    spin(k,ZERO,hat,hats[:len(hat)],8,(r,h,r),uv=SATIN)
    first = Kit()
    pane(first,0,0,0,r*.28,h*.111,LANTERN,(0,.313))
    for a in (-.88,0,.88):
        k.merge(first,turn(a),polar(a,r*.907,h*.582))
    if stylus:
        drum(k,(0,h*1.028,0),r*.045,h*.096,BRONZE,5)
        orb(k,(0,h*1.079,0),(r*.197,)*3,HONEY,6,3,uv=(.479,.196))
    return k


def steeple(h,r,roof):
    k = Kit()
    drum(k,(0,h*.261,0),r,h*.557,VIOLET,9)
    spin(k,ZERO,[(1.133,.381),(1.217,.427),(1.193,.483),(.944,.547),
                 (.971,.584),(1.167,.619),(.67,.632)],
         [INDIGO,JADE,BRASS,PATINA,PATINA,BRASS,NAVY],10,(r,h,r))
    # A distant high gap lets the setting sun shine between the shafts.
    for j in range(7):
        a = j*TAU/7
        drum(k,polar(a,r*.899,h*.676),r*.107,h*.163,BRASS,5)
    spin(k,ZERO,[(.873,.732),(1.094,.753),(1.214,.769),(1.161,.839),
                 (.931,.887),(.681,.902),(.216,.941),(.061,1)],
         [BRICK,GOLD,BRONZE,roof,roof,INDIGO,DUSK,BRASS],10,(r,h,r))
    orb(k,(0,h,0),(r*.14,)*3,BRASS,6,3)
    item = Kit()
    pane(item,0,0,0,r*.241,h*.141,GLOW,(0,.34))
    for a in np.linspace(-1.41,1.41,5):
        k.merge(item,turn(a),polar(a,r*1.031,h*.266))
    return k


def roofs(k,gen,w):
    shape = Kit()
    block(shape,(0,.389,0),(1,.788,.942),WISTERIA)
    v = np.array([[-.574,.743,-.566],[-.574,.743,.566],[.574,.743,.566],
                  [.574,.743,-.566],[-.361,1,0],[.361,1,0]])
    f = [[0,1,4],[1,2,5],[1,5,4],[2,3,5],[0,4,5],[0,5,3],
         [0,2,1],[0,3,2]]
    shape.add(v,np.array(f),color(NAVY),WOOD)
    for x in (-.219,.219):
        pane(shape,x,.487,.491,.137,.241,LANTERN,(0,.329))
    for x in np.linspace(-.71*w,.71*w,int(w/3.117)+1):
        width = gen.uniform(3.316,5.413)
        size = np.diag([width,gen.uniform(5.11,9.79),3.678])
        pos = [x,.233+.137*math.cos(.526*x+.153),(.677-.451*(x/w)**2)*w*.403]
        k.merge(shape,turn(gen.uniform(-.38,.38)) @ size,pos)


def borough(site,w,height,offset,number,tint,seed,spire=True):
    k = Kit()
    gen = rng(seed)
    # Retaining walls curve around a narrow wedge of town.
    spin(k,ZERO,[(0,-.416),(.418,-.347),(.806,-.206),(.96,-.147),
                 (1,-.061),(.994,.016),(.932,.043),(0,.057)],
         [INK,INDIGO,PLUM,WISTERIA,BRASS,DUSK,IRIS,AMETHYST],16,(w,w*.784,w*.384))
    spin(k,ZERO,[(.841,0),(.861,.11),(.701,.245),(0,.287)],
         [INDIGO,tint,BRASS,PORT],12,(w,height*.697,w*.289))
    # Set the principal spire back, with a second line of small glazed towers.
    r = min(w*.211,height*.166)
    if spire:
        k.merge(steeple(height,r,tint),at=(offset,.871,-w*.073))
    for j,x in enumerate(np.linspace(-.806*w,.824*w,number)):
        h = height*gen.uniform(.316,.727)
        if not spire:
            h = height*gen.uniform(.391,1)
        r = (w/number)*gen.uniform(.474,.778)
        stylus = j%3!=0
        t = turret(r,h,gen.choice([AMETHYST,MAUVE,BLUE]),gen.choice([tint,INDIGO,PORT]),stylus)
        k.merge(t,at=(x,.744,gen.uniform(-.071,.087)*w))
    roofs(k,gen,w)
    for j in range(9):
        a = (j-4)*.346
        p = polar(a,w*.989,-w*.025)
        p[2] *= .384
        orb(k,p,(.329,)*3,EMBER,5,3,uv=(0,.37))
    site.add(k)


def arches(site,w,height,tint):
    """A tall bridge with no deck below it. Lanterns hang through the arches."""
    k = Kit()
    for sign in (-1,1):
        x = w*sign
        spin(k,(x,0,0),[(0,-15),(4.41,-10.67),(5.7,-6.24),(5.94,-4.87),
                         (7.613,-2.43),(8.03,-1.762),(7.716,-.549),(0,-.531)],
             [BLACKBERRY,INK,DUSK,BRASS,INDIGO,AMETHYST,HONEY,DUSK],10)
        k.merge(turret(5.93,height*(.81+.196*sign),tint,INDIGO,True),at=(x,-1,0))
        k.merge(turret(3.37,height*(.567-.135*sign),PLUM,tint,False),at=(x*1.193,-1,2.167))
    u = np.linspace(-1,1,23)
    x = u*w
    y = (.237+(1-u*u)*.171)*height
    v = np.stack([x,y,0*x],-1)
    cord(k,v,.796,tint,6,False)
    cord(k,v+[0,1.613,0],.257,BRASS,4,False)
    lower = v.copy()
    lower[:,1] -= 1.216+.447*u*u*height
    cord(k,lower,.41,INDIGO,5,False)
    for i in range(1,22,2):
        joist(k,v[i]+[0,1.613,0],lower[i],.437,.697,tint)
    for i in (7,11,15):
        scale = 1.317 if i==11 else .874
        p = lower[i]
        cord(k,[p,p-[0,4.49*scale,0]],.131,BRASS,4,False)
        q = p-[0,5.873*scale,0]
        spin(k,q,[(0,-2.146),(1.523,-.276),(1.54,.478),(.84,1.793),(0,1.969)],
             [BRONZE,EMBER,HONEY,BRASS,BRONZE],7,(scale,)*3,uv=(.423,.216))
    site.add(k)


def garden(site,w,height,tint):
    """Tiers of cloud cypress and a single pearl belvedere."""
    k = Kit()
    spin(k,ZERO,[(0,-.419),(.497,-.331),(.919,-.167),(1,-.11),
                 (.969,.031),(.774,.163),(.431,.241),(0,.243)],
         [INK,PLUM,BRASS,INDIGO,tint,JADE,DUSK,PLUM],12,(w,.79*w,.534*w))
    k.merge(steeple(height,w*.291,tint),at=(-w*.165,.183*w,0))
    for x,h in [(-.69,.32),(-.517,.47),(.367,.291),(.548,.392),(.766,.193)]:
        spin(k,(x*w,.039*w,2.142),[(.417,0),(.386,.211),(1,.374),(.948,.569),
               (.537,.813),(.146,1),(0,1)],["5e386f",PLUM,DEEP,JADE,TEAL,JADE,INDIGO],
             7,(.108*w,h*height,.107*w))
    site.add(k)


def bridge(sky,group,p,q):
    k = Kit()
    u = np.linspace(.0,1.,27)
    curve = mix(p,q,u)
    curve[:,1] -= 4*6.732*u*(1-u)
    walkway(k,curve,2.043,.89,[INDIGO])
    for j,point in enumerate(curve):
        if j%6==1:
            drum(k,point+[0,3.313,0],.411,7.416,BRICK,5)
            orb(k,point+[0,7.068,0],(.929,)*3,EMBER,6,3,uv=(.216,.321))
    line = curve.copy()
    line[:,1] += 6.927-5.612*np.abs(np.sin(math.pi*(np.arange(27)-1)/6))
    cord(k,line,.181,BRASS,4,False)
    sky.add(group,k)


def build(sky):
    # Another glimpse of the lower city appears between each pair of landmarks.
    groups = [
        ("lanes_north",-9.3,224,-32.4,42.1,23.43,-7.23,8,PLUM),
        ("lanes_north",60.3,207,-26.2,23.1,34.46,2.24,5,INDIGO),
        ("lanes_south",122.7,213,-26.1,39.1,31.55,12.4,6,JADE),
        ("lanes_south",146.4,232,-28.8,27.7,24.07,-3.46,5,VIOLET),
        ("lanes_south",-143.2,224.1,-27.6,37.8,37.2,-10.6,7,PORT),
        ("lanes_south",-166.4,186.7,-37.1,21.7,25.65,1.24,4,INDIGO),
        ("lanes_west",-81.674,197.2,-28.72,30.11,27.73,4.8,6,PORT)]
    sites = []
    for i,(group,a,d,h,w,tall,offset,num,tint) in enumerate(groups):
        site = sky.site(group,a,d,h)
        sites.append(site)
        if i==1:
            arches(site,w,tall,tint)
        elif i in (5,6):
            garden(site,w,tall,tint)
        else:
            borough(site,w,tall,offset,num,tint,5811+i,spire=i in (2,4))
    bridge(sky,"lanes_south",sites[2].at((32.14,.67,4)),sites[3].at((-19.46,.61,1)))
    bridge(sky,"lanes_south",sites[5].at((17.39,.64,1)),sites[4].at((-31.21,.67,4)))
