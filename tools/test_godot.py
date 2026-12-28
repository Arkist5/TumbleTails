"""Run Tumble Tails' headless Godot tests. Examples from the checkout root:

    python tools/test_godot.py --godot /path/to/godot --jobs 4
    python tools/test_godot.py motion_* fight_ko follow_camera:2
    python tools/test_godot.py --measure level_play:fire --output qa/fire
    python tools/test_godot.py --measure "castle_series:*" --jobs 2 --timeout 500

Use a project already imported with the matching Godot editor. Each worker gets
an isolated user data directory, so a test can't inherit the family's saves.
"""

import argparse
from concurrent.futures import ThreadPoolExecutor, as_completed
from datetime import datetime
from fnmatch import fnmatchcase
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
from time import monotonic

ROOT = Path(__file__).resolve().parents[1]
GAME = ROOT / "godot"
LEVELS = ("ruins", "earth", "wind", "fire", "water", "gravity")
HELPERS = {"arena_kit", "fight_run", "front_kit", "gravity_states_run", "toys_run"}
GRAPHICAL = {"hiccup", "play_through"}
REPORTS = {"bots_measure", "camera_judge", "earth_outs", "fire_outs", "gravity_rounds",
           "level_play", "replay_often", "monkey"}
PARTS = {"hunt_leaving": range(4), "hunt_pile": (1, 2), "follow_camera": (1, 2, 3)}
BY_LEVEL = {"bots_chances", "bots_railings", "map_chaos", "toys_brawl", "level_play",
            "bots_measure", "camera_judge", "replay_often"}
COST = {"gravity_cost", "earth_cost", "fight_speed", "motion_cost"}
# Match seeds, difficulty, numbered seats, bots, goal limit, humans together.
# Use a pilot in each numbered seat. Exercise the same controller paths as
# couch play and let the game decide the score and any overtime.
CASTLE_SERIES = (
    (130, 0, 0, 6, 2, 0),
    (131, 1, 1, 7, 3, 1),
    (132, 2, 2, 4, 3, 1),
    (133, 2, 2, 6, 2, 0),
    (134, 1, 0, 8, 3, 0),
    (135, 2, 1, 5, 2, 1),
    (136, 0, 2, 4, 1, 1),
    (137, 1, 2, 6, 3, 0),
    (138, 2, 0, 6, 2, 0),
    (139, 0, 1, 7, 3, 1),
    (140, 1, 2, 6, 2, 1),
    (141, 0, 2, 4, 3, 0),
)
ERROR = re.compile(r"^(?:\s*FAIL\b|SCRIPT ERROR:|ERROR:|FATAL:|.*CRASH HANDLER)", re.M)


def godot():
    if os.environ.get("GODOT"):
        return os.environ["GODOT"]
    # Invoke the editor directly so the timeout applies to the game, not a console wrapper.
    local = Path(os.getenv("LOCALAPPDATA", "~")) / "Programs/Godot/4.7.2/Godot_v4.7.2-stable_win64.exe"
    return str(local) if local.exists() else shutil.which("godot")


def cases(measure):
    for path in sorted((GAME / "tests").glob("*.gd")):
        name = path.stem
        if name in HELPERS | GRAPHICAL or name in REPORTS and not measure:
            continue
        if name in BY_LEVEL:
            for level in LEVELS:
                yield f"{name}:{level}", name, [f"level={level}"]
        elif name in PARTS:
            for part in PARTS[name]:
                yield f"{name}:{part}", name, [f"part={part}"]
        elif name == "front_quit":
            yield f"{name}:menu", name, ["menu"]
            yield f"{name}:paused", name, []
        elif name == "monkey":
            yield name, name, ["seed=26", "wall=100", "hasty"]
        elif name == "castle_match" and measure:
            yield name, name, []
            for seed, level, people, bots, wins, teams in CASTLE_SERIES:
                yield f"castle_series:{seed}", name, [
                    f"seed={seed}", f"level={level}", f"people={people}", f"bots={bots}",
                    f"wins={wins}", f"teams={teams}", "say=1"]
        else:
            yield name, name, []


