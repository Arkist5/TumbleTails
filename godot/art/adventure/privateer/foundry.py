"""Deck fittings and enemy frigate. Metres, +Y up, +Z seaward at each station."""
from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "frigate"))
from dock import *  # noqa: F403,E402
from islander import BAY  # noqa: E402

AXLE = np.array([.0, 1.126, .113])
MUZZLE = np.array([.0, .0, 1.322])  # relative to the pitch pivot
HAND = np.array([.0, .537, -.366])
ROD = np.array([.0, .838, .036])
NOZZLE = np.array([.0, .158, -.46])
RANGE = .22
LIFT = .14
PIVOTS = {"cannon_barrel": AXLE, "pump_wheel": HAND, "pump_plunger": ROD}

# The moving warning lamp has neutral vertex tints. Red and aquamarine both
# survive a material change without losing the slight falloff towards the cage.
WOOD = "Privateer • enamel"
METAL = "Privateer • gilding"
POWDER = "Privateer • powder light"
BEACON = "Privateer • pump beacon"
VILLAIN = "Privateer • ebony"
EMBER = "Privateer • watch fires"
BLOOD = "Privateer • storm canvas"
LUMEN = {POWDER: ("ff7822", 1.88), BEACON: ("0afbd6", 1.334), EMBER: ("ff5321", 1.95)}
SURFACES = {
    WOOD: (.428, .027), METAL: (.319, .521), VILLAIN: (.463, .168),
    POWDER: (.267, .018), BEACON: (.272, .014), EMBER: (.313, .04), BLOOD: (.837, .0),
}
RAVEN, RIBBON, VELVET = "231a36", "df2c3e", "6d1832"
TIDE, AQUA, LAGOON = "0e9eaa", "36e3cf", "0c4e61"
PALE, RUSSET, CLAY = "ffcf65", "9e4630", "c47837"
LIGHTHOUSE, STRAW, WRAP = "fff9da", "ffeb92", "e8ab70"


def disk(p, radius, depth, tint, metal=True, n=12, axis=FRONT):
    """Three bevel levels on an exposed circular cap."""
    cap(p, radius, depth, tint, METAL if metal else WOOD, n, axis, .019)


def stud(p, radius=.026, tint=LIGHT, n=7):
    rim(p, radius, tint, METAL, n)


def needle(p, r, w, tint=GOLD, finish=METAL):
    face(p, points(4, r, w), tint, finish)


def seat(a, b, radius, paint=GOLD, finish=METAL, n=8):
    rod(a, b, radius, paint, finish, n)
