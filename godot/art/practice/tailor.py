"""A pine lodge turned into a little sparring club.
Godot coordinates, +Y up, +Z towards the open side of the ring.
"""
from sugar import *  # noqa: F403
from patisserie import paw

SLATE, NAVY, DENIM, TURQUOISE = "354366", "172a51", "1965a6", "13b9b7"
RED, OCEAN, FELT, CANARY = "e0324f", "2677cb", "28b4b7", "ffc73b"
CHESTNUT, OAK, PLANK = "79333a", "ad5436", "de864d"
FLAX = "feebc9"
FLAT = turn(pitch=-pi/2)


def sparkle(radius, color, where=ZERO, face=I, n=5, depth=.02):
    a = angles(2*n)
    s = radius*np.where(np.arange(2*n) % 2, .56, 1.)
    pts = curve(np.stack([s*np.sin(a), s*np.cos(a)], -1), 3, True)
    tablet(where, pts, depth, color, CLOTH, .14, face)


def seam(r, y, paint, count=88, thickness=.013, spin=I, origin=ZERO, part=.56):
    a = tau/count
    for t in angles(count):
        p = plan(t + np.array([0., a*part]), r, y) @ spin.T + origin
        pipe(p, thickness, paint, CLOTH, 5)


def mat():
    # All the edges below the top roll away from the 4.85m physics disc.
    lathe(ZERO, [(0.,-.956),(4.51,-.956),(4.731,-.85),(4.794,-.12),
          (4.811,-.06),(4.79,-.021),(4.72,-.012),(0.,-.012)], NAVY, CLOTH, 108)
    hoop(Y*-.811,4.733,.066,GOLD,BRASS,112,7)
    # Padded skirt panels separate the two corners. Red at +X, blue at -X.
    for i, a in enumerate(angles(24,tau/48)):
        with at(plan(a,4.748,-.518),turn(a)):
            ink = RED if sin(a)>0 else OCEAN
            box(ZERO,(1.22,.64,.172),ink,CLOTH,.08,.076)
            if i%2==1:
                with at((0.,.0,.089), I, (.34,.34,.141)):
                    paw(ZERO,1.,MILK,finish=CLOTH)
            else:
                sparkle(.207,FLAX,(0.,.0,.094),depth=.033)
    hoop(Y*-.187,4.794,.054,FLAX,CLOTH,112)
    lathe(ZERO,[(0.,-.149),(4.812,-.149),(4.863,-.104),(4.859,-.061),
          (4.81,-.004),(4.76,0.),(.0,.0)],"5792b7",CLOTH,112)
    # Field of turquoise canvas, two curved start lines and piped borders.
    def stripe(lo,hi,paint,y=.001):
        a = angles(120)
        sheet([plan(a,hi,y),plan(a,lo,y)],paint,CLOTH)
    stripe(.0,4.582,"22939b")
    stripe(4.582,4.72,FLAX)
    stripe(4.737,4.76,HONEY)
    for ink, a in [(RED,.0),(OCEAN,pi)]:
        t = np.linspace(a,a+pi,81)
        sheet([plan(t,4.555,.002),plan(t,3.953,.002)],ink,CLOTH,close=False)
    stripe(3.87,3.93,FLAX,.004)
    stripe(2.221,2.266,"79d2c4",.004)
    stripe(.0,2.221,"269ea5",.002)
    seam(4.46,.005,FLAX,112,.011)
    seam(2.119,.002,"b7e6cf",66,.012)
    for y,scale,ink in [(.007,1.136,"178783"),(.017,1.07,"ffce62")]:
        with at((0.,y,.0),FLAT,(scale,scale,.035)):
            pad = curve([(0.,.17),(.28,.05),(.52,-.35),(.48,-.6),(.27,-.66),
                         (.0,-.57),(-.27,-.66),(-.48,-.6),(-.52,-.35),(-.28,.05)],6,True)
            tablet(ZERO,pad,.181,ink,CLOTH,.246)
            for s in (-1.,1.):
                for x,cy,r,roll in ((.22,.53,.198,.12),(.61,.24,.17,.44)):
                    egg((s*x,cy,0.),(r,r*1.36,r*.46),ink,CLOTH,24,10,turn(roll=-s*roll))
    for side in (-1.,1.):
        with at(X*1.47*side + Y*.003, FLAT,(.105,.105,.025)):
            for i in range(4):
                sparkle(.76, "aceddf",Y*(i-1.5)*2.12)
        for i in range(-3,4):
            a = side*(pi*.5+.281*i)
            sparkle(.159,FLAX,plan(a,4.16,.005),FLAT @ turn(roll=-a),depth=.009)


