"""Wind-up workers. The Owl pecks twice. The Ram twangs. The Boar accelerates."""

import numpy as np
from make_castle import shape, thump
from make_sounds import band, low, pink, rng, room, t, tone
from travel_mix import Scene, fade, glide, keys, pluck, stack, swish, tile


def ping(hz, s=0.117):
    span = t(s)
    gate = np.minimum(1.0, np.minimum(span, s - span) / 0.013)
    return (tone(hz, s) + 0.25 * tone(2.006 * hz, s) + 0.12 * tone(3 * hz, s)) * gate


def factory(write, raw):
    mill = Scene(0.9 + 48 * 60.0 / 128.0)
    mill.bed(0.011, lambda s: band(pink(s), 76, 686))
    mill.place(0.0, -0.35, 0.127, tile(low(raw("mechanism", 0.654), 2211), 24.0))
    mill.place(0.0, 0.67, 0.159, tile(low(raw("rail", 0.829), 1621), 24.0))
    mill.place(0.0, -0.137, 0.117, tile(raw("timber", 1.606, 0.226, 2.397), 24.0, 0.14))
    for i in range(52):
        # Tick over at the same pace as the baritone sax.
        when = i * 60 / 128.0
        tap = stack(
            (0.0, 0.578, raw("stamp", 0.686 + 0.112 * (i % 3))),
            (0.014, 0.74, thump(94.0 + 7 * (i % 2), 0.039)),
        )
        mill.place(when, 0.45 if i % 2 == 0 else -0.47, 0.106, tap)
        if i % 4 == 1:
            mill.place(when + 0.235, -0.29, 0.075, swish(0.332, 1625))
    for i in range(7):
        mill.place(i * 3.448 + 0.274, rng.uniform(-1.0, 1.0), 0.1, raw("crank", 0.66))
    write.ambience("works", mill.print(-29.6))

    write(
        "factory_go",
        stack(
            (0, 0.72, raw("crank", 1.434, 0.087, 0.497)),
            (0.057, 0.89, ping(334, 0.126)),
            (0.241, 0.87, ping(503, 0.24)),
            (0.223, 0.461, raw("claw", 1.319, 0.0, 0.48)),
        ),
        0.148,
    )
    write(
        "stamp_warn",
        stack(
            (0, 0.61, raw("crank", 1.13, 0.089, 0.538)),
            (0.028, 0.76, ping(538, 0.089)),
            (0.173, 0.76, ping(538, 0.089)),
        ),
        0.136,
    )
    write(
        "owl_echo",
        stack(
            (0, 0.58, raw("crank", 1.919, 0.066, 0.55)),
            (0.004, 0.842, glide(853, 584, 0.149, 0.284, 1.7)),
            (0.131, 0.78, glide(1156, 816, 0.146, 0.212, 1.77)),
        ),
        0.139,
    )
    for i in range(2):
        base = stack(
            (0, 0.95, raw("press", 0.78 + 0.101 * i, 0, 0.641)),
            (0.006, 1.0, thump(73 + i * 8, 0.088)),
            (0.013, 0.48, thump(173, 0.069)),
            (0.076, 0.42, raw("hiss", 1.28, 0.0, 0.453, 0.037, 0.287)),
            (0.114, 0.43, raw("stamp", 0.935)),
        )
        write(f"stamp_down_{i + 1}", room(base, 0.27, 0.22), 0.167, 47)
    # The wool starts moving across the floor on the same tick as the stamp.
    wobble = 135 * np.sin(2 * np.pi * 8.3 * t(0.823)) * np.exp(-2.93 * t(0.823))
    twang = tone(283.0 + wobble, 0.823) * shape(0.823, 0.018, 0.263)
    write(
        "ram_rope",
        stack(
            (0, 0.694, raw("spring", 0.689, 0, 0.604)),
            (0.056, 0.76, twang),
            (0.166, 0.471, swish(0.531, 1196, 0.389)),
        ),
        0.14,
    )
    wind_up = fade(low(raw("power", 0.739, 0.137, 1.473)[::-1].copy(), 1381), 0.067, 0.593)
    write(
        "boar_rush",
        stack(
            (0, 1.0, wind_up),
            (0.033, 0.677, glide(104, 327, 1.192, 0.61, 0.74)),
            (0.097, 0.64, raw("mechanism", 1.34, 0.016, 1.371, 0.113, 0.267)),
        ),
        0.143,
    )
    write(
        "rope_skip",
        stack((0, 0.72, swish(0.194, 1640)), (0.018, 0.637, glide(683, 961, 0.157, 0.147))),
        0.103,
    )
    write(
        "rope_trip",
        stack(
            (0, 0.741, raw("velvet", 1.292, 0.83, 1.37)),
            (0.024, 0.664, glide(423, 137, 0.233)),
            (0.064, 1.0, thump(98, 0.074)),
        ),
        0.172,
    )
    write(
        "stamp_hit",
        stack(
            (0, 0.686, raw("hatch", 0.872, 0.357, 0.818)),
            (0.03, 0.62, raw("jaws", 1.831)),
            (0.026, 0.762, glide(659, 171, 0.372, 0.55, 0.387)),
            (0.013, 0.822, thump(113, 0.108)),
        ),
        0.172,
    )
    write(
        "switch_hit",
        stack(
            (0, 0.876, raw("tickets", 0.673, 0.114, 0.379)),
            (0.004, 0.852, thump(143, 0.052)),
            (0.059, 0.64, keys([80, 87], 0.075, 0.12, True)),
        ),
        0.184,
    )
    write(
        "motor_stop",
        stack(
            (0, 0.692, raw("press", 1.479, 0.0, 0.295)),
            (0.057, 0.542, low(raw("power", 1.638, 0, 1.67, 0.053, 0.129), 2905)),
            (0.153, 0.487, glide(482, 136, 0.845)),
            (0.941, 0.73, raw("link", 1.15, 0.12, 0.44)),
            (0.969, 0.68, thump(94, 0.078)),
        ),
        0.165,
    )
    write(
        "crate_star",
        stack(
            (0, 0.917, raw("split", 0.774, 0.0, 0.423)),
            (0.037, 0.61, raw("cookie", 0.838, 0.0, 0.361)),
            (0.085, 0.68, keys([76, 80, 83, 88], 0.064, 0.137)),
        ),
        0.169,
    )
    # The claw whistles once at lock and answers with a ratchet only if it caught something.
    write(
        "claw_lock",
        stack(
            (0, 0.617, raw("claw", 0.98, 0.0, 0.484)),
            (0.079, 0.691, glide(726, 1049, 0.186, 0.153)),
            (0.291, 0.687, ping(1049, 0.108)),
        ),
        0.148,
    )
    write(
        "claw_miss", stack((0, 0.783, raw("claw", 1.27, 0.54, 1.26)), (0.016, 0.47, pluck(329, 0.066))), 0.119
    )
    write(
        "claw_catch",
        stack(
            (0, 0.793, raw("claw", 0.821, 0.541, 1.27)),
            (0.079, 0.649, raw("crank", 1.39, 0.042, 0.746)),
            (0.161, 0.475, glide(179, 573, 0.348, 0.234)),
        ),
        0.161,
    )
    write(
        "claw_free",
        stack(
            (0, 0.654, raw("stitch", 0.873, 0.0, 0.462)),
            (0.057, 0.721, keys([71, 76, 83], 0.082, 0.152)),
            (0.101, 0.47, raw("spring", 1.22, 0.0, 0.443)),
        ),
        0.159,
    )
    write(
        "claw_drop",
        stack((0, 0.814, raw("claw", 1.047, 0.98, 1.27)), (0.081, 0.68, glide(702, 207, 0.417, 0.21))),
        0.145,
    )
    write(
        "shaft_fall",
        room(
            stack(
                (0, 0.74, swish(0.574, 1224)),
                (0.032, 0.59, glide(453, 96, 0.771)),
                (0.477, 0.568, raw("rail_drop", 1.817, 0, 1.3)),
            ),
            0.494,
            0.373,
        ),
        0.152,
    )
