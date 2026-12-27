"""Below the fight, plush toys travel from the spool bench to the wrapping room."""
import math

import numpy as np

from playthings import cube, friend, gift
from rooms import pendant, sewing_machine, spool
from wheels import gear
from workshop import (AX, AZ, BRASS, BRONZE, CEDAR, CHERRY, COPPER, CREAM, DEEP, ENAMEL, FLOOR,
                      GILT, GOLD, HONEY, IRON, Kit, METAL, MIDNIGHT, MINT, PETROL, PLUM, RED,
                      STEEL, TEAL, UP, WALNUT, block, drum, joist, mix, orb, pipe, ring, rng,
                      sheet, spin, trim, turn)

BENCH = -17.25
WELL = -19.74
STATION = 12.24


def parquet(k):
    # Broad staggered boards and darker framing timbers.
    gen = rng(754)
    for j in range(40):
        z0 = (j/20-1)*AZ
        z1 = z0+AZ/20
        x = np.arange(-AX+11.61*j*.47%11.61,AX,11.61)
        cuts = np.unique(np.r_[-AX-.21,x,AX+.21])
        for a,b in zip(cuts,cuts[1:]):
            # Subdivide for the soft cast shadows from the viaduct and benches.
            xx,zz = np.meshgrid(np.linspace(a,b,4),np.linspace(z0,z1,3))
            v = np.stack([xx,np.full_like(xx,FLOOR),zz],-1)
            tint = mix(WALNUT,STEEL,gen.uniform(.197,.611))
            stain = np.array([.871,1,.923])[:,None,None]
            sheet(k,v,tint*gen.uniform(.861,1.161)*stain)
    for x,z in [(34,0),(-34,0),(0,32),(0,-32)]:
        block(k,(x,FLOOR+.129,z),(AX*1.56 if not x else 5.8,.24,
              AZ*1.81 if not z else 6.17),MIDNIGHT)
        for side in (-1,1):
            dx,dz = (side*1.94,0) if x else (0,side*2.11)
            block(k,(x+dx,FLOOR+.27,z+dz),
                  (AX*1.56 if not x else .31,.21,AZ*1.81 if not z else .31),BRONZE)


def flywheels(hall,k):
    n, small, module = 36,20,.401
    speed = .148
    for sign, name in [(-1,"west_cam"),(0,"main_cam"),(1,"east_cam")]:
        offset = sign*(n+small)*module*.5
        count = small if sign else n
        r = count*module*.5
        pivot = np.array([offset,WELL,0])
        phase = -math.pi/small if sign else 0
        orientation = turn(pitch=-math.pi/2,roll=phase)
        moving = gear(count,module,BRONZE if sign else BRASS)
        hall.add(name,moving,pivot,orientation)
        hall.motor(name,pivot,UP,speed=-speed*n/small if sign else speed)
        drum(k,pivot-[0,4.05,0],r*.79,4.41,DEEP,20,uv=ENAMEL)
        drum(k,pivot-[0,2.51,0],r*.179,4.91,IRON,9)
        drum(k,pivot-[0,1.93,0],r*.76,.771,PETROL,18)
        ring(k,pivot-[0,1.373,0],r*.714,.26,.35,COPPER,20,np.eye(3))
    # Curved supply lines run out toward the bobbins.
    for sign in (-1,1):
        for side in (-1,1):
            path = [(sign*2.4,BENCH-.987,side*(STATION-1.14)),
                    (sign*2.4,FLOOR+1.43,side*(STATION-1.14)),
                    (sign*2.4,FLOOR+1.43,side*6.83),
                    (sign*17.72,FLOOR+1.43,side*6.83),(sign*17.72,FLOOR+1.43,side*2.71)]
            pipe(k,path,.441,n=7)


def bobbin(k,x):
    spin(k,(x,0,0),[(2.981,FLOOR-.33),(3.44,FLOOR+.77),(3.21,-23.27),
                    (3.11,-22.48),(2.56,-21.04),(2.56,-14.56),(2.87,-14.26),
                    (2.95,-13.81),(2.73,-13.66),(0,-13.66)],
         [IRON,DEEP,TEAL,BRONZE,CEDAR,CHERRY,HONEY,BRASS,BRONZE,PETROL],
         18,uv=ENAMEL)
    for y in np.linspace(-20.41,-15.14,7):
        drum(k,(x,y,0),2.59,.193,PLUM,18)
    drum(k,(x,-13.17,0),1.56,1.51,TEAL,12,uv=ENAMEL,bevel=.18)
    drum(k,(x,-11.99,0),.734,1.529,BRONZE,9,uv=METAL)
    orb(k,(x,-11.111,0),(.69,.451,.69),GILT,9,4,uv=(0,.319))
    for sign in (-1,1):
        path = [(x,-15.112,sign*2.39),(x,-15.112,sign*6.13),
                (x,-20.16,sign*6.13),(x,-20.16,sign*12.31),(x*.76,-20.16,sign*12.31)]
        pipe(k,path,.373,COPPER,n=7)


