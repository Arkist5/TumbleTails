"""Find where Flurry's tune hands over to itself: python loop_globe.py track.mp3 [reference.mp3 ...]
Bed crossfades for 0.9 s, so the two passages that meet must match, a whole number of bars apart."""
import os, sys
os.environ["SDL_AUDIODRIVER"] = "dummy"
import numpy as np, pygame
from scipy.signal import stft

RATE, HOP, FADE = 22050, 256, 0.9
pygame.mixer.init(RATE, -16, 2)

def load(path):
    return pygame.sndarray.array(pygame.mixer.Sound(path)).astype(float).mean(1) / 32768

y = load(sys.argv[1])
_, t, z = stft(y, RATE, nperseg=2048, noverlap=2048 - HOP)
mag = np.log1p(200 * np.abs(z[:400]))
onset = np.maximum(0, np.diff(mag, axis=1)).sum(0)
onset -= onset.mean()
auto = np.correlate(onset, onset, "full")[len(onset) - 1:]
def beat_score(bpm):
    lags = np.arange(1, 65) * 60 / bpm * RATE / HOP
    return np.interp(lags, np.arange(len(auto)), auto).sum()
bpms = np.arange(90, 190, .05)
bpm = float(bpms[np.argmax([beat_score(b) for b in bpms])])
print("length %.2f bpm %.2f" % (len(y) / RATE, bpm))
rms = np.sqrt((y[:len(y) // RATE * RATE].reshape(-1, RATE)**2).mean(1))
print("rms", np.round(rms, 3))
for path in sys.argv[2:]:
    other = load(path); print("reference rms %.4f" % np.sqrt((other**2).mean()))
print("track rms %.4f" % np.sqrt((y**2).mean()))
norm = mag / np.linalg.norm(mag, axis=0)
bar, sec, found = 240 / bpm, RATE / HOP, []
n = int(2.5 * sec)
for start in np.arange(.5, 16, .1):
    for bars in range(int(44 / bar), int(62 / bar)):
        a, b = int(start * sec), int((start + bars * bar) * sec)
        if start + bars * bar + 2.5 > len(y) / RATE - 1: continue
        found.append(((norm[:, a:a+n] * norm[:, b:b+n]).sum(0).mean(), start, start + bars * bar + FADE, bars))
for row in sorted(found, reverse=True)[:12]: print("match %.4f start %.2f end %.4f bars %d" % row)
