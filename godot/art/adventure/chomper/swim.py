"""Pose and stroke samples for the offline turntable. They do not produce game animations."""
from dataclasses import dataclass

import numpy as np

from loom import SIDES, X, Y, ZERO, turn, unit


@dataclass
class Stroke:
    pitch: float = 0.
    bank: float = 0.
    rise: float = 0.
    bend: float = 0.
    flick: float = 0.
    flap: float = 0.
    sweep: float = 0.
    jaw: float = 0.
    tongue: float = 0.
    look_x: float = 0.
    look_y: float = 0.
    blink: float = 0.
    brow: float = 0.
    wink: bool = False


# Local X looks down and positive tail yaw swings the tip to the shark's right.
POSES = {
    "idle": Stroke(),
    "blink": Stroke(blink=1.),
    "grin": Stroke(jaw=6, tongue=-3, look_x=-12, look_y=-6, blink=.08, brow=-7),
    "wink": Stroke(jaw=9, look_x=-13, look_y=8, wink=True, brow=-10, bank=6, flap=19),
    "patrol": Stroke(rise=-.955, bend=.239, flick=-22, sweep=15, look_x=-14, bank=4),
    "swim": Stroke(bend=.285, flick=-26, sweep=15, flap=9, jaw=2, look_x=-15, look_y=-12, bank=-6),
    "turn": Stroke(bend=-.285, flick=26, sweep=12, flap=-13, jaw=4, look_x=-14, look_y=14, bank=12),
    "pop": Stroke(pitch=-32, rise=.223, bank=7, bend=.21, flick=-19, jaw=15, tongue=-6,
                  flap=25, sweep=-8, look_x=-3, look_y=-4, brow=-9),
    "gape": Stroke(jaw=42, tongue=-12, look_x=-11, blink=.1, brow=10, flap=-8, sweep=16),
    "lunge": Stroke(pitch=-15, rise=.98, bank=-9, bend=.302, flick=-28, jaw=40, tongue=-14,
                    look_x=-6, look_y=8, blink=.29, brow=16, flap=-16, sweep=24),
    "snap": Stroke(pitch=8, rise=.857, bank=-4, bend=-.17, flick=24, jaw=-2, tongue=4, blink=1.,
                   brow=9, sweep=21, flap=14),
}


def stage(shark, pose):
    move = {"body": Y*pose.rise, "tail": X*pose.bend}
    rotation = {
        "body": turn(x=pose.pitch, z=pose.bank),
        "tail": turn(y=pose.flick),
        "dorsal": turn(y=pose.flick*.13, z=.39*pose.bank),
        "jaw": turn(x=pose.jaw),
        "tongue": turn(x=pose.tongue),
    }
    for side, tag in SIDES:
        blink = 1. if pose.wink and side > 0 else pose.blink
        rotation["lid_"+tag] = turn(x=42*blink)
        rotation["lower_"+tag] = turn(x=-76*blink)
        rotation["eye_"+tag] = turn(x=pose.look_x, y=pose.look_y)
        rotation["brow_"+tag] = turn(z=side*pose.brow)
        rotation["fin_"+tag] = turn(y=pose.sweep*side, z=pose.flap*side-pose.bank*.4)
    transforms = {}
    for name, node in shark.nodes.items():
        origin, basis = transforms.get(node.parent, (ZERO, np.eye(3)))
        p = origin+basis@(node.at+move.get(name, ZERO))
        transforms[name] = p, basis@turn(y=node.yaw)@rotation[name]
    return transforms


def posed(shark, pose):
    transforms = stage(shark, pose)
    for name, node in shark.nodes.items():
        p, n, color, uv, uv2, f = node.arrays()
        base, basis = transforms[name]
        if name == "body":
            p[:, 0] += color[:, 3]*pose.bend
            # Inverse transpose for the linearized sway along the tail.
            t = np.clip((-.422-p[:, 2])/1.091, .0, 1.)
            n[:, 2] += n[:, 0]*pose.bend*6.*t*(1.-t)/1.091
        yield name, p@basis.T+base, unit(n@basis.T), color, uv, uv2, f


def proof_model(shark, action):
    yield from posed(shark, POSES[action or "idle"])


def waterline(shark, action):
    """Proof-only sea at Y=0 to check the mouth clearance during a breach."""
    from cut import wash
    from loom import angles
    for name, p, n, dye, uv, uv2, faces in proof_model(shark, action):
        # Keep the finite test pool from exposing submerged fins below its near edge.
        above = p[faces, 1].max(1) > -.06
        if above.any():
            yield name, p, n, dye, uv, uv2, faces[above]
    a = angles(64)
    r = np.linspace(.001, 2.71, 36)[:, None]
    h = .013*np.sin(18.*r+np.sin(3.*a))
    p = np.stack((r*np.cos(a), h, r*np.sin(a)), -1)
    faces = []
    for i in range(1, len(r)):
        for j in range(len(a)):
            t = (i-1)*len(a)
            u = t+len(a)
            v = (j+1)%len(a)
            faces += [(t+j, t+v, u+j), (t+v, u+v, u+j)]
    # Bright curved swells are kept quiet under the head.
    crest = .4+(.5+.5*np.sin(18.*r+np.sin(3.*a)))**4
    dye = wash("0877a8", "36dfd2", crest*.49).reshape(-1, 3)
    p = p.reshape(-1, 3)
    n = np.broadcast_to(Y, p.shape)
    color = np.column_stack((dye, np.zeros(len(p))))
    yield "Water", p, n, color, np.zeros((len(p), 2)), np.ones((len(p), 2)), np.asarray(faces)


def report(shark, action):
    pose = POSES[action]
    transforms = stage(shark, pose)
    for name, p, n, _, uv, _, _ in posed(shark, pose):
        pts = p+n*uv[:, :1]*.6
        print(f"{name:14} pivot {transforms[name][0].round(3)}, "
              f"bounds {pts.min(0).round(3)} to {pts.max(0).round(3)}")
