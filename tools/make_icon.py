"""生成 iOS 应用图标（1024x1024 PNG，无透明通道，纯标准库实现，不依赖 Pillow）。

用法：python tools/make_icon.py
输出：Resources/Assets.xcassets/AppIcon.appiconset/AppIcon1024.png
"""
import math
import os
import struct
import zlib

SIZE = 1024
BG_CENTER = (44, 38, 60)
BG_EDGE = (18, 16, 26)
BAR_START = (255, 177, 78)
BAR_END = (255, 107, 107)
OUT_DIR = os.path.join("Resources", "Assets.xcassets", "AppIcon.appiconset")
OUT = os.path.join(OUT_DIR, "AppIcon1024.png")

BAR_W = 96
BAR_GAP = 52
BAR_RATIOS = [0.20, 0.36, 0.52, 0.32, 0.18]


def lerp(a, b, t):
    return tuple(a[i] + (b[i] - a[i]) * t for i in range(3))


def build_pixels():
    total = len(BAR_RATIOS) * BAR_W + (len(BAR_RATIOS) - 1) * BAR_GAP
    origin = (SIZE - total) / 2
    bars = []
    for i, ratio in enumerate(BAR_RATIOS):
        cx = origin + i * (BAR_W + BAR_GAP) + BAR_W / 2
        half_h = SIZE * ratio / 2
        color = lerp(BAR_START, BAR_END, i / (len(BAR_RATIOS) - 1))
        bars.append((cx, half_h, color))

    half_w = BAR_W / 2
    radius = half_w
    rows = []
    for y in range(SIZE):
        row = bytearray()
        for x in range(SIZE):
            dist = math.hypot(x - SIZE / 2, y - SIZE / 2) / (SIZE * 0.66)
            t = min(dist, 1.0)
            r, g, b = lerp(BG_CENTER, BG_EDGE, t)
            for cx, half_h, color in bars:
                dx = abs(x - cx) - (half_w - radius)
                dy = abs(y - SIZE / 2) - (half_h - radius)
                if dx > radius or dy > radius:
                    continue
                ox = dx if dx > 0 else 0
                oy = dy if dy > 0 else 0
                d = math.hypot(ox, oy) - radius
                if d > 1.0:
                    continue
                cov = 1.0 if d < -0.5 else max(0.0, min(1.0, 0.5 - d))
                r = r + (color[0] - r) * cov
                g = g + (color[1] - g) * cov
                b = b + (color[2] - b) * cov
            row += bytes((int(r), int(g), int(b)))
        rows.append(bytes(row))
    return rows


def write_png(rows, path):
    raw = b"".join(b"\x00" + r for r in rows)

    def chunk(kind, data):
        c = struct.pack(">I", len(data)) + kind + data
        return c + struct.pack(">I", zlib.crc32(kind + data) & 0xFFFFFFFF)

    ihdr = struct.pack(">IIBBBBB", SIZE, SIZE, 8, 2, 0, 0, 0)
    png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", ihdr) + chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b"")
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "wb") as f:
        f.write(png)


if __name__ == "__main__":
    write_png(build_pixels(), OUT)
    print("wrote", OUT, os.path.getsize(OUT) // 1024, "KB")
