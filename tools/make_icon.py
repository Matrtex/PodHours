#!/usr/bin/env python3
"""使用 Python 标准库生成 PodsStats 原创应用图标与 134 款主题变体。"""

import colorsys
import functools
import json
import struct
import sys
import zlib
from pathlib import Path

SIZE = 1024
PREVIEW_SIZE = 144
PALETTES = {
    "ocean": ((11, 134, 134), (17, 54, 100)),
    "jade": ((8, 74, 60), (30, 145, 111)),
    "ink": ((16, 21, 23), (60, 74, 79)),
    "plum": ((73, 42, 108), (149, 92, 171)),
    "tinted": ((94, 94, 94), (15, 15, 15)),
}


def lerp(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))


@functools.cache
def shape_rows(size):
    def in_round_box(x, y, left, top, right, bottom, radius):
        if x < left or x > right or y < top or y > bottom:
            return False
        dx = max(left + radius - x, x - right + radius, 0)
        dy = max(top + radius - y, y - bottom + radius, 0)
        return dx * dx + dy * dy <= radius * radius

    rows = []
    for row in range(size):
        y = row * SIZE // size
        spans = []
        left, segment = 0, 0
        for column in range(size + 1):
            shade = 0
            if column < size:
                x = column * SIZE // size
                distance = (x - 512) ** 2 + (y - 521) ** 2
                band = y <= 521 and 218**2 <= distance <= 282**2
                cup = in_round_box(x, y, 215, 479, 365, 774, 71) or in_round_box(x, y, 659, 479, 809, 774, 71)
                if band or cup:
                    shade = 1
                elif (
                    in_round_box(x, y, 409, 563, 453, 683, 22)
                    or in_round_box(x, y, 490, 522, 534, 724, 22)
                    or in_round_box(x, y, 571, 563, 615, 683, 22)
                ):
                    shade = 2
            if shade != segment:
                spans.append((left, column, segment))
                left, segment = column, shade
        spans.append((left, size, segment))
        rows.append(spans)
    return rows


def render(out_path, colors, size=SIZE, quantized=False):
    is_tinted = colors == PALETTES["tinted"]

    def chunk(tag, data):
        c = struct.pack(">I", len(data)) + tag + data
        return c + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)

    png = bytearray(b"\x89PNG\r\n\x1a\n")
    rows = shape_rows(size)

    if quantized and not is_tinted:
        # 使用 8-bit 索引调色板（每层 64 阶渐变）压缩 129 款备用图标，大幅削减 Assets.car 体积。
        steps = 64
        palette_bytes = bytearray()
        for shade_idx in range(3):
            for s in range(steps):
                height = s / (steps - 1)
                background = lerp(*colors, height**0.72)
                gloss = max(0, 1 - abs(height - 0.12) / 0.23)
                background = lerp(background, (216, 249, 255), gloss**2 * 0.19)
                mark_height = (height - 0.23) / 0.53
                reflection = lerp((250, 255, 255), colors[0], max(0, min(0.32, mark_height * 0.32)))
                waveform = lerp(reflection, colors[0], 0.19)
                rgb = (background, reflection, waveform)[shade_idx]
                palette_bytes.extend(rgb)

        raw = bytearray()
        for y, spans in enumerate(rows):
            raw.append(0)
            step_idx = min(steps - 1, (y * steps) // size)
            for left, right, shade in spans:
                color_idx = shade * steps + step_idx
                raw.extend(bytes([color_idx]) * (right - left))

        png += chunk(b"IHDR", struct.pack(">IIBBBBB", size, size, 8, 3, 0, 0, 0))
        png += chunk(b"PLTE", bytes(palette_bytes))
        png += chunk(b"IDAT", zlib.compress(raw, 9))
        png += chunk(b"IEND", b"")
        Path(out_path).write_bytes(png)
        return

    raw = bytearray()
    # 共享主图案。高光沿耳罩与背景上缘过渡，单色图标保留纯灰阶以便系统着色。
    for y, spans in enumerate(rows):
        raw.append(0)
        height = y / size
        background = lerp(*colors, height**0.72)
        gloss = max(0, 1 - abs(height - 0.12) / 0.23)
        background = lerp(background, (216, 249, 255), gloss**2 * (0 if is_tinted else 0.19))
        mark_height = (height - 0.23) / 0.53
        reflection = lerp((250, 255, 255), colors[0], max(0, min(0.32, mark_height * 0.32)))
        waveform = lerp(reflection, colors[0], 0.19)
        if is_tinted:
            reflection = (255, 255, 255)
            waveform = (198, 198, 198)
        shades = (bytes(background), bytes(reflection), bytes(waveform))
        for left, right, shade in spans:
            raw.extend(shades[shade] * (right - left))
    png += chunk(b"IHDR", struct.pack(">IIBBBBB", size, size, 8, 2, 0, 0, 0))
    png += chunk(b"IDAT", zlib.compress(raw, 9))
    png += chunk(b"IEND", b"")
    Path(out_path).write_bytes(png)


def preview(root, name, palette):
    # App 内图标选择器改由 SwiftUI 实时渐变矢量渲染，不再在安装包中打包冗余预览 PNG。
    image_set = root / f"IconPreview-{name}.imageset"
    if image_set.exists():
        for f in image_set.iterdir():
            f.unlink()
        image_set.rmdir()


def variants(root):
    # 六组配色，编号与 App 的选择器共用同一排列规则。
    groups = [(0.00, 0.16), (0.08, 0.19), (0.24, 0.42), (0.43, 0.55), (0.54, 0.69), (0.70, 0.92)]
    for name, palette in (
        ("AppIcon", "ocean"),
        ("AppIconJade", "jade"),
        ("AppIconInk", "ink"),
        ("AppIconPlum", "plum"),
    ):
        preview(root, name, PALETTES[palette])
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
        name = f"PodIcon{index + 1:03}"
        icon = root / f"{name}.appiconset"
        icon.mkdir(exist_ok=True)
        (icon / "Contents.json").write_text(json.dumps(contents) + "\n", encoding="utf-8")
        render(icon / "icon-1024.png", palette, quantized=True)
        preview(root, name, palette)
    print("Generated 129 quantized alternate app icons (vector previews rendered in SwiftUI).")


def main():
    if sys.argv[1] == "--variants":
        variants(Path(sys.argv[2]))
        return
    output = sys.argv[1]
    render(output, PALETTES[sys.argv[2] if len(sys.argv) > 2 else "ocean"])
    print("Icon written:", output)


if __name__ == "__main__":
    main()
