"""Adventure costumes for Tumble Tails. Run in Blender from the repository root.

    blender -b --factory-startup -t 2 -P godot/art/adventure/stitch/sew.py
    ... -- shortcake roulade         # selected wardrobe items
    ... -- dry                       # validate them all without exporting

The regular wardrobe tailor packs one mesh and one cloth draw per piece.
The matching script try_on.py can read the finished GLBs back for fitting.
"""
import math
from math import cos, sin
from pathlib import Path
import sys

import numpy as np

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
from needle import (BERRY, BISQUE, BRASS, DARK, FACE, FELT, FLUFF, GLOSS, GOLD, INK, KNIT, LIGHT,  # noqa: E402
                    METAL, MILK, MINT, NAVY, OVAL, PEARL, PINK, RUBY, SEA, TAU, TWINS, X, Y, Z, ZERO, GLOW,
                    along, angles, applique, ball, bezel, box, egg, export, fluffy, frame,
                    jewel, lathe, mould, radial, ring, rounded, seam, sewn_sheet, soft_star,
                    stuffed, thread, tube, turn, v3)
import frost  # noqa: E402


# The little strawberry bakery ---------------------------------------------------------------

def strawberry(p, r, spin=None):
    """A large berry with raised pips and a hand-cut felt calyx."""
    def shape(q):
        length = 1+.255*q[:, 1:2]
        return q*np.hstack([length, np.ones_like(length), length])

    parts = [ball(ZERO, (.89, 1, .89), BERRY, rings=10, around=16, shape=shape)]
    for j, height in enumerate((-.48, -.017, .425)):
        for angle in angles(7-j%2, .46*(j%2)):
            radius = .89*(1+.255*height)*math.sqrt(1-height*height)
            out = radial(angle)+Y*(height-.18)
            parts.append(stuffed(radial(angle, radius)+Y*height, (.062, .109, .039), LIGHT, 6,
                                 frame(out), GLOSS))
    for angle in range(0, 360, 60):
        normal = turn(y=angle)
        leaf = applique(ZERO, egg(.249, .458, 9, pull=-.4), .139, SEA, spin=turn(x=-57), rings=2)
        parts.append(leaf.move((0, .879, .351)).move(ZERO, normal))
    parts.append(tube([(0, .864, 0), (.075, 1.04, -.028), (.251, 1.121, -.09)],
                      (.092, .073, .048), "168b72", n=7))
    return along(parts, p, spin, r)


def dollop(p, radius, tilt):
    """Fluted piping, twisted and pulled off to one side."""
    def twist(q, a):
        t = np.clip(q[:, 1:2], 0, 1)
        q *= 1+(.20*np.sin(a[:, None]*5+t*3.1))*v3(1, 0, 1)
        q[:, 0] += (.315*t**3.0).ravel()
        return q
    cream = mould([(.001, 0), (.70, .02), (.94, .31), (.87, .588), (.57, .861),
                   (.287, 1.052), (.001, 1.265)], MILK, 20, warp=twist, kind=FLUFF)
    return cream.move(p, turn(y=tilt), radius)


def shortcake():
    # A pleated white chef's cuff, vanilla sponge and jam with cut berries in the middle.
    biscuit, sponge = "e68b36", "ffc562"
    def pleat(q, a):
        q *= 1+(.012*np.cos(20*a[:, None]))*v3(1, 0, 1)
        return q
    cuff = lathe([(.273, .177), (.308, .178), (.316, .194), (.309, .272),
                  (.287, .345), (.259, .336)], MILK, 60, oval=OVAL, warp=pleat)
    parts = [cuff, ring(Y*.207, (.33, .295), .021, RUBY, around=36, sides=7, squash=1.31)]
    parts.append(seam(.332, .207, OVAL, color=LIGHT, length=.032))
    bottom = [(.189, .288), (.292, .283), (.329, .302), (.337, .329), (.332, .36), (.313, .373)]
    top = [(.244, .402), (.311, .395), (.34, .423), (.345, .453), (.336, .488), (.304, .514)]
    for row, level in ((bottom, .311), (top, .472)):
        parts.append(lathe(row, sponge, 36, oval=OVAL, trim=lambda a, r, y: level-y,
                           trim_color=biscuit if row == bottom else "ffb749"))
    parts.append(ring(Y*.383, (.305, .273), .054, MILK, around=40, sides=9))
    for i, a in enumerate(angles(12)):
        # Sliced strawberries have a light heart with a dark rind.
        part = applique(ZERO, egg(.039, .035, 12, pull=-.24), .022, "ff645e", rings=3,
                        border=.011, border_color=RUBY)
        parts.append(part.move(radial(a, .344, OVAL)+Y*.382, turn(y=i*30, z=(-1)**i*8)))
    # A scalloped curtain of drippy icing above the top layer.
    def drips(q, a):
        low = np.clip((.51-q[:, 1])/.04, 0, 1)
        q[:, 1] -= low*(.042+.015*np.sin(a*5+.95))*(.5+.5*np.cos(a*12))**1.6
        return q
    parts.append(mould([(.295, .469), (.344, .47), (.355, .48), (.35, .513),
                        (.321, .535), (.245, .55), (.001, .559)], "ff98ab", 72, oval=OVAL, warp=drips))
    for i, a in enumerate(angles(9, .084)):
        parts.append(dollop(radial(a, .255, OVAL)+Y*.518, .094, i*40))
    parts.append(stuffed(Y*.567, (.204, .076, .176), MILK, 20, kind=FLUFF))
    parts.extend(strawberry((.031, .681, .01), .132, turn(x=16, z=-16)))
    for i, a in enumerate(angles(9, .435)):
        p = radial(a, .251, OVAL)+Y*.569
        parts.append(stuffed(p, .039, (BERRY, PINK, BERRY)[i % 3], 8, kind=GLOSS))
    for part in parts:
        part.swaying(lambda p: .81*(p[:, 1]-.34)/.45)
    return parts


