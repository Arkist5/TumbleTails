"""The Islander. Waves, rigging and a different call for a fin and a fuse."""

import numpy as np
from make_castle import bell, shape, thump
from make_sounds import band, bubble, crackle, grains, low, noise, norm, pink, rng, room, t, tone
from travel_mix import Scene, chink, fade, glide, keys, pluck, stack, swish


def wash(s):
    x = t(s)
    swell = np.sin(2 * np.pi * (0.195 * x + rng.uniform())) + 0.36 * np.sin(
        2 * np.pi * (0.31 * x + rng.uniform())
    )
    shore = norm(band(pink(s), 73, 576)) * (0.72 + 0.364 * swell)
    breakwater = norm(band(pink(s), 398, 3216)) * (0.29 + 0.199 * swell)
    return shore + breakwater


def horn(f, duration=0.474):
    x = t(duration)
    swell = (1 - np.exp(-x * 22)) * np.cos(np.pi * 0.5 * x / duration)
    pitch = f * (1.0 + 0.012 * np.sin(x * 33) - 0.115 * np.exp(-x * 28))
    reed = sum(tone(pitch * i, duration) / i**0.9 for i in range(1, 8))
    return reed * swell + 0.29 * band(noise(duration), 410, 2250) * shape(duration, 0.005, 0.123)


