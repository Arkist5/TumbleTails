"""An emergency stop with a low, spring-loaded stem and four banks of lamps."""
from jig import *  # noqa: F403


def socket(a, lens=False):
    centre = radial(a) * .681 + .289 * Y
    with at(centre, turn(yaw=a, pitch=-.503)):
        if lens:
            lathe(ZERO, [(.084, .022), (.084, .04), (.076, .055), (.055, .069), (.0, .077)],
                  ["aaaaaa", "dddddd", "f6f6f6", "ffffff", "ffffff"], BULB, 20, FRONT)
        else:
            lathe(ZERO, [(.119, -.026), (.118, .018), (.107, .038), (.09, .038),
                         (.086, .026), (.0, .026)], [UMBER, BRONZE, GILT, GOLD, IRON, BLACK],
                  METAL, 20, FRONT)


def gauge(light=0):
    # Angle grows to the right when looking in from any of the four sides.
    for cardinal in angles(4):
        for j in (1, 2, 3):
            if not light or j == light:
                socket(cardinal + (j - 2) * .367, bool(light))


def collar():
    # Solid foot with a bore for the travel of the polished cap stem.
    lathe(ZERO, [(.0, .0), (.687, .0), (.766, .022), (.782, .069),
                 (.778, .127), (.763, .161), (.719, .202), (.611, .38),
                 (.57, .41), (.518, .428), (.481, .466), (.368, .466),
                 (.351, .418), (.351, .057), (.0, .057)],
          [BLACK, IRON, STEEL, INK, IRON, INK, PETROL, TEAL, PETROL,
           INK, PETROL, INK, IRON, BLACK, BLACK], LACQUER, 48)
    lathe(ZERO, [(.775, .043), (.792, .065), (.793, .087), (.764, .109)],
          [COPPER, GOLD, GILT, BRONZE], METAL, 48)
    lathe(ZERO, [(.769, .076), (.796, .096), (.8, .124), (.788, .147), (.755, .159)],
          ["a0a0a0", "e6e6e6", "ffffff", "e9e9e9", "cccccc"], HALO, 48)
    lathe(ZERO, [(.766, .125), (.786, .155), (.772, .177), (.711, .21)],
          [COPPER, GOLD, GILT, BRONZE], METAL, 48)
    lathe(ZERO, [(.595, .367), (.597, .389), (.569, .422), (.512, .449),
                 (.503, .481), (.452, .501), (.397, .492), (.363, .457)],
          [UMBER, BRONZE, GOLD, BRONZE, GOLD, GILT, GOLD, COPPER], METAL, 48)
    # Four rounded enamel lugs, their slots aligned with the bearing centre.
    for a in angles(4, pi / 4):
        with at(radial(a) * .675 + Y * .29, turn(a, pitch=-.492)):
            tablet(ZERO, rounded(.269, .239, .063, 2), .083, BRONZE, METAL, .122)
            tablet(Z * .037, rounded(.217, .208, .055, 2), .058, AZURE, LACQUER, .106)
            screw(Z * .067, .069, tilt=.69)
    gauge()


def power_mark():
    """The raised ivory power mark follows the cap, including its gentle crown."""
    def top(p):
        q = p.copy()
        q[:, 1] += 1.05 - .128 * (q[:, 0] ** 2 + q[:, 2] ** 2)
        return q

    with relief(top):
        a = np.linspace(.684, tau - .684, 42)
        r = .295
        p = np.column_stack([np.sin(a) * r, np.full_like(a, -.013), -np.cos(a) * r])
        pipe(p, .052, CREAM, METAL, 8, narrow=.25, anchor=Y, end=False)
        for point in (p[0], p[-1]):
            egg(point, [.052, .013, .052], CREAM, METAL, 12, 6)
        # One straight pressable key stroke, rounded at both ends.
        stem = np.array([[.0, -.013, z] for z in (.0, -.12, -.23, -.35)])
        pipe(stem, .056, CREAM, METAL, 8, narrow=.013 / .056, anchor=Y, end=False)
        for point in (stem[0], stem[-1]):
            egg(point, [.056, .013, .056], CREAM, METAL, 12, 6)


def button():
    lathe(ZERO, [(.0, .292), (.285, .292), (.318, .334), (.318, .592),
                 (.323, .655), (.432, .687), (.469, .701)],
          [UMBER, COPPER, BRONZE, GILT, BRONZE, GOLD, UMBER], METAL, 40)
    for y in (.541, .605):
        lathe(ZERO, [(.31, y - .028), (.33, y - .019), (.33, y + .014), (.31, y + .023)],
              [UMBER, COPPER, GOLD, BRONZE], METAL, 40)
    lathe(ZERO, [(.0, .673), (.482, .673), (.555, .692), (.613, .726),
                 (.651, .761), (.665, .811), (.661, .865), (.639, .916),
                 (.59, .964), (.518, .998), (.431, 1.014), (.344, 1.023),
                 (.244, 1.031), (.133, 1.036), (.0, 1.038)],
          ["949494", "888888", "999999", "aeaeae", "d2d2d2", "eaeaea",
           "fbfbfb", "ffffff", "ffffff", "ffffff", "ffffff", "ffffff",
           "ffffff", "ffffff", "ffffff"], CAP, 64)
    lathe(ZERO, [(.537, .683), (.606, .705), (.645, .739), (.638, .762)],
          [COPPER, GOLD, GILT, BRONZE], METAL, 64)
    power_mark()


def draw(key):
    if key == "shutdown":
        collar()
    elif key == "shutdown_cap":
        button()
    else:
        gauge(int(key[-1]))
