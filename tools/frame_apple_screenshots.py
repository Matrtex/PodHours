#!/usr/bin/env python3
"""将 Xcode 模拟器原始截图渲染为 iPhone 18 Pro Max、iPhone Duo 阔折叠、iPad Pro 13-inch (M5)、iPod touch 与 Apple Watch Ultra 3 双色硬件外框。"""

from __future__ import annotations

import argparse
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter


def _linear_gradient(
    w: int,
    h: int,
    stops: list[tuple[float, tuple[int, int, int, int]]],
    horizontal: bool = True,
) -> Image.Image:
    strip = Image.new("RGBA", (w if horizontal else 1, 1 if horizontal else h))
    px = strip.load()
    length = w if horizontal else h
    for i in range(length):
        t = i / max(1, length - 1)
        c = stops[-1][1]
        for idx in range(len(stops) - 1):
            t0, c0 = stops[idx]
            t1, c1 = stops[idx + 1]
            if t0 <= t <= t1:
                k = (t - t0) / max(1e-6, t1 - t0)
                c = tuple(round(c0[m] + (c1[m] - c0[m]) * k) for m in range(4))
                break
        px[i if horizontal else 0, 0 if horizontal else i] = c
    return strip.resize((w, h), Image.Resampling.BILINEAR)


def _palette(kind: str, is_light: bool) -> dict:
    # 严格遵守：浅色模式下 Mac/iPad 银白、iPhone 冰川蓝、Watch 原色钛银；深色模式下统一深空灰/深空黑。
    if not is_light:
        return {
            "name": "Space Gray",
            "shadow_1": (8, 10, 14, 136),
            "shadow_2": (8, 10, 14, 68),
            "btn_fill": (122, 128, 138, 255),
            "btn_hi": (208, 214, 224, 215),
            "accent_btn": (108, 114, 124, 255),
            "stops": [
                (0.00, (196, 202, 212, 255)),
                (0.04, (114, 120, 130, 255)),
                (0.20, (142, 148, 158, 255)),
                (0.50, (160, 166, 176, 255)),
                (0.80, (140, 146, 156, 255)),
                (0.96, (110, 116, 126, 255)),
                (1.00, (192, 198, 208, 255)),
            ],
            "outer_hi": (230, 234, 242, 168),
            "inner_edge": (74, 78, 86, 165),
        }
    if kind in ("iphone", "duo"):
        return {
            "name": "Glacier Blue",
            "shadow_1": (10, 24, 46, 118),
            "shadow_2": (8, 20, 40, 56),
            "btn_fill": (118, 162, 208, 255),
            "btn_hi": (210, 232, 252, 225),
            "accent_btn": (106, 150, 196, 255),
            "stops": [
                (0.00, (194, 222, 248, 255)),
                (0.03, (118, 162, 208, 255)),
                (0.20, (148, 188, 226, 255)),
                (0.50, (166, 202, 236, 255)),
                (0.80, (144, 184, 222, 255)),
                (0.97, (112, 156, 202, 255)),
                (1.00, (190, 218, 246, 255)),
            ],
            "outer_hi": (232, 244, 255, 175),
            "inner_edge": (74, 112, 150, 155),
        }
    return {
        "name": "Silver Aluminum",
        "shadow_1": (18, 28, 42, 108),
        "shadow_2": (16, 24, 38, 48),
        "btn_fill": (186, 194, 206, 255),
        "btn_hi": (244, 248, 254, 230),
        "accent_btn": (222, 122, 62, 255),
        "stops": [
            (0.00, (240, 244, 250, 255)),
            (0.04, (194, 202, 212, 255)),
            (0.22, (224, 230, 238, 255)),
            (0.50, (238, 242, 248, 255)),
            (0.78, (218, 224, 232, 255)),
            (0.96, (186, 194, 204, 255)),
            (1.00, (236, 240, 246, 255)),
        ],
        "outer_hi": (255, 255, 255, 210),
        "inner_edge": (132, 140, 152, 155),
    }


