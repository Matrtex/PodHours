#!/usr/bin/env python3
"""仓库全量静态检查与工程规范门禁：校验版本号同步、语法、资源清单、本地化、目录分类与代码规范。"""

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
WEB_DATA_DIR = WEB_DIR / "data"
WEB_SCRIPTS_DIR = WEB_DIR / "scripts"
WEB_IMAGES_DIR = WEB_DIR / "images"
PHOTOS_DIR = WEB_IMAGES_DIR / "device-photos"

ALLOWED_TOP_DIRS = {
    ".git",
    ".github",
    ".agents",
    ".vscode",
    "apple",
    "clients",
    "miniapps",
    "server",
    "tools",
    "docs",
    # 允许存在的本地临时构建/产物目录
    ".ruff_cache",
    "build",
    "dist-pages",
    "_site",
    "Payload",
    "PodsStats.xcodeproj",
    # 兼容 Windows 本地未释放的旧桌面打包残留
    "desktop",
}
ALLOWED_WEB_ROOT_FILES = {"index.html", "manifest.webmanifest", "sw.js", "robots.txt", "sitemap.xml"}
ALLOWED_WEB_ROOT_DIRS = {"styles", "scripts", "data", "images"}
LF_CHECK_EXTS = {".swift", ".java", ".py", ".js", ".jsx", ".cjs", ".mjs", ".css", ".ets", ".ux", ".sh", ".yml", ".yaml"}
LINE_LIMIT_EXEMPT_NAMES = {
    "react-app.js",
    "react-vendor.js",
    "saxes.js",
    "zip.js",
    "data.js",
    "catalog-data.js",
    "changelog-data.js",
    "christmas-tree-asset.js",
    "base-messages.js",
    "locale-fun.js",
    "de.js",
    "es.js",
    "fr.js",
    "ja.js",
    "ko.js",
    "pt-BR.js",
    "ru.js",
}
IGNORED_PARTS = {".git", "node_modules", "dist", "build", ".gradle", "__pycache__", "rawfile", "vendor"}


