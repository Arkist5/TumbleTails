"""Three worktops, their pastry bridges and chutes, and the stolen order."""
from tableware import *  # noqa: F403

import json
from math import atan2, hypot

FOLDER = SOURCE.parents[2] / "adventure" / "bakery"
M = json.loads((FOLDER / "bakery.json").read_text())
R = np.random.default_rng(48606)


def board(side):
    """Two matching tables in mint and strawberry linen and a breadboard between."""
    kit = Kit()
    wide = M["edge"] - M["side"] if side else 2*M["mid"]
    x, deep = side*(M["edge"]+M["side"])/2, M["deep"]
    ribbon, silk, dark = (TEAL, LAGOON, INK) if side < 0 else (RED, ROSE, BERRY)
    if not side:
        ribbon, silk, dark = CEDAR, HONEY, WALNUT
    beam(kit, (x, -.93, 0), (wide-.92, .48, 2*deep-.92), dark, .15, WOOD)
    beam(kit, (x, -.76, 0), (wide-.14, .25, 2*deep-.18), BRASS, .085, SHINY)
    beam(kit, (x, -.466, 0), (wide-.08, .56, 2*deep-.08), ribbon, .152, WOOD)
    for i in DOUBLE:
        for j in DOUBLE:
            leg = (x+i*(wide/2-1.03), 0, j*(deep-1.04))
            lathe_leg(kit, leg, dark)
    if not side:
        return kit
    # Ivory square gingham is shaded per thread. Keep the actual landings readable.
    beam(kit, (x, -.182, 0), (wide, .364, deep*2), rgb("a1e2d3" if side < 0 else "ffa4ad"), .124, LINEN)
    drape(kit, x, wide, deep, ribbon, dark)
    for fl in DOUBLE:
        at = x + fl*(wide/2-.43)
        beam(kit, (at, -.005, 0), (.181, .024, deep*2-.55), ribbon, .01, CANVAS)
        for d in DOUBLE:
            beam(kit, (at+d*.138, -.004, 0), (.045, .024, deep*2-.65), silk, .01, CANVAS)
        # Topstitch with fine dashes.
        runner(kit, -deep+.61, deep-.61, .027, at, .011, SUGAR, .177, .316)
        z = fl*(deep-.39)
        beam(kit, (x, -.003, z), (wide-.32, .031, .20), ribbon, .011, CANVAS)
        beam(kit, (x, -.002, z-fl*.165), (wide-.51, .03, .053), silk, .012, CANVAS)
        # Thread-covered buttons at the corners, tied in the shape of an X.
        for d in DOUBLE:
            p = (x + d*(wide/2-.43), .011, z)
            turned(kit, p, [(.165, -.019), (.182, .017), (.172, .043), (.131, .054),
                            (.108, .045), (.108, .034), (.001, .034)], BRASS, 18, SHINY)
            for k in DOUBLE:
                rope(kit, [np.add(p, (-.069,.036,k*.064)), np.add(p, (0,.047,.0)),
                           np.add(p, (.069,.036,-k*.064))], .015, INK, sides=6)
    return kit


def island():
    kit = board(0)
    hi, lip, rise, mid, deep = [M[key] for key in ("high", "shoulder", "rise", "mid", "deep")]
    # Edge-grain maple. alternate warmer boards and a pastry-chef's inlays.
    beam(kit, (0,-.18,0), (mid*2,.316,deep*2), CEDAR, .08, WOOD)
    for n in range(11):
        colour = rgb(["efba79", "edb373", "eeb375", "e5a160", "f1b874", "ebaa67"][n%6])
        wid = rise*2/11
        z = -rise + (n+.5)*wid
        beam(kit, (0,-.112,z), (mid*2, .224, wid-.007), colour, .021, WOOD)
    for s in DOUBLE:
        # A high gallery for each bell, with bevelled boards laid across a ramp.
        beam(kit, (0,hi*.47-.15,s*(lip+deep)*.5), (mid*2,hi+.32,deep-lip), CEDAR, .077, WOOD)
        beam(kit, (0,hi-.164,s*(lip+deep)*.5), (mid*2+.036,.126,deep-lip+.05), BERRY, .042, SHINY)
        span, angle = hypot(lip-rise,hi), atan2(hi,lip-rise)
        for sloped in [False, True]:
            place = Kit()
            length = span if sloped else deep-lip
            # Dark between the floorboards, flush along the open sides.
            beam(place, (0,-.202,0), (mid*2,.324,length+.022), CEDAR, .038, WOOD)
            n_boards = 4 if sloped else 8
            for i in range(n_boards):
                z = ((i+.5)/n_boards-.5)*length
                beam(place, (0,-.046,z), (mid*2,.09,length/n_boards-.009),
                     rgb(["e6a566", "efb477", "f9bc78", "ebaa68", "eab06b"][i%5]), .023, WOOD)
            for sign in DOUBLE:
                for x, w, colour in ((mid-.24, .28, BERRY), (mid-.46, .055, CREAM)):
                    beam(place, (x*sign,.001,0), (w,.018,length-.023), colour, .006, CANVAS)
            if sloped:
                kit.merge(place, turn(0,-angle*s), (0,hi*.5,s*(rise+lip)*.5))
            else:
                kit.merge(place, at=(0,hi,s*(deep+lip)*.5))
        for z in (rise-.17, deep-.287):
            h = 0.0 if z < rise else hi
            beam(kit, (0,h+.007,s*z), (mid*2-.27,.017,.175), RED if z < rise else BERRY, .007, CANVAS)
            beam(kit, (0,h+.009,s*(z-.143)), (mid*2-.49,.018,.033), IVORY, .007, CANVAS)
        # Brass trimming on the short side of each of the waist-high landings.
        for k in DOUBLE:
            beam(kit, (k*(mid-.203), .004, s*2.695), (.222, .019, .692), BERRY, .007)
            for j in DOUBLE:
                dome(kit, (k*(mid-.203), .018, s*2.69+.21*j), .064, BUTTER, .28)
    # Centred working space with a signature. A paw on the bread board, never a waypoint.
    for x, z in M["bells"]:
        turned(kit, (x, hi+.01, z), [(1.4,-.04),(1.39,.01),(1.33,.016),(.02,.016)], BERRY, 52, CANVAS)
        for r, w, colour in [(1.38,.04,BRASS),(1.11,.024,IVORY)]:
            hoop(kit,(x,hi+.031,z),r,w,colour,n=54)
        for a in np.arange(16)*pi/8:
            beam(kit,(x+1.25*cos(a),hi+.028,z+1.25*sin(a)),(.092,.013,.092),
                 CREAM,.005,SHINY,yaw=pi/4-a)
    for side in DOUBLE:
        for d in DOUBLE:
            # The crumb trail behind each rolling pastry comes through a little
            # copper arch in the far rim, clear of the physical play space.
            chute(kit, side*4.42, hi, d*deep, d)
    return kit


