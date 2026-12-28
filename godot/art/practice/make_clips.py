"""Encode the in-game lessons and keep the beat of each button press.

python art/practice/make_clips.py <folder written by record_moves.gd> [ffmpeg]
The game recorded a frame every 1/60 second. Play that same frame for
1/30 second in the guide. The coloured keycaps follow the recording.
"""
import json
from pathlib import Path
import subprocess
import sys

source = Path(sys.argv[1])
ffmpeg = sys.argv[2] if len(sys.argv) > 2 else 'ffmpeg'
output = Path(__file__).resolve().parents[2] / 'front' / 'practice' / 'films'
output.mkdir(parents=True, exist_ok=True)
takes = json.loads((source / 'takes.json').read_text('utf-8'))
assert len(takes) == 6 and all(t['landed'] > 0 for t in takes)
assert [t['take'] for t in takes] == list(range(6))
# Favour the throw's arc, the dropped shoulder of a charge and the
# approach of a dropkick. All live movement is from the game camera.
crops = [(86, 47), (92, 49), (93, 49), (90, 46), (81, 47), (88, 49)]
for take, (width, centre) in zip(takes, crops):
    i = take['take']
    crop = f'crop=iw*{width}/100:ih*{width}/100:(iw-ow)/2:ih*{centre}/100-oh/2'
    filters = crop + ',scale=704:396:flags=lanczos,setsar=1,format=yuv420p'
    files = source / f'move_{i}_%03d.jpg'
    target = output / f'move_{i}.ogv'
    subprocess.run([ffmpeg, '-v', 'error', '-nostdin', '-y', '-framerate', '30',
                    '-i', str(files), '-vf', filters, '-an', '-frames:v', str(take['frames']),
                    '-c:v', 'libtheora', '-q:v', '9', '-g', '48', str(target)], check=True)
    print(i, take['frames'], target.stat().st_size, flush=True)
(output / 'moves.json').write_text(json.dumps(takes, ensure_ascii=False, indent=2)+'\n', 'utf-8')