def rope():
    # The front is left open to see both paws, even close to the floor.
    strands = [(.34,"d53651"),(.72,MILK),(1.11,OCEAN)]
    arc = np.array([1.69,2.416,pi, tau-2.416,tau-1.69])
    for t in arc:
        with at(plan(t,5.046,-.99), turn(t)):
            ink = "275785" if abs(t-pi)<.2 else OCEAN if t>pi else RED
            drum(Y*.98,.14,2.06,NAVY,ENAMEL,.029,14)
            drum(Y*.121,.298,.23,GOLD,BRASS,.036,16)
            box((.0,1.59,.0),(.421,1.563,.411),ink,CLOTH,.166,.157)
            for lv, color in strands:
                hoop((.0,lv+.99,.0),.232,.026,ink,ENAMEL,16)
            egg((.0,2.432,.0),.18,GOLD,BRASS)
            for side in [-1.,1.]:
                sparkle(.127,FLAX,(side*.214,2.186,.0),turn(side*pi/2))
    for a,b in zip(arc,arc[1:]):
        t = np.linspace(a,b,26)
        sag = .133*np.sin(np.linspace(.0,pi,len(t)))
        for lv, color in strands:
            p = plan(t,5.046)
            p[:,1] = lv - sag
            pipe(p,.047,color,CLOTH,9,anchor=Y)


def club():
    # Loft floor. Wide skirting behind the ropes, beams around three windows.
    for i in range(26):
        box(((i-12.5)*1.125,-1.088,.0),(1.123,.2,23.84),[PLANK,"e6965d","d48349","e29354"][i%4],CRUMB,.026)
    box((.0,.033,-8.8),(30.,2.056,.4),CHESTNUT,CRUMB,.09)
    for i in range(34):
        box(((i-16.5)*.896,.057,-8.59),(.881,1.905,.21),[OAK,"c86d48","b46140"][i%3],CRUMB,.071)
    for lv in (-.91,.9):
        box((.0,lv,-8.4),(30.,.24,.45),CHESTNUT,CRUMB,.091)
    box((.0,1.055,-8.419),(30.,.122,.461),GOLD,BRASS,.036)
    for x in range(-16,17,4):
        box((x,4.084,-8.93),(.422,10.18,.54),OAK,CRUMB,.089)
        for j in range(4):
            box((x+j,4.09,-8.945),(.092,6.06,.14),"d77c49",CRUMB,.024)
        box((x,1.371,-8.93),(.58,.631,.65),CHESTNUT,CRUMB,.043)
        for h in [1.16,1.586]:
            box((x,h,-8.919),(.604,.073,.68),GOLD,BRASS,.021)
    for lv in (3.302,5.974,8.2):
        box((.0,lv,-8.983),(34.,.129,.169),OAK,CRUMB,.04)
    for side in (-1.,1.):
        box((side*12.,2.402,.0),(.4,6.856,20.3),OAK,CRUMB,.08)
        for j in range(8):
            box((side*11.847,j*.83-.391,.0),(.16,.806,20.28),["c47941","b25a36"][j%2],CRUMB,.04)
        for z in (-6.,0.,6.):
            box((side*11.725,2.34,z),(.45,6.832,.58),CHESTNUT,CRUMB,.065)
    box((.0,6.277,-8.203),(32.22,.48,1.359),CHESTNUT,CRUMB,.098)
    box((.0,6.211,-5.),(26.,.548,.625),OAK,CRUMB,.098)