def run(case, options):
    label, name, extra = case
    stem = label.replace(":", "-")
    log = options.output / f"{stem}.log"
    profile = options.output / "users" / stem
    profile.mkdir(parents=True, exist_ok=True)
    env = dict(os.environ, APPDATA=str(profile), XDG_DATA_HOME=str(profile),
               XDG_CONFIG_HOME=str(profile), XDG_CACHE_HOME=str(profile))
    if sys.platform == "darwin":
        env["HOME"] = str(profile)
    wrapper = "extends \"res://tests/" in (GAME / "tests" / (name + ".gd")).read_text(encoding="utf8").splitlines()[0]
    fast = wrapper and name.startswith(("fight_", "toys_"))
    fps = 120 if (fast or name.startswith("motion_")) and name != "fight_speed" else 60
    cmd = [options.godot, "--headless", "--fixed-fps", str(fps), "--path", str(GAME),
           "--log-file", str(profile / "godot.log"), "-s", f"tests/{name}.gd"]
    if fast or extra:
        cmd += ["--"] + (["fast"] if fast else []) + extra
    start = monotonic()
    with log.open("wb") as output:
        try:
            code = subprocess.run(cmd, env=env, stdin=subprocess.DEVNULL, stdout=output,
                                  stderr=subprocess.STDOUT, timeout=options.timeout).returncode
        except subprocess.TimeoutExpired:
            code = "timeout"
    body = log.read_text(encoding="utf8", errors="replace")
    errors = [line for line in body.splitlines() if ERROR.search(line)]
    if name == "hunt_files":
        # This test deliberately loads two truncated save files and one invalid byte sequence.
        expected = re.compile(r"ERROR: ConfigFile parse error at user://front_test_hunt_files(?:_stickers)?\.cfg:")
        errors = [line for line in errors if not expected.match(line)]
    return dict(case=label, code=code, ok=(code == 0 and not errors), errors=errors[:6],
                warnings=body.count("WARNING:"), seconds=round(monotonic()-start, 2))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("patterns", nargs="*", help="Glob patterns, e.g. front_* or hunt_leaving:3")
    parser.add_argument("--godot", default=godot())
    parser.add_argument("--output", type=Path, default=ROOT / "qa" / datetime.now().strftime("suite-%Y%m%d-%H%M%S"))
    parser.add_argument("--measure", action="store_true", help="Include long-running statistics and monkey tests")
    parser.add_argument("--timeout", type=int, default=360)
    parser.add_argument("--jobs", type=int, default=4)
    parser.add_argument("--list", action="store_true")
    args = parser.parse_args()
    args.output = args.output.resolve()
    todo = list(cases(args.measure))
    if args.patterns:
        chosen = set()
        for pattern in args.patterns:
            found = {label for label, name, _ in todo if fnmatchcase(name, pattern) or fnmatchcase(label, pattern)}
            if not found:
                parser.error(f"No matching test for {pattern} (statistics require --measure)")
            chosen.update(found)
        todo = [c for c in todo if c[0] in chosen]
    if args.list:
        print("\n".join(c[0] for c in todo))
        return 0
    if not args.godot or args.jobs < 1:
        parser.error("Set GODOT or pass --godot and select at least one worker.")
    args.output.mkdir(parents=True, exist_ok=True)
    print(f"Running {len(todo)} tests in {args.output}", flush=True)
    start = monotonic()
    results = []
    # Don't time the fighters or levels under the load of the other tests.
    for costing in (False, True):
        batch = [c for c in todo if (c[1] in COST) == costing]
        with ThreadPoolExecutor(max_workers=1 if costing else args.jobs) as workers:
            tasks = [workers.submit(run, case, args) for case in batch]
            for done in as_completed(tasks):
                result = done.result()
                results.append(result)
                print("PASS" if result["ok"] else "FAIL", result["case"], result["seconds"],
                      f'({len(results)}/{len(todo)})', *result["errors"][:1], flush=True)
    failed = [r["case"] for r in results if not r["ok"]]
    (args.output / "results.json").write_text(json.dumps(results, indent=2) + "\n", encoding="utf8")
    print(f"{len(results)-len(failed)}/{len(results)} passed in {monotonic()-start:.1f}s", *failed)
    return int(bool(failed))


if __name__ == "__main__":
    raise SystemExit(main())
