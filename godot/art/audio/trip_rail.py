"""Midnight Express. Two wheelsets, slotted semaphore, steam and air brakes."""

from make_castle import bell, thump
from make_sounds import band, low, pink, rng, room
from travel_mix import Scene, chink, glide, keys, pluck, stack, swish, tile


def express(write, raw):
    # One bar of the gallop is two joints of rail. A second set of
    # wheels follows the first one a few feet down the track.
    beat = 60 / 152
    period = 2 * beat
    rail = Scene(period * 29 + 0.9)
    rail.bed(0.027, lambda s: band(pink(s), 67, 612))
    rail.bed(0.009, lambda s: band(pink(s), 331, 2430))
    clack = raw("freight", 1.13, 0.32, 3.66, 0.073, 0.207)
    rail.place(0.0, 0.08, 0.15, tile(low(clack, 1280), 24.0, 0.349))
    engine = low(raw("rail", 0.614), 746)
    rail.place(0.0, -0.38, 0.132, tile(engine, 24.0, 0.69))
    for i in range(31):
        at = period * i
        for delay, right, strength in [
            (0.0, 0.23, 1.0),
            (0.117, 0.22, 0.86),
            (0.379, -0.39, 0.53),
            (0.503, -0.42, 0.69),
        ]:
            hit = stack(
                (0, 0.72, thump(rng.uniform(71, 104), 0.042)),
                (0.001, 0.33, raw("link", rng.uniform(0.474, 0.578), 0.138, 0.207)),
                (0.008, 0.31, chink(rng.uniform(250, 313), 0.052, True)),
            )
            rail.place(at + delay, right, 0.18 * strength, low(hit, 2600))
        rail.place(at + 0.059, -0.43, 0.051, swish(0.522, 912))
    for i in (6, 12, 20):
        rail.place(i, 0.791, 0.086, raw("hiss", 0.71, 0.26, 1.43, 0.152, 0.77))
    write.ambience("rails", rail.print(-29.8))

    whistle = raw("whistle", 0.78, 0.0, 1.318, 0.049, 0.212)
    write(
        "express_go",
        room(
            stack(
                (0, 1.0, low(whistle, 2700)),
                (0.026, 0.63, raw("whistle", 0.583, 0.0, 1.02, 0.049, 0.281)),
                (0.013, 0.49, raw("hiss", 0.746, 0, 0.861, 0.061, 0.373)),
            ),
            0.84,
            0.22,
        ),
        0.143,
    )
    write(
        "air_brakes",
        stack(
            (0, 0.78, raw("hiss", 0.977, 0.0, 1.494, 0.001, 0.453)),
            (0.018, 0.23, glide(856, 388, 1.02, 0.33)),
            (0.035, 0.29, glide(892, 405, 1.025, 0.12)),
            (0.903, 0.63, raw("link", 0.673, 0.122, 0.512)),
            (1.01, 0.71, thump(73, 0.12)),
        ),
        0.124,
    )
    write(
        "loose_car",
        stack(
            (0, 0.52, raw("link", 0.86, 0.097, 1.201)),
            (0.038, 0.74, thump(64, 0.148)),
            (0.126, 0.58, raw("timber", 1.8, 0.927, 2.127)),
            (0.241, 0.64, bell(416)),
            (0.547, 0.73, bell(416)),
        ),
        0.168,
    )
    write(
        "car_detached",
        stack(
            (0, 1.0, raw("link", 0.645, 0.123, 0.442)),
            (0, 0.91, thump(71, 0.069)),
            (0.068, 0.71, raw("split", 0.863)),
            (0.091, 0.6, swish(0.8, 1381)),
            (0.188, 0.37, glide(610, 144, 0.824)),
            (0.848, 0.87, raw("rail_drop", 1.082, 0.0, 1.475)),
        ),
        0.169,
    )
    write(
        "last_train",
        stack(
            (0, 0.47, raw("hatch", 1.25, 0.346, 0.689)), (0.019, 0.78, keys([76, 83, 88], 0.072, 0.153, True))
        ),
        0.154,
    )
    write(
        "ticket_punched",
        stack(
            (0, 0.91, raw("tickets", 0.825, 0.107, 0.367)),
            (0.023, 0.54, raw("letter", 2.45, 0, 0.269)),
            (0.102, 0.49, chink(998, 0.089)),
            (0.171, 0.48, chink(1499, 0.147)),
        ),
        0.157,
    )
    write(
        "return_ticket",
        stack(
            (0, 0.85, raw("tickets", 0.764, 0.105)),
            (0.054, 0.72, glide(779, 426, 0.14)),
            (0.193, 0.67, glide(425, 1001, 0.227, 0.31)),
            (0.327, 0.33, raw("whistle", 1.323, 0, 0.421, 0.03, 0.057)),
        ),
        0.147,
    )
    write(
        "guard_out",
        stack(
            (0, 0.65, swish(0.295, 2190)),
            (0.024, 0.77, glide(617, 131, 0.444, 0.227, 0.681)),
            (0.447, 0.36, pluck(138, 0.063)),
        ),
        0.13,
    )
    # The second signal comes only .31 s before the arm moves.
    write(
        "signal_ding",
        stack((0, 0.42, raw("link", 1.057, 0.135, 0.247)), (0, 1.0, bell(892)), (0.008, 0.32, bell(1335))),
        0.164,
    )
    write(
        "signal_sweep",
        stack(
            (0, 0.86, raw("link", 0.767, 0.718, 0.988)),
            (0.021, 0.51, thump(129, 0.051)),
            (0.024, 0.78, swish(0.696, 1550)),
            (0.11, 0.31, glide(456, 219, 0.551, 0.152)),
        ),
        0.161,
    )
    write(
        "signal_parry",
        stack(
            (0, 0.67, raw("press", 1.36)),
            (0.01, 0.77, bell(1322)),
            (0.061, 0.79, glide(386, 913, 0.277, 0.26)),
        ),
        0.177,
    )
    write(
        "engine_ready",
        stack(
            (0, 0.45, raw("crank", 1.619, 0.089, 0.893)),
            (0.016, 0.88, keys([64, 68, 71, 76], 0.084, 0.142)),
            (0.136, 0.36, low(raw("whistle", 0.954, 0.0, 0.477, 0.064, 0.189), 2450)),
        ),
        0.169,
    )
    write(
        "engine_bell",
        room(
            stack(
                (0, 0.71, raw("stamp", 0.71)),
                (0.007, 0.86, bell(554)),
                (0.068, 0.53, bell(829)),
                (0.217, 1.0, bell(1108)),
            ),
            0.73,
            0.17,
        ),
        0.181,
    )
