#!/usr/bin/env python3
"""Generate an original PodsStats app icon using the Python standard library."""
import math
import struct
import sys
import zlib

SIZE = 1024
PALETTES = {
    "ocean": ((24, 88, 216), (66, 152, 255)),
    "jade": ((8, 74, 60), (30, 145, 111)),
    "ink": ((16, 21, 23), (60, 74, 79)),
    "plum": ((73, 42, 108), (149, 92, 171)),
}


def lerp(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))


def pixel(x, y, background):
    # 保持主图标与备选图标共用同一字形。
    if 372 <= x <= 468 and 236 <= y <= 788:
        return (255, 255, 255)
    dist = math.hypot(x - 566, y - 388)
    if 76 <= dist <= 152 and x >= 372:
        return (255, 255, 255)
    return background


def main():
    out_path = sys.argv[1]
    colors = PALETTES[sys.argv[2] if len(sys.argv) > 2 else "ocean"]
    raw = bytearray()
    for y in range(SIZE):
        raw.append(0)  # filter: none
        background = lerp(*colors, y / SIZE)
        for x in range(SIZE):
            raw.extend(pixel(x, y, background))
    def chunk(tag, data):
        c = struct.pack(">I", len(data)) + tag + data
        return c + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)
    png = b"\x89PNG\r\n\x1a\n"
    png += chunk(b"IHDR", struct.pack(">IIBBBBB", SIZE, SIZE, 8, 2, 0, 0, 0))
    png += chunk(b"IDAT", zlib.compress(bytes(raw), 6))
    png += chunk(b"IEND", b"")
    with open(out_path, "wb") as f:
        f.write(png)
    print("icon written:", out_path, len(png), "bytes")


if __name__ == "__main__":
    main()
