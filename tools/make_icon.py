#!/usr/bin/env python3
"""使用 Python 标准库生成 PodsStats 原创应用图标（支持 iOS 与 iPad 大屏双规格 SDF 抗锯齿渲染）。"""

import argparse
import colorsys
import functools
import json
import math
import struct
import zlib
from pathlib import Path

SIZE = 1024
PREVIEW_SIZE = 144
AA_STEPS = 16

PALETTES = {
    "ocean": ((11, 134, 134), (17, 54, 100)),
    "jade": ((8, 74, 60), (30, 145, 111)),
    "ink": ((16, 21, 23), (60, 74, 79)),
    "plum": ((73, 42, 108), (149, 92, 171)),
    "tinted": ((94, 94, 94), (15, 15, 15)),
}

# 按设备屏幕尺寸划分独立光学几何配置：iPad 版扩大四周留白并收细头梁与声波比例，适配大屏网格式展示。
PROFILES = {
    "ios": {
        "band": (512.0, 521.0, 218.0, 282.0),
        "cups": (
            (215.0, 479.0, 365.0, 774.0, 71.0),
            (659.0, 479.0, 809.0, 774.0, 71.0),
        ),
        "waves": (
            (409.0, 563.0, 453.0, 683.0, 22.0),
            (490.0, 522.0, 534.0, 724.0, 22.0),
            (571.0, 563.0, 615.0, 683.0, 22.0),
        ),
        "gloss": 0.19,
        "rim_tint": 0.0,
    },
    "ipad": {
        "band": (512.0, 516.0, 202.0, 246.0),
        "cups": (
            (248.0, 476.0, 358.0, 730.0, 55.0),
            (666.0, 476.0, 776.0, 730.0, 55.0),
        ),
        "waves": (
            (433.0, 548.0, 463.0, 658.0, 15.0),
            (497.0, 510.0, 527.0, 696.0, 15.0),
            (561.0, 548.0, 591.0, 658.0, 15.0),
        ),
        "gloss": 0.25,
        "rim_tint": 0.06,
    },
    # visionOS 圆形空间图标安全区：适度收拢前景耳机轮廓并拉高顶部空间光晕，增强 3D 视差悬浮立体感。
    "vision": {
        "band": (512.0, 520.0, 186.0, 228.0),
        "cups": (
            (268.0, 484.0, 368.0, 712.0, 50.0),
            (656.0, 484.0, 756.0, 712.0, 50.0),
        ),
        "waves": (
            (438.0, 550.0, 466.0, 646.0, 14.0),
            (498.0, 516.0, 526.0, 680.0, 14.0),
            (558.0, 550.0, 586.0, 646.0, 14.0),
        ),
        "gloss": 0.28,
        "rim_tint": 0.09,
    },
}


def lerp(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t + 0.5) for i in range(3))


def _sd_round_box(x, y, box):
    left, top, right, bottom, radius = box
    cx = (left + right) * 0.5
    cy = (top + bottom) * 0.5
    hx = (right - left) * 0.5 - radius
    hy = (bottom - top) * 0.5 - radius
    dx = abs(x - cx) - hx
    dy = abs(y - cy) - hy
    return math.hypot(max(dx, 0.0), max(dy, 0.0)) + min(max(dx, dy), 0.0) - radius


def _sd_headband(x, y, band):
    cx, cy, r_in, r_out = band
    r_mid = (r_in + r_out) * 0.5
    half_thick = (r_out - r_in) * 0.5
    d_ring = abs(math.hypot(x - cx, y - cy) - r_mid) - half_thick
    return max(d_ring, y - cy)


def _coverage_level(distance, half_aa):
    if distance >= half_aa:
        return 0
    if distance <= -half_aa:
        return AA_STEPS
    ratio = 0.5 - distance / (2.0 * half_aa)
    return max(1, min(AA_STEPS - 1, round(ratio * AA_STEPS)))