def roulade():
    # Wide peppermint stripes follow the grain around the tucked collar.
    parts = []
    for y, lean, radius, tube_r in ((.002, 7, .231, .054), (-.057, -4, .248, .047)):
        roll = ring(Y*y, (radius+.013, radius-.005), tube_r, RUBY, turn(x=lean, z=-4), 52, 10,
                    kind=KNIT, stripe=.182, trim_color="ffefda")
        roll.grain = np.sin(np.arctan2(roll.p[:, 0], roll.p[:, 2]))*.272 + roll.p[:, 1]*.76
        parts.append(roll)
    # A short wing and a long wing, both cut on the bias. Turn the red edges three-dimensionally.
    def sway(p):
        return np.clip((-p[:, 1]-.094)/.22, 0., 1.)
    for side, length, flare in ((-1, .181, .191), (1, .244, .088)):
        u = np.linspace(-1, 1, 11)
        t = np.linspace(0, 1, 13)
        u, t = np.meshgrid(u, t)
        width = .04+.044*t
        x = .044+side*flare*(1-(1-t)**1.52)+u*width
        y = -.079-length*t+side*u*t*.028+.037*(1-np.abs(u))*t**5
        z = .299+.076*(1-(1-t)**3) - .022*u**2 - .039*(side<0)*t - .016*u*side
        outer = np.stack([x, y, z], -1)
        inner = outer-Z*.029
        axis = length*t+.035*u
        tails = sewn_sheet(outer, inner, Z, BERRY, RUBY, KNIT,
                           shade=(.018-np.abs(np.mod(axis+.018, .102)-.051)).ravel(),
                           axis=axis.ravel(), sway=sway(outer.reshape(-1, 3)), trim_color=MILK)
        parts.extend(tails)
        for i in (0, -1):
            parts.append(tube(outer[:, i]-.012*Z, .014, RUBY, n=6, per=1).swaying(sway))
        parts.append(tube(outer[-1]-.011*Z, .013, GOLD, n=6, per=1).swaying(sway))
        parts.append(thread(outer[-3], Z, MILK, .016, .0033).swaying(sway))
    # A Swiss-roll knot, with a spiral of berry filling.
    center = v3(.041, -.076, .319)
    parts.append(stuffed(center, (.106, .081, .065), BERRY, 16, turn(z=-18), KNIT, e=.75))
    parts.append(bezel(center+Z*.063, .06, .035, "ffb449", kind=FELT, n=20))
    parts.append(bezel(center+Z*.076, .047, .022, MILK, kind=FLUFF, n=18))
    line = [center+v3(.041*t*sin(t*10), .041*t*cos(t*10), .087) for t in np.linspace(.151, 1, 24)]
    parts.append(tube(line, np.clip(np.linspace(.004, .017, 24), 0, .0075), RUBY, n=6, per=1))
    return parts


# Midnight Express --------------------------------------------------------------------------

def locomotive():
    """Brass railway insignia. A round boiler, funnel, glass headlamp and red cowcatcher."""
    parts = [bezel(ZERO, .125, .068, GOLD, n=24),
             bezel(.033*Z, .105, .030, DARK, kind=GLOSS, n=24)]
    for side in TWINS:
        for j, x in enumerate((.138, .158, .186)):
            wing = applique(ZERO, egg(.022, .089-.012*j, 10, pull=-.37), .036, (GOLD, LIGHT, GOLD)[j],
                            spin=turn(z=-side*(68-j*5)), kind=METAL, rings=2)
            wing.move((side*x, -.039+.044*j, .030)).move(ZERO, turn(y=side*17))
            parts.append(wing)
    parts.append(applique((0, .057, .053), rounded([(-.032, .022), (.032, .022),
                                                   (.016, -.029), (-.016, -.029)]),
                          .028, LIGHT, kind=METAL, rings=2))
    parts.append(tube([(-.032, .078, .056), (.032, .078, .056)], .011, GOLD, METAL, n=7, per=1))
    for r, color, z, kind in ((.055, GOLD, .053, METAL), (.039, BERRY, .065, GLOSS),
                              (.024, BISQUE, .081, GLOW)):
        parts.append(bezel((0, -.01, z), r, .026, color, kind=kind))
    parts.append(applique((0, -.06, .058), rounded([(-.052, .014), (.052, .014),
                                                    (.070, -.021), (-.070, -.021)]),
                          .026, BERRY, kind=GLOSS, rings=2))
    for side in TWINS:
        parts.append(stuffed((side*.066, -.023, .051), .014, LIGHT, 8, kind=METAL))
    for x in (-.042, -.014, .014, .042):
        parts.append(tube([(x, -.056, .071), (x*1.17, -.073, .071)], .0052, LIGHT, METAL,
                          n=5, per=1, caps=1))
    return parts


def conductor():
    """Cap with raised forepeak, a lacquered visor, barber-pole chin cord and winged pin."""
    blue, brim = "243d82", "111733"
    oval = (1.05, .977)
    def peak(q, *args):
        q[:, 1] += .145*q[:, 2]
        return q
    cuff = [(.273, .183), (.325, .182), (.346, .194), (.349, .268), (.328, .319), (.273, .304)]
    parts = [lathe(cuff, RUBY, 44, oval=oval, trim=lambda a, r, y: .268-y, trim_color=DARK)]
    for radius, y, thickness, color in ((.341, .2, .012, brim), (.339, .287, .01, GOLD)):
        parts.append(ring(Y*y, (oval[0]*radius, oval[1]*radius), thickness, color, around=40,
                          sides=7, kind=METAL if color == GOLD else FELT))
    profile = [(.001, .295), (.297, .277), (.34, .288), (.399, .335), (.441, .411),
               (.452, .455), (.444, .497), (.418, .531), (.345, .561), (.213, .569), (.001, .551)]
    parts.append(mould(profile, blue, 48, warp=peak, oval=oval, trim=lambda a, r, y: .326-y,
                       trim_color=NAVY))
    parts.append(ring(Y*.492, (.465, .434), .012, GOLD, around=48, sides=7, warp=peak, kind=METAL))
    # Broken light stitches under the piping, following the same rising curve.
    path = np.array([radial(a, .452, oval) for a in np.linspace(0, TAU, 65)])
    parts.append(thread(peak(path.copy())+Y*.455, path, "9cb5ee", .037, .0041))
    # The visor has an ivory thread on its upper face and a fully turned, gold outer edge.
    a, t = np.meshgrid(np.linspace(-1.33, 1.33, 29), np.linspace(0, 1, 6))
    reach = .026+.187*(np.cos(a*1.17)**1.1)
    r = .291 + t*reach
    outside = np.stack([r*np.sin(a)*1.06, .223+.016*t-.18*reach*t-.026*np.sin(a)**2,
                        r*np.cos(a)], -1)
    parts += sewn_sheet(outside, outside-.023*Y, Y, brim, DARK, GLOSS)
    parts.append(tube(outside[-1]-.009*Y, .013, GOLD, METAL, n=7, per=1,
                      out=Y, oval=.91))
    parts.append(thread(.80*outside[-1]+.20*outside[-2], Y, "fde5b3", .029, .0033))
    angles_ = np.linspace(-1.235, 1.235, 25)
    for level, r, color in ((.242, .359, GOLD), (.264, .356, LIGHT)):
        line = [radial(a, r, oval)+Y*(level+.025*sin(a)**2) for a in angles_]
        parts.append(tube(line, .013, color, METAL, n=7, per=1, out=Y))
    for side in TWINS:
        out = radial(side*1.24)
        place = radial(1.24*side, .356, oval)+Y*.271
        parts += [bezel(place, .052, .041, GOLD, frame(out)@FACE, n=14),
                  bezel(place+out*.022, .036, .018, RUBY, frame(out)@FACE, GLOSS, 12),
                  soft_star(place+out*.032, .027, LIGHT, frame(out), rings=2)]
    parts += along(locomotive(), (0, .479, .439), turn(x=9))
    # A smaller, simpler fastening on the back faces the player in Follow view.
    clip = frame(v3(0, -.30, -1))
    mid = v3(0, .299, -.425)
    for side in TWINS:
        parts.append(tube([(0, .289, -.435), (side*.090, .277, -.412), (side*.171, .286, -.386),
                           (side*.234, .321, -.367)], .013, GOLD, METAL, n=7, per=3, out=Y))
    parts += [bezel(mid, .071, .046, GOLD, clip@FACE, n=18),
              bezel(mid+clip@Z*.021, .056, .028, RUBY, clip@FACE, GLOSS, 18),
              soft_star(mid+clip@Z*.035, .044, LIGHT, clip, rings=2)]
    return parts