def chute(kit, x, y, z, d):
    arch = Kit()
    beam(arch, (0, -.321, -.534), (2.468, .487, 1.52), INK, .108, WOOD)
    for k in DOUBLE:
        beam(arch, (k*1.055, .116, -.593), (.272, .8, 1.33), CEDAR, .103, WOOD)
        dome(arch,(k*1.048,.571,-.109),.128,BUTTER)
    for i in range(4):
        turned(arch, (0, -.083, -.135-.31*i), [(.119,-1.021),(.132,-.97),
                (.132,.97),(.119,1.021)], BRASS if i%2 == 0 else BUTTER, 9, SHINY,
               turn(0,0,pi*.5))
    # The arch sits behind the playable deck. Its rim glows like coals.
    beam(arch,(0,.475,-1.04),(2.24,1.39,.38),WALNUT,.084,WOOD)
    for off, radius, thick, colour in [(-.92,1.126,.131,CEDAR),(-.796,1.114,.089,BRASS),
                                         (-.71,.921,.05,rgb("ff7626"))]:
        vertices = [(radius*cos(a),.45+radius*sin(a),off) for a in np.linspace(0,pi,16)]
        rope(arch, vertices, thick, colour, sides=7, stuff=LIT if off>-.75 else SHINY)
    ball(arch, (0,.475,-.943), (1.058,1.052,.144), WALNUT, sides=20, rows=10)
    ball(arch, (0,.522,-.804), (.934,.932,.091), rgb("441f2b"), sides=15, rows=9)
    kit.merge(arch,turn(0 if d < 0 else pi),(x,y,z))


def bridge(side, outer):
    kit = Kit()
    hi = M["high"] if outer else 0
    mid, near, foot = M["mid"], M["side"], M["foot"]
    z = outer * (M["out"] + M["shoulder"]) / 2
    w = M["out"] - M["shoulder"] if outer else M["bridge"]*2
    length = near-mid
    colour = TEAL if side < 0 else RED
    trim = INK if side < 0 else BERRY
    for slope in range(2 if outer else 1):
        part = Kit()
        span = length if not slope else hypot(foot-near,hi)
        steps = 5 if not slope else 4
        beam(part,(0,-.257,0),(span,.287,w),trim,.082,WOOD)
        for i in range(steps):
            x = span*((i+.5)/steps-.5)
            beam(part,(x,-.095,0),(span/steps-.024,.184,w-.082),
                 rgb(["dc8246","efaa63","e49a52","f2b269","e69f51"][i]),.047,WOOD,yaw=0)
            for k in DOUBLE:
                dome(part,(x,.017,k*(w*.5-.212)),.069,BUTTER,.47)
        for k in DOUBLE:
            beam(part,(0,-.042,k*(w*.5-.195)),(span-.03,.12,.251),colour,.04,SHINY)
            beam(part,(0,-.023,k*(w*.5-.38)),(span-.03,.071,.043),IVORY,.018,SHINY)
            beam(part,(0,-.248,k*w*.5),(span+.014,.118,.08),BRASS,.028,SHINY)
        if slope:
            kit.merge(part,turn(roll=-side*atan2(hi,foot-near)),(side*(near+foot)*.5,hi*.5,z))
        else:
            kit.merge(part,at=(side*(mid+near)*.5,hi,z))
    for k in DOUBLE:
        garland(kit, (side*(mid+near)*.5, hi-.08, z+k*(w*.5+.012)), length, colour)
    return kit