def _make_base_shell(
    scr_w: int,
    scr_h: int,
    bezel: int,
    frame_thickness: int,
    scr_r: int,
    pad_x: int,
    pad_top: int,
    pad_bot: int,
    pal: dict,
) -> tuple[Image.Image, int, int, int, int, int, int]:
    glass_w, glass_h = scr_w + bezel * 2, scr_h + bezel * 2
    body_w, body_h = glass_w + frame_thickness * 2, glass_h + frame_thickness * 2
    glass_r, body_r = scr_r + bezel, scr_r + bezel + frame_thickness
    W, H = body_w + pad_x * 2, body_h + pad_top + pad_bot

    canvas = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    bx, by = (W - body_w) // 2, pad_top

    shadow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    sd = ImageDraw.Draw(shadow)
    sd.rounded_rectangle((bx + 12, by + 24, bx + body_w - 12, by + body_h + 34), radius=body_r, fill=pal["shadow_1"])
    sd.rounded_rectangle((bx - 4, by + 10, bx + body_w + 4, by + body_h + 16), radius=body_r + 4, fill=pal["shadow_2"])
    canvas.alpha_composite(shadow.filter(ImageFilter.GaussianBlur(radius=30)))

    grad = _linear_gradient(body_w, body_h, pal["stops"], horizontal=True)
    mask = Image.new("L", (body_w, body_h), 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, body_w - 1, body_h - 1), radius=body_r, fill=255)
    body_layer = Image.new("RGBA", (body_w, body_h), (0, 0, 0, 0))
    body_layer.paste(grad, (0, 0), mask)
    canvas.alpha_composite(body_layer, (bx, by))

    rim = ImageDraw.Draw(canvas)
    rim.rounded_rectangle(
        (bx + 2, by + 2, bx + body_w - 3, by + body_h - 3), radius=body_r - 2, outline=pal["outer_hi"], width=3
    )
    rim.rounded_rectangle(
        (
            bx + frame_thickness - 2,
            by + frame_thickness - 2,
            bx + body_w - frame_thickness + 1,
            by + body_h - frame_thickness + 1,
        ),
        radius=glass_r + 2,
        outline=pal["inner_edge"],
        width=2,
    )
    gx, gy = bx + frame_thickness, by + frame_thickness
    rim.rounded_rectangle((gx, gy, gx + glass_w - 1, gy + glass_h - 1), radius=glass_r, fill=(10, 12, 16, 255))
    return canvas, bx, by, body_w, body_h, gx + bezel, gy + bezel


def wrap_iphone(src: Path, dst: Path, is_light: bool, target_w: int = 560) -> None:
    raw = Image.open(src).convert("RGBA")
    scr_w = 1200
    scr_h = round(scr_w * (raw.height / raw.width))
    content = raw.resize((scr_w, scr_h), Image.Resampling.LANCZOS)
    pal = _palette("iphone", is_light)
    scr_r = 132
    canvas, bx, by, body_w, body_h, sx, sy = _make_base_shell(scr_w, scr_h, 26, 19, scr_r, 84, 48, 88, pal)

    # 侧边物理按键
    draw = ImageDraw.Draw(canvas)
    for top_y, h_btn in [(by + 420, 74), (by + 545, 148), (by + 725, 148)]:
        draw.rounded_rectangle((bx - 9, top_y, bx + 4, top_y + h_btn), radius=5, fill=pal["btn_fill"])
    draw.rounded_rectangle((bx + body_w - 4, by + 590, bx + body_w + 9, by + 800), radius=5, fill=pal["btn_fill"])
    draw.rounded_rectangle((bx + body_w - 4, by + 1540, bx + body_w + 4, by + 1760), radius=3, fill=pal["accent_btn"])

    # 平滑遮盖原始胶囊灵动岛并用更精巧的 iPhone 18 Pro Max 紧凑灵动岛替代
    px_c = content.load()
    x0, x1 = int(scr_w * 0.348), int(scr_w * 0.652)
    y0, y1 = int(scr_h * 0.012), int(scr_h * 0.056)
    for yy in range(y0, y1):
        cl, cr = px_c[max(0, x0 - 10), yy], px_c[min(scr_w - 1, x1 + 10), yy]
        for xx in range(x0, x1):
            t = (xx - x0) / max(1, x1 - x0 - 1)
            px_c[xx, yy] = tuple(round(cl[m] + (cr[m] - cl[m]) * t) for m in range(3)) + (255,)

    mask = Image.new("L", (scr_w, scr_h), 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, scr_w - 1, scr_h - 1), radius=scr_r, fill=255)
    canvas.paste(content, (sx, sy), mask)

    di_w, di_h = 236, 74
    di_x, di_y = sx + (scr_w - di_w) // 2, sy + 88 - di_h // 2
    draw.rounded_rectangle((di_x, di_y, di_x + di_w, di_y + di_h), radius=di_h // 2, fill=(5, 7, 10, 255))
    cam_cx, cam_cy = di_x + di_w - 40, di_y + di_h // 2
    draw.ellipse((cam_cx - 14, cam_cy - 14, cam_cx + 14, cam_cy + 14), fill=(18, 24, 38, 255))
    draw.ellipse((cam_cx - 6, cam_cy - 6, cam_cx + 6, cam_cy + 6), fill=(62, 98, 158, 210))
    draw.rounded_rectangle((sx, sy, sx + scr_w - 1, sy + scr_h - 1), radius=scr_r, outline=(255, 255, 255, 36), width=2)

    out_h = round(target_w * canvas.height / canvas.width)
    dst.parent.mkdir(parents=True, exist_ok=True)
    canvas.resize((target_w, out_h), Image.Resampling.LANCZOS).save(dst, optimize=True)


def wrap_ipad(src: Path, dst: Path, is_light: bool, target_w: int = 860) -> None:
    raw = Image.open(src).convert("RGBA")
    scr_w = 1380
    scr_h = round(scr_w * (raw.height / raw.width))
    content = raw.resize((scr_w, scr_h), Image.Resampling.LANCZOS)
    pal = _palette("ipad", is_light)
    scr_r = 46
    canvas, bx, by, body_w, body_h, sx, sy = _make_base_shell(scr_w, scr_h, 38, 14, scr_r, 64, 44, 72, pal)

    draw = ImageDraw.Draw(canvas)
    # 顶部电源键 + 侧边音量键
    draw.rounded_rectangle((bx + body_w - 130, by - 5, bx + body_w - 58, by + 4), radius=3, fill=pal["btn_fill"])
    draw.rounded_rectangle((bx + body_w - 4, by + 95, bx + body_w + 5, by + 160), radius=3, fill=pal["btn_fill"])
    draw.rounded_rectangle((bx + body_w - 4, by + 178, bx + body_w + 5, by + 243), radius=3, fill=pal["btn_fill"])

    mask = Image.new("L", (scr_w, scr_h), 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, scr_w - 1, scr_h - 1), radius=scr_r, fill=255)
    canvas.paste(content, (sx, sy), mask)

    # 顶部居中前摄孔点缀（窄黑边框内居中）
    cam_x, cam_y = sx + scr_w // 2, sy - 19
    draw.ellipse((cam_x - 8, cam_y - 8, cam_x + 8, cam_y + 8), fill=(18, 24, 34, 255))
    draw.ellipse((cam_x - 3, cam_y - 3, cam_x + 3, cam_y + 3), fill=(54, 92, 148, 200))
    draw.rounded_rectangle((sx, sy, sx + scr_w - 1, sy + scr_h - 1), radius=scr_r, outline=(255, 255, 255, 32), width=2)

    out_h = round(target_w * canvas.height / canvas.width)
    dst.parent.mkdir(parents=True, exist_ok=True)
    canvas.resize((target_w, out_h), Image.Resampling.LANCZOS).save(dst, optimize=True)


