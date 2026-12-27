"""Captain Crumb and the two junior lookouts, carved in place above the surf."""

import numpy as np

from trade import (BAMBOO, CORAL, CORD, EBONY, GOLD, HONEY, IVORY, LEMON, PITCH, TAU, WINE, Kit,
                   cord, drum, hoop, orb, sheet, spin, turn)
from treasure import star


def hat(k):
    """A cocked felt brim wrapped with a strand of bullion."""
    m=Kit()
    # Lift the sides and the front. A diagonal stripe reads against the sky.
    a=np.arange(25)*TAU/24
    r=np.array([.28,.76,1])[:,None]
    x,z=r*np.cos(a),r*np.sin(a)
    y=.64*r**2.4*(.67+.33*np.cos(3*a+1.57))
    edge=np.stack([.94*x,y,.84*z],-1)
    sheet(m,edge,["162440",PITCH,"192c55"],reverse=True,back=True)
    cord(m,edge[-1],.061,GOLD,5,False)
    spin(m,(0,0,0),[(.72,0),(.71,.46),(.58,.72),(.32,.77),(0,.8)],
         ["172642","273655","283857","3a4468",PITCH],14,scale=(1,1,.88))
    hoop(m,(0,.32,0),.67,.089,CORAL,15,sides=5)
    star(m,(0,.359,.808),.218,IVORY,turn(.027,-.29))
    k.merge(m,turn(.07,.023,-.132),(0,2.19,.29))


def lookout(captain=False):
    k=Kit()
    plumage="fff6de" if captain else "fff0a7"
    for side in (-1,1):
        drum(k,(.247*side,.284,.15),.113,.49,"ed7736",6)
        orb(k,(.265*side,.082,.28),(.241,.141,.36),GOLD,7,4,turn(.113*side))
    orb(k,(0,1,-.12),(.762,.814,.972),plumage,12 if captain else 9,7 if captain else 5,
        turn(0,-.19))
    orb(k,(0,1.96,.253),(.69,.652,.64),plumage,12 if captain else 9,7 if captain else 5)
    if captain:
        hoop(k,(0,1.45,.14),.69,.148,CORAL,15,turn(0,-.17,-.12),6)
        orb(k,(-.61,1.42,.54),(.245,)*3,WINE,7,4)
        # Fluttering ends of a kerchief.
        for i in (0,1):
            t,s=np.meshgrid(np.linspace(0,1,8),[-1,0,1],indexing="ij")
            x=-.64-.69*t*(1-.37*i)
            y=1.48+.14*s-.73*t*i-.28*t
            z=.51+.14*np.sin(t*6)-.18*t*i
            sheet(k,np.stack([x,y,z],-1),CORAL,np.stack([t*.59,t*0],-1),back=True)
    for side in (-1,1):
        # Black-tipped wings swept back over the tail.
        wing=Kit()
        spin(wing,(0,0,0),[(0,-.98),(.44,-.49),(.49,.08),(.38,.69),(.31,.94),(0,1.07)],
             ["fff6e7","b2d6df","7da2bd","6889ab",PITCH,"192441"],9,scale=(.61,1,1))
        k.merge(wing,turn(.14*side,-2.05),(.618*side,1.08,-.293))
        orb(k,(.318*side,2.01,.789),(.105,.143,.091),PITCH,8,5)
        orb(k,(.318*side-.031,2.061,.871),(.037,)*3,IVORY,5,3)
    # One broad saffron bill with an orange lower lip.
    spin(k,(0,1.808,.72),[(.247,-.12),(.349,.171),(.264,.611),(.12,.814),(0,.867)],
         ["da7135","ffca45",LEMON,GOLD,"cc6234"],10,(1,1,.59),turn(0,1.696))
    spin(k,(0,1.712,.73),[(.226,-.06),(.301,.204),(.23,.566),(.117,.749),(0,.793)],
         ["d96030","fe8135","fdad39",GOLD,"b74c30"],9,(1,1,.54),turn(0,1.787))
    if captain:
        hat(k)
    else:
        for i in (-1,0,1):
            orb(k,(i*.166,2.594,.13),(.1,.229,.13),plumage,6,3,turn(0,-.28,-.61*i))
    return k


def colony(k):
    # A lip of turf comes forward far enough to support both webbed feet.
    spin(k,(.12,0,.72),[(.64,4.74,-.83,-1.26),(1.48,6.91,-.48,-.53),
                         (1.32,7.79,0,0),(1.21,8.12,0,0),(.91,8.25,0,0),(0,8.26,0,0)],
         ["7e5b61","b68668","c79675","478e4c","7ec34d","98c449"],10,scale=(1,1,.92))
    k.merge(lookout(True),turn(.72,-.016,.025)*1.29,(.31,8.21,.47))
    # Woven nest anchored to the seaward ledge of the middle rock.
    nest=Kit()
    spin(nest,(0,0,0),[(.87,-.62),(1.25,-.17),(1.49,.22),(1.23,.26),(1.04,.011),(0,0)],
         [EBONY,HONEY,BAMBOO,HONEY,"633e38","80483a"],14,scale=(1,1,.77))
    for i in (0,1,2):
        a=np.arange(17)*TAU/16
        r=1.26+i*.108+.083*np.cos(7*a+i)
        y=-.205+.217*i+.106*np.cos(5*a+i*2.1)
        cord(nest,np.stack([r*np.cos(a),y,.777*r*np.sin(a)],-1),.085,
             (HONEY,BAMBOO,CORD)[i],5,False)
    chick=lookout()
    nest.merge(chick,turn(-.48,-.23,.063)*.65,(-.47,.05,.17))
    nest.merge(chick,turn(.32,-.16,-.134)*.541,(.57,-.07,.15))
    k.merge(nest,turn(-.21,.08,-.11),(2.56,4.47,1.31))
