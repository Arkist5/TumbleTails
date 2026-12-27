"""King Bobbin's music box. The heart answers the four notes of his overture."""

import numpy as np
from make_castle import bell, shape, thump
from make_sounds import band, bubble, low, pink, room, t, tone
from travel_mix import Scene, chink, glide, keys, note, pluck, stack, swish, tile


def coil(base, life, size=1.0):
    s = life
    x = t(s)
    turn = np.sin(2 * np.pi * (9.14 * x + 2.5 * x**2))
    bounce = np.exp(-x * 5.9) * turn
    pitch = base * (1.0 + 0.75 * size * bounce)
    bow = tone(pitch, s) + 0.347 * tone(pitch * 2.314, s) + 0.117 * tone(pitch * 4.71, s)
    return bow * shape(s, 0.003, s * 0.245)


def velvet(raw, duration, speed):
    body = swish(duration, 1350)
    texture = raw("velvet", speed, 0.819, 1.38)
    return stack((0, 0.76, body), (0.01, 0.67, texture))


def lead(f, s=0.61):
    x = t(s)
    oscillate = f * (1.0 + 0.038 * np.sin(x * 54.0))
    return (tone(oscillate, s) + 0.38 * tone(oscillate * 1.5, s)) * shape(s, 0.037, 0.233)