def whistle():
    """A working-size steam whistle in miniature. Show the dark gap below the bell."""
    red, cord = "df2143", "132455"
    parts = [ring((0, -.018, 0), (.25, .212), .037, cord, turn(x=4), 40, 10,
                  squash=1.24, kind=KNIT),
             ring((0, -.046, 0), (.261, .224), .016, red, turn(x=4), 40, 7)]
    for side in TWINS:
        path = [(.221*side, -.012, .114), (.194*side, -.028, .184), (.135*side, -.063, .257),
                (.064*side, -.107, .310), (.01*side, -.102, .332)]
        for dj, radius, color, kind in ((.008, .024, cord, KNIT), (-.013, .010, GOLD, METAL)):
            strap = tube(np.array(path)+Y*dj, radius, color, kind, n=9, per=4, out=Z)
            strap.swaying(lambda p: .6*(p[:, 2]-.20)/.136)
            parts.append(strap)
        for j, x, y, z in ((0, .158, -.047, .241), (1, .10, -.075, .29)):
            parts.append(stuffed((x*side, y, z), (.029, .035, .027), red if j == 0 else LIGHT,
                                 10, turn(x=-20, z=side*52), METAL if j else GLOSS,
                                 e=.71, sway=.6*(z-.20)/.136))
    # A solid tilted assembly. Everything below the suspension ring swings in one piece.
    pin = v3(.002, -.112, .332)
    spin = turn(x=-10, z=-16)
    bell = [ring(ZERO, .041, .012, GOLD, FACE, 20, 8, kind=METAL)]
    profile = [(.001, -.176), (.072, -.174), (.079, -.169), (.079, -.157),
               (.067, -.153), (.067, -.068), (.059, -.051), (.032, -.046), (.001, -.043)]
    bell.append(mould(profile, GOLD, 28, kind=METAL))
    bell.append(bezel(Y*(-.049), .048, .036, LIGHT, None, n=24))
    bell.append(bezel(Y*(-.098), .068, .061, red, None, GLOSS, n=24))
    bell.append(soft_star((0, -.10, .069), .036, LIGHT, depth=.62))
    for y in (-.125, -.07):
        bell.append(ring(Y*y, .067, .005, LIGHT, around=24, sides=6, kind=METAL))
    bell.append(bezel(Y*(-.201), .049, .069, BRASS, None))
    for side in TWINS:
        bell.append(tube([(.060*side, -.165, .015), (.06*side, -.221, .015)], .011, LIGHT, METAL,
                         n=8, per=1))
    bell.append(bezel(Y*(-.227), .082, .031, GOLD, None, n=24))
    bell.append(bezel(Y*(-.251), .051, .024, BRASS, None, n=20))
    bell.append(stuffed(Y*(-.266), (.041, .024, .041), red, 12, kind=GLOSS))
    for piece in along(bell, pin, spin):
        piece.sway[:] = .60
        parts.append(piece)
    return parts


# Sharkbait Bay ----------------------------------------------------------------------------