def bay(write, raw):
    ocean = Scene(31.0)
    ocean.bed(0.026, wash)
    for at, side, speed in [
        (1.44, 0.7, 1.214),
        (10.74, -0.7, 0.895),
        (18.019, 0.35, 1.376),
        (26.47, -0.21, 0.783),
    ]:
        ocean.place(at, side, 0.129, low(raw("timber", speed, 0.201), 1533))
        ocean.place(at + 0.81, side, 0.096, raw("rig", speed * 0.892))
    for at, side in [(4.97, 0.68), (16.41, -0.88), (24.75, 0.472)]:
        ocean.place(at, side, 0.084, swish(2.419, 1351))
        ocean.place(at + 0.723, -side, 0.034, raw("crank", 0.47, 0.33, 0.724))
    ocean.place(3.04, -0.47, 0.064, room(raw("seagull", 0.759, 0.404, 1.29), 1.13, 0.62))
    ocean.place(22.472, 0.7, 0.052, room(raw("seagull", 0.861, 1.392), 1.23, 0.73))
    write.ambience("rigging", ocean.print(-29.1))

    write(
        "bay_go",
        room(
            stack((0, 0.82, bell(586)), (0.26, 1.0, bell(586)), (0.031, 0.52, raw("stamp", 0.796))),
            0.56,
            0.157,
        ),
        0.166,
    )
    write(
        "all_hands",
        room(
            stack(
                (0, 1.0, horn(293)),
                (0.197, 0.66, horn(219, 0.63)),
                (0.288, 0.74, horn(438, 0.65)),
                (0.022, 0.32, swish(0.54, 1112)),
            ),
            0.86,
            0.3,
        ),
        0.154,
    )
    write(
        "hull_low",
        stack(
            (0, 0.77, raw("timber", 1.39, 0.961, 1.931)),
            (0.052, 1.0, horn(236, 0.378)),
            (0.337, 0.77, horn(173, 0.449)),
            (0.049, 0.413, bell(577)),
        ),
        0.179,
    )
    write(
        "shark_fin",
        stack(
            (0, 0.94, pluck(167, 0.139)),
            (0.056, 0.62, swish(0.412, 2302)),
            (0.123, 0.91, glide(192, 368, 0.381, 0.44, 0.943)),
            (0.31, 0.62, raw("bubble", 1.27, 0.0, 0.37)),
        ),
        0.153,
    )
    s = 0.976
    flame = fade(norm(grains(s, 139, crackle)) + 0.21 * band(noise(s), 1700, 6578), 0.011, 0.392)
    write(
        "light_fuse",
        stack(
            (0, 0.91, raw("planks", 0.834, 0.115, 0.429)),
            (0.042, 0.671, flame),
            (0.051, 0.462, glide(472, 1371, 0.42, 0.2)),
            (0.084, 0.428, glide(526, 1478, 0.436, 0.1)),
        ),
        0.155,
    )
    # A separate splash at takeoff means you can time a guard on sound.
    write(
        "shark_leap",
        stack(
            (0, 0.967, raw("launch", 1.34, 0, 0.941)),
            (0.019, 0.83, thump(104, 0.089)),
            (0.196, 0.44, glide(211, 523, 0.384, 0.39)),
        ),
        0.161,
    )
    write(
        "chomp",
        stack(
            (0, 0.78, raw("jaws", 0.634)),
            (0.078, 0.78, thump(76, 0.125)),
            (0.073, 1.0, raw("split", 0.98, 0, 0.442)),
            (0.102, 1.0, raw("cookie", 0.472, 0, 0.38)),
            (0.068, 0.84, raw("stamp", 0.54)),
            (0.088, 0.46, chink(278, 0.047, True)),
            (0.16, 0.15, raw("bubble", 0.867, 0, 0.336)),
        ),
        0.182,
    )
    write(
        "shark_away",
        stack(
            (0, 0.71, raw("jaws", 1.13)),
            (0.011, 0.661, glide(625, 164, 0.442)),
            (0.106, 0.72, keys([62, 69, 74], 0.091, 0.129)),
            (0.49, 0.71, raw("launch", 0.964, 0.118, 1.13)),
        ),
        0.182,
    )
    write(
        "deck_hit",
        stack(
            (0, 0.81, raw("planks", 0.631, 0.127, 0.43)),
            (0.009, 0.92, thump(88, 0.088)),
            (0.023, 0.68, raw("split", 0.94)),
            (0.095, 0.62, raw("timber", 1.934, 0.917, 1.83)),
        ),
        0.177,
    )
    write(
        "deck_gun",
        room(
            stack(
                (0, 1.0, raw("gun", 1.26)),
                (0, 0.98, thump(81, 0.148)),
                (0.006, 0.71, raw("press", 0.598, 0.0, 0.289)),
                (0.015, 0.61, band(noise(0.731), 121, 2476) * shape(0.731, 0.001, 0.096)),
                (0.062, 0.51, raw("rail_drop", 1.746, 0.0, 1.95)),
                (0.093, 0.21, raw("hiss", 0.78, 0, 0.396, 0.001, 0.322)),
            ),
            0.763,
            0.358,
        ),
        0.213,
        43,
    )
    write(
        "gun_smoke",
        stack(
            (0, 0.61, raw("planks", 1.47, 0.122, 0.336)),
            (0.037, 0.6, raw("hiss", 0.93, 0, 0.438, 0, 0.286)),
            (0.0, 0.82, thump(183, 0.045)),
        ),
        0.146,
    )
    write(
        "powder_save",
        stack(
            (0, 0.72, raw("press", 1.39)),
            (0.018, 0.79, chink(783, 0.143)),
            (0.024, 0.334, glide(501, 1604, 0.256)),
            (0.121, 0.697, chink(1174, 0.146)),
        ),
        0.167,
    )
    write(
        "big_splash",
        stack(
            (0, 0.81, raw("launch", 1.177, 0, 1.296)),
            (0.243, 0.706, raw("bubble", 0.82)),
            (0.012, 0.59, thump(107, 0.116)),
        ),
        0.165,
    )

    # Repairs ratchet by thirds. A wider chord is the last stroke.
    write(
        "pump_stroke",
        stack(
            (0, 0.643, raw("crank", 1.127, 0.388, 0.56)),
            (0.01, 0.721, thump(202, 0.027)),
            (0.041, 0.534, bubble(424, 0.113)),
        ),
        0.136,
    )
    write(
        "seal_done",
        stack(
            (0, 0.91, raw("link", 0.89, 0.115, 0.389)),
            (0.013, 0.811, thump(128, 0.071)),
            (0.057, 0.86, keys([66, 69, 74], 0.077, 0.151, True)),
            (0.06, 0.39, raw("jaws", 1.16)),
        ),
        0.182,
    )
    for k in range(2):
        write(
            "bilge_bubble_" + str(1 + k),
            stack(
                (0, 0.84, raw("bubble", 1.14 - 0.25 * k, 0.421 * k, 0.541 + 0.48 * k)),
                (0.016, 0.344, swish(0.48, 1766)),
            ),
            0.136,
        )
    write(
        "hull_lost",
        stack(
            (0, 0.907, raw("timber", 0.86, 0.762)),
            (0.199, 0.793, raw("split", 0.77)),
            (0.428, 0.51, swish(1.34, 1446)),
            (0.61, 0.769, raw("bubble", 0.721)),
            (0.532, 0.382, glide(368, 95, 0.99, 0.51)),
        ),
        0.177,
    )
    write(
        "pirate_out",
        stack((0, 0.641, glide(651, 133, 0.257, 0.27)), (0.158, 0.748, raw("launch", 1.61, 0.107, 0.663))),
        0.156,
    )
