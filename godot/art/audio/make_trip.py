"""Build Tumble Tails' Adventure effects and stereo room tones.
python art/audio/make_trip.py <takes> [chapter ...] [--ffmpeg path] [--out folder]
Names and event timing live in front/sound and adventure/. NumPy, SciPy
and FFmpeg. Input files are local dry effects, never a service request.
"""

from argparse import ArgumentParser
from pathlib import Path

import numpy as np
from make_castle import thump
from make_sounds import band, bubble, low, pink, rng, room
from travel_mix import Library, Printing, Scene, chink, glide, keys, note, pluck, stack, swish


def common(write, raw):
    # Two plush heads peep back up. Dual notes resolve to one fifth.
    write(
        "buddy_up",
        stack(
            (0, 0.46, raw("velvet", 1.15, 0.825, 1.43)),
            (0.008, 0.8, glide(366, 740, 0.175)),
            (0.069, 0.65, glide(418, 880, 0.194)),
            (0.21, 0.83, keys([78, 85], 0.063, 0.126)),
        ),
        0.179,
    )
    write(
        "chapter_clear",
        stack(
            (0, 0.66, keys([65, 69, 72, 77], 0.079, 0.185, True)),
            (0.155, 0.38, keys([77, 81, 84], 0.084, 0.264)),
            (0.31, 0.43, raw("doorbell", 1.142)),
        ),
        0.188,
    )
    write(
        "chapter_lost",
        stack(
            (0, 0.86, pluck(294)),
            (0.14, 0.93, pluck(246)),
            (0.292, 1, glide(237, 165, 0.386, 0.59)),
            (0.605, 0.69, thump(84, 0.078)),
        ),
        0.157,
    )

    # At the table everything is close, even the five little wicks.
    write(
        "ui_prepare",
        stack(
            (0, 0.73, raw("breath", 1.39, 0, 0.739, 0.042, 0.112)),
            (0.033, 0.27, glide(238, 408, 0.387, 0.064)),
        ),
        0.119,
    )
    write(
        "ui_blow",
        stack(
            (0, 0.78, band(raw("blow", 1.197, 0, 0.79), 153, 7300)), (0.071, 0.23, swish(0.365, 1200, 0.55))
        ),
        0.139,
    )
    write(
        "ui_surprise",
        stack(
            (0, 0.88, raw("spring", 0.95)),
            (0.007, 0.72, thump(136, 0.077)),
            (0.089, 0.26, glide(427, 867, 0.197)),
            (0.205, 0.34, raw("doorbell", 1.51)),
        ),
        0.178,
    )
    write(
        "ui_wick",
        stack(
            (0, 0.33, raw("stamp", 1.62, 0, 0.146)),
            (0.01, 0.81, chink(note(79), 0.11)),
            (0.018, 0.17, bubble(1250, 0.068)),
        ),
        0.132,
    )
    write(
        "ui_shutter",
        stack(
            (0, 1.0, raw("shutter", 0.811, 0.231, 0.523)),
            (0.018, 0.34, thump(164, 0.016)),
            (0.139, 0.23, thump(131, 0.017)),
            (0.202, 0.56, raw("tickets", 0.95, 0.118, 0.286)),
            (0.241, 0.21, raw("crank", 1.65, 0.258, 0.593)),
        ),
        0.166,
    )
    write("ui_paper", stack((0, 1.0, raw("letter", 1.26)), (0.073, 0.19, thump(179, 0.065))), 0.111)
    write(
        "ui_stamp",
        stack(
            (0, 1.0, raw("stamp", 0.91)),
            (0.006, 0.91, thump(123, 0.046)),
            (0.055, 0.72, raw("tickets", 1.22, 0.119, 0.28)),
            (0.058, 0.57, chink(note(77), 0.086, True)),
        ),
        0.159,
    )