@functools.cache
def shape_rows(size, profile_name="ios"):
    cfg = PROFILES[profile_name]
    band = cfg["band"]
    cups = cfg["cups"]
    waves = cfg["waves"]

    scale = SIZE / size
    # 抗锯齿半宽（1024 坐标系下的像素单位）：大屏略微柔和过渡以消除高分屏视网膜锯齿。
    half_aa = (0.72 if profile_name == "ipad" else 0.65) * scale

    min_x = min(band[0] - band[3], cups[0][0]) - half_aa - 2.0
    max_x = max(band[0] + band[3], cups[1][2]) + half_aa + 2.0
    min_y = (band[1] - band[3]) - half_aa - 2.0
    max_y = cups[0][3] + half_aa + 2.0

    wave_min_x = waves[0][0] - half_aa - 1.0
    wave_max_x = waves[2][2] + half_aa + 1.0
    wave_min_y = waves[1][1] - half_aa - 1.0
    wave_max_y = waves[1][3] + half_aa + 1.0

    col_start = max(0, int(min_x / scale) - 1)
    col_end = min(size, int(max_x / scale) + 2)

    rows = []
    for row in range(size):
        y = (row + 0.5) * scale
        if y < min_y or y > max_y:
            rows.append([(0, size, 0)])
            continue

        in_wave_y = wave_min_y <= y <= wave_max_y
        spans = []
        if col_start > 0:
            spans.append((0, col_start, 0))
        left, segment = col_start, 0

        for column in range(col_start, col_end + 1):
            code = 0
            if column < col_end:
                x = (column + 0.5) * scale
                if in_wave_y and wave_min_x <= x <= wave_max_x:
                    d_wave = min(_sd_round_box(x, y, w) for w in waves)
                    w_level = _coverage_level(d_wave, half_aa)
                    if w_level > 0:
                        code = 100 + w_level
                if code == 0:
                    d_cup = min(_sd_round_box(x, y, cups[0]), _sd_round_box(x, y, cups[1]))
                    d_band = _sd_headband(x, y, band) if y <= band[1] + half_aa else 1e6
                    h_level = _coverage_level(min(d_cup, d_band), half_aa)
                    if h_level > 0:
                        code = h_level
            if code != segment:
                spans.append((left, column, segment))
                left, segment = column, code
        spans.append((left, col_end, segment))
        if col_end < size:
            spans.append((col_end, size, 0))
        rows.append(spans)
    return rows


def _row_colors(height, colors, cfg, is_tinted):
    background = lerp(*colors, height**0.72)
    gloss_strength = 0.0 if is_tinted else cfg["gloss"]
    # 使用连续平滑的高斯泛光分布替代分段折线，消除顶部反光带的横向硬折痕。
    gloss = math.exp(-(((height - 0.10) / 0.18) ** 2))
    background = lerp(background, (216, 249, 255), gloss * gloss_strength)
    if cfg["rim_tint"] > 0 and not is_tinted:
        halo = math.exp(-((height / 0.24) ** 2))
        background = lerp(background, (230, 252, 255), halo * cfg["rim_tint"])

    mark_height = (height - 0.23) / 0.53
    reflection = lerp((250, 255, 255), colors[0], max(0.0, min(0.32, mark_height * 0.32)))
    waveform = lerp(reflection, colors[0], 0.19)
    if is_tinted:
        reflection = (255, 255, 255)
        waveform = (198, 198, 198)
    return background, reflection, waveform


