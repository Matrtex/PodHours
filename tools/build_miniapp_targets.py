#!/usr/bin/env python3
"""由微信小程序主源码 miniapps/wechat/ 自动生成支付宝小程序与抖音小程序工程。

用法：
    python tools/build_miniapp_targets.py          # 生成 miniapps/alipay 与 miniapps/douyin
    python tools/build_miniapp_targets.py --check  # 仅校验生成产物是否与主源码同步且合规
"""

from __future__ import annotations

import argparse
import json
import re
import shutil
import sys
from html.parser import HTMLParser
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SRC = ROOT / "miniapps" / "wechat"
OUT_ROOT = ROOT / "miniapps"

SKIP_FILES = {"project.config.json", "sitemap.json"}


class TagBalanceChecker(HTMLParser):
    """校验 WXML / AXML / TTML 模板标签是否完整闭合。"""

    def __init__(self) -> None:
        super().__init__(convert_charrefs=False)
        self.stack: list[str] = []
        self.errors: list[str] = []

    def handle_starttag(self, tag: str, attrs) -> None:
        self.stack.append(tag)

    def handle_startendtag(self, tag: str, attrs) -> None:
        pass

    def handle_endtag(self, tag: str) -> None:
        if not self.stack or self.stack[-1] != tag:
            self.errors.append(f"标签不匹配: 遇到 </{tag}>，栈顶为 {self.stack[-1:]}")
            return
        self.stack.pop()


def check_template_balance(rel: str, text: str) -> None:
    checker = TagBalanceChecker()
    checker.feed(text)
    if checker.errors or checker.stack:
        raise SystemExit(f"模板标签校验失败 ({rel}): {checker.errors or f'未闭合标签 {checker.stack}'}")


def transform_wxml_alipay(text: str) -> str:
    text = text.replace(".wxml", ".axml")
    text = re.sub(r"\bwx:(if|elif|else|for|key|for-item|for-index)\b", r"a:\1", text)
    text = re.sub(r"\bbindtap=", "onTap=", text)
    text = re.sub(r"\bcatchtap=", "catchTap=", text)
    text = re.sub(r"\bbindinput=", "onInput=", text)
    text = re.sub(r"\bbindchange=", "onChange=", text)
    return text


def transform_wxml_douyin(text: str) -> str:
    text = text.replace(".wxml", ".ttml")
    text = re.sub(r"\bwx:(if|elif|else|for|key|for-item|for-index)\b", r"tt:\1", text)
    return text


def transform_app_json_alipay(data: dict) -> dict:
    tab_src = data.get("tabBar", {})
    items = [{"pagePath": item["pagePath"], "name": item["text"]} for item in tab_src.get("list", [])]
    return {
        "pages": data["pages"],
        "subPackages": data.get("subPackages", []),
        "preloadRule": data.get("preloadRule", {}),
        "window": {
            "defaultTitle": "PodHours",
            "titleBarColor": "#0b0f14",
            "transparentTitle": "always",
            "titlePenetrate": "YES",
            "backgroundColor": "#0b0f14",
        },
        "tabBar": {
            "textColor": tab_src.get("color", "#8b95a5"),
            "selectedColor": tab_src.get("selectedColor", "#7ce8d3"),
            "backgroundColor": tab_src.get("backgroundColor", "#10151c"),
            "items": items,
        },
    }


def transform_page_json_alipay(data: dict) -> dict:
    out: dict = {"defaultTitle": data.get("navigationBarTitleText", "PodHours")}
    if data.get("navigationStyle") == "default":
        out["transparentTitle"] = "none"
    if data.get("enablePullDownRefresh"):
        out["pullRefresh"] = True
    return out


def transform_app_json_douyin(data: dict) -> dict:
    out = dict(data)
    for key in ("sitemapLocation", "lazyCodeLoading", "style"):
        out.pop(key, None)
    return out


