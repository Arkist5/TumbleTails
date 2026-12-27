"""Makes the tiling block of fur every pile shader samples: red is strand height, green a tint per
strand, blue the soft combed tufts that strands gather into, three times longer (down Y) than wide.
Both sizes are fixed in the world. From afar the strands blur together and the tufts remain.
Run: python godot/art/animals/strands.py godot/animals/fur/strands.png"""
import struct
import sys
import zlib

import numpy as np

N, ACROSS = 128, 16
STRANDS = (24, 24, 24)
TUFTS = (12, 4, 12)

rng = np.random.default_rng(7)


def cells(count, low, wide, power):
    """Rounded cones round one seed per cell. Axis order is x, y, z; returns height and a number per seed."""
    count = np.array(count)
    size = N / count
    cell = np.stack(np.meshgrid(*[np.arange(c) for c in count], indexing="ij"), -1).reshape(-1, 3)
    seeds = (cell + rng.uniform(0.1, 0.9, cell.shape)) * size
    height, shade = np.zeros((N, N, N)), np.zeros((N, N, N))
    reach = np.ceil(size * wide).astype(int)
    near = np.stack(np.meshgrid(*[np.arange(-r, r + 1) for r in reach], indexing="ij"), -1).reshape(-1, 3)
    for at in seeds:
        h, tint = rng.uniform(low, 1.0), rng.uniform()
        spot = np.floor(at).astype(int) + near
        d = np.linalg.norm((spot + 0.5 - at) / (size * wide * rng.uniform(0.8, 1.0)), axis=1)
        v = h * np.clip(1 - d ** power, 0, 1)
        i = tuple((spot % N).T)
        better = v > height[i]
        j = tuple(x[better] for x in i)
        height[j], shade[j] = v[better], tint
    return height, shade


strand, tint = cells(STRANDS, 0.55, 1.05, 1.4)
tuft, _ = cells(TUFTS, 0.6, 1.15, 1.6)
# Even out the tufts so that half the block lies above the middle.
tuft = np.argsort(np.argsort(tuft.ravel())).reshape(tuft.shape) / tuft.size
# The renderer uploads one RGBA8 volume. Pad each voxel to four bytes
# here so the driver doesn't have to convert every mip slice at boot.
block = np.empty((N, N, N, 4), dtype=np.uint8)
block[..., :3] = (np.stack([strand, tint, tuft], -1) * 255).astype(np.uint8)
block[..., 3] = 255
# Slices run along z, each picture is y down and x across.
block = block.transpose(2, 1, 0, 3)
sheet = np.concatenate([np.concatenate(list(block[i:i + ACROSS]), 1) for i in range(0, N, ACROSS)], 0)
raw = b"".join(b"\0" + row.tobytes() for row in sheet)
chunk = lambda kind, data: struct.pack(">I", len(data)) + kind + data + struct.pack(">I", zlib.crc32(kind + data))
with open(sys.argv[1], "wb") as f:
    f.write(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", sheet.shape[1], sheet.shape[0], 8, 6, 0, 0, 0))
            + chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b""))