def wrap_watch(src: Path, dst: Path, is_light: bool, target_w: int = 380) -> None:
    raw = Image.open(src).convert("RGBA")
    scr_w = 520
    scr_h = round(scr_w * (raw.height / raw.width))
    content = raw.resize((scr_w, scr_h), Image.Resampling.LANCZOS)
    pal = _palette("watch", is_light)
    scr_r = 114
    canvas, bx, by, body_w, body_h, sx, sy = _make_base_shell(scr_w, scr_h, 36, 30, scr_r, 82, 48, 72, pal)

    draw = ImageDraw.Draw(canvas)
    # 表壳右测表冠护肩、数码表冠与侧边按钮；左侧 Ultra 橙色/深空灰 Action 按钮
    draw.rounded_rectangle((bx - 12, by + 220, bx + 4, by + 350), radius=6, fill=pal["accent_btn"])
    draw.rounded_rectangle((bx + body_w - 8, by + 165, bx + body_w + 26, by + 315), radius=10, fill=pal["btn_fill"])
    draw.rounded_rectangle((bx + body_w + 18, by + 180, bx + body_w + 34, by + 300), radius=6, fill=pal["btn_hi"])
    draw.rounded_rectangle((bx + body_w - 4, by + 365, bx + body_w + 14, by + 485), radius=6, fill=pal["btn_fill"])

    mask = Image.new("L", (scr_w, scr_h), 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, scr_w - 1, scr_h - 1), radius=scr_r, fill=255)
    canvas.paste(content, (sx, sy), mask)
    draw.rounded_rectangle((sx, sy, sx + scr_w - 1, sy + scr_h - 1), radius=scr_r, outline=(255, 255, 255, 42), width=2)

    out_h = round(target_w * canvas.height / canvas.width)
    dst.parent.mkdir(parents=True, exist_ok=True)
    canvas.resize((target_w, out_h), Image.Resampling.LANCZOS).save(dst, optimize=True)