def collect_versions() -> dict[str, set[str]]:
    versions: dict[str, set[str]] = {}

    project_yml = (ROOT / "project.yml").read_text(encoding="utf-8")
    swift_vers = set(re.findall(r'(?:CFBundleShortVersionString|MARKETING_VERSION):\s*"([^"]+)"', project_yml))
    versions["project.yml"] = swift_vers

    pkg = json.loads((ROOT / "clients" / "desktop" / "package.json").read_text(encoding="utf-8"))
    versions["clients/desktop/package.json"] = {str(pkg.get("version", "")).strip()}

    lock = json.loads((ROOT / "clients" / "desktop" / "package-lock.json").read_text(encoding="utf-8"))
    versions["clients/desktop/package-lock.json"] = {
        lock.get("version", ""),
        lock.get("packages", {}).get("", {}).get("version", ""),
    }

    index = (WEB_DIR / "index.html").read_text(encoding="utf-8")
    versions["server/web/index.html"] = set(re.findall(r'<span class="footer-version">v([^<]+)</span>', index))

    web_pkg = json.loads((ROOT / "clients" / "web" / "package.json").read_text(encoding="utf-8"))
    versions["clients/web/package.json"] = {str(web_pkg.get("version", "")).strip()}

    footer_jsx = (ROOT / "clients" / "web" / "src" / "components" / "SiteFooter.jsx").read_text(encoding="utf-8")
    f_m = re.search(r"APP_VERSION\s*=\s*'([^']+)'", footer_jsx)
    versions["clients/web/src/components/SiteFooter.jsx"] = {f_m.group(1).strip() if f_m else ""}

    gradle = (ROOT / "clients" / "android" / "build.gradle").read_text(encoding="utf-8")
    m = re.search(r"ext\.podHoursVersionName\s*=\s*['\"]([^'\"]+)['\"]", gradle)
    versions["clients/android/build.gradle"] = {m.group(1).strip() if m else ""}

    hm_app = (ROOT / "clients" / "harmonyos" / "AppScope" / "app.json5").read_text(encoding="utf-8")
    hm_m = re.search(r'"versionName"\s*:\s*"([^"]+)"', hm_app)
    versions["clients/harmonyos/AppScope/app.json5"] = {hm_m.group(1).strip() if hm_m else ""}

    hm_entry = (ROOT / "clients" / "harmonyos" / "entry" / "oh-package.json5").read_text(encoding="utf-8")
    hme_m = re.search(r'"version"\s*:\s*"([^"]+)"', hm_entry)
    versions["clients/harmonyos/entry/oh-package.json5"] = {hme_m.group(1).strip() if hme_m else ""}

    qa_pkg = json.loads((ROOT / "miniapps" / "quickapp" / "package.json").read_text(encoding="utf-8"))
    versions["miniapps/quickapp/package.json"] = {str(qa_pkg.get("version", "")).strip()}

    qa_mf = json.loads((ROOT / "miniapps" / "quickapp" / "src" / "manifest.json").read_text(encoding="utf-8"))
    versions["miniapps/quickapp/src/manifest.json"] = {str(qa_mf.get("versionName", "")).strip()}

    ha_app = json.loads((ROOT / "miniapps" / "harmonyos-atomic" / "AppScope" / "app.json5").read_text(encoding="utf-8"))
    versions["miniapps/harmonyos-atomic/AppScope/app.json5"] = {
        str(ha_app.get("app", {}).get("versionName", "")).strip()
    }

    ha_entry = json.loads(
        (ROOT / "miniapps" / "harmonyos-atomic" / "entry" / "oh-package.json5").read_text(encoding="utf-8")
    )
    versions["miniapps/harmonyos-atomic/entry/oh-package.json5"] = {str(ha_entry.get("version", "")).strip()}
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
            f"发布版本号 ({expected_version}) 与仓库内版本号 ({current}) 不一致，请先同步 Apple、Android、桌面、鸿蒙、小程序和网页版本。"
        )
    print(f"[OK] 全端版本号一致: {current}")
    return current


def check_js_syntax() -> None:
    targets = (
        sorted(WEB_SCRIPTS_DIR.glob("*.js"))
        + sorted((WEB_SCRIPTS_DIR / "locales").glob("*.js"))
        + [
            WEB_DIR / "sw.js",
            ROOT / "clients" / "desktop" / "main.cjs",
            ROOT / "clients" / "desktop" / "preload.cjs",
            ROOT / "clients" / "desktop" / "local-ai.cjs",
            ROOT / "clients" / "harmonyos" / "scripts" / "sync-web-assets.mjs",
            ROOT / "clients" / "web" / "vite.config.js",
            ROOT / "clients" / "web" / "scripts" / "prerender.mjs",
        ]
    )
    checker = (
        "import fs from 'fs'; import vm from 'vm'; "
        "const files = JSON.parse(fs.readFileSync(0, 'utf8')); "
        "for (const f of files) { "
        "const code = fs.readFileSync(f, 'utf8'); "
        "if (/(?:^|;)\\s*(import|export)\\b/m.test(code) || f.endsWith('.mjs')) { "
        "new vm.SourceTextModule(code, { identifier: f }); "
        "} else { new vm.Script(code, { filename: f }); } }"
    )
    res = subprocess.run(
        ["node", "--experimental-vm-modules", "-e", checker],
        input=json.dumps([str(p) for p in targets]),
        capture_output=True,
        text=True,
    )
    if res.returncode != 0:
        raise SystemExit(f"JS 语法错误:\n{res.stderr}")
    print(f"[OK] JS 语法检查通过 ({len(targets)} 个文件)")


