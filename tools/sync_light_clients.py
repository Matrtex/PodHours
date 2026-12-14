#!/usr/bin/env python3
"""把 server/web 中的设备目录与示例数据同步到小程序 / 快应用等轻量客户端。

单一数据源：headphone-models.txt、headphone-aliases.txt、device-specs.json、
catalog-data.js（分类名称）与 sample-data.js（180 天示例数据生成器）。
用法：
    python tools/sync_light_clients.py          # 重新生成
    python tools/sync_light_clients.py --check  # 仅校验生成物是否最新（CI / check_repo 使用）
"""

from __future__ import annotations

import argparse
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
WEB = ROOT / "server" / "web"
HEADER = "// 由 tools/sync_light_clients.py 自动生成，请勿手动修改。\n"


def load_categories() -> dict[str, str]:
    source = (WEB / "scripts" / "catalog-data.js").read_text(encoding="utf-8")
    block = re.search(r"export const categories = \{(.*?)\};", source, re.S)
    if not block:
        raise SystemExit("未在 catalog-data.js 中找到 categories 定义")
    return dict(re.findall(r"(\w+): '([^']+)'", block.group(1)))


def load_aliases() -> dict[str, list[str]]:
    aliases: dict[str, list[str]] = {}
    for line in (WEB / "data" / "headphone-aliases.txt").read_text(encoding="utf-8").splitlines():
        line = line.strip()
        if not line or line.startswith("#") or "|" not in line:
            continue
        name, values = (part.strip() for part in line.split("|", 1))
        aliases[name] = [v.strip() for v in values.split("/") if v.strip()]
    return aliases


def build_catalog() -> dict:
    categories = load_categories()
    aliases = load_aliases()
    specs = json.loads((WEB / "data" / "device-specs.json").read_text(encoding="utf-8"))
    models = specs.get("models", {})
    seen: set[tuple[str, str, str]] = set()
    devices = []
    for raw in (WEB / "data" / "headphone-models.txt").read_text(encoding="utf-8").splitlines():
        line = raw.strip()
        if not line or line.startswith("#"):
            continue
        brand, category, names = (part.strip() for part in line.split("|"))
        if category not in categories or not brand or not names:
            continue
        for name in (n.strip() for n in names.split("/")):
            if not name or (brand, category, name) in seen:
                continue
            seen.add((brand, category, name))
            spec = models.get(name, {})
            # 紧凑数组：[品牌, 分类, 型号, 别名, 发布时间, 中文简介]
            devices.append([brand, category, name, aliases.get(name, []), spec.get("release", ""), spec.get("zh", "")])
    devices.sort(key=lambda d: (d[0].casefold(), d[2].casefold()))
    brands = sorted({d[0] for d in devices}, key=str.casefold)
    return {"updatedAt": specs.get("updatedAt", ""), "categories": categories, "brands": brands, "devices": devices}


def sample_source_cjs() -> str:
    """把 ESM 示例数据生成器转换为 CommonJS，并去掉旧引擎不支持的数字分隔符。"""
    src = (WEB / "scripts" / "sample-data.js").read_text(encoding="utf-8")
    src = src.replace("export function generateSampleListeningData", "function generateSampleListeningData")
    src = re.sub(r"(?<=\d)_(?=\d)", "", src)
    return HEADER + src.rstrip() + "\n\nmodule.exports = { generateSampleListeningData };\n"


def outputs() -> dict[Path, str]:
    catalog = json.dumps(build_catalog(), ensure_ascii=False, separators=(",", ":"))
    sample_js = (WEB / "scripts" / "sample-data.js").read_text(encoding="utf-8")
    return {
        ROOT / "miniapps" / "wechat" / "subpkg" / "catalog" / "data.js": f"{HEADER}module.exports = {catalog};\n",
        ROOT / "miniapps" / "wechat" / "utils" / "sample-data.js": sample_source_cjs(),
        ROOT / "miniapps" / "quickapp" / "src" / "common" / "catalog-data.js": f"{HEADER}export default {catalog};\n",
        ROOT / "miniapps" / "quickapp" / "src" / "common" / "sample-data.js": HEADER
        + re.sub(r"(?<=\d)_(?=\d)", "", sample_js),
    }


def main() -> int:
    parser = argparse.ArgumentParser(description="同步轻量客户端共享数据")
    parser.add_argument("--check", action="store_true", help="只校验，不写入")
    args = parser.parse_args()
    stale = []
    for path, content in outputs().items():
        current = path.read_text(encoding="utf-8") if path.exists() else None
        if current == content:
            continue
        if args.check:
            stale.append(path.relative_to(ROOT).as_posix())
        else:
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text(content, encoding="utf-8", newline="\n")
            print(f"[写入] {path.relative_to(ROOT).as_posix()}")
    if stale:
        print("[FAIL] 轻量客户端数据已过期，请运行 python tools/sync_light_clients.py：\n  " + "\n  ".join(stale))
        return 1
    count = len(build_catalog()["devices"])
    print(f"[OK] 轻量客户端共享数据已同步 ({count} 款设备)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
