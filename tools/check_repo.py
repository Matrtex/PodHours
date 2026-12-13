#!/usr/bin/env python3
"""仓库基础静态检查：校验版本号同步、Web/Desktop JS 语法、资源清单与本地化格式。"""

from __future__ import annotations

import argparse
import json
import py_compile
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
WEB_DIR = ROOT / "server" / "web"
PHOTOS_DIR = WEB_DIR / "device-photos"


def collect_versions() -> dict[str, set[str]]:
    versions: dict[str, set[str]] = {}

    project_yml = (ROOT / "project.yml").read_text(encoding="utf-8")
    swift_vers = set(
        re.findall(r'(?:CFBundleShortVersionString|MARKETING_VERSION):\s*"([^"]+)"', project_yml)
    )
    versions["project.yml"] = swift_vers

    pkg = json.loads((ROOT / "desktop" / "package.json").read_text(encoding="utf-8"))
    versions["desktop/package.json"] = {str(pkg.get("version", "")).strip()}

    lock = json.loads((ROOT / "desktop" / "package-lock.json").read_text(encoding="utf-8"))
    versions["desktop/package-lock.json"] = {
        lock.get("version", ""), lock.get("packages", {}).get("", {}).get("version", ""),
    }

    index = (WEB_DIR / "index.html").read_text(encoding="utf-8")
    versions["server/web/index.html"] = set(re.findall(r'<span class="footer-version">v([^<]+)</span>', index))

    gradle = (ROOT / "android" / "build.gradle").read_text(encoding="utf-8")
    m = re.search(r"ext\.podHoursVersionName\s*=\s*['\"]([^'\"]+)['\"]", gradle)
    versions["android/build.gradle"] = {m.group(1).strip() if m else ""}

    hm_app = (ROOT / "harmonyos" / "AppScope" / "app.json5").read_text(encoding="utf-8")
    hm_m = re.search(r'"versionName"\s*:\s*"([^"]+)"', hm_app)
    versions["harmonyos/AppScope/app.json5"] = {hm_m.group(1).strip() if hm_m else ""}

    hm_entry = (ROOT / "harmonyos" / "entry" / "oh-package.json5").read_text(encoding="utf-8")
    hme_m = re.search(r'"version"\s*:\s*"([^"]+)"', hm_entry)
    versions["harmonyos/entry/oh-package.json5"] = {hme_m.group(1).strip() if hme_m else ""}
    return versions


def check_versions(expected_version: str | None = None) -> str:
    versions = collect_versions()
    all_vals: set[str] = set()
    for src, vals in versions.items():
        if len(vals) != 1 or "" in vals:
            raise SystemExit(f"版本号读取异常 ({src}): {vals}")
        all_vals |= vals
    if len(all_vals) != 1:
        detail = ", ".join(f"{k}={next(iter(v))}" for k, v in versions.items())
        raise SystemExit(f"各端版本号不一致: {detail}")
    current = next(iter(all_vals))
    if expected_version and current != expected_version:
        raise SystemExit(
            f"发布版本号 ({expected_version}) 与仓库内版本号 ({current}) 不一致，请先同步 Apple、Android、桌面和网页版本。"
        )
    print(f"[OK] 全端版本号一致: {current}")
    return current


def check_js_syntax() -> None:
    targets = sorted(WEB_DIR.glob("*.js")) + [
        ROOT / "desktop" / "main.cjs",
        ROOT / "desktop" / "preload.cjs",
        ROOT / "desktop" / "local-ai.cjs",
        ROOT / "harmonyos" / "scripts" / "sync-web-assets.mjs",
    ]
    for path in targets:
        res = subprocess.run(["node", "--check", str(path)], capture_output=True, text=True)
        if res.returncode != 0:
            raise SystemExit(f"JS 语法错误 ({path.relative_to(ROOT)}):\n{res.stderr}")
    print(f"[OK] JS 语法检查通过 ({len(targets)} 个文件)")


def check_python_syntax() -> None:
    for py_file in (ROOT / "server" / "leaderboard.py", ROOT / "tools" / "build_pages.py"):
        py_compile.compile(str(py_file), doraise=True)
    print("[OK] Python 语法检查通过 (server/leaderboard.py, tools/build_pages.py)")