def ridge():
    # Beyond the windows, two rows of felt mountains and a few snowy firs.
    for i in range(15):
        y = .4+1.7*cos(i*2.664)
        egg((i*4.79-34.,y-3.82,-21.-i%2),(6.707,8.2,4.8),
            ["72b7cf","4ca1bf","8cbcd7"][i%3],CLOTH,16,10)
    for i in range(19):
        x = (i-9)*2.714
        egg((x,-.69+cos(i*2.3),-15.1-.61*(i%2)),(3.24,3.85,3.06),
            ["69bdae","7bd6ae","549d9e"][i%3],CLOTH,13,8)
    for i in range(20):
        x = (i-9.5)*1.878
        with at((x,.12,-12.-.722*(i%3)),scale=.719+.269*(1.+cos(i*2.281))):
            for j in range(3):
                r = .786-j*.154
                lathe(Y*(1.018+j*.556),[(0.,.0),(r*.9,.0),(r,.127),(r*.945,.271),
                    (r*.231,1.042),(.032,1.137),(.0,1.138)],["13867c","21ae81","5dc184"][j],CLOTH,11)


def bag():
    # The swivel hangs from the main beam at y=5.97. Leather, two broad
    # contrast panels and a paw that turns with the drum.
    with at(Y*-4.01):
        lathe(ZERO,[(0.,-1.184),(.46,-1.183),(.576,-1.112),(.64,-.98),
              (.671,-.51),(.638,.983),(.61,1.086),(.534,1.17),(0.,1.17)],RED,CLOTH,32)
        for side in (-1.,1.):
            drum(Y*(side*.807),.661,.193,FLAX,CLOTH,.018,32)
            hoop(Y*(side*.998),.634,.022,NAVY,CLOTH,32)
            seam(.668,side*.679,FLAX,38,.011)
        drum(Y*1.18,.486,.073,NAVY,CLOTH,.025)
        with at(Z*.668,scale=(.519,.519,.22)):
            paw(ZERO,1.,MILK,finish=CLOTH)
        for spin in angles(4,.67):
            with at(ZERO,turn(spin)):
                box((.0,1.045,.565),(.147,.468,.153),GANACHE,CLOTH,.042)
                hoop((.0,1.284,.572),.094,.026,GOLD,BRASS,16,6,FRONT)
                pipe([(0.,1.364,.557),(.0,2.03,.0)],.023,NAVY,BRASS,7)
    pipe([(0.,-1.984,.0),(.0,.0,.0)],.044,CHESTNUT,CLOTH,10)
    for i in range(3):
        hoop((.0,-1.94+i*.179,.0),.115,.026,GOLD,BRASS,20,6,turn(i*pi/2)@FRONT)


def gong():
    # Counterweighted brass bell on a separate little wooden wall plaque.
    drum((0.,.0,-.129),.883,.19,CHESTNUT,CRUMB,.059,36,FRONT)
    drum(ZERO,.783,.089,"285067",CLOTH,.024,36,FRONT)
    hoop(Z*.065,.737,.043,GOLD,BRASS,40,7,FRONT)
    for t in angles(8,tau/16):
        egg((.652*sin(t),.652*cos(t),.057),.052,ROSE_GOLD,BRASS,9)
    lathe((.0,-.298,.517),[(.0,.143),(.389,.102),(.425,.049),(.470,.047),
          (.506,.079),(.505,.142),(.411,.191),(.376,.256),(.329,.519),
          (.285,.614),(.148,.676),(.0,.683)],GOLD,BRASS,36)
    hoop((.0,-.091,.517),.392,.022,BUTTER,BRASS,38)
    hoop((.0,.084,.517),.35,.018,COPPER,BRASS,34)
    egg((.0,-.243,.517),(.101,.19,.101),HONEY,BRASS)
    hoop((.0,.459,.517),.111,.031,COPPER,BRASS,18,6,FRONT)
    pipe([(.0,.547,.0),(.0,.547,.626)],.041,NAVY,ENAMEL)
    sparkle(.121, MILK,(.0,.04,.894))


