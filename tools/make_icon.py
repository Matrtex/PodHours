#!/usr/bin/env python3
"""Generate an original PodsStats app icon using the Python standard library."""
import colorsys
import functools
import json
from pathlib import Path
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


@functools.cache
def shape_rows():
    rows = []
    for y in range(SIZE):
        spans = []
        left = None
        for x in range(SIZE):
            stem = 372 <= x <= 468 and 236 <= y <= 788
            squared = (x - 566) ** 2 + (y - 388) ** 2
            bowl = 76 ** 2 <= squared <= 152 ** 2
            if (stem or bowl) and left is None:
                left = x
            elif not (stem or bowl) and left is not None:
                spans.append((left, x))
                left = None
        rows.append(spans)
    return rows


def render(out_path, colors):
    raw = bytearray()
    for y, spans in enumerate(shape_rows()):
        raw.append(0)  # filter: none
        background = bytes(lerp(*colors, y / SIZE))
        cursor = 0
        for left, right in spans:
            raw.extend(background * (left - cursor))
            raw.extend(b"\xff\xff\xff" * (right - left))
            cursor = right
        raw.extend(background * (SIZE - cursor))
    def chunk(tag, data):
        c = struct.pack(">I", len(data)) + tag + data
        return c + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)
    png = b"\x89PNG\r\n\x1a\n"
    png += chunk(b"IHDR", struct.pack(">IIBBBBB", SIZE, SIZE, 8, 2, 0, 0, 0))
    png += chunk(b"IDAT", zlib.compress(raw, 6))
    png += chunk(b"IEND", b"")
    Path(out_path).write_bytes(png)


def variants(root):
    # 六组配色，编号与 App 的选择器共用同一排列规则。
    groups = [(0.00, 0.16), (0.08, 0.19), (0.24, 0.42), (0.43, 0.55), (0.54, 0.69), (0.70, 0.92)]
    contents = {
        "images": [{"filename": "icon-1024.png", "idiom": "universal", "platform": "ios", "size": "1024x1024"}],
        "info": {"author": "xcode", "version": 1},
    }
    for index in range(129):
        family = index // 22
        tone = index % 22
        start, end = groups[family]
        hue = start + (end - start) * (tone % 11) / 10
        saturation = 0.74 if tone < 11 else 0.47
        low = colorsys.hsv_to_rgb(hue, saturation, 0.36 if tone < 11 else 0.30)
        high = colorsys.hsv_to_rgb((hue + 0.055) % 1.0, saturation * 0.82, 0.58 if tone < 11 else 0.55)
        palette = tuple(tuple(round(channel * 255) for channel in color) for color in (low, high))
        icon = root / f"PodIcon{index + 1:03}.appiconset"
        icon.mkdir(exist_ok=True)
        (icon / "Contents.json").write_text(json.dumps(contents) + "\n", encoding="utf-8")
        render(icon / "icon-1024.png", palette)
    print("Generated 129 alternate app icons.")


def main():
    if sys.argv[1] == "--variants":
        variants(Path(sys.argv[2]))
        return
    output = sys.argv[1]
    render(output, PALETTES[sys.argv[2] if len(sys.argv) > 2 else "ocean"])
    print("Icon written:", output)


if __name__ == "__main__":
    main()
