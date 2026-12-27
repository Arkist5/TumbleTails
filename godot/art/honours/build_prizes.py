"""Tumble Tails championship trophies. Blender 5.2, factory defaults, no source art required.

    blender -b --factory-startup -t 2 -P godot/art/honours/build_prizes.py
    ... -- proof=qa/front.png angle=-12 px=448 samples=8
    ... -- proof=qa/turn.png angle=142 select=first,king,boss
    ... -- proof=qa/rear.png source=glb angle=165

Proof mode only renders a contact sheet, without touching the exported file.
It sculpts from this file by default. Use source=glb to check the actual export.
Sculpt in metres with Godot axes. The origin is the centre of the foot.
All twelve meshes share that origin. Mount one at a time.
"""
from contextlib import contextmanager
from itertools import combinations
from math import atan2, cos, pi, radians, sin, sqrt, tau
from pathlib import Path
import sys

import bpy
from mathutils import Matrix, Vector, Euler

OUT = Path(__file__).resolve().parents[2] / "front/honours/meshes/prizes.glb"
ARGS = dict(a.split("=", 1) for a in sys.argv[sys.argv.index("--") + 1:] if "=" in a) if "--" in sys.argv else {}
bpy.ops.wm.read_factory_settings(use_empty=True)

# Piecewise sRGB to linear for both the studio and glTF's baseColorFactor.
def linear(value):
    c = int(value, 16) / 255
    return c / 12.92 if c < .04045 else ((c + .055) / 1.055) ** 2.4


def colour(hexed):
    return tuple(linear(hexed[i:i+2]) for i in (0, 2, 4)) + (1.0,)


def finish(name, rgb, rough=.40, metal=0., glow=0.):
    m = bpy.data.materials.new("Honours " + name)
    if m.node_tree is None:
        m.use_nodes = True
    m.use_backface_culling = True
    m.diffuse_color = col = colour(rgb)
    shader = m.node_tree.nodes.get("Principled BSDF").inputs
    shader["Base Color"].default_value = col
    shader["Roughness"].default_value = rough
    shader["Metallic"].default_value = metal
    if glow:
        shader["Emission Color"].default_value = col
        shader["Emission Strength"].default_value = glow
    return m


GOLD = finish("Gilded edges", "ffc044", .265, .48)
PALE = finish("Champagne", "ffe198", .29, .34)
BRASS = finish("Brushed amber", "ce7624", .33, .40)
WOOD = finish("Walnut", "83432e", .36)
NAVY = finish("Midnight velvet", "203262", .52)
INK = finish("Button eyes", "201933", .26)
MILK = finish("Vanilla", "fff1cd", .44)
WHITE = finish("Pearl", "fffaf1", .28)
TEAL = finish("Lagoon", "12c7bd", .30, .09)
MINT = finish("Sea glass", "82f9e1", .31)
RED = finish("Cherry", "ee2d54", .32, .06)
RUBY = finish("Royal velvet", "bd1446", .58)
PINK = finish("Strawberry", "ff95b2", .42)
BLUE = finish("Regatta", "2975f5", .32, .09)
SKY = finish("Bluebell", "7dcaff", .33)
PLUM = finish("Iris", "8352c0", .4)
LILAC = finish("Lilac", "c792ff", .46)
MANGO = finish("Mango", "ff9e30", .43)
MAPLE = finish("Tangerine", "f96a28", .46)
COOKIE = finish("Biscuit", "f5ad58", .55)
COCOA = finish("Cocoa", "b34e26", .46)
SUN = finish("Sunshine", "ffda38", .35, .10)
LIGHT = finish("Pilot light", "ff382d", .26, 0, .65)

I = Matrix.Identity(3)
ZERO = Vector((0., 0., 0.))
X, Y, Z = map(Vector, ((1, 0, 0), (0, 1, 0), (0, 0, 1)))


def rot(x=0., y=0., z=0.):
    return Euler(tuple(radians(a) for a in (x, y, z)), "XYZ").to_matrix()


FRONT = rot(90)


def times(n):
    return (tau*i/n for i in range(n))


def plane(a, r=1.):
    return Vector((r*sin(a), r*cos(a), 0))


def radial(a, r=1.):
    return Vector((r*sin(a), 0, r*cos(a)))


class Sculpture:
    def __init__(self):
        self.vertices, self.faces, self.ids, self.shading = [], [], [], []
        self.slots = {}
        self.offset, self.basis = ZERO, I

    def add(self, points, faces, material, smooth=True):
        start = len(self.vertices)
        index = self.slots.setdefault(material, len(self.slots))
        self.vertices.extend(self.offset + self.basis @ Vector(p) for p in points)
        for face in faces:
            self.faces.append(tuple(start+i for i in face))
            self.ids.append(index)
            self.shading.append(smooth)

    def build(self, name):
        mesh = bpy.data.meshes.new(name)
        # Change of basis to Blender axes, exactly reversed at export.
        mesh.from_pydata([(x, -z, y) for x, y, z in self.vertices], [], self.faces)
        for material in self.slots:
            mesh.materials.append(material)
        mesh.polygons.foreach_set("material_index", self.ids)
        mesh.polygons.foreach_set("use_smooth", self.shading)
        mesh.update()
        assert not mesh.validate(verbose=True), name
        mesh.calc_loop_triangles()
        obj = bpy.data.objects.new(name, mesh)
        bpy.context.collection.objects.link(obj)
        lo = Vector(tuple(map(min, zip(*self.vertices))))
        hi = Vector(tuple(map(max, zip(*self.vertices))))
        print("%-10s   %.3f x %.3f x %.3f   %6d triangles   %2d finishes" %
              (name, *(hi-lo), len(mesh.loop_triangles), len(self.slots)), flush=True)
        assert abs(lo.y) < .0001 and 1.90 < hi.y < 2.12, (name, lo, hi)
        assert min(lo.x, -hi.x) >= -1. and min(lo.z, -hi.z) >= -.80, (name, lo, hi)
        return obj


@contextmanager
def at(p=ZERO, spin=I, scale=1.):
    old = g.offset, g.basis
    g.offset = g.offset + g.basis @ Vector(p)
    g.basis = g.basis @ spin
    if isinstance(scale, tuple):
        g.basis = g.basis @ Matrix.Diagonal(Vector(scale))
    else:
        g.basis = g.basis * scale
    try:
        yield
    finally:
        g.offset, g.basis = old


def surface(rows, material, closed=False, smooth=True):
    """Skin a sequence of section rings. Single points at the poles share vertices."""
    points, faces, rings = [], [], []
    for row in rows:
        rings.append(range(len(points), len(points) + len(row)))
        points.extend(row)
    if closed:
        rings.append(rings[0])
    for a, b in zip(rings, rings[1:]):
        n, m = len(a), len(b)
        for i in range(max(n, m)):
            j = i+1
            if n == 1:
                faces.append((a[0], b[j % m], b[i]))
            elif m == 1:
                faces.append((a[i], a[j % n], b[0]))
            else:
                faces.append((a[i], a[j % n], b[j % n], b[i]))
    g.add(points, faces, material, smooth)


def sp(x, e):
    return (abs(x) ** e) * (-1 if x < 0 else 1) if abs(x) > 1.e-7 else 0.


def turned(profile, m, n=40, exponent=1.):
    ring = [(sp(sin(a), exponent), sp(cos(a), exponent)) for a in times(n)]
    surface([[(r*x, y, r*z) for x, z in ring] if r else [(0, y, 0)] for r, y in profile], m)