def render(out_path, colors, size=SIZE, quantized=False, profile="ios"):
    if profile not in PROFILES:
        raise ValueError(f"Unsupported icon profile: {profile}")
    cfg = PROFILES[profile]
    is_tinted = colors == PALETTES["tinted"]

    def chunk(tag, data):
        c = struct.pack(">I", len(data)) + tag + data
        return c + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)

    png = bytearray(b"\x89PNG\r\n\x1a\n")
    rows = shape_rows(size, profile)

    if quantized and not is_tinted:
        # 使用 8-bit 索引调色板（42 阶垂直渐变 × 6 级抗锯齿过渡 = 252 色），配合 2x2 有序抖动消除色带断层。
        steps = 42
        palette_bytes = bytearray()
        row_triples = [_row_colors(s / (steps - 1), colors, cfg, False) for s in range(steps)]
        sub_mix = (
            lambda bg, ref, wav: bg,
            lambda bg, ref, wav: lerp(bg, ref, 0.33),
            lambda bg, ref, wav: lerp(bg, ref, 0.67),
            lambda bg, ref, wav: ref,
            lambda bg, ref, wav: lerp(bg, wav, 0.50),
            lambda bg, ref, wav: wav,
        )
        for mixer in sub_mix:
            for bg, ref, wav in row_triples:
                palette_bytes.extend(mixer(bg, ref, wav))

        code_to_sub = [0] * (100 + AA_STEPS + 1)
        for level in range(1, AA_STEPS):
            code_to_sub[level] = 1 if level < (AA_STEPS // 2) else 2
        code_to_sub[AA_STEPS] = 3
        for level in range(1, AA_STEPS):
            code_to_sub[100 + level] = 4
        code_to_sub[100 + AA_STEPS] = 5

        raw = bytearray()
        for y, spans in enumerate(rows):
            raw.append(0)
            pos = (y * (steps - 1)) / max(1, size - 1)
            base_step = min(steps - 2, int(pos))
            frac = pos - base_step
            row_odd = y & 1
            for left, right, code in spans:
                base_offset = code_to_sub[code] * steps
                c0 = base_offset + base_step
                c1 = base_offset + base_step + 1
                width = right - left
                if frac < 0.25:
                    raw.extend(bytes([c0]) * width)
                elif frac >= 0.75:
                    raw.extend(bytes([c1]) * width)
                elif frac < 0.5:
                    # 2x2 稀疏棋盘抖动：仅奇行（或偶行）的隔列混入下一阶色彩。
                    if row_odd:
                        pair = bytes((c0, c1)) if (left & 1) == 0 else bytes((c1, c0))
                        raw.extend(pair * (width // 2))
                        if width & 1:
                            raw.append(pair[0])
                    else:
                        raw.extend(bytes([c0]) * width)
                else:
                    pair = bytes((c0, c1)) if ((left ^ row_odd) & 1) == 0 else bytes((c1, c0))
                    raw.extend(pair * (width // 2))
                    if width & 1:
                        raw.append(pair[0])

        png += chunk(b"IHDR", struct.pack(">IIBBBBB", size, size, 8, 3, 0, 0, 0))
        png += chunk(b"PLTE", bytes(palette_bytes))
        png += chunk(b"IDAT", zlib.compress(raw, 9))
        png += chunk(b"IEND", b"")
        Path(out_path).write_bytes(png)
        return

    raw = bytearray()
    for y, spans in enumerate(rows):
        raw.append(0)
        bg, ref, wav = _row_colors(y / size, colors, cfg, is_tinted)
        code_pixels = [b""] * (100 + AA_STEPS + 1)
        code_pixels[0] = bytes(bg)
        code_pixels[AA_STEPS] = bytes(ref)
        code_pixels[100 + AA_STEPS] = bytes(wav)
        for left, right, code in spans:
            px = code_pixels[code]
            if not px:
                if code > 100:
                    px = bytes(lerp(bg, wav, (code - 100) / AA_STEPS))
                else:
                    px = bytes(lerp(bg, ref, code / AA_STEPS))
                code_pixels[code] = px
            raw.extend(px * (right - left))
    png += chunk(b"IHDR", struct.pack(">IIBBBBB", size, size, 8, 2, 0, 0, 0))
    png += chunk(b"IDAT", zlib.compress(raw, 9))
    png += chunk(b"IEND", b"")
    Path(out_path).write_bytes(png)


def preview(root, name, palette):
    # App 内图标选择器改由 SwiftUI 实时渐变矢量渲染，清理遗留预览包体。
    image_set = root / f"IconPreview-{name}.imageset"
    if image_set.exists():
        for f in image_set.iterdir():
            f.unlink()
        image_set.rmdir()


def variants(root):
    # 六组配色，编号与 App 选择器共用同一排列规则；同时为 iPhone 与 iPad 生成独立图标变体。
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
    contents_json = json.dumps(contents) + "\n"
    for index in range(129):
        family = index // 22
        tone = index % 22
        start, end = groups[family]
        hue = start + (end - start) * (tone % 11) / 10
        saturation = 0.74 if tone < 11 else 0.47
        low = colorsys.hsv_to_rgb(hue, saturation, 0.36 if tone < 11 else 0.30)
        high = colorsys.hsv_to_rgb((hue + 0.055) % 1.0, saturation * 0.82, 0.58 if tone < 11 else 0.55)
        palette = tuple(tuple(round(channel * 255) for channel in color) for color in (low, high))

        for prefix, profile in (("PodIcon", "ios"), ("PodIconPad", "ipad")):
            name = f"{prefix}{index + 1:03}"
            icon = root / f"{name}.appiconset"
            icon.mkdir(exist_ok=True)
            (icon / "Contents.json").write_text(contents_json, encoding="utf-8")
            render(icon / "icon-1024.png", palette, quantized=True, profile=profile)
            preview(root, name, palette)
    print("Generated 129 iOS + 129 iPad quantized alternate app icons.")


def _write_png(out_path, size, color_type, raw_bytes):
    def chunk(tag, data):
        c = struct.pack(">I", len(data)) + tag + data
        return c + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)

    png = bytearray(b"\x89PNG\r\n\x1a\n")
    png += chunk(b"IHDR", struct.pack(">IIBBBBB", size, size, 8, color_type, 0, 0, 0))
    png += chunk(b"IDAT", zlib.compress(raw_bytes, 9))
    png += chunk(b"IEND", b"")
    Path(out_path).write_bytes(png)


def render_vision_stack(assets_dir, colors=None, size=SIZE):
    """生成 visionOS 专用 AppIcon.solidimagestack（不透明渐变 Back 层 + 透明底浮雕 Front 层）。"""
    palette = colors or PALETTES["ocean"]
    cfg = PROFILES["vision"]
    assets_root = Path(assets_dir)
    stack_dir = assets_root / "AppIcon.solidimagestack"
    front_imageset = stack_dir / "Front.solidimagestacklayer" / "Content.imageset"
    back_imageset = stack_dir / "Back.solidimagestacklayer" / "Content.imageset"
    front_imageset.mkdir(parents=True, exist_ok=True)
    back_imageset.mkdir(parents=True, exist_ok=True)

    meta_info = {"author": "xcode", "version": 1}
    (assets_root / "Contents.json").write_text(json.dumps({"info": meta_info}, indent=2) + "\n", encoding="utf-8")
    (stack_dir / "Contents.json").write_text(
        json.dumps(
            {
                "info": meta_info,
                "layers": [
                    {"filename": "Front.solidimagestacklayer"},
                    {"filename": "Back.solidimagestacklayer"},
                ],
            },
            indent=2,
        )
        + "\n",
        encoding="utf-8",
    )
    for layer_dir, filename in (
        (stack_dir / "Front.solidimagestacklayer", "Front.png"),
        (stack_dir / "Back.solidimagestacklayer", "Back.png"),
    ):
        (layer_dir / "Contents.json").write_text(json.dumps({"info": meta_info}, indent=2) + "\n", encoding="utf-8")
        (layer_dir / "Content.imageset" / "Contents.json").write_text(
            json.dumps(
                {
                    "images": [{"filename": filename, "idiom": "vision", "scale": "2x"}],
                    "info": meta_info,
                },
                indent=2,
            )
            + "\n",
            encoding="utf-8",
        )

    # 1. Back 层：纯 24-bit RGB（无 Alpha 通道），严格符合 visionOS 底层不透明要求。
    back_raw = bytearray()
    for y in range(size):
        back_raw.append(0)
        bg, _, _ = _row_colors(y / size, palette, cfg, False)
        back_raw.extend(bytes(bg) * size)
    _write_png(back_imageset / "Back.png", size, 2, back_raw)

    # 2. Front 层：32-bit RGBA 透明前景，仅绘制耳机与中央声波，形成空间视差浮雕。
    rows = shape_rows(size, "vision")
    front_raw = bytearray()
    transparent = b"\x00\x00\x00\x00"
    for y, spans in enumerate(rows):
        front_raw.append(0)
        _, ref, wav = _row_colors(y / size, palette, cfg, False)
        for left, right, code in spans:
            width = right - left
            if code == 0:
                front_raw.extend(transparent * width)
            elif code > 100:
                alpha = round(((code - 100) / AA_STEPS) * 255)
                front_raw.extend(bytes((wav[0], wav[1], wav[2], alpha)) * width)
            else:
                alpha = round((code / AA_STEPS) * 255)
                front_raw.extend(bytes((ref[0], ref[1], ref[2], alpha)) * width)
    _write_png(front_imageset / "Front.png", size, 6, front_raw)
    print(f"Generated visionOS 3D AppIcon.solidimagestack at: {stack_dir}")


def main():
    parser = argparse.ArgumentParser(description="生成 PodsStats iOS / iPad / Watch / visionOS 应用图标")
    parser.add_argument("--variants", metavar="ASSETS_DIR", help="批量生成全部 129 款 iOS 与 iPad 备用图标")
    parser.add_argument("--vision-stack", metavar="ASSETS_DIR", help="生成 visionOS 专用 AppIcon.solidimagestack")
    parser.add_argument("--profile", choices=tuple(PROFILES.keys()), default="ios", help="图标构图规格（ios / ipad / vision）")
    parser.add_argument("output", nargs="?", help="输出 PNG 文件路径")
    parser.add_argument("palette", nargs="?", default="ocean", help="内置配色名称")
    args = parser.parse_args()

    if args.variants:
        variants(Path(args.variants))
        return
    if args.vision_stack:
        render_vision_stack(Path(args.vision_stack), PALETTES[args.palette])
        return
    if not args.output:
        parser.error("必须指定输出文件路径或使用 --variants / --vision-stack")
    render(args.output, PALETTES[args.palette], profile=args.profile)
    print(f"Icon written ({args.profile}): {args.output}")


if __name__ == "__main__":
    main()