def reef():
    """The pilot ghost shark. Its whole grin is the opening in the hood."""
    water, froth, deep = "24d5c4", "b1ffed", "146681"
    scarf = "dd1a40"
    def chin(a):
        edge = np.clip((np.cos(a)+.05)/.766, 0, 1)
        return -.198+.438*edge**2*(3-2*edge)

    def radius(y):
        return .477-.067*np.maximum(0, y/.42)**2.62+.022*np.maximum(0, -y/.20)

    def head(a, r, y):
        c = math.cos(a)
        return v3(r*1.052*sin(a), y, r*c*depth(c, y))

    def depth(c, y):
        # Keep the dorsal studs of Kiwi's head under the fleece.
        room = np.square(np.minimum(c, 0))*np.exp(-np.square((y-.061)/.163))
        return .892+.157*np.maximum(0, c)+.062*room

    def body(q, a):
        t = q[:, 1]
        y = chin(a)+np.minimum(1, t)*(.42-chin(a))+.95*np.maximum(0, t-1)
        scale = np.where(t < 1, radius(y), 1.)
        q[:, 0] *= 1.052*scale
        q[:, 2] *= depth(np.cos(a), y)*scale
        q[:, 1] = y
        return q

    # Hand-roll the lower lip back into the fur so the hem also holds up from underneath.
    profile = [(.48, .48), (.824, .088), (.916, -.015), (.968, -.031), (1., -.004),
               (1.012, .069), (1.010, .17), (1., .30), (1., .48), (1., .69),
               (1., .848), (1., .967), (.41, 1.), (.353, 1.086), (.293, 1.132),
               (.217, 1.157), (.108, 1.171), (.001, 1.177)]
    hood = mould(profile, water, 52, warp=body, trim=lambda a, r, t: .050-t*(.42-chin(a)),
                 trim_color=froth, kind=KNIT)
    parts = [hood]
    # The soft lower edge of the mouth and a row of short stuffed teeth.
    arc = np.linspace(-1.393, 1.393, 35)
    path = [head(a, radius(chin(a))-.002, chin(a)+.003) for a in arc]
    parts.append(tube(path, .022, "ff8093", n=8, per=2, out=Z, oval=1.36))
    for j, a in enumerate(np.linspace(-1.19, 1.19, 11)):
        y = chin(a)
        w = .061
        tip = -.084 if j in (1, 5, 9) else -.068
        contour = [(-w, .023), (w, .023), (w*.79, -.019), (w*.28, tip), (0, tip-.012),
                   (-w*.30, tip), (-w*.83, -.021)]
        tooth = applique(head(a, radius(y)+.010, y), rounded(contour), .049, PEARL,
                          turn(y=math.degrees(a), z=11*sin(a)), rings=2, middle=(0, -.011))
        parts.append(tooth)
    # Set glassy bead eyes in pale turquoise rims, with a pair of stitched nostrils.
    for s in TWINS:
        eye = head(s*.646, radius(.337), .337)
        facing = frame((s*.693, .305, .799))
        parts += along([stuffed(ZERO, (.069, .071, .035), froth, 12),
                        stuffed(Z*.023, (.052, .055, .035), INK, 14, kind=GLOSS),
                        stuffed((-.015, .02, .053), .015, PEARL, 7, kind=GLOW),
                        stuffed((.012, -.019, .055), .007, MINT, 6, kind=GLOW)], eye, facing)
        parts.append(stuffed(head(.826*s, radius(.288), .288), (.042, .017, .014),
                             "ff889a", 10, turn(y=s*52)))
        parts.append(stuffed(head(.154*s, radius(.326), .326), (.012, .016, .015), deep, 8,
                             turn(y=s*8, z=s*26)))
        # Pectoral flippers and three embroidered gill slits per side.
        wing = [(-.056, .038), (-.002, .065), (.088, .027), (.163, -.05), (.193, -.116),
                (.182, -.146), (.063, -.136), (-.041, -.079)]
        parts.append(applique((s*.463, .088, -.068), rounded(wing), .156, water,
                               turn(y=34) if s == 1 else turn(y=146), rings=3, middle=(.042, -.037),
                               border=.023, border_color=froth))
        for j in range(3):
            a = s*(1.20+j*.113)
            path = [head(a+s*dx, radius(y), y) for dx, y in ((0, .262), (.035, .221), (.025, .177))]
            parts.append(tube(path, (.005, .011, .005), deep, n=6, per=2, out=X))
        for a, y, r in ((2.03, .258, .030), (2.24, .205, .023), (2.06, .164, .017),
                        (2.74, .253, .023), (2.88, .295, .015)):
            parts.append(stuffed(head(s*a, radius(y), y), (r, r, r*.5), froth,
                                 8, frame(radial(a*s)+.25*Y), GLOW))
    # Red spotted pirate sash. Wrap it below the dorsal so the two read separately.
    def skew(q, a):
        q[:, 1] += .037*np.sin(a)-.012*np.cos(a)
        q[:, 2] *= .95+.102*np.cos(a)
        return q
    sash = lathe([(.302, .407), (.416, .414), (.428, .438), (.413, .477), (.357, .534),
                  (.305, .553), (.266, .545), (.249, .517)], scarf, 44, oval=(1.083, 1.), warp=skew,
                 trim=lambda a, r, y: .443-y, trim_color="a20f37")
    parts.append(sash)
    for i, a in enumerate(angles(15, .008)):
        if min(i, 15-i) <= 1 or i in (3, 4):
            continue
        p = skew(np.array([radial(a, .410, (1.083, 1.))+Y*.475]), np.array([a]))[0]
        parts.append(stuffed(p, (.019, .021, .012), MILK, 8, frame(radial(a)+.65*Y)))
    knot = (.417, .508, .076)
    for i, z in enumerate((14, -47)):
        parts.append(applique(knot, egg(.066, .145-i*.024, 12, c=(0, .084), pull=-.416),
                               .066, BERRY if i else RUBY, turn(y=79-i*28, z=z-66),
                               rings=3, border=.016, border_color=scarf))
    parts.append(stuffed(knot, (.092, .078, .082), scarf, 14, turn(y=18), e=.77))
    # Crossbones and smiling skull in the front of the sash.
    badge = []
    for s in TWINS:
        badge.append(tube([(-.078*s, .037, 0), (.078*s, -.037, 0)], .011, PEARL, n=6, per=1))
        for sign in TWINS:
            badge.append(stuffed((s*.077, sign*.039, 0), (.015, .022, .013), PEARL,
                                 7, turn(z=s*sign*27)))
    badge.append(stuffed((0, .012, .012), (.062, .049, .032), MILK, 12, e=.80))
    badge.append(stuffed((0, -.024, .014), (.038, .026, .025), MILK, 10, e=.64))
    for s in TWINS:
        badge.append(stuffed((s*.023, .014, .042), (.012, .016, .009), INK, 8, kind=GLOSS))
    parts += along(badge, (0, .474, .427), turn(x=-38, z=3))
    # A stitched nautical patch faces the follow camera. No competing glow on the back.
    patch = [applique(ZERO, egg(.13, .135, 28), .048, deep, border=.014, border_color=NAVY),
             ring((0, .065, .027), .021, .0105, LIGHT, FACE, 14, 6, kind=METAL),
             tube([(0, -.073, .027), (0, .048, .027)], .014, MILK, n=8, per=1),
             tube([(-.048, .018, .027), (.048, .018, .027)], .013, MILK, n=7, per=1),
             tube([(-.073, -.026, .027), (-.039, -.056, .027), (0, -.071, .027),
                   (.039, -.056, .027), (.073, -.026, .027)], .012, MILK, n=7, per=2)]
    for s in TWINS:
        outline = rounded([(-.029, .007), (.008, .025), (.016, -.022)])
        patch.append(applique((s*.071, -.025, .026), outline, .026, MILK,
                              None if s == 1 else turn(y=180), rings=2))
    rim = egg(.113, .119, 33)
    patch.append(thread([v3(x, y, .014) for x, y in [*rim, rim[0]]], Z, MINT, .020, .0043))
    parts += along(patch, (0, .080, -.441), turn(y=180))
    # A tall, slightly floppy sail, with a trailing edge of pale seafoam.
    sail = [(-.211, -.072), (-.132, .024), (-.075, .13), (.025, .211), (.107, .238),
            (.150, .225), (.140, .152), (.162, .057), (.207, -.052)]
    dorsal = applique((0, .561, -.01), rounded(sail, 2), .167, water, turn(y=90, z=-17),
                       rings=4, border=.022, border_color=froth, middle=(.022, .042))
    parts.append(dorsal.swaying(lambda p: (p[:, 1]-.561)/.242))
    return parts