def check_python_syntax() -> None:
    scripts = (
        ROOT / "server" / "leaderboard.py",
        ROOT / "server" / "releases.py",
        ROOT / "tools" / "build_pages.py",
        ROOT / "tools" / "sync_light_clients.py",
        ROOT / "tools" / "build_miniapp_targets.py",
        ROOT / "tools" / "extract_release_notes.py",
        ROOT / "tools" / "make_icon.py",
        ROOT / "tools" / "patch_ipad_icons.py",
        ROOT / "tools" / "check_repo.py",
    )
    for py_file in scripts:
        py_compile.compile(str(py_file), doraise=True)
    print(f"[OK] Python 语法检查通过 ({len(scripts)} 个脚本)")


def check_pages_export() -> None:
    from tempfile import TemporaryDirectory

    import build_pages

    asset_prefix = f"v-{build_pages.compute_asset_hash()}"

    with TemporaryDirectory(prefix="podhours-pages-check-") as tmp:
        out = build_pages.build_site(Path(tmp), base_path="/PodHours-PodsStats")
        for rel in (
            "index.html",
            "404.html",
            ".nojekyll",
            "manifest.webmanifest",
            "sw.js",
            "catalog/index.html",
            "tools/index.html",
            "leaderboard/index.html",
            "downloads/index.html",
            f"assets/{asset_prefix}/scripts/react-app.js",
            f"assets/{asset_prefix}/scripts/react-vendor.js",
            f"assets/{asset_prefix}/scripts/app.js",
            f"assets/{asset_prefix}/styles/styles.css",
            f"assets/{asset_prefix}/images/favicon.svg",
            f"assets/{asset_prefix}/data/headphone-models.txt",
        ):
            if not (out / rel).is_file():
                raise SystemExit(f"GitHub Pages 导出缺少必需文件: {rel}")
        html_text = (out / "index.html").read_text(encoding="utf-8")
        if (
            'href="/PodHours-PodsStats/catalog"' not in html_text
            or f'src="/PodHours-PodsStats/assets/{asset_prefix}/scripts/react-app.js"' not in html_text
            or 'href="/PodHours-PodsStats/manifest.webmanifest"' not in html_text
        ):
            raise SystemExit("GitHub Pages 导出未正确改写子路径前缀")

    with TemporaryDirectory(prefix="podhours-pages-custom-") as tmp:
        custom_out = build_pages.build_site(
            Path(tmp),
            base_path="",
            site_origin="https://podhours.daipai.dev",
            api_origin="https://podhours.daipai.dev",
            api_fallback="https://podhours-api.daipai.dev",
        )
        custom_html = (custom_out / "index.html").read_text(encoding="utf-8")
        if (
            'href="/catalog"' not in custom_html
            or f'src="/assets/{asset_prefix}/scripts/react-app.js"' not in custom_html
            or 'content="https://podhours-api.daipai.dev"' not in custom_html
        ):
            raise SystemExit("GitHub Pages 自定义根域名导出校验失败")
    print("[OK] GitHub Pages 静态导出校验通过")


def check_catalog_and_assets() -> None:
    photos = json.loads((WEB_DATA_DIR / "device-photos.json").read_text(encoding="utf-8"))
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

    specs = json.loads((WEB_DATA_DIR / "device-specs.json").read_text(encoding="utf-8"))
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
    for ln, raw in enumerate((WEB_DATA_DIR / "headphone-models.txt").read_text(encoding="utf-8").splitlines(), 1):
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
    strings_files = sorted((ROOT / "apple" / "PodsStats" / "Resources").glob("*.lproj/Localizable.strings"))
    if not strings_files:
        raise SystemExit("未找到任何 iOS Localizable.strings 文件")
    for strings_file in strings_files:
        for ln, raw in enumerate(strings_file.read_text(encoding="utf-8").splitlines(), 1):
            s = raw.strip()
            if not s or s.startswith("/*") or s.startswith("//"):
                continue
            if not pat.match(s):
                raise SystemExit(f"{strings_file.relative_to(ROOT)} 第 {ln} 行格式错误: {s}")
    print(f"[OK] iOS 本地化文件格式检查通过 ({len(strings_files)} 个语言包)")


