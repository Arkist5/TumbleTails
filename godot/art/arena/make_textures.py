"""Tileable detail maps, made from noise. Red and green are the normal, blue is height.
Run: python godot/art/arena/make_textures.py godot/arena/textures"""
import sys

import numpy as np
from PIL import Image

SIZE = 512


def wave_noise(scale, seed, stretch=1.0, power=1.0):
    """Tileable noise from random waves: filter white noise in frequency space."""
    r = np.random.default_rng(seed)
    f = np.fft.fft2(r.normal(size=(SIZE, SIZE)))
    k = np.fft.fftfreq(SIZE) * SIZE
    kx, ky = np.meshgrid(k, k * stretch)
    d = np.sqrt(kx**2 + ky**2)
    band = np.exp(-((np.log2(np.maximum(d, 0.5) / scale)) ** 2) * power)
    out = np.real(np.fft.ifft2(f * band))
    return out / out.std()


def cells(count, seed):
    """Tileable distance to scattered points: nearest and second nearest."""
    r = np.random.default_rng(seed)
    pts = r.uniform(0, SIZE, (count, 2))
    y, x = np.mgrid[0:SIZE, 0:SIZE].astype(np.float32)
    first = np.full((SIZE, SIZE), 1e9, np.float32)
    second = first.copy()
    for px, py in pts:
        dx = np.abs(x - px)
        dy = np.abs(y - py)
        d = np.hypot(np.minimum(dx, SIZE - dx), np.minimum(dy, SIZE - dy))
        near = d < first
        second = np.where(near, first, np.minimum(second, d))
        first = np.where(near, d, first)
    return first, second


def unit(h, low=1, high=99):
    a, b = np.percentile(h, [low, high])
    return np.clip((h - a) / (b - a), 0, 1)


def pack(height, strength, path):
    dx = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) * strength
    dy = (np.roll(height, -1, 0) - np.roll(height, 1, 0)) * strength
    length = np.sqrt(dx**2 + dy**2 + 1)
    rgb = np.stack([-dx / length * 0.5 + 0.5, -dy / length * 0.5 + 0.5, height], -1)
    Image.fromarray((np.clip(rgb, 0, 1) * 255 + 0.5).astype(np.uint8)).save(path)


def stone():
    broad = wave_noise(4, 1)
    grain = wave_noise(40, 2) * 0.35 + wave_noise(90, 3) * 0.2
    near, far = cells(70, 4)
    chisel = unit(near) * 0.9
    warp = wave_noise(6, 5) * 0.5
    crack = np.clip(1 - (far - near + warp * 3) / 3.0, 0, 1) * (wave_noise(3, 6) > 0.35)
    pits = np.clip(wave_noise(30, 7) - 1.5, 0, 1)
    return unit(broad * 0.35 + grain * 0.32 + chisel * 0.9 - crack * 1.6 - pits * 1.4, 0.3, 99.7)


def moss():
    near, _ = cells(520, 11)
    tufts = 1 - unit(near)
    return unit(tufts**1.4 * 1.6 + wave_noise(8, 12) * 0.25 + wave_noise(70, 13) * 0.22)


def cloud():
    """Heaped cloud tops: round billows on round billows."""
    total = 0
    for count, amount, seed in ((9, 1.0, 21), (38, 0.55, 22), (150, 0.27, 23), (520, 0.12, 24)):
        near, _ = cells(count, seed)
        reach = SIZE / count**0.5 * 0.85
        total = total + amount * np.sqrt(np.clip(1 - (near / reach) ** 2, 0, 1))
    total += wave_noise(3, 25) * 0.16
    f = np.fft.fft2(total)
    k = np.fft.fftfreq(SIZE) * SIZE
    kx, ky = np.meshgrid(k, k)
    return unit(np.real(np.fft.ifft2(f * np.exp(-(kx**2 + ky**2) / (2 * 60**2)))), 0.5, 99.8)


if __name__ == "__main__":
    folder = sys.argv[1]
    pack(stone(), 5.0, folder + "/stone.png")
    pack(moss(), 4.0, folder + "/moss.png")
    pack(cloud(), 9.0, folder + "/cloud.png")