def build_target_map(target: str) -> dict[str, str]:
    """返回目标小程序的 {相对路径: 文本内容} 映射。"""
    files: dict[str, str] = {}
    is_alipay = target == "alipay"

    for path in sorted(SRC.rglob("*")):
        if not path.is_file():
            continue
        rel = path.relative_to(SRC).as_posix()
        if rel in SKIP_FILES:
            continue
        raw = path.read_text(encoding="utf-8")

        if rel.endswith(".wxml"):
            out_rel = rel[:-5] + (".axml" if is_alipay else ".ttml")
            out_text = transform_wxml_alipay(raw) if is_alipay else transform_wxml_douyin(raw)
            check_template_balance(out_rel, out_text)
            if "wx:" in out_text:
                raise SystemExit(f"转换残留 wx: 指令: {target}/{out_rel}")
            files[out_rel] = out_text
        elif rel.endswith(".wxss"):
            out_rel = rel[:-5] + (".acss" if is_alipay else ".ttss")
            files[out_rel] = raw.replace(".wxss", ".acss" if is_alipay else ".ttss")
        elif rel == "app.json":
            parsed = json.loads(raw)
            converted = transform_app_json_alipay(parsed) if is_alipay else transform_app_json_douyin(parsed)
            files[rel] = json.dumps(converted, ensure_ascii=False, indent=2) + "\n"
        elif rel.endswith(".json"):
            parsed = json.loads(raw)
            converted = transform_page_json_alipay(parsed) if is_alipay else parsed
            files[rel] = json.dumps(converted, ensure_ascii=False, indent=2) + "\n"
        else:
            files[rel] = raw

    if is_alipay:
        files["mini.project.json"] = (
            json.dumps(
                {
                    "format": 2,
                    "miniprogramRoot": "./",
                    "compileOptions": {"component2": True, "typescript": False, "less": False},
                    "uploadExclude": ["README.md"],
                },
                ensure_ascii=False,
                indent=2,
            )
            + "\n"
        )
    else:
        files["project.config.json"] = (
            json.dumps(
                {
                    "miniprogramRoot": "./",
                    "projectname": "PodHours",
                    "appid": "touristappid",
                    "setting": {"urlCheck": True, "es6": True, "postcss": True, "minified": True},
                },
                ensure_ascii=False,
                indent=2,
            )
            + "\n"
        )

    return files


def verify_manifest_paths(target: str, files: dict[str, str]) -> None:
    app = json.loads(files["app.json"])
    ext_tpl = ".axml" if target == "alipay" else ".ttml"
    ext_css = ".acss" if target == "alipay" else ".ttss"
    all_pages = list(app["pages"])
    for pkg in app.get("subPackages", []):
        root = pkg["root"].rstrip("/")
        for page in pkg["pages"]:
            all_pages.append(f"{root}/{page}")
    for page in all_pages:
        for suffix in (".js", ".json", ext_tpl, ext_css):
            if f"{page}{suffix}" not in files:
                raise SystemExit(f"{target} 缺少页面文件: {page}{suffix}")


def sync_or_check(check_only: bool) -> int:
    stale: list[str] = []
    for target in ("alipay", "douyin"):
        expected = build_target_map(target)
        verify_manifest_paths(target, expected)
        out_dir = OUT_ROOT / target

        if check_only:
            if not out_dir.is_dir():
                stale.append(f"miniapps/{target}/ (缺失)")
                continue
            existing = {
                p.relative_to(out_dir).as_posix(): p.read_text(encoding="utf-8")
                for p in sorted(out_dir.rglob("*"))
                if p.is_file()
            }
            if existing != expected:
                stale.append(f"miniapps/{target}/")
        else:
            if out_dir.exists():
                shutil.rmtree(out_dir)
            for rel, content in expected.items():
                dest = out_dir / rel
                dest.parent.mkdir(parents=True, exist_ok=True)
                dest.write_text(content, encoding="utf-8", newline="\n")
            print(f"[生成] miniapps/{target}/ ({len(expected)} 个文件)")

    if stale:
        print("[FAIL] 跨端小程序产物未同步，请运行 python tools/build_miniapp_targets.py:\n  " + "\n  ".join(stale))
        return 1
    print("[OK] 微信 / 支付宝 / 抖音三端小程序结构与模板校验通过")
    return 0


def main() -> int:
    parser = argparse.ArgumentParser(description="构建支付宝与抖音小程序包")
    parser.add_argument("--check", action="store_true", help="仅校验产物是否同步")
    args = parser.parse_args()
    return sync_or_check(args.check)


if __name__ == "__main__":
    sys.exit(main())