def bakery(write, raw):
    # Little café, heard a floor above street level. Trays, the awning
    # and occasional crockery leave the middle of the mix for the band.
    shop = Scene(26.0)
    shop.bed(0.016, lambda s: band(pink(s), 86, 1125))
    for when, side, speed in [
        (1.09, 0.7, 0.93),
        (8.49, -0.9, 1.18),
        (17.29, -0.56, 0.87),
        (23.16, 0.82, 1.092),
    ]:
        shop.place(when, side, 0.098, room(low(raw("china", speed), 3561), 0.641, 0.597))
    for at in [0.25, 13.112, 23.18]:
        shop.place(at, 0.28, 0.073, raw("velvet", 0.496))
    shop.place(4.234, -0.57, 0.065, room(raw("doorbell", 0.873), 0.76, 0.49))
    shop.place(16.47, 0.81, 0.093, room(raw("hatch", 1.05), 0.55, 0.25))
    shop.place(11.244, 0.37, 0.076, raw("oven", 0.931))
    shop.place(11.58, 0.35, 0.023, low(raw("hiss", 0.73, 0, 1.43, 0.17, 0.53), 2603))
    shop.place(6.17, 0.2, 0.051, low(raw("rig", 0.62), 650))
    shop.place(20.04, -0.55, 0.046, low(raw("rig", 0.81), 698))
    write.ambience("bistro", shop.print(-30.6))

    write(
        "bakery_go",
        stack((0, 0.47, raw("doorbell", 0.92)), (0.04, 0.87, keys([53, 60, 65], 0.087, 0.133, True))),
        0.165,
    )
    write(
        "service_bell",
        stack(
            (0, 0.42, raw("stamp", 1.261)),
            (0.011, 0.76, raw("bakery_bell", 0.878)),
            (0.014, 0.88, chink(note(84), 0.308)),
            (0.022, 0.46, chink(note(72), 0.138, True)),
        ),
        0.19,
    )
    write(
        "bake_theft",
        stack(
            (0, 0.38, raw("doorbell", 1.07)),
            (0, 0.62, raw("velvet", 0.897, 0.79, 1.36)),
            (0.019, 1, keys([65, 69, 72], 0.068, 0.155, True)),
            (0.134, 0.53, glide(542, 888, 0.228)),
        ),
        0.167,
    )
    write(
        "bakery_reset",
        stack((0, 0.48, raw("bakery_bell", 0.66)), (0, 1.0, keys([84, 81, 77, 72, 69], 0.063, 0.142, True))),
        0.166,
    )
    write(
        "cake_returned",
        stack(
            (0, 1.0, swish(0.213, 1824)),
            (0.093, 0.89, glide(955, 222, 0.235, 0.5)),
            (0.286, 1.0, thump(111, 0.062)),
            (0.33, 0.77, raw("china", 0.85, 0.42, 0.98)),
        ),
        0.165,
    )
    write(
        "cake_in",
        stack(
            (0, 0.96, raw("hatch", 1.0, 0.348)),
            (0.007, 0.74, thump(92, 0.091)),
            (0.147, 0.48, low(raw("hoot", 1.14), 4360)),
        ),
        0.158,
    )
    write(
        "heart_biscuit",
        stack((0, 1.0, raw("cookie", 0.942)), (0.036, 0.69, keys([81, 84], 0.084, 0.174))),
        0.164,
    )

    # The lever opens, the oven hisses, then a roll bumps along the tiles.
    write(
        "bake_incoming",
        stack(
            (0, 0.93, raw("oven", 1.03, 0.167, 0.686)),
            (0.013, 0.68, thump(117, 0.069)),
            (0.043, 0.72, raw("hiss", 1.14, 0.076, 1.095, 0.048, 0.43)),
            (0.136, 0.51, chink(452, 0.132, True)),
            (0.268, 0.59, chink(609, 0.127, True)),
        ),
        0.153,
    )
    rolling = [(0, 0.79, swish(0.751, 1210)), (0, 0.55, thump(108, 0.093))]
    for i in range(8):
        at = 0.024 + i * 0.126
        loud = 0.91 * 0.872**i
        rolling += [
            (at, loud, thump(75 + 7 * (i % 2), 0.036)),
            (at + 0.01, 0.43 * loud, raw("cookie", 0.539 + 0.05 * i, 0, 0.106)),
        ]
    write("bake_roll", stack(*rolling), 0.167)


def main():
    parser = ArgumentParser()
    parser.add_argument("folder", type=Path)
    parser.add_argument("chapter", nargs="*")
    parser.add_argument("--out", type=Path, default=Path(__file__).resolve().parents[2] / "audio")
    parser.add_argument("--ffmpeg", default="ffmpeg")
    args = parser.parse_args()
    write = Printing(args.out, args.ffmpeg)
    raw = Library(args.folder, args.ffmpeg)
    from trip_bay import bay
    from trip_bobbin import throne
    from trip_factory import factory
    from trip_rail import express

    chapters = [common, bakery, express, bay, factory, throne]
    for k, build in enumerate(chapters):
        if args.chapter and build.__name__ not in args.chapter:
            continue
        rng.bit_generator.state = np.random.default_rng(801 + k).bit_generator.state
        build(write, raw)
    write.finish()


if __name__ == "__main__":
    main()
