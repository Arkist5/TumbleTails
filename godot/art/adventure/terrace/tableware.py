"""Brasswork, linen and carved wood for a patisserie above the rooftops.

Coordinates are Godot metres, Y up. The painted material uses UV X for
hemisphere visibility and UV Y for enamel, wood, brass, lamp or linen.
"""
import pathlib
import sys

SOURCE = pathlib.Path(__file__).resolve().parent
sys.path.insert(0, str(SOURCE.parents[1] / "castle"))
from sweets import (Kit, rgb, turn, ball, rope, turned, block, ICING, SHINY, LIT,
                    CREAM, GOLD, LEAF, LEMON, CHERRY, ROSE)
import numpy as np
from math import sin, cos, pi

WOOD, LINEN, CANVAS, DUST = 0.30, 0.15, 0.46, 0.75
INK, TEAL, LAGOON = [rgb(c) for c in ("163e51", "168887", "44c7b6")]
BERRY, RED, ROSE = [rgb(c) for c in ("aa2742", "ea4452", "f9767c")]
HONEY, BRASS, BUTTER = [rgb(c) for c in ("ea995c", "f3b250", "ffe2a2")]
WALNUT, CEDAR, TOAST, SUGAR = [rgb(c) for c in ("673426", "9c4e2a", "d47a3f", "fff6d7")]
IVORY = rgb("ffefcb")
BISCUIT = rgb("f5c089")
DOUBLE = (-1, 1)
DIRECTIONS = np.array([[1, 0], [0, 1], [-1, 0], [0, -1]])


def beam(kit, at, size, hue, bevel=.04, stuff=ICING, yaw=0, pitch=0, roll=0, step=.57):
    """A tiny rolled chamfer to catch the sun on a straight edge."""
    block(kit, at, size, turn(yaw, pitch, roll), bevel, step=step, chips=0, rough=0)
    kit.c[-1][:] = hue
    kit.uv[-1][:] = (1.0, stuff)


def dome(kit, at, radius, hue=BRASS, height=1., stuff=SHINY, sides=10):
    ball(kit, at, (radius, radius * height, radius), hue, stuff, sides=sides, rows=6)


def hoop(kit, at, radius, thick, hue=BRASS, stuff=SHINY, n=40, basis=np.eye(3)):
    """A rolled lip or inlaid band."""
    a = np.arange(8) * pi / 4
    row = [(radius + thick * cos(t), thick * sin(t)) for t in a]
    turned(kit, at, row + row[:1], hue, n, stuff, basis)


def badge(kit, x, y, z, size, colour, yaw=0, stuff=ICING):
    """The four toes and bean-shaped pad printed on the flour sacks."""
    basis = turn(yaw)
    for u, v, r, length, angle in ((0, .15, .26, .215, 0), (-.26, -.09, .082, .127, .45),
                                  (-.096, -.22, .089, .126, .11), (.096, -.22, .089, .126, -.11),
                                  (.26, -.09, .082, .127, -.45)):
        pt = (x, y, z) + (basis @ [u, 0, v]) * size
        ball(kit, pt, (size*r, .012, size*length), colour, stuff,
             basis @ turn(angle), sides=13, rows=5)


def runner(kit, z_start, z_end, width, x, y, hue, size=.032, spacing=.435):
    n = max(1, round(abs(z_end - z_start)/spacing))
    for index in range(n):
        f = (index + .5)/n
        beam(kit, (x, y, z_start + (z_end-z_start)*f), (width, .014, size),
             hue, .005, step=1.0)


def lathe_leg(kit, base, accent):
    """One long turned table leg, with a brass collar just under its apron."""
    rings = [(.45, -12.98), (.45, -11.9), (.32, -11.65), (.29, -5.5), (.405, -3.83),
             (.51, -3.72), (.51, -3.53), (.38, -3.48), (.34, -3.19), (.38, -2.92),
             (.56, -2.73), (.61, -2.35), (.59, -2.19), (.49, -2.03), (.45, -1.88),
             (.48, -1.69), (.71, -1.54), (.72, -.62)]
    turned(kit, base, rings, accent, 14, WOOD)
    for y, radius in ((-3.68, .54), (-2.7, .615), (-1.63, .655)):
        turned(kit, base, [(radius-.07, y-.09), (radius, y-.046), (radius, y+.053),
                          (radius-.07, y+.09)], BRASS, 14, SHINY)