def check_pages_export() -> None:
    from tempfile import TemporaryDirectory
    import build_pages

    with TemporaryDirectory(prefix="podhours-pages-check-") as tmp:
        out = build_pages.build_site(Path(tmp), base_path="/PodHours-PodsStats")
        for rel in (
            "index.html",
            "404.html",
            ".nojekyll",
            "catalog/index.html",
            "tools/index.html",
            "leaderboard/index.html",
            "assets/app.js",
        ):
            if not (out / rel).is_file():
                raise SystemExit(f"GitHub Pages 导出缺少必需文件: {rel}")
        html_text = (out / "index.html").read_text(encoding="utf-8")
        if 'href="/PodHours-PodsStats/catalog"' not in html_text or 'src="/PodHours-PodsStats/assets/app.js"' not in html_text:
            raise SystemExit("GitHub Pages 导出未正确改写子路径前缀")

    with TemporaryDirectory(prefix="podhours-pages-custom-") as tmp:
        custom_out = build_pages.build_site(
            Path(tmp),
            base_path="",
            site_origin="https://podhours.daipai.dev",
            api_origin="https://podhours.daipai.dev",
            api_fallback="https://api.podhours.daipai.dev",
        )
        custom_html = (custom_out / "index.html").read_text(encoding="utf-8")
        if (
            'href="/catalog"' not in custom_html
            or 'src="/assets/app.js"' not in custom_html
            or 'content="https://api.podhours.daipai.dev"' not in custom_html
        ):
            raise SystemExit("GitHub Pages 自定义根域名导出校验失败")
    print("[OK] GitHub Pages 静态导出校验通过")


def check_catalog_and_assets() -> None:
    photos = json.loads((WEB_DIR / "device-photos.json").read_text(encoding="utf-8"))
    required_keys = {"file", "author", "license", "source", "licenseURL"}
    for model_name, meta in photos.items():
        if not isinstance(meta, dict) or set(meta.keys()) != required_keys:
            raise SystemExit(f"device-photos.json 字段异常: {model_name}")
        for url_key in ("source", "licenseURL"):
            if not str(meta[url_key]).startswith("https://"):
                raise SystemExit(f"device-photos.json URL 非法 ({model_name}.{url_key}): {meta[url_key]}")
        photo_file = PHOTOS_DIR / meta["file"]
        if not photo_file.is_file():
            raise SystemExit(f"缺少设备照片文件: {photo_file.relative_to(ROOT)}")

    photo_name_re = re.compile(r"^[a-z0-9_-]+\.(?:webp|png|jpe?g)$", re.IGNORECASE)
    photo_files = sorted(p.name for p in PHOTOS_DIR.iterdir() if p.is_file())
    for fn in photo_files:
        if not photo_name_re.match(fn):
            raise SystemExit(f"设备照片文件名不符合路由白名单规则: {fn}")

    specs = json.loads((WEB_DIR / "device-specs.json").read_text(encoding="utf-8"))
    valid_forms = set(specs.get("categories", {}).keys())
    if not valid_forms:
        raise SystemExit("device-specs.json 缺少 categories 定义")

    for cat, info in specs["categories"].items():
        dp = info.get("defaultPhoto", "")
        if not (PHOTOS_DIR / dp).is_file():
            raise SystemExit(f"device-specs.json 默认分类图缺失 ({cat}): {dp}")
    for bf, fn in specs.get("brandFormPhotos", {}).items():
        if not (PHOTOS_DIR / fn).is_file():
            raise SystemExit(f"device-specs.json 品牌分类图缺失 ({bf}): {fn}")

    model_count = 0
    for ln, raw in enumerate((WEB_DIR / "headphone-models.txt").read_text(encoding="utf-8").splitlines(), 1):
        line = raw.strip()
        if not line or line.startswith("#"):
            continue
        parts = line.split("|")
        if len(parts) != 3:
            raise SystemExit(f"headphone-models.txt 第 {ln} 行格式错误: {line}")
        form = parts[1].strip()
        if form not in valid_forms:
            raise SystemExit(f"headphone-models.txt 第 {ln} 行包含未知分类: {form}")
        model_count += sum(1 for item in parts[2].split("/") if item.strip())

    print(
        f"[OK] 资源清单与设备目录检查通过 ({model_count} 款设备 / {len(valid_forms)} 个分类 / {len(photo_files)} 张图片)"
    )


def check_localization_strings() -> None:
    pat = re.compile(r'^"(?:\\.|[^"\\])*"\s*=\s*"(?:\\.|[^"\\])*";$')
    strings_file = ROOT / "PodsStats" / "en.lproj" / "Localizable.strings"
    for ln, raw in enumerate(strings_file.read_text(encoding="utf-8").splitlines(), 1):
        s = raw.strip()
        if not s or s.startswith("/*") or s.startswith("//"):
            continue
        if not pat.match(s):
            raise SystemExit(f"Localizable.strings 第 {ln} 行格式错误: {s}")
    print(f"[OK] iOS 本地化文件格式检查通过 ({strings_file.relative_to(ROOT)})")


def main() -> None:
    parser = argparse.ArgumentParser(description="PodHours 仓库静态检查")
    parser.add_argument("--expected-version", default="", help="期望一致的发布版本号（不含前缀 v）")
    parser.add_argument("--version-only", action="store_true", help="仅检查各端版本号是否一致")
    args = parser.parse_args()

    expected = args.expected_version.strip().lstrip("vV") or None
    check_versions(expected)
    if args.version_only:
        return

    check_js_syntax()
    check_python_syntax()
    check_pages_export()
    check_catalog_and_assets()
    check_localization_strings()
    print("[DONE] 全部静态检查通过。")


if __name__ == "__main__":
    main()
