"""Countertop toys and the little cargo travelling through the assembly hall."""

import numpy as np

from workshop import (BRONZE, CEDAR, CHERRY, CREAM, ENAMEL, FRONT, GILT, GOLD, HONEY, INK, IVORY,
                      Kit, MAHOGANY, METAL, MIDNIGHT, PETROL, RED, ROSE, TEAL, WALNUT, WOOD,
                      block, cord, drum, mix, orb, pane, spin, sunstar, turn)


def friend(coat=HONEY, rabbit=False, scarf=RED):
    """A little seated doll with a pair of conspicuous bead eyes."""
    k = Kit()
    orb(k,(0,.73,0),(.621,.756,.561),coat,9,5)
    orb(k,(0,.61,.376),(.372,.467,.261),CREAM,7,4)
    orb(k,(0,1.593,0),(.807,.683,.718),coat,11,6)
    for j in (-1,1):
        if rabbit:
            ear = (.234,.632,.184)
            height = 2.594
            x = .361*j
        else:
            ear = (.328,.322,.213)
            height = 2.069
            x = .611*j
        tilt = turn(roll=-.267*j)
        orb(k,(x,height,0),ear,coat,7,4,tilt)
        orb(k,(x,height,.124),np.array(ear)*[.61,.67,.62],ROSE,6,4,tilt)
        orb(k,(.307*j,1.66,.638),(.103,.142,.109),INK,7,4,uv=ENAMEL)
        orb(k,(.586*j,.772,.089),(.219,.427,.223),coat,7,4,turn(.28*j,.28,.276*j))
        orb(k,(.413*j,.269,.407),(.319,.311,.389),coat,7,4)
        orb(k,(.413*j,.256,.697),(.184,.179,.138),CREAM,6,3)
        orb(k,(.182*j,1.023,.647),(.209,.142,.091),scarf,6,3,turn(roll=.147*j))
    orb(k,(0,1.391,.623),(.379,.242,.197),IVORY,8,4)
    orb(k,(0,1.483,.802),(.149,.104,.093),MAHOGANY,7,4)
    orb(k,(0,1.032,.694),(.129,)*3,GOLD,7,3,uv=METAL)
    return k


def sentry(tunic=CHERRY):
    k = Kit()
    for side in (-1,1):
        drum(k,(.218*side,.483,0),.173,.772,INK,7,uv=ENAMEL)
        block(k,(.218*side,.134,.104),(.407,.297,.674),MIDNIGHT,bevel=.081,uv=ENAMEL)
        drum(k,(.551*side,1.36,0),.167,.782,tunic,7,uv=ENAMEL)
        drum(k,(.551*side,1.736,0),.208,.169,GOLD,7,uv=METAL)
        orb(k,(.551*side,.941,0),(.172,.189,.181),IVORY,6,4)
    drum(k,(0,1.27,0),.451,1.268,tunic,10,uv=ENAMEL)
    drum(k,(0,1.034,0),.481,.214,INK,10)
    block(k,(0,1.034,.463),(.345,.196,.119),GOLD,uv=METAL)
    for j in range(3):
        pane(k,0,1.29+j*.21,.472,.648,.071,GILT)
    drum(k,(0,2.119,0),.46,.699,CREAM,11,uv=WOOD,bevel=.093)
    for s in (-1,1):
        orb(k,(.224*s,2.18,.416),(.061,.081,.057),INK,6,3)
        orb(k,(.147*s,2,.473),(.214,.073,.089),WALNUT,6,3,turn(roll=.327*s))
    drum(k,(0,2.81,0),.512,.931,PETROL,11,uv=ENAMEL)
    for y in (2.421,3.217):
        drum(k,(0,y,0),.547,.123,GOLD,11,uv=METAL)
    sunstar(k,(0,2.811,.535),.253,GILT)
    orb(k,(0,3.479,0),(.192,.304,.187),RED,7,4)
    return k


def gift(wrap=RED,ribbon=GILT):
    k = Kit()
    block(k,(0,.637,0),(1.57,1.266,1.341),wrap,bevel=.093,uv=WOOD)
    block(k,(0,1.178,0),(1.718,.302,1.507),mix(wrap,IVORY,.084),bevel=.056)
    block(k,(0,.698,0),(.31,1.36,1.544),ribbon)
    block(k,(0,.698,0),(1.753,1.361,.282),ribbon)
    for side in (-1,1):
        v = np.array([[0,1.35,0],[.32,1.64,.08],[.497,1.592,.073],
                      [.49,1.436,0],[.19,1.37,-.07],[0,1.35,0]])
        v[:,0] *= side
        cord(k,v,.083,ribbon,5,False)
    return k


def cube(k,at,size,tint,rotation=0):
    local = Kit()
    block(local,(0,.5,0),(1,1,1),tint,bevel=.077,uv=WOOD)
    pane(local,0,.5,.512,.769,.771,mix(tint,CEDAR,.421))
    sunstar(local,(0,.5,.527),.337,IVORY)
    k.merge(local,turn(rotation)*size,at)


def horse(coat=CREAM, mane=CHERRY, saddle=TEAL):
    """Carved as a trotting silhouette facing +X. Origin below the stirrups."""
    k = Kit()
    for j in (-1,1):
        # Opposite forelegs and hind legs reach, others tuck underneath.
        for s in (-1,1):
            hip = (.79*s,1.317,j*.261)
            knee = ((.932+j*.44)*s,.641+.43*(j*s>0),.298*j)
            heel = ((1.26+.26*j)*s+.469*j,.156+.393*(j*s>0),.294*j)
            cord(k,[hip,knee,heel],[.256,.199,.146],coat,7)
            orb(k,heel,(.28,.181,.221),BRONZE,7,4,turn(roll=.22*j),METAL)
    orb(k,(0,1.369,0),(1.319,.619,.597),coat,12,6)
    # A sloping neck and a generous rounded muzzle.
    spin(k,(.846,1.319,0),[(.512,0,0,0),(.532,.481,.212,0),
                          (.409,.941,.287,0),(.429,1.432,.549,0),(.271,1.699,.628,0)],
         coat,9,scale=(1,1,.84))
    orb(k,(1.665,2.874,0),(.766,.451,.433),coat,10,5,turn(roll=-.362))
    orb(k,(2.21,2.63,0),(.381,.341,.39),mix(coat,ROSE,.28),8,4)
    for j in (-1,1):
        orb(k,(1.477,3.284,.231*j),(.154,.329,.127),coat,6,3,turn(roll=.177))
        orb(k,(1.696,2.966,j*.414),(.103,.109,.076),INK,6,3)
        cord(k,[(1.135,3.121,.279*j),(1.43,2.678,.371*j),(2.196,2.613,.369*j)],
             .076,saddle,5,False)
        drum(k,(1.41,2.712,.391*j),.114,.078,GOLD,7,FRONT,METAL)
    # Layered curls of the mane and a carved tail.
    for i in range(5):
        orb(k,(.568+.122*i,2.006+.276*i,0),(.347,.292,.338),mane,7,4,turn(roll=-.29))
    cord(k,[(-.913,1.644,0),(-1.427,1.729,0),(-1.843,1.465,-.169),
            (-2.091,1.107,-.22),(-2.42,.916,-.142)],
         [.153,.312,.379,.186,.041],mane,8)
    orb(k,(-.079,1.697,0),(.726,.464,.638),saddle,10,5)
    for j in (-1,1):
        orb(k,(0,1.589,.528*j),(.512,.401,.147),saddle,8,4)
        drum(k,(0,1.538,.658*j),.185,.157,GILT,9,FRONT,METAL)
    return k
