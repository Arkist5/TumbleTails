"""Winter reward from the snow globe: a yeti hood and a globe to carry. Sewn by sew.py."""
import math
from math import cos, sin

import numpy as np

from needle import (BRASS, FLUFF, GLOSS, GLOW, GOLD, INK, KNIT, LIGHT, METAL, PEARL, PINK, RUBY, TWINS, X, Y, Z, ZERO,
                    along, angles, applique, ball, bezel, egg, frame, mould, radial, ring, rounded, seam,
                    stuffed, tube, turn, v3)

SNOW, SHADE, SKY, HORN, TIP = "e9f4ff", "a9cdf2", "4aa3e6", "8a6a5c", "f2d9b0"


def yeti():
    """A shaggy fleece hood. The face looks out of the yeti's own open mouth."""
    def lip(a):
        edge = np.clip((np.cos(a)+.05)/.766, 0, 1)
        return -.198+.438*edge**2*(3-2*edge)

    def radius(y):
        return .482-.067*np.maximum(0, y/.42)**2.62+.022*np.maximum(0, -y/.20)

    def depth(c, y):
        room = np.square(np.minimum(c, 0))*np.exp(-np.square((y-.061)/.163))
        return .892+.157*np.maximum(0, c)+.062*room

    def on(a, y, out=0.):
        r = radius(y)+out
        return v3(r*1.052*sin(a), y, r*cos(a)*depth(cos(a), y))

    def body(q, a):
        t = q[:, 1]
        y = lip(a)+np.minimum(1, t)*(.42-lip(a))+.95*np.maximum(0, t-1)
        scale = np.where(t < 1, radius(y), 1.)
        q[:, 0] *= 1.052*scale
        q[:, 2] *= depth(np.cos(a), y)*scale
        q[:, 1] = y
        return q

    profile = [(.48, .48), (.824, .088), (.916, -.015), (.968, -.031), (1., -.004),
               (1.012, .069), (1.010, .17), (1., .30), (1., .48), (1., .69),
               (1., .848), (1., .967), (.41, 1.), (.353, 1.086), (.293, 1.132),
               (.217, 1.157), (.108, 1.171), (.001, 1.177)]
    parts = [mould(profile, SNOW, 52, warp=body, trim=lambda a, r, t: .062-t*(.42-lip(a)),
                   trim_color=SHADE, kind=FLUFF)]
    arc = np.linspace(-1.39, 1.39, 35)
    parts.append(tube([on(a, lip(a)+.003, -.002) for a in arc], .023, "5b8fc4", n=8, per=2, out=Z, oval=1.36))
    # Two proud fangs and small teeth between.
    for a, long in ((-.62, .118), (.62, .118), (-.21, .052), (.21, .052)):
        w = .046 if long > .1 else .034
        tooth = [(-w, .02), (w, .02), (w*.72, -long*.45), (.004, -long), (-.004, -long), (-w*.72, -long*.45)]
        parts.append(applique(on(a, lip(a), .012), rounded(tooth), .046, PEARL,
                              turn(y=math.degrees(a), z=9*sin(a)), rings=2, middle=(0, -.01)))
    # Sleepy grump eyes under one heavy brow each.
    for s in TWINS:
        a = s*.40
        eye = on(a, .345)
        face = frame((s*.42, .28, .86))
        parts += along([stuffed(ZERO, (.066, .069, .034), SKY, 12),
                        stuffed(Z*.022, (.050, .053, .034), INK, 14, kind=GLOSS),
                        stuffed((-.015, .021, .052), .014, PEARL, 7, kind=GLOW)], eye, face)
        parts.append(tube([on(s*.16, .386, .030), on(s*.38, .421, .046), on(s*.64, .400, .036)],
                          (.027, .037, .018), SHADE, FLUFF, n=9, per=4))
        # Ringed horns, curling up and in.
        path = [(s*.318, .330, .020), (s*.432, .415, .010), (s*.489, .532, .004), (s*.455, .647, .010), (s*.385, .700, .018)]
        parts.append(tube(path, (.085, .080, .063, .042, .012), HORN, GLOSS, n=12, per=5))
        parts.append(tube([(s*.470, .612, .008), (s*.440, .664, .012), (s*.380, .704, .019)], (.052, .038, .010), TIP, GLOSS, n=12, per=4))
        for p, r, way in (((s*.392, .383, .013), .083, (s*.80, .60, 0)), ((s*.466, .474, .007), .074, (s*.46, .89, 0))):
            parts.append(ring(p, r, .013, "6d5147", frame(v3(*way))@turn(x=90), 20, 6, kind=GLOSS))
        # Felt ears below the horns.
        ear = egg(.078, .108, 16, pull=-.3)
        parts.append(applique(on(s*1.52, .17, .035), ear, .062, SNOW, turn(y=s*52, z=-s*78), kind=FLUFF,
                              rings=3, border=.022, border_color=SHADE))
    # Shaggy locks around the hem, and a windblown tuft on top.
    for i, a in enumerate(np.linspace(1.62, 2*math.pi-1.62, 13)):
        y = lip(a)
        root = on(a, y+.075, .010)
        out = radial(a)
        parts.append(tube([root, root+out*.036-Y*.070, root+out*.026-Y*(.135+.022*(i % 2))], (.050, .041, .006),
                          SNOW if i % 2 else SHADE, FLUFF, n=8, per=4, out=out))
    for a, lean, long, tone in ((0., .10, .235, SNOW), (2.1, .15, .20, SHADE), (4.2, .15, .21, SNOW), (3.2, .22, .155, SNOW)):
        root = v3(0, .545, -.01)+radial(a)*.030
        lock = tube([root, root+radial(a)*lean*.3+Y*long*.55, root+radial(a)*lean+Y*long+X*.045], (.052, .043, .005),
                    tone, FLUFF, n=8, per=4)
        parts.append(lock.swaying(lambda p: np.clip((p[:, 1]-.56)/.22, 0, 1)))
    return parts