def pads():
    """Padded sleeves over the two shoulder straps, embedded in the chest fur."""
    return [stuffed((s*.093, 0, .027), (.061, .107, .046), DARK, 12, kind=KNIT)
            for s in TWINS]


def loot():
    """A little sea chest with a cracked-open lid and pieces of eight spilling out."""
    amber, chestnut, mahogany = "c86931", "9c391e", "562331"
    parts = pads()
    for side in TWINS:
        leather = [(side*.094, -.105, .021), (side*.153, .042, .028),
                   (side*.166, .114, .064), (side*.181, .137, .122)]
        parts.append(tube(leather, .029, mahogany, n=8, per=3, oval=.63, out=X))
        parts.append(stuffed((side*.165, .088, .044), (.043, .022, .036), GOLD, 8,
                             turn(x=20), METAL, e=.7))
    parts.append(box((0, -.075, .182), (.268, .113, .134), chestnut, edge=.041))
    for j in range(3):
        parts.append(box((0, -.149+.069*j, .188), (.274, .034, .136),
                         (amber, "b5562b", amber)[j], edge=.015))
    for i, y in enumerate((-.177, .018)):
        parts.append(box((0, y, .185), (.283, .026 if i else .022, .145), GOLD,
                         kind=METAL, edge=.025))
    parts.append(box((0, .041, .19), (.247, .017, .129), mahogany, edge=.014))
    for s in TWINS:
        parts.append(box((s*.183, -.078, .187), (.026, .124, .153), GOLD, kind=METAL))
        for y in (-.153, -.02):
            parts.append(stuffed((s*.183, y, .341), .015, LIGHT, 8, kind=METAL))
        # Side handles hang clear of the rounded edges.
        parts.append(bezel((s*.275, -.055, .18), .039, .037, BRASS, frame(s*X)@FACE, n=12))
        parts.append(ring((s*.295, -.091, .181), .043, .011, GOLD,
                          frame(s*X)@FACE, 14, 7, kind=METAL))
    # Inside the domed lid is a rich wine-coloured velvet lining.
    lid = []
    arc = [(cos(a)*.134, .097*sin(a)) for a in np.linspace(0., math.pi, 13)]
    crown = [*arc, (-.124, -.01), (.124, -.01)]
    lid.append(applique((0, .024, .134), rounded(crown), .547, amber, turn(y=90), rings=5,
                         middle=(0, .033), flat=14))
    lid.append(box((0, .017, .134), (.284, .022, .142), GOLD, kind=METAL))
    lid.append(box((0, 0, .134), (.238, .015, .109), mahogany))
    for s in TWINS:
        path = [(s*.183, .027+.102*sin(a), .134-.135*cos(a)) for a in np.linspace(0, math.pi, 12)]
        lid.append(tube(path, .024, GOLD, METAL, n=8, per=1, out=X, oval=.62))
        lid.append(stuffed((s*.183, .019, .277), .015, LIGHT, 9, kind=METAL))
    parts += along(lid, (0, .040, .065), turn(x=-39))
    # Turn a few of the coins face-out. The center stone is cut, like the crown's jewels.
    for x, y, z, r, count in ((-.169, .062, .254, .050, 3), (-.051, .059, .235, .064, 2),
                              (.046, .057, .251, .049, 2), (.158, .059, .243, .059, 3)):
        for j in range(count):
            parts.append(bezel((x+.005*sin(6*x+j), y+.023*j, z+.006*cos(j)), r, .025,
                               GOLD if j%2 else LIGHT, turn(z=28*x), n=14))
    for p, r, spin in (((-.095, .108, .286), .052, turn(x=60, z=4)),
                       ((.208, .077, .28), .052, turn(x=70, y=14))):
        parts.append(bezel(p, r, .024, GOLD, spin, n=14))
        parts.append(soft_star(v3(*p)+spin@Y*.013, r*.74, LIGHT, spin@FACE.T, rings=2))
    parts += jewel((.061, .115, .289), .064, MINT, turn(x=-23, z=-16), 1.063)
    # The lock has a heavy hasp and a charcoal keyhole.
    parts.append(box((0, -.027, .337), (.064, .064, .018), BRASS, kind=METAL))
    parts.append(bezel((0, -.051, .35), .067, .044, GOLD, n=18))
    parts.append(stuffed((0, -.042, .374), (.022, .022, .007), INK, 10))
    parts.append(applique((0, -.068, .374), rounded([(-.011, .02), (.011, .02), (.021, -.018),
                                                   (-.021, -.018)]), .014, INK, rings=2))
    return along(parts, ZERO, turn(y=180))


# Toy Factory ------------------------------------------------------------------------------

STEEL, FOIL, SHADOW, LACQUER = "92ccd9", "e1f7f9", "376185", "e92d43"


def screw(p, spin=None, angle=36):
    """One blunt slotted screw. Local front +Z."""
    slot = tube([(-.012, 0, .009), (.012, 0, .009)], .0046, INK, n=5, per=1, caps=1)
    return along([bezel(ZERO, .021, .016, LIGHT, n=10), slot.move(ZERO, turn(z=angle))], p, spin)


