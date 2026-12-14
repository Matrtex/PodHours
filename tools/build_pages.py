#!/usr/bin/env python3
"""将 server/web 导出为适配 GitHub Pages（支持子路径与自定义域名）的静态站点产物。"""

from __future__ import annotations

import argparse
import hashlib
import html
import json
import re
import shutil
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
WEB_ROOT = ROOT / "server" / "web"
CLEAN_ROUTES = ("import", "report", "catalog", "tools", "leaderboard", "downloads")
IGNORED_FILES = {".DS_Store", "Thumbs.db", ".gitkeep"}
CANONICAL_RE = re.compile(r'<link rel="canonical" href="[^"]+">')
OG_URL_RE = re.compile(r'<meta property="og:url" content="[^"]+">')
OG_IMAGE_RE = re.compile(r'<meta property="og:image" content="[^"]+">')
ROUTE_HREF_RE = re.compile(r'href="/(|import|report|catalog|tools|leaderboard|downloads)"')
ASSET_ATTR_RE = re.compile(r'(["\'])/assets/')


def normalize_base_path(raw: str) -> str:
    """将输入基路径规范为 '' 或 '/subpath'（无末尾斜杠）。"""
    cleaned = raw.strip().strip("/")
    return f"/{cleaned}" if cleaned else ""


def normalize_origin(raw: str) -> str:
    """规范化站点或接口 Origin，移除多余末尾斜杠。"""
    return raw.strip().rstrip("/")


def copy_web_assets(assets_dir: Path) -> None:
    """复制 server/web 下全部静态资源到输出目录的 assets/ 子目录。"""
    assets_dir.mkdir(parents=True, exist_ok=True)
    for item in WEB_ROOT.rglob("*"):
        if item.name in IGNORED_FILES or any(part.startswith(".") for part in item.relative_to(WEB_ROOT).parts):
            continue
        rel = item.relative_to(WEB_ROOT)
        target = assets_dir / rel
        if item.is_dir():
            target.mkdir(parents=True, exist_ok=True)
        elif item.is_file():
            target.parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(item, target)


def compute_asset_hash() -> str:
    """基于 server/web 全部静态文件生成稳定内容摘要，用于刷新 PWA Service Worker 缓存。"""
    digest = hashlib.sha256()
    for item in sorted(WEB_ROOT.rglob("*")):
        if item.is_file() and item.name not in IGNORED_FILES:
            digest.update(item.relative_to(WEB_ROOT).as_posix().encode("utf-8"))
            digest.update(item.read_bytes())
    return digest.hexdigest()[:10]


def render_pages_html(
    source_html: str,
    *,
    base_path: str,
    site_origin: str,
    api_origin: str,
    api_fallback: str = "",
    asset_hash: str = "",
) -> str:
    """按目标挂载前缀与域名改写静态 HTML 的资源路径、站内 Clean URL 及元信息。"""
    site_url = f"{site_origin}{base_path}/" if site_origin else f"{base_path}/"
    version_seg = f"/v-{asset_hash}" if asset_hash else ""
    asset_prefix = f"{base_path}/assets{version_seg}"
    og_image_url = (
        f"{site_origin}{asset_prefix}/images/listening-hero.webp"
        if site_origin
        else f"{asset_prefix}/images/listening-hero.webp"
    )

    rendered = ASSET_ATTR_RE.sub(lambda m: f"{m.group(1)}{asset_prefix}/", source_html)

    if base_path:
        rendered = ROUTE_HREF_RE.sub(
            lambda m: f'href="{base_path}/{m.group(1)}"',
            rendered,
        )
        rendered = rendered.replace('href="/manifest.webmanifest"', f'href="{base_path}/manifest.webmanifest"')

    rendered = CANONICAL_RE.sub(f'<link rel="canonical" href="{html.escape(site_url, quote=True)}">', rendered)
    rendered = OG_URL_RE.sub(f'<meta property="og:url" content="{html.escape(site_url, quote=True)}">', rendered)
    rendered = OG_IMAGE_RE.sub(
        f'<meta property="og:image" content="{html.escape(og_image_url, quote=True)}">', rendered
    )
    rendered = rendered.replace(
        '"url":"https://podhours.daipai.dev/"',
        f'"url":{json.dumps(site_url)}',
    )

    sw_href = f"{base_path}/sw.js?v={asset_hash}" if asset_hash else f"{base_path}/sw.js"
    meta_tags = [
        f'  <meta name="podhours-base-path" content="{html.escape(base_path, quote=True)}">',
        f'  <meta name="podhours-sw-url" content="{html.escape(sw_href, quote=True)}">',
    ]
    if api_origin:
        meta_tags.append(
            f'  <meta name="podhours-api-origin" content="{html.escape(api_origin, quote=True)}">',
        )
    if api_fallback:
        meta_tags.append(
            f'  <meta name="podhours-api-fallback" content="{html.escape(api_fallback, quote=True)}">',
        )
    injection = "\n".join(meta_tags) + "\n</head>"
    if "</head>" not in rendered:
        raise RuntimeError("index.html 缺少 </head> 结束标签")
    return rendered.replace("</head>", injection, 1)