def gantry(k,x):
    for s in (-1,1):
        block(k,(x,3.13,2.246*s),(.42,6.93,.571),TEAL,bevel=.093,uv=ENAMEL)
        for y in (.34,5.68):
            trim(k,(x,y,2.246*s),(.52,.367,.79),BRASS)
    block(k,(x,6.13,0),(.97,.49,5.89),DEEP,bevel=.14,uv=ENAMEL)
    pendant(k,(x,5.337,0),.981,BRONZE)
    for s in (-1,1):
        joist(k,(x,4.459,2.246*s),(x,6.04,.69*s),.266,.29,BRONZE)


def bench(wrap):
    k = Kit()
    for x in range(-14,15,7):
        for sign in (-1,1):
            block(k,(x,-4.82,1.71*sign),(.94,8.31,.92),PETROL)
            block(k,(x,-8.473,1.71*sign),(1.16,1.41,1.21),BRONZE)
            if x!=14:
                joist(k,(x,-1.07,sign*1.76),(x+7,-7.61,sign*1.76),.381,.441,DEEP)
    block(k,(0,-.883,0),(31.19,1.56,4.61),MIDNIGHT,bevel=.32)
    for side in (-1,1):
        block(k,(0,-.531,side*2.26),(31.33,.754,.33),TEAL,bevel=.091,uv=ENAMEL)
        trim(k,(0,-.11,side*2.31),(31.37,.131,.253),BRONZE)
    for j in range(-15,16):
        block(k,(j,-.042,0),(.942,.21,4.03),WALNUT if j%3 else CEDAR)
    for x in (-8.17,6.62):
        gantry(k,x)
    if wrap:
        k.merge(friend("c58854",False,TEAL),turn(.331)*1.673,(-11.74,.09,0))
        k.merge(friend(MINT,True,CHERRY),turn(-.273)*1.34,(-7.9,.09,0))
        k.merge(gift(RED),turn(-.269)*1.734,(2.89,.052,0))
        k.merge(gift(PETROL),turn(.07)*1.897,(7.16,.058,0))
        k.merge(gift(GOLD,CHERRY),turn(.27)*1.51,(12.39,.065,0))
        cube(k,(-1.71,.02,-.215),2.73,TEAL,.169)
    else:
        for j in range(5):
            spool(k,(-13.426+j*1.37,.053,.38*math.sin(j*5)),
                  2.182+.548*math.cos(j),(CHERRY,CREAM,TEAL)[j%3])
        # From loose cloth and a machine to a row of completed animals.
        for j in range(4):
            block(k,(-5.442,.362+.574*j,-.183),(3.34,.584,2.989),
                  (TEAL,PLUM,HONEY,CREAM)[j],turn(.087*j),.145)
        machine = Kit()
        sewing_machine(machine,0,0,0,PETROL)
        k.merge(machine,np.eye(3)*2.023,(.261,.037,.11))
        k.merge(friend(CREAM,True,RED),turn(-.38)*1.356,(8.355,.082,0))
        k.merge(friend(HONEY),turn(.21)*1.63,(12.08,.084,0))
    return k


def stores():
    """Stacked lumber, scuffed packing boxes and a service tank."""
    k = Kit()
    for j in range(4):
        block(k,(0,j*.55+.26,0),(7.71-.17*j,.548,3.47),CEDAR if j%2 else WALNUT,
              turn(-.041*j),.071)
    for x in (-2.46,2.46):
        block(k,(x,1.11,0),(.461,2.26,3.59),BRONZE)
    for i,(x,y,z) in enumerate([(-3.11,0,3.54),(.731,0,3.17),(-2.341,3.13,3.51)]):
        block(k,(x,y+1.594,z),(3.11,3.163,3.071),TEAL if i==2 else CEDAR,bevel=.179)
        for sign in (-1,1):
            block(k,(x,y+1.58+1.226*sign,z),(3.22,.284,3.24),BRONZE)
    for x in (6.31,10.19):
        drum(k,(x,4.43,.19),1.701,9.61,DEEP,12,uv=ENAMEL,bevel=.53)
        for y in (1.39,7.87):
            drum(k,(x,y,.19),1.781,.429,BRONZE,12,uv=METAL)
    pipe(k,[(6.31,9.12,.19),(6.31,11.26,.19),(10.19,11.26,.19),(10.19,9.12,.19)],
         .524,COPPER,n=7)
    return k


def build(hall):
    bed, lines = Kit(), Kit()
    parquet(bed)
    flywheels(hall,bed)
    for side in (-1,1):
        bobbin(bed,side*18.91)
        basis = turn(math.pi if side>0 else 0)
        pos = np.array([0,BENCH,side*STATION])
        lines.merge(bench(side>0),basis,pos)
        for x in (-8.17,6.62):
            hall.lamp(pos+basis @ [x,4.86,0],9.83,.889,"ffb145")
        hall.lamp((side*18.86,-10.1,0),8.71,.28)
    hall.add("well",bed)
    hall.add("assembly",lines)
    supply = stores()
    for wall in hall.walls:
        for j,x in enumerate((-29.38,17.63)):
            angle = (-.13 if j else .21)+(.09 if wall is hall.west else 0)
            wall.add(supply,"bins",at=(x,FLOOR,13.61 if wall.half>50 else 14.73),
                     basis=turn(angle))