def tinbot():
    """A stamped steel toy radio, with ear dials and a sprung aerial."""
    def casing(p, a):
        # Superellipse in plan, rounding into the padded top and bottom.
        r = np.linalg.norm(p[:, ::2], axis=1)
        p[:, 0] = r*1.099*np.sign(np.sin(a))*np.abs(np.sin(a))**.596
        p[:, 2] = r*.967*np.sign(np.cos(a))*np.abs(np.cos(a))**.596
        return p
    shell = [(.001, .249), (.273, .215), (.351, .196), (.388, .204), (.401, .24),
             (.404, .442), (.393, .504), (.367, .536), (.313, .559), (.243, .565),
             (.001, .569)]
    parts = [mould(shell, STEEL, 48, warp=casing, kind=METAL,
                   trim=lambda a, r, y: .238-y, trim_color=SHADOW),
             lathe([(.354, .177), (.382, .174), (.40, .182), (.402, .215), (.391, .223),
                    (.366, .218)], SHADOW, 44, warp=casing, trim=lambda a, r, y: .203-y,
                   trim_color=DARK, kind=KNIT)]
    trim = lathe([(.352, .502), (.392, .492), (.403, .499), (.393, .520), (.362, .532)],
                 LACQUER, 44, warp=casing, kind=GLOSS)
    parts.append(trim)
    # A single dark visor, flush with its rounded bezel. Short LED eyes and a U-shaped smile.
    parts.append(box((0, .353, .383), (.338, .149, .040), FOIL, kind=METAL, edge=.079))
    parts.append(box((0, .353, .409), (.305, .123, .027), DARK, kind=GLOSS, edge=.084))
    for s in TWINS:
        parts.append(stuffed((s*.133, .372, .437), (.031, .06, .016), MINT, 12, kind=GLOW, e=.64))
        parts.append(stuffed((s*.133-.009, .404, .454), (.014, .017, .006), PEARL, 8, kind=GLOW))
        for j in (0, 1):
            parts.append(tube([(s*(.184+.032*j), .318, .435), (s*(.199+.032*j), .345, .433)],
                              .009, "ff7674", GLOW, n=6, per=1))
    parts.append(tube([(-.057, .335, .438), (0, .300, .439), (.057, .335, .438)],
                      .013, MINT, GLOW, n=8, per=5))
    # Each ear is an inset rotary knob. Roll the lower part over the cheeks.
    for s in TWINS:
        dial = [bezel(ZERO, .192, .111, SHADOW, n=24),
                bezel(Z*.054, .168, .058, FOIL, n=24),
                bezel(Z*.096, .140, .056, LACQUER, kind=GLOSS, n=24),
                bezel(Z*.124, .086, .027, GOLD, n=18)]
        for shift in (-.038, 0, .038):
            half = .052 if shift else .061
            dial.append(tube([(-half, shift, .136), (half, shift, .136)], .010,
                             BRASS, n=6, per=1).move(ZERO, turn(z=31*s)))
        for a in angles(4, .56):
            dial.append(stuffed((.155*cos(a), .155*sin(a), .081), .013, BRASS, 7, kind=METAL))
        parts += along(dial, (s*.432, .129, -.025), frame(s*X-.073*Z))
        parts += screw((s*.368, .31, .315), frame(s*.71*X+.704*Z), -39*s)
    # A battery gauge on the service hatch, readable when following behind.
    hatch = [box(ZERO, (.205, .104, .028), SHADOW, kind=METAL, edge=.042),
             box(Z*.025, (.176, .071, .022), DARK, edge=.026)]
    for i, tint in enumerate((LACQUER, GOLD, MINT, SEA)):
        hatch.append(stuffed((-.116+.077*i, 0, .049), (.027, .043, .011), tint, 10, e=.41,
                             kind=GLOW if i < 3 else GLOSS))
    for s in TWINS:
        for i in range(3):
            hatch.append(tube([(.226*s, -.047+i*.047, .006), (.294*s, -.047+i*.047, -.018)],
                              .011, SHADOW, n=6, per=1))
    parts += along(hatch, (0, .358, -.377), turn(y=180))
    # An actual helix wraps the stalk. Roll its bend weight off before the tip of the aerial.
    parts += [bezel(Y*.565, .095, .058, SHADOW, None), bezel(Y*.591, .071, .042, GOLD, None)]
    stem = tube([(0, .602, 0), (.054, .748, 0)], .018, FOIL, METAL, n=10, per=2)
    helix = [(.05*t+.039*cos(t*17.3), .604+.115*t, .039*sin(t*17.3))
             for t in np.linspace(0, 1, 39)]
    spring = tube(helix, .011, GOLD, METAL, n=7, per=1, out=Y)
    for part in (stem, spring):
        parts.append(part.swaying(lambda p: (p[:, 1]-.60)/.156))
    parts += [stuffed((.054, .744, 0), .081, LACQUER, 16, kind=GLOSS, sway=.88),
              stuffed((.029, .778, .062), (.020, .016, .010), MILK, 8,
                      turn(y=-23, x=-31), GLOW, sway=.88)]
    return parts


def crane_claw():
    """A pair of hinged steel jaws cradling a tiny plush star."""
    parts = [bezel(ZERO, .063, .068, LACQUER, None, GLOSS),
             bezel(Y*.028, .045, .026, GOLD, None),
             bezel(Y*(-.027), .067, .021, SHADOW, None),
             tube([(0, -.021, -.046), (0, -.108, -.091), (0, -.156, -.047)],
                  .023, FOIL, METAL, n=8, per=3)]
    for s in TWINS:
        upper = [(.03*s, -.009, .0), (.08*s, -.021, .0), (.139*s, -.086, 0)]
        lower = [(.139*s, -.086, 0), (.116*s, -.153, 0), (.081*s, -.182, .018)]
        for path, r in ((upper, (.029, .031, .024)), (lower, (.026, .022, .015))):
            parts.append(tube(path, r, FOIL, METAL, n=10, per=4, oval=.74, out=Z))
        parts.append(bezel((.14*s, -.087, .002), .036, .06, LACQUER, kind=GLOSS, n=14))
        parts += screw((.14*s, -.087, .032), angle=-30*s)
        parts.append(stuffed((.081*s, -.18, .017), (.023, .029, .033), SHADOW, 9, turn(z=-38*s)))
    # A soft prize with embroidered freckles braced against the pads.
    badge = [soft_star(ZERO, .127, "ffbd23", kind=FELT, depth=.842, border=.014, border_color="ffe668")]
    for s in TWINS:
        badge.append(stuffed((s*.031, .003, .052), (.010, .014, .008), INK, 8, kind=GLOSS))
        badge.append(stuffed((s*.049, -.015, .046), (.011, .006, .005), BERRY, 7))
    badge.append(tube([(-.014, -.012, .054), (0, -.019, .054), (.014, -.012, .054)],
                      .004, INK, n=6, per=2))
    parts += along(badge, (0, -.137, .032), turn(z=11))
    return parts


