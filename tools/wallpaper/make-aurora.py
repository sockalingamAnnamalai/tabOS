#!/usr/bin/env python3
"""Render the tabOS "Aurora" wallpaper (original artwork, CC0) as PNG.

Pure Python (no numpy/PIL) so anyone can regenerate it:
    python3 tools/wallpaper/make-aurora.py OUTPUT_DIR
Writes 1800x1200.png (landscape) and 1200x1800.png (portrait).
Soft light bands over a deep blue-violet sky; a 4x4 ordered dither avoids banding.
"""
import math, os, struct, sys, zlib

BAYER = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]

def lerp(a, b, t):
    return tuple(a[i] + (b[i] - a[i]) * t for i in range(3))

def ramp(stops, t):
    t = min(max(t, 0.0), 1.0)
    for (t0, c0), (t1, c1) in zip(stops, stops[1:]):
        if t <= t1:
            return lerp(c0, c1, (t - t0) / (t1 - t0) if t1 > t0 else 0)
    return stops[-1][1]

SKY = [(0.0, (7, 10, 34)), (0.55, (16, 24, 70)), (1.0, (30, 16, 72))]
# (centre y, amplitude, frequency, phase, width, intensity, colour ramp along x)
BANDS = [
    (0.50, 0.08, 1.3, 0.4, 0.060, 0.85, [(0, (124, 92, 255)), (0.6, (180, 110, 255)), (1, (255, 111, 181))]),
    (0.62, 0.07, 1.1, 2.0, 0.075, 0.80, [(0, (20, 200, 190)), (0.5, (45, 226, 196)), (1, (91, 140, 255))]),
    (0.74, 0.05, 1.6, 1.0, 0.045, 0.45, [(0, (255, 179, 107)), (1, (255, 111, 181))]),
]
GLOWS = [((0.74, 0.16), 0.55, (106, 92, 255), 0.50), ((0.16, 0.96), 0.50, (20, 184, 196), 0.40)]

def pixel(u, v, aspect):
    # u, v in 0..1 over the landscape design; aspect keeps glows round.
    c = list(ramp(SKY, 0.65 * v + 0.35 * u))
    for (gx, gy), r, col, k in GLOWS:
        d2 = ((u - gx) * aspect) ** 2 + (v - gy) ** 2
        a = k * math.exp(-d2 / (r * r * 0.5))
        c = [c[i] + (col[i] - c[i]) * a for i in range(3)]
    for cy, amp, fr, ph, w, k, stops in BANDS:
        y = cy + amp * math.sin(2 * math.pi * fr * u + ph) + 0.25 * amp * math.sin(5.3 * u + 2 * ph)
        d = (v - y) / w
        a = k * math.exp(-d * d) * (0.35 + 0.65 * math.sin(math.pi * min(max(u * 1.05, 0), 1)))
        col = ramp(stops, u)
        c = [c[i] + (col[i] - c[i]) * a for i in range(3)]
    return c

def render(width, height):
    # Portrait shows the centre of the landscape design (like "crop to fill").
    design_w, design_h = 1800, 1200
    scale = max(width / design_w, height / design_h)
    ox = (design_w * scale - width) / 2
    oy = (design_h * scale - height) / 2
    rows = []
    for py in range(height):
        row = bytearray([0])
        v = (py + oy) / scale / design_h
        b = BAYER[py & 3]
        for px in range(width):
            u = (px + ox) / scale / design_w
            c = pixel(u, v, design_w / design_h)
            t = (b[px & 3] + 0.5) / 16.0
            row += bytes(min(255, max(0, int(ch + t))) for ch in c)
        rows.append(bytes(row))
    return b"".join(rows)

def write_png(path, width, height, raw):
    def chunk(tag, data):
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)
    with open(path, "wb") as f:
        f.write(b"\x89PNG\r\n\x1a\n")
        f.write(chunk(b"IHDR", struct.pack(">IIBBBBB", width, height, 8, 2, 0, 0, 0)))
        f.write(chunk(b"IDAT", zlib.compress(raw, 9)))
        f.write(chunk(b"IEND", b""))

if __name__ == "__main__":
    out = sys.argv[1] if len(sys.argv) > 1 else "."
    os.makedirs(out, exist_ok=True)
    for w, h in ((1800, 1200), (1200, 1800)):
        write_png(os.path.join(out, f"{w}x{h}.png"), w, h, render(w, h))
        print(f"wrote {w}x{h}.png")