def weights():
    box((.0,.302,.0),(2.921,.561,.921),OAK,CRUMB,.085)
    for x in [-1.24,1.24]:
        box((x,.493,-.226),(.138,1.375,.326),CHESTNUT,CRUMB,.055)
    box((.0,.615,.0),(3.111,.139,.989),PLANK,CRUMB,.05)
    for j, ink in enumerate([FELT,CANARY,RED]):
        with at(X*((j-1)*.95)+Y*.676):
            pipe(curve([(-.214,.348,.0),(-.284,.649,.0),(-.218,.816,.0),
                (.218,.816,.0),(.284,.649,.0),(.214,.348,.0)],4),.069,SLATE,ENAMEL)
            lathe(ZERO,[(.0,.0),(.201,.0),(.313,.055),(.405,.23),(.392,.362),
                    (.283,.508),(.166,.541),(.0,.55)],ink,ENAMEL,19)
            drum(Z*.368+Y*.258,.162,.1,NAVY,ENAMEL,.027,17,FRONT)
            sparkle(.116,MILK,Z*.413+Y*.26)


def mitts():
    # Padded gloves meet on crossed leather laces.
    for side in (-1.,1.):
        with at((side*.431,-.095,.0),turn(-side*.157,0.,side*.522)):
            ink = RED if side>0 else OCEAN
            trim_ink = JAM if side>0 else DENIM
            egg((.0,.125,.0),(.431,.502,.383),ink,CLOTH,20,12,power=.784)
            egg((-side*.293,-.076,.159),(.192,.287,.226),ink,CLOTH,14,7,turn(roll=side*.516))
            box((.0,-.38,.0),(.57,.227,.525),trim_ink,CLOTH,.096)
            box((.0,-.41,.0),(.59,.143,.552),MILK,CLOTH,.068)
            hoop(Y*-.508,.226,.049,trim_ink,CLOTH)
            sparkle(.166,MILK,(.0,.166,.381),depth=.04)
    pipe(curve([(-.86,.24,.0),(-.41,.361,.0),(.0,.84,.0),(.41,.361,.0),(.86,.24,.0)],6),
          .031,MILK,CLOTH)
    hoop((.0,.84,.0),.076,.026,GOLD,BRASS,20,7,FRONT)


def decor():
    # Little cotton pennants across the top of each bank of windows.
    for slot in range(-4,4):
        cx = slot*4 + 2
        x = np.linspace(-2.048,2.048,30)
        y = 4.054-.607*(1.-(x/2.)**2)
        cord = np.stack([x+cx,y,np.full_like(x,-7.933)],-1)
        pipe(cord,.045,CARAMEL,CLOTH,6)
        for i,t in enumerate(np.linspace(-1.58,1.58,5)):
            height = 4.054-.607*(1.-(t/2.)**2)
            with at((t+cx,height-.271,-7.89),turn(.0,-.065,.296*t)):
                shape = np.array([[-.334,.298],[.334,.298],[.0,-.475]])
                tablet(ZERO,shape,.039,[RED,CANARY,FELT,INDIGO,ROSE][(i+slot)%5],CLOTH)
                if (i+slot)%3==0:
                    sparkle(.177,MILK,(.0,.066,.028))
    for side in (-1.,1.):
        with at((side*7.2,-.99,-5.984),turn(-side*.404)):
            # Corner bar stool, glass water bottle, a folded towel.
            for t in angles(4,.71):
                pipe([plan(t,.424),plan(t,.273,.819)],.078,OAK,CRUMB)
            hoop(Y*.301,.346,.035,GOLD,BRASS,16)
            drum(Y*.836,.51,.203,RED,CLOTH,.078,24)
            box((.0,1.029,.0),(.731,.18,.463),MILK,CLOTH,.083)
            for x in [-.243,-.182]:
                box((x,1.029,.0),(.052,.183,.47),FELT,CLOTH,.016)
            lathe((side*.65,.0,.35),[(.0,.0),(.146,.0),(.183,.057),(.183,.65),
                  (.139,.744),(.099,.757),(.1,.926),(.0,.926)],SKY,GLAZE,16)
            drum((side*.65,.917,.35),.12,.105,RED,ENAMEL,.024,16)