def wrap_iphone_duo(src: Path, dst: Path, is_light: bool, target_w: int = 920) -> None:
    """渲染 2026 款 iPhone Duo 阔折叠屏展开态（浅色冰川蓝 / 深色深空灰 · 5 级钛金属超薄中框 + 铰链盖 + Touch ID 键）。"""
    raw = Image.open(src).convert("RGBA")
    # XCUITest 横屏截图原始 framebuffer 为顺时针 90° 竖放，按无损逆时针 90° 摆正为标准横屏阔折叠画幅
    if raw.height > raw.width:
        raw = raw.transpose(Image.Transpose.ROTATE_90)
    scr_w = 1520
    scr_h = round(scr_w * (raw.height / raw.width))
    content = raw.resize((scr_w, scr_h), Image.Resampling.LANCZOS)
    pal = _palette("duo", is_light)
    scr_r = 54
    canvas, bx, by, body_w, body_h, sx, sy = _make_base_shell(scr_w, scr_h, 28, 16, scr_r, 66, 48, 76, pal)

    draw = ImageDraw.Draw(canvas)
    mid_x = bx + body_w // 2
    draw.rounded_rectangle((mid_x - 36, by - 4, mid_x + 36, by + 16), radius=5, fill=pal["btn_fill"])
    draw.rounded_rectangle((mid_x - 36, by + body_h - 16, mid_x + 36, by + body_h + 4), radius=5, fill=pal["btn_fill"])
    draw.rounded_rectangle((bx + body_w - 170, by - 6, bx + body_w - 86, by + 4), radius=4, fill=pal["btn_hi"])
    draw.rounded_rectangle((bx + body_w - 4, by + 130, bx + body_w + 6, by + 204), radius=4, fill=pal["btn_fill"])
    draw.rounded_rectangle((bx + body_w - 4, by + 224, bx + body_w + 6, by + 298), radius=4, fill=pal["btn_fill"])

    mask = Image.new("L", (scr_w, scr_h), 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, scr_w - 1, scr_h - 1), radius=scr_r, fill=255)
    canvas.paste(content, (sx, sy), mask)

    crease = Image.new("RGBA", (scr_w, scr_h), (0, 0, 0, 0))
    cd = ImageDraw.Draw(crease)
    cx = scr_w // 2
    cd.rectangle((cx - 8, 0, cx - 1, scr_h), fill=(0, 0, 0, 11))
    cd.rectangle((cx, 0, cx + 8, scr_h), fill=(255, 255, 255, 10))
    canvas.alpha_composite(crease.filter(ImageFilter.GaussianBlur(radius=5)), (sx, sy))

    # 右半展开屏顶部超微打孔前摄（避开右上角电池图标）
    cam_x, cam_y = sx + int(scr_w * 0.75), sy + 24
    draw.ellipse((cam_x - 9, cam_y - 9, cam_x + 9, cam_y + 9), fill=(12, 16, 22, 240))
    draw.ellipse((cam_x - 4, cam_y - 4, cam_x + 4, cam_y + 4), fill=(58, 96, 152, 210))
    draw.rounded_rectangle((sx, sy, sx + scr_w - 1, sy + scr_h - 1), radius=scr_r, outline=(255, 255, 255, 36), width=2)

    out_h = round(target_w * canvas.height / canvas.width)
    dst.parent.mkdir(parents=True, exist_ok=True)
    canvas.resize((target_w, out_h), Image.Resampling.LANCZOS).save(dst, optimize=True)