def winch():
    """A die-cast winch and a loose grabber. Build on +Z, then aim back."""
    parts = pads()
    parts += [box((0, .026, .089), (.224, .177, .064), SHADOW, kind=METAL, edge=.046),
              box((0, .025, .11), (.235, .151, .065), STEEL, kind=METAL, edge=.046),
              box((0, .016, .181), (.185, .14, .021), DARK, edge=.029)]
    # Gold grips and bright round winding pivots to either side.
    for s in TWINS:
        loop = [(s*.201, .122, .112), (.256*s, .08, .118), (.255*s, -.083, .118),
                (.199*s, -.105, .118)]
        parts.append(tube(loop, .025, GOLD, METAL, n=9, per=3))
        parts.append(box((s*.166, .130, .228), (.044, .064, .088),
                         LACQUER, kind=GLOSS, edge=.028))
        parts.append(bezel((s*.211, .131, .264), .046, .029, GOLD, frame(s*X)@FACE, n=12))
        parts += screw((s*.173, .135, .316), angle=s*33)
        # Vents in the sides of the casing.
        for j in range(3):
            y = -.082+.045*j
            parts.append(tube([(.149*s, y, .189), (.201*s, y, .168)], .011, SHADOW, n=6, per=1))
    # The hoist drum. A black and gold striped safety strip across the top.
    axle = (0, .131, .262)
    parts.append(bezel(axle, .054, .293, BRASS, turn(z=-90), n=18))
    for x in np.linspace(-.111, .111, 8):
        parts.append(ring((x, .131, .262), .057, .014, GOLD, turn(z=90), 18, 6, kind=METAL))
    parts.append(box((0, .177, .311), (.152, .034, .023), GOLD, kind=GLOSS,
                     edge=.022, stripe=.078, trim_color=INK))
    stripe = parts[-1]
    stripe.grain = stripe.p[:, 0]+stripe.p[:, 1]*.56
    # The cable bends, the claw and its prize travel together.
    cable = [(0, .162, .304), (0, .121, .323), (0, .082, .326), (0, .05, .331)]
    for x in TWINS:
        line = tube(np.array(cable)+X*x*.009, .010, DARK, METAL, n=7, per=3,
                    stripe=.045, trim_color=LIGHT)
        parts.append(line.swaying(lambda p: .55*np.clip((.134-p[:, 1])/.079, 0., 1.)))
    for part in along(crane_claw(), (0, .038, .331)):
        part.sway[:] = .55
        parts.append(part)
    return along(parts, ZERO, turn(y=180))


# King of the Plushies ---------------------------------------------------------------------

VELVET, PLUM, SILK, JEWEL = "9434cc", "521677", "cb77f3", "13e3d2"


def ermine(pos, width, tube_r, flecks, spin=None, squash=1.):
    # Felt flecks on the faux ermine. Vary the height, shape and tilt deliberately.
    fur = fluffy(ZERO, width, tube_r, MILK, around=52, lumps=.121, squash=squash)
    parts = [fur]
    for j, a in enumerate(angles(flecks, .12)):
        y = tube_r*squash*(.234*cos(j*2.6)+.12*sin(j*.744))
        center = radial(a, 1., width) + radial(a, tube_r*.953) + Y*y
        size = .89+.144*sin(j*5.6)
        spots = stuffed(center, v3(.011, .018, .009)*size, "3e2a54", 8,
                        frame(radial(a)+Y*y/tube_r)@turn(z=31*sin(3.82*j)))
        parts.append(spots)
    return along(parts, pos, spin)


def seal():
    """Bobbin's four-bean paw stamp. Natural width 0.22 m, front along +Z."""
    pad = [(-.012, .032), (.013, .033), (.032, .021), (.049, -.004), (.077, -.024),
           (.082, -.044), (.073, -.072), (.043, -.083), (0, -.073), (-.043, -.083),
           (-.073, -.072), (-.082, -.044), (-.077, -.024), (-.049, -.004), (-.032, .021)]
    parts = [applique(ZERO, rounded(pad), .064, GOLD, kind=METAL, middle=(0, -.033))]
    for s in TWINS:
        parts += [stuffed((.033*s, .060, 0), (.032, .044, .026), LIGHT, 10, turn(z=-11*s), METAL),
                  stuffed((.078*s, .015, 0), (.029, .039, .024), LIGHT, 10, turn(z=-32*s), METAL)]
    return parts


def majesty():
    """A four-vaulted state crown, with velvet puffs, tear-shaped settings and a paw finial."""
    def plump(p, a):
        flutes = .082*np.cos(4*a)-.016*np.cos(8*a)
        full = np.clip((p[:, 1]-.329)/.096, 0, 1)
        p[:, ::2] *= 1+(full*flutes)[:, None]
        p[:, 1] += .008*full*np.cos(4*a)*np.linalg.norm(p[:, ::2], axis=1)/.375
        return p

    profile = [(.001, .30), (.238, .274), (.32, .299), (.356, .34), (.377, .399),
               (.39, .461), (.378, .512), (.346, .555), (.292, .584), (.207, .608),
               (.137, .621), (.07, .617), (.001, .591)]
    dome = mould(profile, VELVET, 48, warp=plump, oval=OVAL, kind=FELT,
                 trim=lambda a, r, y: -.015-r*.074*np.cos(4*a), trim_color=PLUM)
    parts = [dome, *ermine(Y*.212, (.342, .309), .064, 15, squash=1.10)]
    # The gold circlet and its stripe of deep red enamel.
    band = lathe([(.245, .257), (.363, .256), (.38, .274), (.381, .324), (.37, .336),
                  (.348, .327)], GOLD, 44, oval=OVAL, kind=METAL,
                 trim=lambda a, r, y: .016-np.abs(y-.297), trim_color=RUBY)
    parts.append(band)
    for y in (.272, .334):
        parts.append(ring(Y*y, (.392, .352), .016, LIGHT, around=40, sides=7, kind=METAL))
    # The front and back settings leave a clear window on each side for tall ears.
    for a in angles(2):
        facing = frame(radial(a))
        center = radial(a, .42, OVAL)+Y*.363
        fleur = []
        for side in TWINS:
            curl = [(.05*side, -.036, -.026), (.119*side, -.027, -.029),
                    (.152*side, .005, -.038), (.132*side, .041, -.031), (.10*side, .028, -.022)]
            fleur.append(tube(curl, (.02, .014, .010, .013, .015), GOLD, METAL, n=7, per=3, out=Z))
        fleur.append(applique(ZERO, egg(.091, .118, 18, pull=.284), .072, GOLD, kind=METAL))
        fleur += jewel((0, 0, .040), .064, JEWEL, stretch=1.28)
        fleur.append(stuffed((0, .117, .002), .025, LIGHT, 8, kind=METAL))
        parts += along(fleur, center, facing)
    # Broad arches bend into the centre above the velvet lobes.
    for a in angles(4, TAU/8):
        path = [radial(a, r, OVAL)+Y*y for r, y in
                ((.363, .307), (.384, .394), (.381, .488), (.309, .582), (.170, .639), (.04, .633))]
        cleat = radial(a, .409, OVAL)+Y*.346
        parts.append(tube(path, (.046, .039, .036, .032, .026, .018),
                          GOLD, METAL, n=10, per=3, out=radial(a+math.pi/2)))
        parts += jewel(cleat, .054, RUBY, frame(radial(a)), 1.26)
        for r, y in ((.418, .440), (.387, .522), (.280, .623)):
            parts.append(stuffed(radial(a, r, OVAL)+Y*y, .023, BISQUE, 8, kind=GLOSS))
    parts += [bezel(Y*.629, .093, .055, GOLD, None), bezel(Y*.658, .071, .036, LIGHT, None)]
    parts += along(seal(), (0, .729, 0), None, (1.057, .928, 1.46))
    return parts


