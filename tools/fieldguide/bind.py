"""Make a single-file local play guide. No host, analytics or remote fonts.

    godot --path godot --fixed-fps 60 -s /absolute/path/to/photograph.gd -- /folder/album
    python tools/fieldguide/bind.py /folder/album /folder/StartHere.html --ffmpeg ffmpeg

Run after importing the project. The player guide, input cues and gallery
come from the same rules and rendered fights as the game.
"""
import argparse, base64, html, json, re, shutil, subprocess, tempfile
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
TYPE = ROOT / "godot/front/fonts"
MOVIES = ROOT / "godot/front/practice/films"
ART = ("home", "bakery", "express", "bay", "factory", "throne", "castle", "ball_play", "stand_late", "boss_play")


def data(file, kind):
    return "data:" + kind + ";base64," + base64.b64encode(file.read_bytes()).decode("ascii")


def movie(ffmpeg, temp, index, frames):
    source = MOVIES / f"move_{index}.ogv"
    movie = temp / f"move{index}.mp4"
    run = subprocess.run([ffmpeg, "-hide_banner", "-loglevel", "error", "-nostdin", "-threads", "2", "-i", source,
                          "-an", "-c:v", "libx264", "-pix_fmt", "yuv420p", "-crf", "22", "-preset", "veryfast",
                          "-threads", "2", "-movflags", "+faststart", "-progress", "pipe:1", movie],
                         capture_output=True, check=True, text=True)
    count = int(re.findall(r"(?m)^frame=(\d+)", run.stdout)[-1])
    assert frames == count, (index, frames, count)
    return data(movie, "video/mp4")


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("album", type=Path)
    p.add_argument("output", type=Path)
    p.add_argument("--ffmpeg", default=shutil.which("ffmpeg"))
    args = p.parse_args()
    if not args.ffmpeg:
        p.error("Provide --ffmpeg to encode the practice films")
    book = json.loads((args.album / "pages.json").read_text("utf8"))
    shots = json.loads((MOVIES / "moves.json").read_text("utf8"))
    assert len(shots) == 6 and len(book["stops"]) == 5 and len(book["games"]) == 7
    with tempfile.TemporaryDirectory() as folder:
        book["films"] = [dict(s, file=movie(args.ffmpeg, Path(folder), i, s["frames"])) for i, s in enumerate(shots)]
    book["art"] = {key: data(args.album / (key + ".jpg"), "image/jpeg") for key in ART}
    template = (HERE / "reader.html").read_text("utf8")
    for weight in ("lilita-one-latin-400", "nunito-latin-700", "nunito-latin-900"):
        template = template.replace("~"+weight+"~",data(TYPE / (weight+"-normal.woff2"), "font/woff2"))
    licenses = "\n\n".join(f.read_text("utf8") for f in sorted(TYPE.glob("LICENSE-*.txt")))
    assert len(licenses)>7000
    template = template.replace("~licenses~", html.escape(licenses))
    raw = json.dumps(book, separators=(",",":"), ensure_ascii=False).replace("<",r"\u003c")
    assert template.count("~book~") == 1
    page = template.replace("~book~",raw)
    args.output.parent.mkdir(exist_ok=True,parents=True)
    args.output.write_text(page,encoding="utf8")
    print(args.output.name, args.output.stat().st_size, "bytes,", sum(m["frames"] for m in shots), "frames")


if __name__ == "__main__":
    main()