def wrap_ipod_touch(src: Path, dst: Path, is_light: bool, target_w: int = 440) -> None:
    """渲染经典 iPod touch（第 7 代）铝金属机身与物理圆形 Home 键外壳（浅色银白 / 深色深空灰）。"""
    raw = Image.open(src).convert("RGBA")
    scr_w = 720
    # 若源图来自全面屏机型（纵横比 > 1.85），先去掉顶部灵动岛留白与底部 Home 条，完整保留导航栏和 TabBar
    if raw.height / raw.width > 1.85:
        raw = raw.crop((0, round(raw.height * 0.055), raw.width, round(raw.height * 0.968)))
    scr_h = round(scr_w * (1136 / 640))
    content = raw.resize((scr_w, scr_h), Image.Resampling.LANCZOS)

    pal = _palette("ipad", is_light)
    forehead, chin, side_bezel, frame_t = 148, 154, 46, 16
    glass_w, glass_h = scr_w + side_bezel * 2, scr_h + forehead + chin
    body_w, body_h = glass_w + frame_t * 2, glass_h + frame_t * 2
    body_r, glass_r = 96, 82
    pad_x, pad_top, pad_bot = 68, 44, 72
    W, H = body_w + pad_x * 2, body_h + pad_top + pad_bot

    canvas = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    bx, by = (W - body_w) // 2, pad_top
    shadow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    sd = ImageDraw.Draw(shadow)
    sd.rounded_rectangle((bx + 10, by + 22, bx + body_w - 10, by + body_h + 30), radius=body_r, fill=pal["shadow_1"])
    canvas.alpha_composite(shadow.filter(ImageFilter.GaussianBlur(radius=26)))

    grad = _linear_gradient(body_w, body_h, pal["stops"], horizontal=True)
    bmask = Image.new("L", (body_w, body_h), 0)
    ImageDraw.Draw(bmask).rounded_rectangle((0, 0, body_w - 1, body_h - 1), radius=body_r, fill=255)
    body_layer = Image.new("RGBA", (body_w, body_h), (0, 0, 0, 0))
    body_layer.paste(grad, (0, 0), bmask)
    canvas.alpha_composite(body_layer, (bx, by))

    draw = ImageDraw.Draw(canvas)
    draw.rounded_rectangle((bx + body_w - 140, by - 6, bx + body_w - 72, by + 4), radius=3, fill=pal["btn_fill"])
    draw.rounded_rectangle((bx - 6, by + 240, bx + 4, by + 320), radius=3, fill=pal["btn_fill"])
    draw.rounded_rectangle((bx - 6, by + 340, bx + 4, by + 420), radius=3, fill=pal["btn_fill"])

    gx, gy = bx + frame_t, by + frame_t
    panel_fill = (246, 248, 252, 255) if is_light else (12, 14, 18, 255)
    draw.rounded_rectangle((gx, gy, gx + glass_w - 1, gy + glass_h - 1), radius=glass_r, fill=panel_fill)
    draw.rounded_rectangle(
        (bx + 2, by + 2, bx + body_w - 3, by + body_h - 3), radius=body_r - 2, outline=pal["outer_hi"], width=3
    )

    cam_cx, cam_cy = gx + glass_w // 2, gy + forehead // 2
    draw.ellipse((cam_cx - 10, cam_cy - 10, cam_cx + 10, cam_cy + 10), fill=(20, 24, 34, 255))
    draw.ellipse((cam_cx - 4, cam_cy - 4, cam_cx + 4, cam_cy + 4), fill=(64, 102, 162, 220))

    sx, sy = gx + side_bezel, gy + forehead
    canvas.paste(content, (sx, sy))
    draw.rectangle((sx, sy, sx + scr_w - 1, sy + scr_h - 1), outline=(120, 128, 140, 90), width=2)

    hx, hy = gx + glass_w // 2, sy + scr_h + chin // 2
    home_fill = (234, 238, 244, 255) if is_light else (22, 24, 30, 255)
    home_ring = (176, 184, 198, 220) if is_light else (86, 92, 106, 210)
    draw.ellipse((hx - 48, hy - 48, hx + 48, hy + 48), fill=home_fill, outline=home_ring, width=4)
    draw.rounded_rectangle((hx - 15, hy - 15, hx + 15, hy + 15), radius=5, outline=home_ring, width=3)

    out_h = round(target_w * canvas.height / canvas.width)
    dst.parent.mkdir(parents=True, exist_ok=True)
    canvas.resize((target_w, out_h), Image.Resampling.LANCZOS).save(dst, optimize=True)


def main() -> None:
    parser = argparse.ArgumentParser(description="批量为 iOS / iPad / Watch Simulator 原始截屏套上对应双外观硬件外壳")
    parser.add_argument("raw_dir", type=Path, help="包含 ios-*.png、ipad-*.png、watch-*.png 的目录")
    parser.add_argument(
        "--out-root", type=Path, default=Path(__file__).resolve().parent.parent / "docs" / "images" / "screenshots"
    )
    args = parser.parse_args()

    for sub, prefix, fn in (
        ("ios", "ios-", wrap_iphone),
        ("duo", "duo-", wrap_iphone_duo),
        ("ipad", "ipad-", wrap_ipad),
        ("touch", "touch-", wrap_ipod_touch),
        ("watch", "watch-", wrap_watch),
    ):
        files = sorted(args.raw_dir.glob(f"{prefix}*.png"))
        if not files:
            continue
        out_dir = args.out_root / sub
        out_dir.mkdir(parents=True, exist_ok=True)
        for old in out_dir.glob("*.png"):
            old.unlink()
        for src in files:
            is_light = src.name.endswith("-light.png")
            fn(src, out_dir / src.name, is_light=is_light)
            print(f"[OK] {sub}/{src.name}")


if __name__ == "__main__":
    main()