def throne(write, raw):
    # The winding mechanism underneath a very big wooden floor.
    box = Scene(0.9 + 36 * 120.0 / 168.0)
    box.bed(0.012, lambda s: band(pink(s), 54, 451))
    box.place(0.0, -0.29, 0.038, tile(low(raw("mechanism", 0.471), 1121), 27.0, 0.321))
    for beat in range(38):
        at = beat * 120.0 / 168.0
        tick = raw(
            "ticktock", 0.86 if beat % 2 else 0.93, 0.932 if beat % 2 else 1.905, 1.211 if beat % 2 else 2.222
        )
        hit = stack((0, 0.34, pluck(137 if beat % 2 else 162, 0.038)), (0.019, 0.78, low(tick, 3012)))
        box.place(at, 0.39 if beat % 2 else -0.39, 0.086, room(hit, 0.58, 0.16))
    for at in (4.286, 12.857, 21.429):
        box.place(at, 0.69, 0.075, room(raw("crank", 0.681, 0.217, 0.849), 0.69, 0.36))
        box.place(at + 0.227, 0.135, 0.08, low(raw("timber", 0.719, 0.116, 1.85), 811))
    write.ambience("pendulum", box.print(-31.1))

    # Winds up on the first beat of play and waves to the audience.
    write(
        "king_greet",
        stack(
            (0, 0.92, raw("crank", 1.21, 0.027, 0.974)),
            (0.063, 0.64, coil(139, 0.58)),
            (0.173, 0.57, keys([57, 64, 69], 0.079, 0.18, True)),
            (0.51, 0.48, raw("spring", 1.18)),
        ),
        0.152,
    )
    write(
        "spring_ready",
        stack(
            (0, 0.943, raw("crank", 1.64, 0.092, 1.064)),
            (0.009, 0.664, coil(283, 0.413, 0.68)),
            (0.178, 0.625, glide(181, 384, 0.476, 0.39, 1.84)),
        ),
        0.149,
    )
    write(
        "spring_twist",
        stack(
            (0, 0.874, raw("crank", 1.14, 0.098, 1.05)),
            (0.027, 0.641, glide(517, 247, 0.218, 0.38)),
            (0.216, 0.67, glide(501, 224, 0.241, 0.371)),
            (0.452, 0.715, coil(208, 0.461, 0.77)),
        ),
        0.162,
    )
    for i in range(2):
        hit = stack(
            (0, 1.0, thump(69 + i * 9, 0.131)),
            (0.005, 0.617, raw("hatch", 0.729 + 0.094 * i, 0.367, 0.812)),
            (0.009, 0.66, raw("stamp", 0.641)),
            (0.013, 0.57, raw("velvet", 1.1, 0.832, 1.307)),
            (0.043, 0.39, raw("spring", 0.612 + 0.069 * i, 0, 0.39)),
            (0.037, 0.36, coil(145 + 32 * i, 0.58)),
        )
        write(f"king_slam_{i + 1}", room(hit, 0.354, 0.12), 0.192, 43)
    write(
        "king_sweep",
        stack(
            (0, 0.91, raw("spring", 0.739, 0, 0.677)),
            (0.022, 0.786, swish(0.694, 896)),
            (0.09, 0.59, velvet(raw, 0.579, 1.194)),
            (0.102, 0.71, glide(373, 149, 0.65, 0.42)),
        ),
        0.175,
    )
    write(
        "royal_block",
        stack(
            (0, 0.973, thump(121, 0.07)),
            (0.004, 0.751, raw("velvet", 1.52, 0.83, 1.363)),
            (0.038, 0.584, coil(249, 0.351)),
        ),
        0.159,
    )
    write(
        "royal_skip",
        stack((0, 0.68, swish(0.179, 1732)), (0.01, 0.66, keys([81, 88], 0.064, 0.087, True))),
        0.106,
    )

    # A sharp breath belongs to the whole move. Each visible wave has
    # its own short, rolling purr with room for a parry in between.
    write(
        "king_inhale",
        stack(
            (0, 1.0, raw("breath", 0.911, 0, 0.83, 0.071, 0.048)),
            (0.12, 0.484, glide(97, 212, 0.641, 0.427, 1.47)),
            (0.237, 0.591, velvet(raw, 0.47, 1.47)),
        ),
        0.144,
    )
    for i in range(2):
        growl = low(raw("roar", 1.41 + 0.128 * i, 0.381, 1.319, 0.021, 0.246), 2672)
        purr = raw("lion", 1.46 + 0.167 * i, 0.013, 1.084, 0.014, 0.237)
        write(
            f"royal_roar_{i + 1}",
            room(
                stack(
                    (0, 0.95, purr),
                    (0.029, 0.54, growl),
                    (0.017, 0.47, lead(167 + 17 * i)),
                    (0.072, 0.64, swish(0.522, 1383)),
                    (0.004, 0.69, thump(71, 0.081)),
                ),
                0.384,
                0.266,
            ),
            0.177,
        )
    write(
        "overbalance",
        stack(
            (0, 0.827, raw("timber", 1.482, 0.915, 2.093)),
            (0.194, 0.446, raw("crank", 1.089, 0.068, 0.94)),
            (0.139, 0.58, glide(216, 518, 0.353, 0.42)),
            (0.453, 0.63, glide(526, 174, 0.514, 0.41, 2.159)),
        ),
        0.156,
    )
    write(
        "royal_bow",
        room(
            stack(
                (0, 1.0, thump(59, 0.174)),
                (0.001, 0.91, raw("stamp", 0.675)),
                (0.003, 0.614, raw("rail_drop", 1.489, 0.0, 0.79)),
                (0.013, 0.597, raw("split", 0.694, 0, 0.374)),
                (0.021, 0.534, raw("hatch", 0.713, 0.366, 0.692)),
                (0.049, 0.39, raw("spring", 0.619, 0.0, 0.73)),
            ),
            0.532,
            0.245,
        ),
        0.2,
        43,
    )
    write(
        "king_rise",
        stack(
            (0, 0.92, raw("crank", 0.998, 0.067, 0.762)),
            (0.032, 0.739, glide(127, 319, 0.543, 0.26)),
            (0.188, 0.526, swish(0.413, 1315)),
            (0.323, 0.775, coil(184, 0.54, 0.87)),
        ),
        0.153,
    )

    # A-C-E-F in the music box, A-C-E behind the open jewel.
    write(
        "heart_opens",
        stack(
            (0, 0.76, keys([81, 84, 88], 0.094, 0.161)),
            (0.125, 0.386, raw("doorbell", 0.934, 0.0, 0.584)),
            (0.001, 0.431, swish(0.42, 2190)),
        ),
        0.172,
    )
    for i, n in enumerate((81, 84)):
        write(
            f"heart_strike_{i + 1}",
            stack(
                (0, 0.711, thump(146, 0.055)),
                (0.022, 0.651, raw("stitch", 1.454, 0, 0.353)),
                (0.005, 0.83, raw("stamp", 1.12)),
                (0.014, 0.81, chink(note(n), 0.166)),
            ),
            0.17,
        )
    write(
        "heart_together",
        stack(
            (0, 0.771, thump(106, 0.079)),
            (0.002, 0.715, raw("crank", 1.812, 0.119, 0.751)),
            (0.033, 0.82, keys([81, 84, 88, 93], 0.04, 0.142)),
            (0.011, 0.575, raw("stitch", 1.27)),
        ),
        0.185,
    )
    write(
        "heart_break",
        stack(
            (0, 0.889, raw("stitch", 0.716)),
            (0.016, 0.931, raw("planks", 0.783, 0.142, 0.51)),
            (0.039, 0.82, thump(82, 0.095)),
            (0.126, 0.572, keys([88, 84, 81, 76], 0.073, 0.204)),
        ),
        0.178,
    )
    write(
        "royal_fury",
        room(
            stack(
                (0, 0.947, raw("lion", 0.976, 0.09, 1.463, 0.065, 0.272)),
                (0.132, 0.71, lead(110.0, 1.02)),
                (0.173, 0.54, lead(165.0, 0.71)),
                (0.076, 0.69, swish(0.96, 1167)),
                (0.521, 0.71, raw("crank", 0.894)),
            ),
            0.71,
            0.326,
        ),
        0.164,
    )
    write(
        "royal_tear",
        room(
            stack(
                (0, 0.81, raw("stitch", 0.449)),
                (0.066, 0.92, raw("split", 0.744, 0, 1.0)),
                (0.089, 1.0, thump(72, 0.141)),
                (0.21, 0.62, raw("rail_drop", 1.276)),
            ),
            0.61,
            0.167,
        ),
        0.184,
    )
    for i in range(2):
        write(
            f"drawer_fall_{i + 1}",
            stack(
                (0, 0.854, raw("split", 1.13 - 0.123 * i, 0, 0.239)),
                (0.001, 0.92, thump(114 - 19 * i, 0.078)),
                (0.089, 0.47, raw("link", 1.216, 0.674, 1.107)),
                (0.026, 0.514, swish(0.382, 1186)),
                (0.014, 0.161, glide(406 - i * 51, 101, 0.422, 0.24)),
            ),
            0.15,
        )
    write(
        "star_shower",
        stack(
            (0, 0.69, keys([76, 81, 84, 88, 89], 0.066, 0.144)),
            (0.047, 0.58, swish(0.329, 2870)),
            (0.071, 0.45, raw("doorbell", 1.56)),
        ),
        0.161,
    )
    write(
        "royal_wish",
        stack((0, 0.894, glide(1389, 538, 0.286, 0.137, 1.876)), (0.007, 0.436, swish(0.37, 2254))),
        0.114,
    )
    write(
        "wish_caught",
        stack(
            (0, 0.89, chink(note(93), 0.114)),
            (0.038, 0.62, glide(471, 1379, 0.237, 0.18)),
            (0.037, 0.51, raw("stamp", 1.26)),
        ),
        0.158,
    )
    write(
        "wish_returned",
        stack(
            (0, 0.923, thump(123, 0.061)),
            (0.018, 0.531, keys([84, 88, 93], 0.051, 0.16)),
            (0.014, 0.64, raw("stitch", 1.81, 0.0, 0.313)),
        ),
        0.167,
    )
    write(
        "wish_fall",
        stack(
            (0, 0.84, thump(114, 0.079)),
            (0.004, 0.77, raw("stamp", 1.23)),
            (0.009, 0.394, raw("china", 1.167, 0.418, 0.815)),
            (0.016, 0.46, coil(271, 0.347, 0.578)),
        ),
        0.156,
    )
    write(
        "candle_out",
        stack((0, 0.86, raw("blow", 1.356)), (0.046, 0.68, keys([76, 72, 69], 0.098, 0.138, True))),
        0.151,
    )
    write(
        "candle_lit",
        stack(
            (0, 0.754, bubble(633, 0.09)),
            (0.043, 0.847, keys([81, 84, 88, 93], 0.071, 0.186)),
            (0.041, 0.356, raw("doorbell", 1.25, 0, 0.813)),
        ),
        0.159,
    )

    # From a wall of plush to a palmful. The final bell lands with his crown.
    write(
        "king_unravels",
        stack(
            (0, 0.935, raw("stitch", 0.68, 0.001, 0.436)),
            (0.091, 0.613, keys([57, 60, 64, 69], 0.073, 0.283, True)),
            (0.073, 0.76, swish(0.528, 1834)),
        ),
        0.159,
    )
    wind = [
        (0, 0.793, raw("power", 1.475, 0, 1.733, 0.038, 0.129)),
        (0.047, 0.932, raw("crank", 1.04)),
        (0.169, 0.45, swish(0.729, 1196)),
    ]
    for i in range(7):
        wind.append((0.034 + i * 0.151, 0.81 * 0.947**i, coil(107 + 57 * i, 0.282, 0.43)))
    write("royal_spin", stack(*wind), 0.156)
    write(
        "bobbin_small",
        stack(
            (0, 0.971, raw("jaws", 1.239)),
            (0.013, 0.647, raw("spring", 1.52)),
            (0.039, 0.634, raw("roar", 3.312, 0.337, 1.274, 0.011, 0.147)),
        ),
        0.159,
    )
    write(
        "crown_drops",
        room(
            stack(
                (0, 0.78, bell(1047)),
                (0.034, 0.789, raw("stamp", 1.14)),
                (0.128, 0.427, bell(1568)),
                (0.187, 0.474, raw("doorbell", 1.5)),
            ),
            0.573,
            0.223,
        ),
        0.17,
    )
