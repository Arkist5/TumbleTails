"""The claw machine: prizes, arcade hum and the announcer's six calls.

Run python art/audio/claw.py <take folder> from godot/. Takes are local
ElevenLabs recordings as raw 16-bit PCM, prepared the way trip_globe.py
does it. No network, no credits.
"""
import json
from pathlib import Path
import sys

import numpy as np

from trip_globe import AUDIO, bed, call, effect, save

# name in the game: take, playback speed, longest seconds, level
PRINTS = {
    "prize_knock_1": ("knock", 1., .5, .13), "prize_knock_2": ("knock", .88, .55, .13),
    "prize_bounce_1": ("bounce", 1., .5, .12), "prize_bounce_2": ("bounce", .9, .55, .12),
    "claw_light": ("light", 1., .9, .07), "claw_ready": ("ready", 1., .8, .11),
    "claw_turn": ("turn", 1., 1.4, .13), "claw_loot": ("loot", 1., .8, .12),
}


def main():
    folder = Path(sys.argv[1])
    path = AUDIO/"sounds.json"
    sounds = json.loads(path.read_text(encoding="utf8"))

    def raw(name):
        return np.fromfile(folder/(name+".pcm"), "<i2").astype(float)/32768

    for name, (take, *how) in PRINTS.items():
        sounds[name] = save(name, effect(raw(take).reshape(-1, 2), *how))
    sounds["amb_claw"] = save("amb_claw", bed(raw("amb").reshape(-1, 2)))
    for f in sorted(folder.glob("say_*.pcm")):
        sounds[f.stem] = save(f.stem, call(raw(f.stem)))
    # 24 bars at 132 beats a minute, from art/audio/loop_globe.py.
    sounds["music_claw"] = {"gain": .69, "opening": 0.0, "start": 13.3, "end": 57.8364, "bpm": 132}
    path.write_text(json.dumps(sounds, indent=1), encoding="utf8", newline="\n")


if __name__ == "__main__":
    main()