def mantle():
    """Velvet cape with the royal paw embroidered into the folds, and a matching neck ruff."""
    length = .564
    def outline(u, v, extra=0.):
        a = u*(1.238-.101*v)
        r = .255+.128*v**.77+.02*(1-v)**2
        pleat = .022*v*np.cos(u*15.3)+.009*v**1.3*np.cos(u*8.)
        k = r+pleat+extra
        shoulder = .051*u**2*(1-v)**3
        scallops = (.024*u**2+.009*(1-np.cos(15.3*u)))*v**3
        return np.stack([np.sin(a)*k*(1.202+.405*v), .012-v*length+shoulder+scallops,
                         -np.cos(a)*k*(.966+.15*v)], -1)

    u, v = np.meshgrid(np.linspace(-1, 1, 39), np.linspace(0, 1, 18))
    front, lining = outline(u, v, .011), outline(u, v, -.009)
    edge = np.minimum((1-v)*length, (1-np.abs(u))*.439)
    parts = sewn_sheet(front, lining, front*(1, 0, 1), VELVET, "bb3c6d",
                       shade=(.054-edge).ravel(), axis=(v*length).ravel(),
                       sway=v.ravel(), trim_color=GOLD)
    # Cream cord following the scallops. Sample the same deformation as the mesh.
    def border(places, weights, radius, color=MILK, kind=FLUFF):
        q = tube(places, radius, color, kind, n=7, per=1, out=Y if weights[0] else Z)
        q.sway = np.interp(q.grain, np.r_[0, np.linalg.norm(np.diff(places, axis=0), axis=1).cumsum()],
                           weights)
        parts.append(q)
    border(front[-1], v[-1], .028)
    for i in (0, -1):
        border(front[:, i], v[:, i], .022)
    for j, t in enumerate(np.linspace(-.92, .92, 13)):
        pos = outline(t, 1., .029)
        parts.append(stuffed(pos, (.008, .013, .01), PLUM, 8,
                             turn(y=-65*t, z=21*(-1)**j), sway=1.))
    # Pin each point of the crest onto the cloth, sharing its exact sway weights.
    crest = [applique(ZERO, egg(.167, .166, 28), .032, PLUM, border=.018, border_color=LIGHT)]
    crest.extend(along(seal(), Z*.019, None, (1.10, 1.095, .49)))
    for side in TWINS:
        crest.append(soft_star((side*.206, -.009, 0), .044, LIGHT, depth=.61, rings=2))
    for emblem in crest:
        emblem.move(ZERO, turn(y=180))
        p = emblem.p
        v_fit = np.clip((.263-p[:, 1])/length, 0., 1.)
        radius = (.255+.128*v_fit**.77+.02*(1-v_fit)**2)*(1.202+.405*v_fit)
        u_fit = np.arcsin(p[:, 0]/radius)/(1.238-.101*v_fit)
        emblem.warp(lambda q: outline(u_fit, v_fit, .018-q[:, 2]))
        emblem.sway = v_fit
        parts.append(emblem)
    # The ermine tippet is stiff. Keep it and the ornaments on the chest bone as the cape lifts.
    # Broaden the roll at the shoulders so even the rabbit's lifted arms stay inside it.
    parts.append(ring((0, -.049, 0), (.343, .261), .068, PLUM, turn(x=13), 38, 9, kind=FELT))
    parts.extend(ermine(Y*(-.009), (.350, .252), .082, 14, turn(x=15), 1.09))
    for side in TWINS:
        path = [(side*.299, -.095, .216), (side*.224, -.154, .28), (side*.128, -.184, .329),
                (side*.047, -.14, .354)]
        parts.append(tube(path, .016, GOLD, METAL, n=8, per=4))
        for point in path[1:-1]:
            parts.append(stuffed(point, .021, LIGHT, 8, kind=METAL))
        parts += jewel((side*.300, -.083, .222), .038, RUBY, turn(y=side*48), 1.06)
    # A cabochon clasps both swags in front, matching the setting in the crown.
    parts.append(applique((0, -.123, .331), egg(.084, .107, 20, pull=.10), .071,
                          GOLD, kind=METAL, border=.013, border_color=BRASS))
    parts += jewel((0, -.123, .369), .054, JEWEL, stretch=1.26)
    parts.append(stuffed((0, -.228, .349), .025, LIGHT, 10, kind=METAL))
    return parts


PIECES = {
    "shortcake": ("skull", shortcake),
    "roulade": ("neck", roulade),
    "conductor": ("skull", conductor),
    "whistle": ("neck", whistle),
    "reef": ("skull", reef),
    "loot": ("back", loot),
    "tinbot": ("skull", tinbot),
    "winch": ("back", winch),
    "majesty": ("skull", majesty),
    "mantle": ("neck", mantle),
    "yeti": ("skull", frost.yeti),
    "snowdome": ("back", frost.snowdome, frost.dome),
}


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else []
    for name in [a for a in args if a != "dry"] or PIECES:
        anchor, designer, *glass = PIECES[name]
        export(name, anchor, designer(), dry="dry" in args, glass=glass[0]() if glass else ())