def puff(p, size, m, spin=I, n=16, e=1., rows=None):
    rows = rows or max(6, n//2)
    profile = [(sp(sin(a), e), -sp(cos(a), e)) for a in (i*pi/rows for i in range(rows+1))]
    with at(p, spin, size):
        turned(profile, m, n, e)


def on_puff(x, y, center, size, e):
    """Depth at the front of a stuffed panel, for routing seams across it."""
    p = 2/e
    u = abs((x-center[0])/size[0])**p
    v = abs((y-center[1])/size[1])**p
    return center[2]+size[2]*max(0., 1.-u-v)**(1/p)


def coin(p, r, depth, m, spin=FRONT, n=32, bevel=.18):
    h = depth/2
    b = min(h*.8, r*bevel)
    with at(p, spin):
        turned([(0, -h), (r-b, -h), (r-.25*b, -h+.25*b), (r, -h+b),
                (r, h-b), (r-.25*b, h-.25*b), (r-b, h), (0, h)], m, n)


def smooth_path(path, steps=5):
    path = list(map(Vector, path))
    out = []
    for i, (a, b) in enumerate(zip(path, path[1:])):
        v = (b - path[i-1]) * .5 if i else b-a
        w = (path[i+2] - a) * .5 if i+2 < len(path) else b-a
        for j in range(steps):
            t = j/steps
            out.append(a.lerp(b, t*t*(3-2*t)) + (v*(1-t) - w*t)*(t*(1-t)))
    return out + path[-1:]


def wire(points, radius, m, n=8, closed=False, steps=0, ribbon=None):
    """Parallel transport for cords, or a forward-facing padded tape with rolled edges."""
    path = list(map(Vector, points))
    sizes = [radius]*len(path) if isinstance(radius, (int, float)) else radius
    if steps:
        spline = smooth_path([(*p, s) for p, s in zip(path, sizes)], steps)
        path, sizes = [p.xyz for p in spline], [max(.0005, p.w) for p in spline]
    rows = []
    u = None
    if ribbon:
        section = [(sp(cos(a), .38), sp(sin(a), .38)) for a in times(n)]
    else:
        section = [(cos(a), sin(a)) for a in times(n)]
    for i, (p, r) in enumerate(zip(path, sizes)):
        before = path[i-1] if closed or i else p
        after = path[(i+1) % len(path)] if closed or i+1 < len(path) else p
        tangent = (after-before).normalized()
        if ribbon:
            u = Z.cross(tangent).normalized()
        elif u is None:
            u = tangent.cross(Y if abs(tangent.y) < .85 else Z).normalized()
        else:
            u = (u - tangent*u.dot(tangent)).normalized()
        v = tangent.cross(u)
        rows.append([p + u*(c*r) + v*(s*(ribbon or r)) for c, s in section])
    if not closed:
        rows = [[path[0]], *rows, [path[-1]]]
    surface(rows, m, closed)


def cord(points, radius, m, n=10, steps=5):
    wire(points, radius, m, n=n, steps=steps)


def hoop(p, r, thick, m, spin=I, n=40, sides=8):
    with at(p, spin):
        wire([plane(a, r) for a in times(n)], thick, m, sides, True)


def stitch(points, m, radius=.009, spacing=.067):
    path = list(map(Vector, points))
    lengths = [0.]
    for a, b in zip(path, path[1:]):
        lengths.append(lengths[-1]+(b-a).length)
    count = max(1, round(lengths[-1]/spacing))
    interval = lengths[-1]/count
    i = 1

    def point(t):
        nonlocal i
        while lengths[i] < t:
            i += 1
        return path[i-1].lerp(path[i], (t-lengths[i-1])/(lengths[i]-lengths[i-1]))

    for k in range(count):
        a = point((k+.18)*interval)
        b = point((k+.82)*interval)
        wire([a, a.lerp(b, .5), b], [.65*radius, radius, .65*radius], m, 5)


def corners(outline, amount=.2):
    pts = list(map(Vector, outline))
    out = []
    for i, v in enumerate(pts):
        a = v.lerp(pts[i-1], amount)
        b = v.lerp(pts[(i+1) % len(pts)], amount)
        out.extend([a, v*.5+(a+b)*.25, b])
    return out


def plate(outline, depth, m, pillow=.18):
    """Cushioned front-facing relief, counter-clockwise outline around its local centre."""
    h = depth/2
    rows = [[(0, 0, -h)]]
    for s, z in [(1-pillow, -.95), (1-pillow*.22, -.65), (1, 0), (1-pillow*.22, .65), (1-pillow, .95)]:
        rows.append([(x*s, y*s, z*h) for x, y in outline])
    surface(rows + [[(0, 0, h)]], m)


def star(p, r, m=GOLD, tilt=0, tips=5, spin=I, depth=.54):
    with at(p, spin @ rot(z=tilt), r):
        outline = [plane(-a, 1.14 if i % 2 == 0 else .56).xy for i, a in enumerate(times(2*tips))]
        plate(corners(outline, .175), depth, m, .36)


def gleam(p, r, m=PALE, tilt=0):
    with at(p, rot(z=tilt), (r*.73, r, r)):
        plate([plane(-a, 1 if i % 2 == 0 else .32).xy for i, a in enumerate(times(8))], .57, m, .53)


def paw(p, r, m, spin=I):
    with at(p, spin, r):
        pad = [(.72, -.47), (.48, -.16), (.26, .1), (0, .16), (-.26, .1), (-.48, -.16),
               (-.72, -.47), (-.6, -.8), (0, -.68), (.6, -.8)]
        # Centre the outline before bevelling to give the lower pad its own dome.
        with at((0, -.35, 0)):
            plate(corners([(x, y+.35) for x, y in pad], .28), .49, m, .32)
        for side in (-1, 1):
            puff((side*.27, .57, 0), (.215, .322, .155), m, rot(z=-side*11), n=12)
            puff((side*.77, .255, 0), (.19, .255, .14), m, rot(z=-side*33), n=12)


def jewel(p, r, m, spin=I, stretch=1.):
    with at(p, spin, (r, r*stretch, r)):
        coin((0, 0, -.08), 1.20, .42, GOLD, n=20)
        ring = [plane(-a) for a in times(10)]
        surface([[ZERO]] + [[v*s + Z*z for v in ring] for s, z in ((1., .135), (.96, .32), (.54, .70))]
                + [[Z*.70]], m, smooth=False)


def plinth():
    # A turned foot with a waisted walnut drum and stitched velvet top.
    turned([(0, 0), (.56, 0), (.602, .008), (.62, .027), (.62, .052), (.609, .072),
            (.572, .092), (.555, .138), (.56, .209), (.575, .244), (0, .244)], WOOD, 56)
    turned([(.6, .022), (.622, .027), (.628, .041), (.622, .058), (.603, .065)], GOLD, 56)
    turned([(.565, .09), (.586, .095), (.588, .11), (.576, .119), (.549, .12)], BRASS, 56)
    turned([(.565, .20), (.588, .209), (.608, .225), (.609, .246), (.594, .264), (.55, .272)], GOLD, 56)
    turned([(.551, .246), (.586, .262), (.602, .287), (.602, .318), (.591, .344), (.565, .367),
            (.52, .379), (.431, .384), (0, .384)], NAVY, 56)
    stitch([radial(i*tau/96, .601) + Y*.305 for i in range(97)], PALE, .007, .078)
    hoop((0, .375, 0), .529, .0115, GOLD, FRONT, 48, 6)
    # The same jeweller's hallmark appears on the front and back.
    for i in range(2):
        with at(spin=rot(y=i*180)):
            coin((0, .177, .593), .137, .071, GOLD, n=24)
            coin((0, .177, .633), .113, .024, NAVY, n=24)
            paw((0, .17, .648), .09, PALE)
            for s in (-1, 1):
                with at(spin=rot(y=22*s)):
                    gleam((0, .157, .564), .063, GOLD)
                for j in range(2):
                    with at(spin=rot(y=(34+j*11)*s)):
                        puff((0, .157, .556), .022-j*.006, GOLD, n=8)


def heart(p, r, m=RED, spin=I):
    with at(p, spin, r):
        shape = [(0, .52), (-.28, .84), (-.69, .82), (-.97, .46), (-.91, -.05),
                 (0, -.97), (.91, -.05), (.97, .46), (.69, .82), (.28, .84)]
        plate(corners(shape, .26), .64, m, .39)


def eye(p, r, spin=I, wink=False):
    with at(p, spin, r):
        if wink:
            cord([(-1, -.22, .02), (-.37, .27, .27), (.33, .31, .27), (.99, -.2, .04)],
                 [.17, .27, .27, .17], INK, 7, 3)
        else:
            puff(Z*.014, (.91, 1.13, .54), INK, n=16)
            puff((-.22, .457, .45), .275, WHITE, n=10)
            puff((.30, -.29, .45), .117, MILK, n=8)


def first():
    # The loving cup. Twisted handles, scalloped foot, midnight enamel inside.
    turned([(0, .368), (.404, .368), (.448, .382), (.469, .402), (.467, .434),
            (.441, .458), (.363, .479), (.281, .522), (.219, .567), (.154, .62),
            (.146, .713), (.186, .779), (.255, .82), (0, .834)], GOLD, 56)
    turned([(.412, .461), (.378, .48), (.296, .525), (.225, .573), (.193, .585)], TEAL)
    hoop((0, .606, 0), .192, .031, PALE, FRONT)
    turned([(.144, .614), (.192, .629), (.226, .669), (.226, .691),
            (.202, .717), (.156, .743)], NAVY)
    hoop((0, .739, 0), .175, .029, PALE, FRONT)
    turned([(0, .781), (.215, .79), (.34, .845), (.421, .923), (.486, 1.031),
            (.535, 1.156), (.57, 1.32), (.588, 1.558), (.61, 1.709), (.667, 1.82),
            (.677, 1.885), (.598, 1.889)], GOLD, 64)
    turned([(.574, 1.556), (.596, 1.56), (.619, 1.708), (.635, 1.769), (.61, 1.777)], TEAL, 64)
    hoop((0, 1.577, 0), .599, .019, PALE, FRONT, 56)
    turned([(.641, 1.763), (.675, 1.799), (.684, 1.841), (.679, 1.868), (.641, 1.916),
            (.612, 1.891), (.598, 1.816)], BRASS, 56)
    hoop((0, 1.875, 0), .646, .063, GOLD, FRONT, 64, 12)
    turned([(.607, 1.852), (.558, 1.748), (.531, 1.57), (.506, 1.339), (.456, 1.155),
            (.387, 1.01), (.306, .931), (.229, .882), (0, .873)], NAVY, 56)
    for side in (-1, 1):
        def wing(x, y):
            return (side*x, y, 0.)
        scroll = [wing(*xy) for xy in ((.523, 1.619), (.615, 1.667), (.738, 1.768),
                                      (.873, 1.739), (.919, 1.576), (.859, 1.393),
                                      (.709, 1.25), (.57, 1.102), (.536, .966), (.616, .88),
                                      (.701, .914), (.699, .982), (.658, .987))]
        cord(scroll, [.078, .078, .077, .076, .070, .067, .06, .061, .061,
                      .055, .044, .038, .026], GOLD, 12)
        cord([wing(.639, 1.188), wing(.503, 1.127), wing(.411, 1.116)], .065, GOLD)
        puff(scroll[-1], .038, PALE)
        puff(wing(.569, 1.636), (.097, .118, .134), BRASS)
        for j in range(2):
            with at(spin=rot(y=side*(52+j*16))):
                puff((0, 1.68, .616), .023, PALE, n=10)
                puff((0, 1.68, -.616), .023, PALE, n=10)
    for j in range(10):
        with at(spin=rot(y=j*36)):
            puff((0, .895, .388), (.048, .117, .026), PALE, rot(x=40), n=12)
    for side in (0, 180):
        with at(spin=rot(y=side)):
            with at((0, 1.362, .556), rot(x=9)):
                coin(Z*.006, .367, .057, BRASS, n=48)
                coin(Z*.035, .361, .094, PALE, n=48)
                coin(Z*.076, .325, .063, NAVY, n=48)
                hoop(Z*.107, .312, .012, GOLD)
                paw((0, -.009, .12), .255, GOLD)
            for sign in (-1, 1):
                with at(spin=rot(y=sign*49)):
                    gleam((0, 1.347, .577), .121, PALE)
                    puff((0, 1.162, .54), .024, PALE, n=10)
    # A small, deliberately lopsided win ribbon at the neck.
    with at((0, .699, .231)):
        for s in (-1, 1):
            wire([(.05*s, -.013, 0), (.148*s, -.092, .075), (.25*s, -.141-.036*s, .13)],
                 [.045, .074, .074], TEAL, 10, steps=4, ribbon=.025)
        star(Z*.052, .138, GOLD)


def rivalry():
    # Crossed wrists twist forward into two deeply stuffed sparring mitts.
    turned([(0, .365), (.425, .369), (.453, .389), (.455, .432), (.437, .457),
            (.324, .49), (.241, .553), (.173, .573), (0, .573)], GOLD)
    turned([(.445, .441), (.412, .472), (.349, .497), (.283, .526), (.226, .55)], NAVY)
    for k in range(16):
        with at(spin=rot(y=k*22.5)):
            puff((0, .478, .40), (.019, .019, .019), GOLD, n=8)
    for s, main, thread in ((-1, RED, PINK), (1, BLUE, SKY)):
        with at((s*.443, 1.405, s*.141), rot(y=5*s, z=-s*31)):
            turned([(0, -1.191), (.091, -1.187), (.112, -1.129), (.109, -.725),
                    (.159, -.695), (.161, -.611), (0, -.611)], GOLD, 20)
            turned([(.111, -.902), (.132, -.871), (.132, -.745), (.139, -.717)], NAVY, 20)
            hoop((0, -.788, 0), .13, .016, PALE, FRONT, n=24)
            puff((0, -.177, -.025), (.31, .383, .288), main, n=24, e=.83)
            cuff = ((s*.015, .108, -.004), (.373, .361, .337), .8)
            knuckles = ((s*.057, .044, .157), (.302, .242, .194), .76)
            for (pos, size, exponent), sides in zip((cuff, knuckles), (28, 24)):
                puff(pos, size, main, n=sides, e=exponent)
            puff((-s*.255, -.13, .179), (.142, .238, .155), main, rot(z=s*(-24)), 20, .85)
            # Thumb piping follows the seam back under the folded knuckles.
            cord([(-s*.28, -.301, .261), (-s*.194, -.239, .292),
                  (-s*.144, -.132, .286), (-s*.173, -.052, .293)],
                 [.008, .016, .014, .006], thread, n=7)
            def seam(x, y):
                return (x, y, max(on_puff(x, y, *cuff), on_puff(x, y, *knuckles)))
            line = smooth_path([(-s*.157, -.05), (s*.062, -.079),
                                (s*.258, -.051), (s*.347, .039)], 10)
            stitch([seam(x, y) for x, y in line], thread, .0085, .065)
            for i in (-1, 0, 1):
                x = s*(.07 + i*.099)
                cord([seam(x, -.032), seam(x, .014), seam(x+s*.014, .09)],
                     [.003, .009, .003], thread, n=6, steps=3)
            # Wrap with ribbed gold edges, star badge, and visible lacing on the palm.
            puff((0, -.523, -.006), (.276, .183, .27), MILK, n=24, e=.53)
            for y in (-.672, -.397):
                with at((0, y, -.005)):
                    ring = [(sp(sin(a), .59)*.242, 0, sp(cos(a), .59)*.239) for a in times(28)]
                    wire(ring, .028, GOLD, n=8, closed=True)
            coin((0, -.531, .258), .119, .045, GOLD, n=16)
            coin((0, -.531, .281), .101, .032, main, n=16)
            star((0, -.531, .301), .074, WHITE)
            for i in (-1, 0, 1):
                for k in (-1, 1):
                    a = -.234 + i*.087
                    cord([(-.11, a-.041*k, -.275), (0, a, -.308), (.11, a+.041*k, -.275)], .012, MILK, n=6, steps=3)
            paw((0, .115, -.341), .18, thread, rot(y=180))
    # A gold impact flash pinned into the centre of the crossed pair.
    cord([(0, .437, -.065), (0, 1.055, -.09), (0, 1.46, -.066),
          (0, 1.647, .088), (0, 1.8, .127)], .037, GOLD)
    star((0, 1.838, .151), .219, GOLD, -10)
    star((0, .663, .282), .105, GOLD)


def friends(s):
    # Biscuit on one side, Maple on the other.
    dog = s < 0
    fur = COOKIE if dog else MAPLE
    with at((s*.411, 1.441, .044), rot(y=-9*s, z=-12*s)):
        if dog:
            for k in (-1, 1):
                puff((.28*k, .012, -.042), (.105, .219, .099), COCOA, rot(z=k*22), 16, .81)
            cord([(-.054, .223, 0), (.024, .283, .01), (.039, .313, 0)],
                 [.056, .041, .005], fur)
        else:
            for k in (-1, 1):
                with at((.186*k, .16, -.01), rot(z=-k*19)):
                    turned([(0, -.09), (.125, -.056), (.129, .01), (.085, .143),
                            (.043, .209), (0, .238)], fur, 16)
                    turned([(.078, .151), (.085, .151), (.047, .213), (0, .245)], WOOD, 16)
                    puff((0, .045, .069), (.056, .112, .05), PINK, rot(x=-16), 12)
        puff(ZERO, (.285 if dog else .303, .26, .257), fur, n=24)
        if dog:
            puff((0, .117, .175), (.056, .147, .071), MILK, rot(x=-30))
        else:
            for k in (-1, 1):
                puff((.184*k, -.097, .12), (.157, .067, .079), MILK, rot(z=18*k))
        puff((0, -.074, .224), (.166, .103, .077), MILK, n=16)
        for k in (-1, 1):
            eye((.113*k, .039, .234), .05, rot(y=k*17), wink=(s == -k and not dog))
            puff((k*.178, -.047, .199), (.042, .019, .016), PINK, rot(y=k*26), 10)
            cord([(0, -.049, .306), (.042*k, -.08, .302), (.08*k, -.065, .293)],
                 [.009, .01, .005], INK, 6, 4)
        puff((0, -.031, .3), (.053, .034, .031), INK)
        puff((0, -.231, .012), (.18, .064, .167), BLUE if dog else TEAL, n=16)
        puff((.023*s, -.294, .085), (.084, .107, .068), BLUE if dog else TEAL, rot(z=22*s), 14)


def double():
    # Two ribbons cross in opposite depth order, making an unbroken infinity knot.
    for s in (-1, 1):
        main = BLUE if s == -1 else RED
        path = []
        for i in range(45):
            t = i/44*tau
            path.append(Vector((s*(.411-.438*cos(t)), 1.399+.445*sin(t)-.066*cos(t),
                                -.091+.105*s*cos(t*.5))))
        wire(path, .089, main, 12, ribbon=.046)
        for j in (-1, 1):
            seam = []
            for i, p in enumerate(path):
                axis = Z.cross(path[min(i+1, len(path)-1)]-path[max(0, i-1)]).normalized()
                seam.append(p+axis*j*.088)
            wire(seam, .017, GOLD, 7)
        stitch([p+Z*.047 for p in path], MILK, .008, .079)
        friends(s)
        ribbon = smooth_path([(-s*.36, .392, -.008), (-s*.282, .56, .07),
                              (s*.051, .894, .08+s*.081), (s*.106, 1.068, .1+s*.064),
                              (s*.082, 1.269, .023)])
        wire(ribbon, .105, main, 12, ribbon=.058)
        for j in (-1, 1):
            edge = []
            for i, p in enumerate(ribbon):
                u = Z.cross(ribbon[min(i+1, len(ribbon)-1)]-ribbon[max(i-1, 0)]).normalized()
                edge.append(p+u*j*.102)
            wire(edge, .023, GOLD, 7)
        puff((s*.188, 1.184, .254), (.085, .081, .076), MILK if s == -1 else WOOD, n=16)
    coin((0, 1.115, .183), .212, .118, GOLD)
    coin((0, 1.115, .244), .184, .054, MILK)
    heart((0, 1.12, .279), .154)
    with at((0, 1.313, -.209), rot(y=180)):
        coin(ZERO, .158, .094, GOLD, n=20)
        heart(Z*.044, .12, RED)
    gleam((0, 1.77, -.079), .229, GOLD)
    puff((0, .401, 0), (.414, .126, .321), GOLD, n=24)
    heart((0, .492, .273), .106, RED, rot(x=-15))


def flight():
    # Pip's flying club. Feather vanes and a propeller rosette.
    puff((0, .787, -.048), (.408, .47, .339), SUN, n=28)
    puff((0, .721, .154), (.34, .325, .182), MILK, n=24)
    for i in (-1, 0, 1):
        puff((i*.076, .621, -.355), (.081, .076, .163-.019*abs(i)), SUN,
             rot(x=29, y=-i*16), n=16)
    for s in (-1, 1):
        puff((s*.225, .43, .114), (.197, .079, .219), MANGO, rot(y=s*21), 18, .8)
        for j, (x, y, length, tilt) in enumerate(((.612, 1.204, .452, 47), (.664, 1.015, .358, 59),
                                                 (.662, .868, .287, 66), (.573, .769, .216, 71))):
            puff((s*x, y, -.184-j*.015), (.105, length, .093), GOLD, rot(z=-s*tilt), 20, .83)
            puff((s*x, y-.003, -.137-j*.015), (.083, length*.94, .065), PALE, rot(z=-s*tilt), 16, .82)
        puff((s*.454, .941, -.071), (.149, .243, .103), GOLD, rot(z=-s*32), 20)
        star((s*.455, .959, .019), .101, MILK, -s*15)
    # A cherry scarf tumbles behind the helmet.
    wind = smooth_path([(-.19, 1.085, -.207), (-.37, 1.17, -.403),
                        (-.588, 1.419, -.426), (-.785, 1.527, -.443), (-.892, 1.766, -.428)])
    wire(wind, .084, RED, 10, ribbon=.048)
    stitch([p+Z*.05 for p in wind], PINK, .01, .065)
    wire([(-.274, 1.102, -.309), (-.44, 1.165, -.421),
          (-.708, 1.29, -.476), (-.845, 1.451, -.507)],
         .059, RED, 10, steps=5, ribbon=.037)
    puff((-.352, 1.087, -.205), (.113, .129, .151), RED, n=16)
    puff((0, 1.029, -.007), (.411, .119, .417), RED, n=24, e=.77)
    puff((0, 1.405, -.023), (.495, .479, .47), SUN, n=32)
    with at((0, 1.424, -.071), rot(x=-19)):
        turned([(.473, -.039), (.521, -.029), (.525, .094), (.489, .216),
                (.429, .322), (.324, .43), (.198, .498), (.098, .518), (0, .525)], WOOD)
        hoop((0, .03, 0), .52, .031, GOLD, FRONT)
        for s in (-1, 1):
            seam = [(s*.096, y, k*sqrt(r*r-.096**2)) for k in (-1, 1)
                    for r, y in ((.525, .094), (.489, .216), (.429, .322),
                                 (.324, .43), (.198, .498), (.098, .518))]
            stitch(seam[:6] + seam[6:][::-1], PALE, .009, .057)
    for s in (-1, 1):
        # Fold-down ear cups.
        with at((s*.473, 1.435, -.026), rot(y=s*90)):
            coin(ZERO, .177, .132, WOOD)
            coin(Z*.061, .139, .067, GOLD)
            coin(Z*.104, .106, .051, RED)
            star(Z*.133, .076, MILK)
        with at((s*.193, 1.514, .394), rot(y=s*17)):
            coin(Z*(-.018), .193, .145, WOOD, n=24)
            coin(Z*.035, .180, .089, GOLD, n=24)
            hoop(Z*.08, .154, .02, PALE, n=28)
            puff(Z*.063, (.155, .147, .061), NAVY, n=20)
            eye((-.018*s, -.012, .105), .097)
            puff((-.074, .075, .115), (.046, .014, .012), SKY, rot(z=34), 10)
        puff((s*.283, 1.287, .307), (.062, .038, .03), PINK, rot(y=s*31), 12)
    coin((0, 1.506, .382), .059, .157, GOLD, n=16)
    puff((0, 1.228, .399), (.224, .071, .193), COCOA, n=20)
    puff((0, 1.206, .415), (.199, .069, .171), MANGO, n=20)
    puff((0, 1.288, .421), (.245, .069, .21), MANGO, n=24, e=.83)
    for s in (-1, 1):
        puff((.069*s, 1.35, .516), (.012, .01, .02), COCOA, n=8)
    with at((0, .704, .348), rot(z=-15)):
        for s in (-1, 1):
            puff((s*.214, 0, -.011), (.201, .061, .045), NAVY, n=16)
            puff((s*.337, 0, -.01), (.084, .052, .047), GOLD, n=12)
        coin(Z*.028, .118, .106, GOLD, n=24)
        puff(Z*.089, (.082, .082, .069), RED)
    star((0, 1.849, .284), .098, GOLD, 0, spin=rot(x=-45))


def menace():
    # A spring-loaded wink from the Tick-Tock Tail alarm clock.
    for s in (-1, 1):
        with at((s*.275, .512, 0), rot(z=s*26)):
            turned([(0, -.128), (.115, -.128), (.132, -.107), (.123, -.06),
                    (.065, -.021), (.051, .096), (0, .098)], GOLD, 16)
    with at((0, 1.027, -.026), rot(x=-3, z=8)):
        puff(ZERO, .606, NAVY, n=36)
        # Soft rubber studs, each pressed into a little brass ferrule.
        for angle in (-139, -110, -81, -52, 52, 81, 110, 139):
            with at(spin=rot(z=angle)):
                with at(Y*.596, scale=1 if abs(angle) < 139 else .76):
                    coin(ZERO, .126, .07, BRASS, I, 16)
                    turned([(0, .023), (.113, .025), (.109, .06), (.055, .16),
                            (.032, .188), (0, .197)], GOLD, 16)
        # Double bells and a striped length of fuse.
        for s in (-1, 1):
            with at(spin=rot(z=s*28)):
                coin(Y*.632, .04, .154, GOLD, I, 14)
                turned([(0, .664), (.177, .664), (.171, .703), (.142, .761),
                        (.084, .806), (0, .822)], RED, 24)
                hoop(Y*.671, .169, .018, PALE, FRONT, 24)
                puff(Y*.821, .041, GOLD, n=12)
        turned([(.115, .574), (.125, .617), (.105, .667), (.092, .686), (0, .691)], BRASS, 20)
        hoop(Y*.681, .089, .021, GOLD, FRONT, 24)
        fuse = smooth_path([(0, .676, 0), (.041, .806, .011), (.136, .872, .026),
                            (.227, .876, .054)], 9)
        wire(fuse, .037, PALE, 9)
        spirals = []
        for i, p in enumerate(fuse):
            t = (fuse[min(len(fuse)-1, i+1)] - fuse[max(0, i-1)]).normalized()
            spirals.append(p+(Z*cos(i*.961) + t.cross(Z)*sin(i*.961))*.038)
        wire(spirals, .011, BRASS, 6)
        star(fuse[-1], .151, MANGO, 14, 7)
        star(fuse[-1]+Z*.036, .107, SUN, -11, 6)
        puff(fuse[-1]+Z*.075, .052, PALE, n=12)
        stitch([plane(i*tau/80, .566)-Z*.217 for i in range(81)], PALE, .009, .082)
        for i in range(8):
            puff(plane(i*pi/4, .34) - Z*.497, .028, BRASS, n=8)
        with at((0, 0, -.552), rot(y=180)):
            coin(ZERO, .237, .12, GOLD, n=24)
            coin(Z*.051, .198, .066, RED, n=24)
            star(Z*.105, .143, MILK)
        with at((0, 0, .477)):
            coin(Z*(-.029), .484, .164, BRASS, n=48)
            coin(Z*.049, .467, .120, GOLD, n=48)
            hoop(Z*.104, .429, .036, PALE, n=48)
            coin(Z*.109, .404, .071, MILK, n=48)
            for i, a in enumerate(times(12)):
                puff(plane(a, .358)+Z*.146, (.012, .031 if i % 3 == 0 else .016, .009),
                     NAVY, rot(z=-i*30), n=8)
            for s in (-1, 1):
                eye((.137*s, .029, .15), .074, wink=s > 0)
                puff((s*.219, -.063, .145), (.051, .024, .015), PINK, n=12)
                cord([(.073*s, .135, .151), (.146*s, .17, .154), (.209*s, .208, .148)],
                     [.021, .028, .009], NAVY, 9, 4)
            # A real raised clock hand and central pin, doubling as a red nose.
            wire([(0, -.029, .157), (0, .211, .158), (0, .283, .158)], [.014, .024, .005], RED, 8)
            puff((0, -.017, .17), (.054, .048, .041), RED)
            cord([(-.155, -.112, .145), (-.083, -.161, .15), (.027, -.17, .153),
                  (.127, -.131, .154), (.176, -.088, .145)], [.009, .017, .019, .017, .007], INK, 8)
            puff((.053, -.181, .149), (.036, .037, .016), WHITE, rot(z=14), 12, .43)


def match_ball():
    # Truncate the twenty faces of an icosahedron. Each padded panel has its own
    # edge roll. A running stitch crosses the seams around all twelve pentagons.
    radius = sqrt(.8)
    vertices = [Z] + [plane(a, radius) + Z/sqrt(5) for a in times(5)]
    vertices += [-p for p in vertices]
    faces = []
    patches = (TEAL, MAPLE, PLUM, RED, BLUE, SUN, TEAL, PLUM, RED, SKY, TEAL, BLUE)
    skirt = (TEAL, BLUE, RED, PLUM, MANGO)

    def neighbours(i, j):
        return vertices[i].dot(vertices[j]) > .4 and i != j

    def cut(i, j):
        return (vertices[i]*2 + vertices[j]).normalized()

    for i in range(12):
        faces.append(([cut(i, j) for j in range(12) if neighbours(i, j)], MILK if i in (0, 6) else patches[i]))
    for a, b, c in combinations(range(12), 3):
        if neighbours(a, b) and neighbours(b, c) and neighbours(c, a):
            m = MILK
            if a == 0:
                m = skirt[4 if c-b == 4 else b-1]
            elif 6 in (a, b, c):
                m = skirt[(a+b+c) % 5]
            faces.append(([cut(a, b), cut(b, a), cut(b, c), cut(c, b), cut(c, a), cut(a, c)], m))
    assert len(faces) == 32
    puff(ZERO, .976, WOOD, n=32)
    for polygon, paint in faces:
        center = sum(polygon, ZERO).normalized()
        u = center.cross(Z if abs(center.z) < .91 else X).normalized()
        v = center.cross(u)
        polygon.sort(key=lambda p: atan2(p.dot(v), p.dot(u)))
        loop = []
        for a, b in zip(polygon, polygon[1:]+polygon[:1]):
            loop.extend([a, (a+b).normalized()])
            if len(polygon) == 5:
                for t in (.20, .50, .80):
                    p = a.lerp(b, t).normalized()
                    axis = (b-a).cross(p).normalized()
                    wire([p*.988-axis*.042, p*1.003, p*.988+axis*.042],
                         [.009, .013, .009], WHITE, 5)
        rings = [[p.lerp(center, mix).normalized()*height for p in loop]
                 for mix, height in ((.014, .964), (.051, .991), (.188, 1.000), (.586, 1.009))]
        surface(rings + [[center*1.015]], paint)
    for side in (0, 180):
        with at(spin=rot(y=side)):
            paw((0, -.014, 1.003), .249, RED, I)


def ball():
    # The net sags into a pocket behind a pair of blue-bear / red-cat goalposts.
    with at((0, 0, -.108)):
        with at((0, .424, -.114), scale=(1, 1, .57)):
            turned([(0, -.061), (.61, -.061), (.753, -.038), (.83, -.004), (.844, .029),
                    (.824, .052), (.745, .073), (0, .075)], GOLD, 48)
            hoop(Y*.018, .843, .014, PALE, FRONT, 48)
        def net(x, j):
            sag = 1 - (x/.728)**2
            y = .496+.154*j - .023*sag*sin(pi*j/7)
            return (x, y, (-.365, -.391, -.409, -.405, -.37, -.299, -.185, -.05)[j]-.017*sag)
        for k in range(-5, 6):
            wire([net(k*.728/6, j) for j in range(8)], .01, MILK, 6)
        for j in range(1, 7):
            wire([net(k*.728/6, j) for k in range(-6, 7)], .011, MILK, 6)
        wire([(-.728, .496, -.365), (.728, .496, -.365)], .033, GOLD)
        for s, m in ((-1, BLUE), (1, RED)):
            x = s*.728
            cord([net(x, j) for j in range(8)], .038, GOLD, 8, 2)
            wire([(x, .492, -.4), (x, .492, .052)], .049, BRASS)
            for j in range(5):
                coin((x, .577+.207*j, -.015), .098, .231, m if not j % 2 else MILK, I, n=16)
            coin((x, .515, -.015), .115, .091, GOLD, I, n=16)
            # A padded brow and the two different team ears.
            cord([(0, 1.647, -.037), (.424*s, 1.614, -.045), (.713*s, 1.555, -.04),
                  (.793*s, 1.552, -.04)], [.135, .153, .138, .087], m, n=14)
            stitch([(s*.22, 1.613, .103), (s*.466, 1.576, .104), (s*.721, 1.509, .09)],
                   MILK, .009, .066)
            if s < 0:
                puff((x, 1.766, -.056), (.17, .181, .111), BLUE, n=20)
                puff((x, 1.764, .009), (.109, .123, .069), PINK, n=16)
            else:
                with at((.719, 1.672, -.061), rot(z=-12)):
                    turned([(0, -.092), (.162, -.074), (.15, .054), (.053, .259),
                            (.031, .294), (0, .303)], RED, 20)
                    puff((0, .075, .119), (.079, .135, .038), PINK, rot(x=-21), n=14)
            puff((s*.244, 1.816, -.029), .184, m, n=20)
            puff((s*.244, 1.805, .075), (.149, .153, .101), WHITE, n=24)
            eye((s*.226, 1.777, .143), .098, rot(x=11, y=-s*12))
            puff((s*.534, 1.635, .103), (.071, .034, .016), PINK, rot(z=-s*11), 14)
            with at((s*.234, 1.485, .023)):
                turned([(0, -.096), (.025, -.087), (.064, .028), (.058, .074), (0, .076)], MILK, 12)
        puff((0, 1.642, .082), (.123, .071, .089), INK, n=18)
    # Carved bridge and pedestal under the hand-sewn ball.
    puff((0, .453, .197), (.434, .123, .307), TEAL, n=24)
    with at((0, 1.022, .219), rot(x=-13, y=8, z=-14), .5):
        match_ball()
    for s in (-1, 1):
        cord([(s*.042, .493, .369), (.233*s, .537, .436), (.446*s, .636, .379),
              (.557*s, .842, .213)], [.027, .051, .044, .012], GOLD)
        star((s*.494, .675, .39), .107, PALE, -s*19)


def coronet(small=False):
    # A continuous, double-sided rolled band. The velvet lining rises between points.
    count, bands = (6, 54) if small else (7, 84)
    puff(Y*.382, (.558, .411, .558), RED if small else RUBY, n=24 if small else 36, e=.85)
    if not small:
        for i in range(count):
            with at(spin=rot(y=i*360/count)):
                cord([(0, .61, .481), (0, .718, .35), (0, .78, .168), (0, .801, .006)],
                     .017, BRASS, 7)
        puff(Y*.784, (.09, .055, .09), GOLD, n=14)
    waves = [(a, abs(cos(.5*count*a))**3.4) for a in times(bands)]
    sections = [
        (.526, .015, 0., 0.), (.566, .02, 0., 0.), (.591, .136, 0., 0.),
        (.598, .375, 0., 0.), (.613, .555, .078, .374), (.607, .576, .079, .373),
        (.591, .584, .079, .373), (.568, .57, .077, .371),
        (.551, .547, .079, .37), (.528, .021, 0., 0.)]
    surface([[radial(a, r+dr*b) + Y*(y+dy*b) for a, b in waves]
             for r, y, dr, dy in sections], GOLD, closed=True)
    hoop(Y*.13, .59, .049, PALE, FRONT, n=bands)
    if not small:
        hoop(Y*.192, .587, .028, BRASS, FRONT, n=56)
        hoop(Y*.038, .58, .051, GOLD, FRONT, n=56)
        wire([radial(a, .61+.078*b) + Y*(.56+.373*b) for a, b in waves],
             .018, PALE, 6, closed=True)
    for j in range(count):
        with at(spin=rot(y=j*360/count)):
            puff((0, .943, .664), .078 if not small else .091, GOLD, n=14)
            if small:
                puff((0, .39, .575), (.087, .127, .072), TEAL if j % 2 else RED, n=12)
            else:
                jewel((0, .416, .61), .135 if not j else .111,
                      (TEAL, RED, BLUE, PLUM, RED, BLUE, RED)[j], rot(x=4), 1.29)
                gleam((0, .729, .66), .074, PALE)
                with at(spin=rot(y=180/count)):
                    puff((0, .375, .589), .048, WHITE, n=12)
                    puff((0, .468, .604), .021, PALE, n=10)


def cherry(p, size, angle):
    with at(p, rot(z=angle), size):
        puff(ZERO, (1, .91, 1), RED, n=16, e=.88)
        cord([(0, .69, 0), (.18, 1.41, -.06), (.78, 1.84, -.11)], [.105, .101, .053], TEAL, 6)
        puff((-.23, 1.249, -.107), (.253, .632, .121), TEAL, rot(z=62), 10)
        puff((-.404, .396, .801), (.118, .178, .096), WHITE, rot(z=-22), 8)


def king():
    # Strawberry sponge, jam and a deliberately uneven curtain of royal icing.
    turned([(0, .365), (.511, .368), (.61, .383), (.649, .407), (.659, .435),
            (.627, .444), (.57, .415), (0, .415)], GOLD)
    for i in range(2):
        coin((0, .474+i*.121, 0), .576, .122, COOKIE, I, 40)
    coin((0, .545, 0), .584, .067, WHITE, I, 40)
    hoop(Y*.53, .581, .017, RED, FRONT)
    drops = [(a, (.056+.035*sin(a*7)) * max(0., cos(13*a))**1.42) for a in times(78)]
    rows = [[radial(a, r) + Y*(y-drip*d) for a, d in drops]
            for r, y, drip in ((.547, .633, .85), (.585, .616, 1), (.61, .632, .96),
                               (.613, .665, .18), (.59, .695, 0), (.542, .709, 0))]
    surface(rows + [[(0, .709, 0)]], PINK)
    for i in range(11):
        with at(spin=rot(y=i*360/11)):
            puff((0, .711, .542), (.077, .056, .062), WHITE, n=10)
            puff((.111, .701, .54), (.014, .016, .04), (RED, SUN, TEAL, GOLD)[i % 4], rot(y=32), 8)
    cherry((-.545, .79, .114), .081, 51)
    cherry((.487, .768, -.242), .074, -19)

    # Tiny royal cape, white ermine trim and bow, feet kicking out on the cake.
    puff((0, 1.04, -.109), (.51, .363, .404), BLUE, n=24)
    puff((0, 1.009, 0), (.44, .37, .402), COOKIE, n=24)
    puff((0, .986, .238), (.354, .28, .191), MILK, n=20)
    path = [Vector((.456*sin(a), 1.264-.078*cos(a), .419*cos(a)-.032)) for a in times(40)]
    wire(path, .059, WHITE, 9, closed=True)
    for i, p in enumerate(path[::3]):
        a = i*tau*3/40
        puff(p+radial(a, .057), (.009, .021, .01), INK, rot(y=i*27), n=8)
    for s in (-1, 1):
        with at((s*.405, 1.036, .214), rot(z=51*s)):
            puff(ZERO, (.078, .154, .087), COOKIE)
            puff(Y*(-.138), (.068, .059, .072), PINK, n=12)
        with at((s*.244, .831, .367), rot(x=-19, y=s*9, z=-s*17)):
            puff(ZERO, (.115, .14, .08), PINK)
            puff((0, -.023, .076), (.069, .058, .028), RED, n=10)
            for k in (-1, 0, 1):
                puff((k*.063, .118-.017*abs(k), .027), (.036, .04, .034), PINK, n=10)
        puff((s*.084, 1.174, .444), (.097, .069, .058), BLUE, rot(z=s*13), 14, .75)
        puff((s*.064, 1.083, .436), (.036, .084, .021), BLUE, rot(z=s*23), 12, .55)
    puff((0, 1.173, .476), (.056, .066, .052), GOLD)
    puff((0, .812, -.465), .078, MILK, n=12)
    with at((0, 1.03, -.504), rot(y=180)):
        coin(ZERO, .13, .064, GOLD, n=20)
        coin(Z*.029, .105, .036, NAVY, n=20)
        paw((0, -.005, .05), .085, PALE)
    for s in (-1, 1):
        trim = []
        for j in range(19):
            angle = j*1.41/18
            y = 1.003-.121*cos(angle)
            r = sqrt(1-((y-1.04)/.363)**2)
            trim.append((s*.51*r*sin(angle), y, -.109-.404*r*cos(angle)))
        stitch(trim, PALE, .009, .056)
    with at((0, 1.476, .008), rot(x=-8, z=-6)):
        puff(ZERO, (.44, .341, .372), COOKIE, n=28)
        puff((0, .058, .296), (.087, .223, .079), MILK, rot(x=-14), 16)
        puff((0, -.078, .363), (.14, .106, .047), INK, n=16)
        puff((0, -.132, .397), (.071, .043, .026), PINK, n=12)
        for s in (-1, 1):
            puff((s*.322, .191, -.031), (.154, .134, .098), COOKIE, rot(z=-s*23), 16)
            puff((s*.33, .196, .016), (.106, .089, .066), PINK, rot(z=-s*23), 16)
            puff((s*.28, -.065, .218), (.195, .16, .17), MILK, n=20)
            puff((s*.335, -.06, .376), (.062, .034, .018), PINK, rot(y=s*21), n=12)
            puff((s*.037, -.088, .405), (.037, .049, .026), WHITE, n=12, e=.49)
            puff((s*.07, -.01, .359), (.144, .08, .076), MILK, n=16)
            eye((s*.163, .081, .329), .062, rot(y=s*21), wink=s > 0)
            cord([(s*.116, .188, .286), (s*.168, .205, .267), (s*.214, .192, .25)],
                 [.011, .021, .009], WOOD, 7)
            for j in range(2):
                cord([(s*.141, -.022-j*.018, .418), (s*.236, -.014-j*.028, .399),
                      (s*.306, .008-j*.055, .38)], [.005, .005, .0025], WOOD, 5, 3)
        puff((0, .026, .429), (.054, .032, .039), PINK, n=14)
        with at((-.013, .258, -.028), rot(z=13), .285):
            coronet(True)


def gear(p, radius, count=8):
    with at(p, scale=radius):
        outline = []
        for i in range(count):
            for shift, dist in ((-.36, .765), (-.20, .766), (-.175, 1), (.175, 1), (.2, .766)):
                outline.append(plane(-(i+shift)*tau/count, dist).xy)
        plate(outline, .42, GOLD, .11)
        puff(Z*.165, (.386, .386, .16), NAVY, n=12)


def boss():
    # A pocket mechanical Grumblegear. Spring-loaded fists with two glowing buttons.
    turned([(0, .37), (.422, .37), (.51, .43), (.56, .511), (.55, .551),
            (.494, .606), (.289, .631), (0, .631)], NAVY)
    hoop(Y*.476, .547, .041, GOLD, FRONT)
    hoop(Y*.589, .469, .024, RED, FRONT)
    for i in range(10):
        with at(spin=rot(y=i*36)):
            puff((0, .543, .546), .023, PALE, n=8)
    puff((0, .819, -.026), (.494, .362, .413), PLUM, n=24)
    puff((0, .812, .249), (.319, .284, .213), MILK, n=20)
    with at((0, .821, -.431), rot(y=180, z=19)):
        coin(ZERO, .202, .079, BRASS, n=20)
        coin(Z*.099, .062, .161, GOLD, n=16)
        puff(Z*.217, (.115, .104, .077), GOLD, n=16)
        for s in (-1, 1):
            hoop((s*.221, 0, .21), .165, .055, GOLD, n=24)
            puff((s*.423, 0, .21), .047, RED, n=12)
    hoop(Y*1.09, .349, .064, GOLD, FRONT)
    for j in range(2):
        coin((0, .736+j*.173, .465), .065, .062, GOLD, n=16)
        puff((0, .736+j*.173, .5), (.035, .035, .018), BRASS, n=10)
    for s in (-1, 1):
        with at((s*.431, .891, -.054), rot(y=s*77)):
            coin(ZERO, .163, .164, GOLD, n=16)
        base = Vector((s*.443, .90, -.04))
        cuff = Vector((s*.69, .853+.058*s, .206))
        shaft = (cuff-base).normalized()
        u = shaft.cross(Y).normalized()
        v = shaft.cross(u)
        path = [base.lerp(cuff, t)+.077*(u*sin(t*20)+v*cos(t*20)) for t in (i/42 for i in range(43))]
        wire(path, .031, GOLD, 8)
        with at((s*.665, .905+.058*s, .322), rot(x=-28, y=-s*13, z=s*14)):
            coin(Z*(-.146), .193, .169, MILK, n=20)
            for z in (-.197, -.142):
                hoop(Z*z, .192, .014, GOLD, n=20, sides=6)
            puff((0, 0, .069), (.252, .25, .259), RED, n=24, e=.79)
            puff((-.172*s, -.056, .19), (.102, .112, .128), RED, n=14)
            stitch([(.216*sp(sin(a), .79), .215*sp(cos(a), .79), .238)
                    for a in (i*tau/40 for i in range(41))], MILK, .008, .065)
            coin(Z*.325, .163, .079, GOLD, n=24)
            coin(Z*.356, .134, .054, BRASS, n=22)
            puff(Z*.38, (.109, .109, .05), LIGHT, n=16)
            puff((-.039, .041, .424), (.025, .012, .007), PALE, rot(z=33), 10)
    with at((0, 1.407, -.024), rot(z=5)):
        puff(ZERO, (.47, .371, .36), PLUM, n=28, e=.886)
        puff((0, -.185, .284), (.228, .166, .14), MILK, n=18)
        puff((0, -.244, .386), (.129, .073, .049), INK, n=16)
        puff((0, -.268, .427), (.059, .028, .013), PINK, n=12)
        stitch([(0, .371*sp(cos(a), .886), .36*sp(sin(a), .886)) for a in (i*pi/24 for i in range(-12, 12))],
               PALE, .007, .046)
        for s in (-1, 1):
            puff((s*.393, .136, -.032), (.102, .125, .084), PLUM, rot(z=-s*29), n=16)
            puff((s*.412, .16, .009), (.056, .072, .046), LILAC, rot(z=-s*29), n=12)
            puff((s*.319, -.062, .271), (.065, .04, .022), PINK, rot(y=s*36), 12)
            with at((s*.163, .058, .334), rot(y=s*16)):
                coin(ZERO, .124, .062, BRASS, n=24)
                coin(Z*.034, .111, .044, MILK, n=24)
                eye((-s*.013, -.008, .046), .073)
            cord([(.026*s, .164, .361), (.126*s, .209, .313), (.236*s, .239, .221),
                  (.332*s, .216, .173)], [.026, .051, .041, .012], MILK, 10)
            puff((s*.135, -.115, .351), (.177, .133, .088), MILK, n=16)
            cord([(.139*s, -.168, .419), (.145*s, -.233, .435), (.139*s, -.306, .435),
                  (.108*s, -.36, .424)], [.045, .044, .031, .007], WHITE, 9, 4)
            cord([(.024*s, -.054, .45), (.112*s, -.058, .473), (.23*s, -.13, .457),
                  (.348*s, -.169, .395), (.456*s, -.126, .337), (.5*s, -.046, .304)],
                 [.045, .092, .094, .072, .041, .008], PALE, 11)
        puff((0, -.033, .485), (.103, .063, .07), RED, n=16)
        puff((-.031, -.009, .548), (.023, .013, .01), PINK, n=10)
        with at((0, .357, -.014), rot(z=-11)):
            turned([(0, 0), (.249, 0), (.295, .018), (.284, .046), (.198, .054),
                    (.195, .183), (.173, .252), (.124, .279), (0, .291)], TEAL, 28)
            turned([(.19, .044), (.204, .049), (.204, .121), (.189, .125)], RED, 24)
            gear((0, .134, .2), .09)


def crown():
    # A soft, square cushion under the state crown. Knotted tassels hang from all four corners.
    pillow = (.76, .216, .626)
    puff((0, .585, 0), pillow, PLUM, n=32, e=.48)
    with at((0, .585, 0)):
        edge = [(pillow[0]*sp(sin(a), .48), 0, pillow[2]*sp(cos(a), .48)) for a in times(56)]
        wire(edge, .025, GOLD, 7, closed=True)
        inset = [(x*.966, .125, z*.966) for x, _, z in edge]
        stitch(inset+[inset[0]], LILAC, .009, .079)
    for side in (-1, 1):
        for end in (-1, 1):
            with at((.667*side, .587, .548*end), rot(z=17*side)):
                puff(ZERO, .052, GOLD, n=12)
                turned([(0, -.189), (.071, -.189), (.084, -.17), (.045, -.087),
                        (.036, -.052), (0, -.037)], GOLD, 16)
                hoop(Y*(-.073), .04, .012, BRASS, FRONT, n=12, sides=6)
                for a in times(6):
                    wire([radial(a, .078)-Y*.176, radial(a, .04)-Y*.085], [.008, .004], PALE, 5)
    for k in range(4):
        with at(spin=rot(y=90*k)):
            star((0, .578, .632 if k % 2 == 0 else .771), .101, GOLD)
    # Tufted fur trim with odd and even flecks.
    puff((0, .835, 0), (.63, .122, .63), WHITE, n=40, rows=10, e=.81)
    for i, a in enumerate(times(26)):
        p = 2/.81
        distance = .63*((1-(.021/.122)**p)/(abs(sin(a))**p+abs(cos(a))**p))**(1/p)
        with at(radial(a, distance)+Y*(.835+.021*(-1)**i), rot(y=360*i/26)):
            puff(ZERO, (.013, .021+.012*(i % 2), .012), NAVY, n=8)
    with at((0, .933, 0)):
        coronet()


def spread(side):
    # Cloth board, gently splayed page blocks and a gilt frame around the back.
    turn = rot(y=-side*16, z=side*4)
    with at((side*.013, 0, -.019), turn):
        pg = [(-.429, -.568), (.429, -.568), (.429, .568), (-.429, .568)]
        with at((side*.425, 0, -.069)):
            plate(corners(pg, .067), .145, NAVY, .08)
            outer = corners(pg, .07)
            wire([(x*.985, y*.979, -.04) for x, y in outer], .026, GOLD, 8, closed=True)
            wire([(x*.861, y*.905, -.069) for x, y in outer], .01, GOLD, 6, closed=True)
            for i in (-1, 1):
                for j in (-1, 1):
                    gleam((i*.325, j*.47, -.072), .047, PALE)
            with at((0, 0, -.089), rot(y=180)):
                star(ZERO, .238, GOLD, side*17)
                paw(Z*.064, .114, NAVY, rot(z=side*17))
        for i, m in enumerate((MILK, GOLD, MILK, PALE, MILK)):
            with at((side*.414, .002, -.015+i*.028), rot(y=side*i*1.3), (.938, .94, 1)):
                plate(corners(pg, .067), .052, m, .042)
        # The top leaf curves toward the gutter. Inset ribbons run down its edges.
        def leaf(x, y, lift=0.):
            return (x*side, y, .128 + .064*sin(3.76*x) - .081*(x-.385) + lift)
        points = []
        for j in range(2):
            for i in range(13):
                for k in (-1, 1):
                    points.append(leaf(.013+.065*i, k*.513, .028*j-.019))
        faces = []
        for i in range(12):
            u, v = 2*i, 26+2*i
            faces += [(u, u+1, u+3, u+2), (v, v+2, v+3, v+1),
                      (u, u+2, v+2, v), (u+1, v+1, v+3, u+3)]
        faces += [(0, 26, 27, 1), (24, 25, 51, 50)]
        g.add(points, [f if side > 0 else f[::-1] for f in faces], MILK, False)
        for k in (-1, 1):
            wire([leaf(.015+.065*i, k*.51, 0) for i in range(13)], .016, PALE, 7)
        for j, m in enumerate((PINK, TEAL, SKY)):
            if side == 1:
                puff((.869, -.266+j*.271, .005), (.069, .089, .034), m, n=12, e=.59)
        if side < 0:
            with at((-.437, .028, .214), rot(z=9), .94):
                # Hand-cut Mochi sticker, with raised paper ears and a tiny bow.
                coin(ZERO, .302, .066, WHITE, n=28)
                coin(Z*.031, .274, .06, TEAL, n=28)
                for s in (-1, 1):
                    puff((.104*s, .227, .061), (.066, .173, .035), WHITE, rot(z=-s*17), n=16)
                    puff((.104*s, .227, .076), (.059, .163, .036), LILAC, rot(z=-s*17), n=16)
                    puff((.108*s, .24, .106), (.029, .114, .014), PINK, rot(z=-s*17), n=12)
                puff((0, -.014, .092), (.217, .196, .073), LILAC, n=20)
                puff((0, -.063, .155), (.097, .068, .029), MILK, n=12)
                for k in (-1, 1):
                    eye((k*.089, .018, .157), .035)
                    puff((k*.142, -.041, .145), (.032, .014, .01), PINK, n=10)
                    puff((.081+k*.04, .142, .13), (.038, .029, .034), RED, rot(z=k*22), n=12)
                puff((.08, .142, .147), .026, GOLD, n=10)
                puff((0, -.039, .18), (.027, .017, .013), RED, n=12)
                cord([(-.044, -.072, .182), (0, -.093, .184), (.044, -.072, .182)], .007, INK, 6, 3)
            heart((-.434, -.352, .22), .102, RED, rot(z=-14))
            gleam((-.671, -.302, .167), .058, TEAL)
            gleam((-.27, -.315, .202), .055, GOLD)
        else:
            with at((.442, .143, .217), rot(z=-12), .94):
                star(ZERO, .294, WHITE)
                star(Z*.054, .255, MANGO)
                star(Z*.084, .234, GOLD)
                for k in (-1, 1):
                    eye((k*.058, 0, .142), .025, wink=k==1)
                cord([(-.028, -.046, .147), (0, -.064, .152), (.028, -.046, .147)], .006, WOOD, n=6)
            with at((.436, -.27, .218), rot(z=13)):
                coin(ZERO, .172, .052, WHITE, n=22)
                coin(Z*.024, .153, .046, PLUM, n=22)
                paw(Z*.049, .119, PINK)
            gleam((.68, -.124, .164), .085, TEAL)
            gleam((.209, -.17, .212), .058, MANGO)


def stickers():
    # A miniature open collector's album leans back on its own brass reading stand.
    turned([(0, .364), (.423, .37), (.481, .394), (.48, .439), (.434, .465),
            (.333, .478), (.238, .529), (.226, .653), (0, .661)], GOLD)
    hoop(Y*.447, .456, .017, PALE, FRONT)
    with at((0, 1.111, -.157), rot(x=-11)):
        for s in (-1, 1):
            spread(s)
            # Brass ledges cradle both halves and keep the hinge proud of the stand.
            cord([(s*.113, -.548, .104), (s*.471, -.56, .221), (s*.59, -.562, .288),
                  (s*.628, -.533, .356), (s*.636, -.453, .384)], [.043, .041, .04, .038, .034], GOLD, n=9)
            puff((s*.636, -.453, .384), .034, GOLD, n=10)
        puff((0, 0, -.013), (.109, .569, .115), PLUM, n=20, e=.43)
        for j in (-1, 0, 1):
            with at((0, j*.309, .186)):
                cord([(-.122, 0, -.016), (-.104, 0, .088), (0, 0, .145),
                      (.104, 0, .088), (.122, 0, -.016)], .026, GOLD, n=9)
                for i in (-1, 1):
                    coin((i*.12, 0, .034), .037, .024, BRASS, n=12)
                hoop((0, 0, -.012), .14, .016, GOLD, FRONT, n=20)
        with at((-.242, -.482, .283), rot(y=13, z=-5)):
            plate([(0, -.141), (.082, -.21), (.082, .092), (-.082, .092), (-.082, -.21)], .04, RED)
            gleam(Z*.02, .057, PALE)
        # Polished starbursts rise out of the top binding on wire stems.
        for x, y, scale, tilt in ((-.198, .657, .122, 21), (.099, .702, .196, -8), (.36, .62, .082, -24)):
            cord([(x*.72, .403, .038), (x*.83, .562, .059), (x, y, .135)], [.014, .014, .008], GOLD, 6, 4)
            gleam((x, y, .136), scale, GOLD, tilt)


def adventure():
    # Brass explorer's compass with a gimbal, hanging loop and five enamel waypoints.
    puff((0, .41, 0), (.439, .079, .302), GOLD, n=24)
    for s in (-1, 1):
        cord([(s*.302, .43, 0), (s*.543, .568, 0), (s*.729, .809, 0),
              (s*.772, 1.1, 0), (s*.761, 1.241, 0)], [.063, .051, .047, .045, .034], GOLD, 10)
        coin((s*.729, 1.163, 0), .083, .237, BRASS, rot(z=-90*s), n=18)
        puff((s*.839, 1.163, 0), .075, GOLD, n=16)
    with at((0, 1.137, 0), rot(x=-9)):
        coin(ZERO, .677, .256, GOLD, n=52)
        hoop(Z*(-.041), .681, .022, BRASS, n=52)
        hoop(Z*.028, .677, .021, PALE, n=52)
        coin(Z*.091, .599, .125, BRASS, n=48)
        coin(Z*.145, .528, .076, NAVY, n=48)
        hoop(Z*.191, .521, .025, GOLD, n=48)
        hoop(Z*.142, .61, .017, PALE, n=48)
        stitch([plane(tau*i/90, .567)+Z*.155 for i in range(91)], GOLD, .009, .073)
        for i, shade in enumerate((RED, TEAL, PLUM, MANGO, BLUE)):
            with at(plane(i*tau/5, .603)+Z*.157):
                jewel(ZERO, .079, shade)
        # Compass rose and raised tick marks on a deep velvet face.
        for i in range(32):
            with at(spin=rot(z=360*i/32)):
                long = i % 4 == 0
                if long:
                    with at((0, .237, .19)):
                        length = .2 if i % 8 == 0 else .127
                        plate([(0, length), (-.067, -.064), (0, -.182), (.067, -.064)],
                              .041, PALE if i % 8 == 0 else TEAL, .39)
                puff((0, .469, .184), (.014 if long else .01, .023, .011), GOLD, n=8)
        hoop(Z*.207, .172, .014, GOLD, n=28)
        for s in (-1, 1):
            with at((0, 0, .251), rot(z=-29+(180 if s == 1 else 0))):
                with at((0, .139, 0)):
                    plate([(0, .338), (-.111, -.139), (0, -.176), (.111, -.139)],
                          .069, MILK if s == -1 else TEAL, .19)
                    with at((0, -.009, .028), scale=.915):
                        plate([(0, .313), (-.106, -.139), (0, -.172), (.106, -.139)],
                              .068, RED if s == -1 else MINT, .51)
        coin(Z*.296, .105, .101, GOLD, n=22)
        puff(Z*.353, (.069, .069, .045), NAVY)
        gleam(Z*.399, .045, PALE)
        coin(Y*.66, .084, .139, BRASS, I, 16)
        hoop(Y*.777, .115, .032, GOLD, n=32)
        with at(Z*(-.135), rot(y=180)):
            coin(ZERO, .519, .066, TEAL, n=44)
            hoop(Z*.041, .501, .019, PALE)
            hoop(Z*.039, .374, .013, PALE, n=32)
            star(Z*.055, .347, GOLD, -9)
            paw(Z*.149, .156, NAVY, rot(z=-9))
            for a in times(10):
                puff(plane(a, .439)+Z*.032, .029, GOLD, n=8)


def peak(p, radius, height, stone, phase, lean, trail=False):
    # Folded felt ridges and a scalloped snow line slipped over the upper cone.
    with at(p, scale=(radius, height, radius)):
        def ridge(a, y, extra):
            fold = 1+.12*cos(6*a+phase) + .044*sin(3*a+phase)
            width = (.055+.954*(1-y)**.86 + extra)*fold
            return (width*sin(a) + lean*y, y, width*cos(a))

        around = list(times(36))
        body = [[ridge(a, y, 0) for a in around] for y in (.0, .08, .45, .685, .915)]
        surface([[(0, 0, 0)]] + body + [[(lean, .99, 0)]], stone)
        rows = []
        for y, drop, extra in ((.694, .115, -.023), (.65, .112, .021), (.669, .111, .054),
                               (.753, .04, .051), (.919, 0, .034), (.983, 0, .021)):
            rows.append([ridge(a, y-drop*abs(cos(3*a+phase))**4, extra) for a in around])
        surface(rows + [[(lean, 1., 0)]], WHITE)
        if trail:
            # Follow the folds on the back with brass waymarkers.
            for j in range(7):
                a = pi+.28*sin(1.07*j)
                pos = Vector(ridge(a, .162+.061*j, 0))
                with at(pos, scale=(1/radius, 1/height, 1/radius)):
                    if j == 0:
                        star(ZERO, .106, GOLD, 12, spin=rot(x=-24, y=180))
                    else:
                        puff(ZERO, .025, PALE, n=10)


def fir(p, size, lean):
    with at(p, rot(z=lean), size):
        coin(Y*.136, .089, .286, WOOD, I, n=10)
        for r, y, m in ((.359, .218, TEAL), (.288, .447, TEAL), (.225, .686, MINT)):
            turned([(0, y-.02), (r*.91, y-.02), (r, y), (r*.89, y+.076),
                    (.05, y+.322), (0, y+.341)], m, 14)
        puff(Y*1.014, .078, WHITE, n=10)


def pennant():
    # A rolled edge on both sides of a little windswept swallowtail.
    with at((-.174, 1.753, -.131)):
        coin((0, -.099, 0), .027, .686, GOLD, I, n=14)
        puff((0, .252, 0), .065, GOLD, n=14)

        def silk(t, v, offset=0.):
            x = .004+.788*t-.137*t**5*(1-abs(v))
            y = .036*sin(6*t)-.026*t+.183*v*(1-.124*t)
            z = .078*sin(6.9*t)+.029*v*t+offset
            return (x, y, z)
        profile = [(-1, 0), (-.944, -.019), (-.34, -.024), (0, -.024), (.34, -.024),
                   (.944, -.019), (1, 0), (.944, .019), (.34, .024), (0, .024),
                   (-.34, .024), (-.944, .019)]
        cloth = [[silk(i/22, v, o) for v, o in profile] for i in range(23)]
        surface(cloth, RED)
        # Cap the fork with a folded gold border instead of bridging the two tips.
        wire([silk(1, v/6) for v in range(-6, 7)], .023, GOLD, 7)
        for k in (-1, 1):
            wire([silk(t/22, k) for t in range(23)], .013, GOLD, 6)
            stitch([silk(t/22, k*.813, .02) for t in range(23)], PALE, .006, .059)
            with at(silk(.407, 0, k*.028), rot(y=33 if k > 0 else 213, z=-13)):
                paw(ZERO, .126, MILK)
            hoop((0, k*.166, 0), .034, .011, PALE, FRONT, 14, 6)


def summit():
    # A miniature alpine victory scene. Layering the peaks lets the pennant
    # silhouette against the sky while the star catches the light up front.
    puff((0, .427, 0), (.776, .096, .498), SKY, n=28)
    peak((-.1, .445, -.15), .526, 1.118, BLUE, .38, -.14, trail=True)
    peak((-.471, .445, .003), .376, .727, PLUM, .78, -.205)
    peak((.382, .439, -.108), .451, .916, SKY, .3, .159)
    pennant()
    for x, y, z, size in ((-.57, .509, .211, .184), (-.699, .536, .207, .158),
                          (-.326, .487, .309, .184), (.009, .517, .317, .224),
                          (.314, .486, .302, .177), (.531, .525, .215, .176), (.698, .53, .107, .129),
                          (-.428, .488, -.394, .18), (.077, .509, -.462, .162), (.484, .486, -.34, .14)):
        puff((x, y, z), (size, size*.774, size*.87), WHITE, n=14)
    fir((-.572, .525, .264), .373, 8)
    fir((.553, .514, .286), .461, -5)
    fir((.713, .525, .169), .261, -10)
    fir((-.471, .491, -.422), .351, 10)
    # A smiling puff star, echoing the stars in the sticker book.
    with at((-.041, .962, .371), rot(x=-9, z=9)):
        puff(Z*(-.101), (.145, .129, .203), BRASS, n=14)
        star(ZERO, .417, GOLD)
        star(Z*.057, .359, SUN)
        for s in (-1, 1):
            eye((s*.087, .009, .146), .038)
            puff((s*.133, -.049, .14), (.032, .021, .012), MANGO, rot(y=s*14), n=10)
        cord([(-.054, -.048, .15), (0, -.077, .159), (.054, -.048, .15)], .011, WOOD, 7)


# Local, CPU-only studio. This collection is created after the sculptures and is
# never included in a game export.
def studio(objects):
    if "select" in ARGS:
        names = ARGS["select"].split(",")
        assert set(names) <= {obj.name for obj in objects}, names
        for obj in objects:
            obj.hide_render = obj.name not in names
        objects = [obj for obj in objects if not obj.hide_render]
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.render.threads_mode = 'FIXED'
    scene.render.threads = 2
    scene.cycles.samples = int(ARGS.get("samples", 6))
    scene.cycles.use_denoising = True
    scene.cycles.max_bounces = 2
    scene.cycles.use_adaptive_sampling = False
    scene.view_settings.view_transform = 'AgX'
    scene.view_settings.look = 'AgX - Medium High Contrast'
    scene.world = bpy.data.worlds.new("Soft studio")
    if scene.world.node_tree is None:
        scene.world.use_nodes = True
    world = scene.world.node_tree
    output = world.nodes["World Output"]
    ambient = world.nodes["Background"]
    ambient.inputs["Color"].default_value = (.49, .55, .70, 1)
    ambient.inputs["Strength"].default_value = .84
    paper = world.nodes.new("ShaderNodeBackground")
    paper.inputs["Color"].default_value = colour("1d305d")
    mix = world.nodes.new("ShaderNodeMixShader")
    world.links.new(world.nodes.new("ShaderNodeLightPath").outputs["Is Camera Ray"], mix.inputs[0])
    world.links.new(ambient.outputs[0], mix.inputs[1])
    world.links.new(paper.outputs[0], mix.inputs[2])
    world.links.new(mix.outputs[0], output.inputs["Surface"])

    def lamp(position, energy, size, tint):
        light = bpy.data.lights.new('box', type='AREA')
        light.energy, light.size, light.color = energy, size, tint
        source = bpy.data.objects.new('box', light)
        scene.collection.objects.link(source)
        source.location = position
        source.rotation_euler = (-source.location).to_track_quat('-Z', 'Y').to_euler()

    lamp((-7, -10, 8), 2400, 7., (1, .90, .77))
    lamp((8, -8, 3), 1180, 5., (.66, .80, 1.))
    lamp((3, 5, 9), 3000, 4.5, (1., .84, .58))
    camera = bpy.data.cameras.new("Proof")
    view = bpy.data.objects.new("Proof", camera)
    scene.collection.objects.link(view)
    scene.camera = view
    view.location = (0, -18, float(ARGS.get("rise", 3.8)))
    view.rotation_euler = (-view.location).to_track_quat('-Z', 'Y').to_euler()
    turn = radians(float(ARGS.get("angle", -12)))
    cols = min(int(ARGS.get("cols", 4)), len(objects))
    rows = (len(objects)+cols-1)//cols
    step = 2.38
    up = view.rotation_euler.to_matrix() @ Y
    for i, obj in enumerate(objects):
        row, col = divmod(i, cols)
        center = up*step*((rows-1)/2-row) + X*step*(col-(cols-1)/2)
        obj.location = center - Z
        obj.rotation_mode = 'XYZ'
        obj.rotation_euler.z = turn
    camera.type = "ORTHO"
    camera.ortho_scale = step * max(cols, rows)
    tile = int(ARGS.get("px", 432))
    scene.render.resolution_x, scene.render.resolution_y = tile*cols, tile*rows
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = 'PNG'
    scene.render.filepath = str(Path(ARGS["proof"]).resolve())
    bpy.ops.render.render(write_still=True)


def build(sculptors):
    global g
    if ARGS.get("source") == "glb":
        assert "proof" in ARGS, "source=glb requires a proof path"
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.ops.import_scene.gltf(filepath=str(OUT))
        assert len(bpy.context.scene.objects) == len(sculptors)
        objects = [bpy.data.objects[sculpt.__name__] for sculpt in sculptors]
        for obj in objects:
            assert obj.type == 'MESH' and obj.data.name == obj.name
            assert obj.matrix_world == Matrix.Identity(4)
            assert abs(min(v.co.z for v in obj.data.vertices)) < .00001
        studio(objects)
        return
    objects = []
    for sculpt in sculptors:
        if "proof" in ARGS and "select" in ARGS and sculpt.__name__ not in ARGS["select"].split(","):
            continue
        g = Sculpture()
        plinth()
        sculpt()
        objects.append(g.build(sculpt.__name__))
    if "proof" in ARGS:
        studio(objects)
    else:
        OUT.parent.mkdir(parents=True, exist_ok=True)
        bpy.ops.export_scene.gltf(filepath=str(OUT), export_format='GLB', export_yup=True,
                                  export_materials='EXPORT', export_animations=False,
                                  export_cameras=False, export_lights=False, export_texcoords=False,
                                  export_tangents=False, export_apply=False, export_extras=False)


SCULPTORS = (first, rivalry, double, flight, menace, ball, king, boss, crown, stickers, adventure, summit)

if __name__ == "__main__":
    build(SCULPTORS)