def snowdome():
    """The whole pond on your back: Flurry on the ice, a pine and a candy cane under glass."""
    parts = [stuffed((s*.093, 0, .027), (.061, .107, .046), "24497d", 12, kind=KNIT) for s in TWINS]
    for s in TWINS:
        strap = [(s*.094, -.105, .021), (s*.153, .042, .028), (s*.166, .114, .064), (s*.150, .120, .122)]
        parts.append(tube(strap, .027, "e4473f", n=8, per=3, oval=.63, out=X))
        parts.append(stuffed((s*.165, .088, .044), (.040, .021, .034), GOLD, 8, turn(x=20), METAL, e=.7))
    c = v3(0, .115, .255)
    # Turned base with a brass plate on the back.
    foot = [(.001, -.330), (.196, -.330), (.214, -.312), (.206, -.268), (.182, -.236), (.190, -.206), (.176, -.186), (.001, -.186)]
    parts.append(mould(foot, "8d3140", 32, kind=GLOSS).move(c, None))
    parts.append(ring(c-Y*.310, .211, .013, GOLD, None, 32, 7, kind=METAL))
    parts.append(ring(c-Y*.194, .188, .014, GOLD, None, 32, 7, kind=METAL))
    parts.append(bezel(c+v3(0, -.262, .194), .044, .022, GOLD, n=18))
    parts.append(stuffed(c+v3(0, -.262, .206), (.021, .020, .006), RUBY, 10))
    # Snow bank and pond.
    parts.append(ball(c-Y*.170, (.166, .062, .166), SNOW, None, 7, 22, kind=FLUFF))
    parts.append(bezel(c-Y*.109, .098, .012, "9fe2ff", turn(), GLOSS, n=24))
    pine = c+v3(-.092, -.088, -.030)
    for j in range(3):
        cone = [(.001, 0), (.066-.015*j, 0), (.058-.015*j, .014), (.020-.004*j, .066), (.001, .074)]
        parts.append(mould(cone, "2f9c74", 14).move(pine+Y*(-.012+.043*j), None))
    parts.append(stuffed(pine+Y*.146, .013, LIGHT, 8, kind=METAL))
    # A thumb-sized Flurry with both paws up.
    man = c+v3(.028, -.050, .010)
    parts.append(stuffed(man, (.057, .063, .051), SNOW, 14, kind=FLUFF))
    parts.append(stuffed(man+v3(0, .073, .006), (.048, .043, .043), SNOW, 14, kind=FLUFF))
    parts.append(stuffed(man+v3(0, .070, .034), (.032, .026, .019), "8cc4ef", 12))
    parts.append(stuffed(man+v3(0, .063, .054), (.010, .008, .007), PINK, 8, kind=GLOSS))
    parts.append(ring(man+Y*.036, .043, .013, "e4473f", None, 18, 7))
    for s in TWINS:
        parts.append(stuffed(man+v3(s*.014, .080, .051), .006, INK, 7, kind=GLOSS))
        parts.append(tube([man+v3(s*.036, .012, .010), man+v3(s*.076, .052, .014), man+v3(s*.074, .098, .016)],
                          (.018, .019, .017), SNOW, FLUFF, n=8, per=3))
        parts.append(tube([man+v3(s*.032, .102, .002), man+v3(s*.054, .120, .002), man+v3(s*.050, .143, .004)],
                          (.011, .008, .002), HORN, GLOSS, n=7, per=3))
        parts.append(stuffed(man+v3(s*.026, -.056, .018), (.022, .015, .029), SHADE, 8, kind=FLUFF))
    for i, a in enumerate(angles(15, .3)):
        r = .070+.066*((i*7) % 5)/4
        parts.append(stuffed(c+radial(a, r)+Y*(-.03+.155*((i*3) % 8)/7), .0065+.002*(i % 3), PEARL, 6, kind=GLOW))
    return along(parts, ZERO, turn(y=180))


def dome():
    c = v3(0, .115, .255)
    a = np.linspace(.001, 2.30, 22)
    shell = mould([(.198*math.sin(t), .198*math.cos(t)) for t in a][::-1], "cfefff", 36, kind=GLOSS)
    return along([shell.move(c, None)], ZERO, turn(y=180))