def hem(kit, x, z, length, yaw, hue, border):
    """Fluted pie-crust trim. One rippled ribbon, with a scallop at each pleat."""
    panel = Kit()
    count = round(length / .86)
    steps = count * 9
    for low, high, colour in ((.0, .11, border), (.11, .21, SUGAR), (.21, .26, BRASS),
                              (.26, .9, hue), (.9, 1., SUGAR)):
        vertices, tris = [], []
        for i in range(steps+1):
            t = 2*pi*count*i/steps
            for v in (low, high):
                h = .1 + .72*v + .17 * (1.-cos(t)) * v**2
                depth = .016 + (.052 - .086*cos(t)) * v**.68
                vertices.append((length*(i/steps-.5), -h, depth))
            if i:
                j = 2*i
                tris.extend([(j-2, j-1, j), (j, j-1, j+1)])
        panel.add(vertices, tris, colour, (1., CANVAS))
    for j in range(count):
        u = length*((j+.5)/count-.5)
        ball(panel, (u, -.72, .143), (.065, .069, .045), BUTTER, SHINY, sides=7, rows=4)
    kit.merge(panel, turn(yaw), (x, 0, z))


def drape(kit, x, width, deep, face, shadow):
    for sign in DOUBLE:
        hem(kit, x, sign * deep, width-.25, 0 if sign > 0 else pi, face, shadow)
        hem(kit, x+sign*width/2, 0, deep*2-.25, sign*pi/2, face, shadow)
        for side in DOUBLE:
            dx, dz = x + sign*(width*.5 - .145), side*(deep-.147)
            beam(kit, (dx, -.512, dz), (.34, 1.06, .34), face, .099, CANVAS, yaw=.785)
            dome(kit, (dx, -1.025, dz), .143, BRASS)


def ironwork(kit, x, y, z, width, colour):
    """Scullery rails. Brass knobs and quilting in the enamelled panels."""
    for h, mat, depth, thick in ((.084, INK, .24, .17), (.368, colour, .15, .497),
                                 (.573, SUGAR, .179, .056), (.644, BRASS, .235, .094)):
        beam(kit, (x, y+h, z), (width, thick, depth), mat, .029, SHINY)
    count = round(width / 1.71)
    for j in range(count+1):
        p = x + (j/count - .5)*(width - .14)
        turned(kit, (p, y, z), [(.13, .0), (.13, .16), (.092, .19), (.092, .51),
              (.126, .55), (.126, .716), (.089, .737)], INK, 11, SHINY)
        dome(kit, (p, y+.766, z), .135, BRASS, .95)
        hoop(kit, (p, y+.584, z), .116, .022, LEMON, n=12)
        if j < count:
            mid = p + (width - .14) / (count*2)
            for side in DOUBLE:
                beam(kit, (mid, y+.36, z+side*.08), (.19,.19,.038), BUTTER,
                     .012, SHINY, roll=pi/4, step=.7)
                for k in DOUBLE:
                    beam(kit, (mid+.344*k, y+.36, z+side*.08), (.307,.038,.019), SUGAR,
                         .006, step=.7)


def garland(kit, start, length, colour):
    """Little double-sided pennants in the underside of a bridge."""
    stack = Kit()
    pts = [((u-.5)*length, -.21-.41*sin(pi*u), 0) for u in np.linspace(0, 1, 35)]
    rope(stack, pts, .022, SUGAR, sides=5)
    for i in range(7):
        u = .5+(i-3)*.125
        x, y = (u-.5)*length, -.224-.41*sin(pi*u)
        v = [(x-.178, y+.036*cos(pi*u), 0), (x+.178, y-.036*cos(pi*u), 0),
             (x-.052, y-.39-.04*cos(pi*i), .072)]
        stack.add(v, [[0,1,2],[0,2,1]], [colour, SUGAR, BRASS, TEAL][i%4], (1,CANVAS))
    kit.merge(stack, at=start)
