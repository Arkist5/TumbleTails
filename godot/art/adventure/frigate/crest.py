"""The ship's mark in normalized coordinates, shared by the helm, hat and canvas."""
from dock import *  # noqa: F403


def cushion():
    return curve([(-.704, -.473), (-.593, -.218), (-.349, .002), (-.207, .109), (.0, .133),
                  (.212, .111), (.369, -.017), (.588, -.237), (.71, -.479), (.683, -.693),
                  (.497, -.836), (.284, -.833), (.0, -.754), (-.277, -.827),
                  (-.492, -.835), (-.664, -.713)], 2, loop=True)


TOES = [(-.763, .184, .209, .3, .563), (-.296, .553, .236, .34, .218),
        (.29, .569, .228, .332, -.216), (.757, .19, .207, .296, -.57)]


def paw(pos, radius, paint=LIGHT, kind=GILT):
    with at(pos, scale=radius):
        tablet(ZERO, cushion(), .178, paint, kind, .117)
        for x, y, rx, ry, tilt in TOES:
            egg((x, y, .0), (rx, ry, .147), paint, kind, 9, 5, turn(roll=tilt))