def build_site(
    output_dir: Path,
    *,
    base_path: str = "",
    site_origin: str = "https://matrtex.github.io",
    api_origin: str = "https://podhours.daipai.dev",
    api_fallback: str = "https://podhours-api.daipai.dev",
    cname: str = "",
) -> Path:
    """生成可直接由 GitHub Pages 发布的完整静态站点目录。"""
    if not (WEB_ROOT / "index.html").is_file():
        raise FileNotFoundError(f"未找到前端入口文件: {WEB_ROOT / 'index.html'}")

    norm_base = normalize_base_path(base_path)
    norm_site = normalize_origin(site_origin)
    norm_api = normalize_origin(api_origin)
    norm_fallback = normalize_origin(api_fallback)

    if output_dir.exists():
        shutil.rmtree(output_dir)
    output_dir.mkdir(parents=True, exist_ok=True)

    asset_hash = compute_asset_hash()
    versioned_assets = output_dir / "assets" / f"v-{asset_hash}"
    copy_web_assets(versioned_assets)

    source_html = (WEB_ROOT / "index.html").read_text(encoding="utf-8")
    rendered_html = render_pages_html(
        source_html,
        base_path=norm_base,
        site_origin=norm_site,
        api_origin=norm_api,
        api_fallback=norm_fallback,
        asset_hash=asset_hash,
    )

    (output_dir / "index.html").write_text(rendered_html, encoding="utf-8")
    (output_dir / "404.html").write_text(rendered_html, encoding="utf-8")
    for route in CLEAN_ROUTES:
        route_dir = output_dir / route
        route_dir.mkdir(parents=True, exist_ok=True)
        (route_dir / "index.html").write_text(rendered_html, encoding="utf-8")

    (output_dir / ".nojekyll").write_text("", encoding="utf-8")
    if (WEB_ROOT / "manifest.webmanifest").is_file():
        manifest = json.loads((WEB_ROOT / "manifest.webmanifest").read_text(encoding="utf-8"))
        manifest["id"] = f"{norm_base}/" if norm_base else "/"
        manifest["start_url"] = f"{norm_base}/?source=pwa"
        manifest["scope"] = f"{norm_base}/" if norm_base else "/"
        for icon in manifest.get("icons", []):
            src = icon.get("src", "")
            if src.startswith("/assets/"):
                icon["src"] = f"{norm_base}/assets/v-{asset_hash}/{src.removeprefix('/assets/')}"
        for sc in manifest.get("shortcuts", []):
            url = sc.get("url", "/")
            if url.startswith("/"):
                sc["url"] = f"{norm_base}{url}"
        (output_dir / "manifest.webmanifest").write_text(
            json.dumps(manifest, ensure_ascii=False, indent=2) + "\n", encoding="utf-8"
        )
    if (WEB_ROOT / "sw.js").is_file():
        sw_text = (
            (WEB_ROOT / "sw.js")
            .read_text(encoding="utf-8")
            .replace("__PODHOURS_BASE_PATH__", norm_base)
            .replace("__PODHOURS_ASSET_HASH__", asset_hash)
        )
        (output_dir / "sw.js").write_text(sw_text, encoding="utf-8")
    if cname.strip():
        (output_dir / "CNAME").write_text(f"{cname.strip()}\n", encoding="utf-8")

    root_url = f"{norm_site}{norm_base}/" if norm_site else f"{norm_base}/"
    robots = "\n".join(
        [
            "User-agent: *",
            "Allow: /",
            f"Sitemap: {root_url}sitemap.xml",
            "",
        ]
    )
    (output_dir / "robots.txt").write_text(robots, encoding="utf-8")

    sitemap_urls = [
        f"  <url><loc>{html.escape(root_url)}</loc></url>",
        *(f"  <url><loc>{html.escape(root_url + path)}</loc></url>" for path in ("catalog", "tools", "leaderboard")),
    ]
    sitemap = "\n".join(
        [
            '<?xml version="1.0" encoding="UTF-8"?>',
            '<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">',
            *sitemap_urls,
            "</urlset>",
            "",
        ]
    )
    (output_dir / "sitemap.xml").write_text(sitemap, encoding="utf-8")
    return output_dir


def main() -> None:
    parser = argparse.ArgumentParser(description="构建 GitHub Pages 静态站点")
    parser.add_argument("--output", default="dist-pages", help="静态站点输出目录")
    parser.add_argument("--base-path", default="", help="站点子路径（如 /PodHours-PodsStats，自定义域名留空）")
    parser.add_argument("--site-origin", default="https://matrtex.github.io", help="静态站点 Origin")
    parser.add_argument("--api-origin", default="https://podhours.daipai.dev", help="排行榜主站 API Origin")
    parser.add_argument(
        "--api-fallback", default="https://podhours-api.daipai.dev", help="同源 404/405 时自动切换的备用 API Origin"
    )
    parser.add_argument("--cname", default="", help="可选：写入 Pages 自定义域名 CNAME 文件")
    args = parser.parse_args()

    out = build_site(
        Path(args.output).resolve(),
        base_path=args.base_path,
        site_origin=args.site_origin,
        api_origin=args.api_origin,
        api_fallback=args.api_fallback,
        cname=args.cname,
    )
    print(f"[OK] 已生成 GitHub Pages 静态站点 -> {out}")


if __name__ == "__main__":
    main()