def check_light_clients() -> None:
    """校验微信小程序 / 支付宝 / 抖音、快应用、鸿蒙元服务与 Android Lite 模块。"""
    for script in ("sync_light_clients.py", "build_miniapp_targets.py"):
        res = subprocess.run([sys.executable, str(ROOT / "tools" / script), "--check"], capture_output=True, text=True)
        if res.returncode != 0:
            raise SystemExit(f"{script} 校验失败:\n{res.stdout}{res.stderr}")

    js_files = [
        *sorted((ROOT / "miniapps" / "wechat").rglob("*.js")),
        *sorted((ROOT / "miniapps" / "alipay").rglob("*.js")),
        *sorted((ROOT / "miniapps" / "douyin").rglob("*.js")),
        *sorted((ROOT / "miniapps" / "quickapp" / "src" / "common").rglob("*.js")),
    ]
    checker = (
        "const fs = require('node:fs'), vm = require('node:vm');"
        "const files = JSON.parse(fs.readFileSync(0, 'utf8'));"
        "for (const f of files) {"
        "  const src = fs.readFileSync(f, 'utf8');"
        "  if (f.includes('quickapp')) new vm.SourceTextModule(src, { identifier: f });"
        "  else new vm.Script(src, { filename: f });"
        "}"
    )
    res = subprocess.run(
        ["node", "--experimental-vm-modules", "-e", checker],
        input=json.dumps([str(p) for p in js_files]),
        capture_output=True,
        text=True,
    )
    if res.returncode != 0:
        raise SystemExit(f"小程序/快应用 JS 语法错误:\n{res.stderr}")

    ha_app = json.loads((ROOT / "miniapps" / "harmonyos-atomic" / "AppScope" / "app.json5").read_text(encoding="utf-8"))
    ha_mod = json.loads(
        (ROOT / "miniapps" / "harmonyos-atomic" / "entry" / "src" / "main" / "module.json5").read_text(encoding="utf-8")
    )
    if ha_app.get("app", {}).get("bundleType") != "atomicService" or not ha_mod.get("module", {}).get(
        "installationFree"
    ):
        raise SystemExit("miniapps/harmonyos-atomic 元服务声明异常")

    android_root = ROOT / "clients" / "android"
    if ":lite" not in (android_root / "settings.gradle").read_text(encoding="utf-8"):
        raise SystemExit("clients/android/settings.gradle 未包含 :lite 模块")
    if not (
        android_root / "lite" / "src" / "main" / "java" / "dev" / "daipai" / "podhours" / "lite" / "LiteActivity.java"
    ).is_file():
        raise SystemExit("缺少 clients/android/lite LiteActivity.java")
    for java_file in android_root.rglob("*.java"):
        src = java_file.read_text(encoding="utf-8")
        if "android.webkit" in src or "androidx.webkit" in src:
            raise SystemExit(f"Android 端残留 WebView 引用: {java_file.relative_to(ROOT)}")
    if "androidx.webkit" in (android_root / "build.gradle").read_text(encoding="utf-8"):
        raise SystemExit("clients/android/build.gradle 残留 androidx.webkit 依赖")
    print(f"[OK] 小程序与轻应用全端检查通过 ({len(js_files)} 个 JS / 元服务 / Android 纯原生主端与 Lite)")


