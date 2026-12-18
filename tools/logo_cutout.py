#!/usr/bin/env python3
# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
"""Usage: logo_cutout.py SRC.png DST.png

Make the white background of a logo transparent: flood fill from the image
border over near-white pixels only, so white areas inside the drawing stay.
A soft edge: background-connected light pixels get alpha from their darkness."""
import sys
from collections import deque
from PIL import Image
src, dst = sys.argv[1], sys.argv[2]
im = Image.open(src).convert("RGBA"); px = im.load(); w, h = im.size
def light(p):  # near white and not coloured
    return min(p[:3]) >= 200 and max(p[:3]) - min(p[:3]) <= 30
seen = bytearray(w * h); q = deque()
for x in range(w):
    q.append((x, 0)); q.append((x, h - 1))
for y in range(h):
    q.append((0, y)); q.append((w - 1, y))
while q:
    x, y = q.popleft()
    if not (0 <= x < w and 0 <= y < h) or seen[y * w + x] or not light(px[x, y]):
        continue
    seen[y * w + x] = 1
    q.extend(((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)))
for y in range(h):
    for x in range(w):
        if seen[y * w + x]:
            r, g, b, _ = px[x, y]
            lum = (r + g + b) / 3
            # pure white -> fully transparent; light anti-aliasing -> partly
            a = 0 if lum >= 250 else int(255 * (250 - lum) / 50)
            px[x, y] = (r, g, b, a)
im = im.crop(im.getchannel("A").getbbox())  # keep the drawing only
im.save(dst, optimize=True)
print("size", im.size)