def check_project_conventions() -> None:
    """工程规范自动门禁：校验顶层目录分类、子目录防平铺、project.yml 路径、LF 换行符与单文件行数上限。"""
    # 1. 顶层目录分类检查
    unexpected_dirs = [p.name for p in ROOT.iterdir() if p.is_dir() and p.name not in ALLOWED_TOP_DIRS]
    if unexpected_dirs:
        raise SystemExit(
            f"根目录出现未按规范分类的目录: {unexpected_dirs}（须归入 apple/、clients/、miniapps/、server/、tools/ 或 docs/）"
        )

    # 2. 核心大目录禁止重新平铺
    for label, target in (
        ("apple/PodsStats", ROOT / "apple" / "PodsStats"),
        ("apple/Shared", ROOT / "apple" / "Shared"),
    ):
        loose = [p.name for p in target.iterdir() if p.is_file() and p.suffix == ".swift"]
        if loose:
            raise SystemExit(f"{label} 禁止直接平铺 Swift 文件，请放入对应子目录: {loose}")

    bad_web_root = [
        p.name
        for p in WEB_DIR.iterdir()
        if (p.is_file() and p.name not in ALLOWED_WEB_ROOT_FILES)
        or (p.is_dir() and p.name not in ALLOWED_WEB_ROOT_DIRS)
    ]
    if bad_web_root:
        raise SystemExit(f"server/web 根目录仅允许入口文件与 styles/scripts/data/images，发现异常项: {bad_web_root}")

    # 3. project.yml 静态路径存在性校验（排除构建期自动生成的 Info.plist / entitlements / build/）
    proj_text = (ROOT / "project.yml").read_text(encoding="utf-8")
    for raw_path in re.findall(r"(?:path|CODE_SIGN_ENTITLEMENTS):\s*([^\s#]+)", proj_text):
        cleaned = raw_path.strip("\"'")
        if (
            cleaned.startswith("build/")
            or cleaned.endswith("Info.plist")
            or cleaned.endswith("Widgets.entitlements")
            or cleaned.endswith("Watch.entitlements")
        ):
            continue
        if not (ROOT / cleaned).exists():
            raise SystemExit(f"project.yml 引用了不存在的路径: {cleaned}")

    # 4. 全仓源码统一 LF 换行符与单文件 <= 600 行检查
    crlf_files: list[str] = []
    oversized: list[str] = []
    for p in ROOT.rglob("*"):
        if any(part in IGNORED_PARTS for part in p.parts) or not p.is_file():
            continue
        ext = p.suffix.lower()
        if ext in LF_CHECK_EXTS:
            raw = p.read_bytes()
            if b"\r\n" in raw:
                crlf_files.append(p.relative_to(ROOT).as_posix())
            if (
                ext in {".swift", ".java", ".py", ".js", ".jsx", ".cjs", ".mjs", ".ets", ".ux"}
                and p.name not in LINE_LIMIT_EXEMPT_NAMES
            ):
                line_count = len(raw.decode("utf-8", errors="ignore").splitlines())
                if line_count > 600:
                    oversized.append(f"{p.relative_to(ROOT).as_posix()} ({line_count} 行)")
    if crlf_files:
        raise SystemExit(
            f"以下源码文件包含 CRLF 换行符，请统一转为 LF（共 {len(crlf_files)} 个）:\n  "
            + "\n  ".join(crlf_files[:20])
        )
    if oversized:
        raise SystemExit("以下源码文件超过 600 行上限，请按职责拆分模块:\n  " + "\n  ".join(oversized))

    print("[OK] 工程规范门禁通过（目录结构 / project.yml 路径 / LF 换行符 / 单文件行数上限）")


def main() -> None:
    parser = argparse.ArgumentParser(description="PodHours 仓库静态检查与工程规范门禁")
    parser.add_argument("--expected-version", default="", help="期望一致的发布版本号（不含前缀 v）")
    parser.add_argument("--version-only", action="store_true", help="仅检查各端版本号是否一致")
    parser.add_argument("--skip-conventions", action="store_true", help="临时跳过规范检查（仅限重构过渡期）")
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
    check_light_clients()
    if not args.skip_conventions:
        check_project_conventions()
    print("[DONE] 全部静态检查通过。")


if __name__ == "__main__":
    main()
