#!/usr/bin/env python3
"""将编译产物 Info.plist 中的桌面图标分流为 iPhone 与 iPad 两套独立资产映射。"""

import copy
import plistlib
import sys
from pathlib import Path

FEATURED_PAIRS = (
    ("AppIconJade", "AppIconJadePad"),
    ("AppIconInk", "AppIconInkPad"),
    ("AppIconPlum", "AppIconPlumPad"),
)


def _points_to_asset(entry, asset_name):
    if not isinstance(entry, dict):
        return False
    if entry.get("CFBundleIconName") == asset_name:
        return True
    files = entry.get("CFBundleIconFiles") or []
    return any(str(item).startswith(asset_name) for item in files)


def patch_info_plist(plist_path: Path) -> bool:
    raw = plist_path.read_bytes()
    fmt = plistlib.FMT_BINARY if raw.startswith(b"bplist") else plistlib.FMT_XML
    data = plistlib.loads(raw)

    iphone_icons = data.get("CFBundleIcons")
    if not isinstance(iphone_icons, dict):
        raise SystemExit(f"Info.plist 缺少 CFBundleIcons 节点: {plist_path}")

    iphone_alt = iphone_icons.setdefault("CFBundleAlternateIcons", {})
    ipad_icons = data.setdefault("CFBundleIcons~ipad", {})
    if not ipad_icons.get("CFBundlePrimaryIcon") and iphone_icons.get("CFBundlePrimaryIcon"):
        ipad_icons["CFBundlePrimaryIcon"] = copy.deepcopy(iphone_icons["CFBundlePrimaryIcon"])
    ipad_alt = ipad_icons.setdefault("CFBundleAlternateIcons", {})

    changed = False

    # 1. 将 AppIconPad 提升为 CFBundleIcons~ipad 主图标，同时从备用列表移除。
    pad_primary = iphone_alt.pop("AppIconPad", None)
    ipad_alt_primary = ipad_alt.pop("AppIconPad", None)
    if pad_primary is not None:
        changed = True
    elif ipad_alt_primary is not None:
        pad_primary = ipad_alt_primary
        changed = True

    if pad_primary is not None:
        ipad_icons["CFBundlePrimaryIcon"] = copy.deepcopy(pad_primary)
        changed = True
    elif not _points_to_asset(ipad_icons.get("CFBundlePrimaryIcon"), "AppIconPad"):
        raise SystemExit("未在 Info.plist 中找到 AppIconPad 主图标资产，请确认 Assets.xcassets 已重新生成。")

    # 2. 分流 3 款精选配色 + 129 款多色变体：iPad 版映射到 *Pad 资产，iPhone 端移除冗余 *Pad 键。
    pairs = [*FEATURED_PAIRS, *((f"PodIcon{i:03}", f"PodIconPad{i:03}") for i in range(1, 130))]
    for public_name, pad_name in pairs:
        entry = iphone_alt.pop(pad_name, None)
        entry_in_ipad = ipad_alt.pop(pad_name, None)
        chosen = entry if entry is not None else entry_in_ipad
        if entry is not None or entry_in_ipad is not None:
            changed = True
        if chosen is not None:
            ipad_alt[public_name] = copy.deepcopy(chosen)
            changed = True
        elif not _points_to_asset(ipad_alt.get(public_name), pad_name):
            raise SystemExit(f"Info.plist 缺少 iPad 备用图标映射: {public_name} -> {pad_name}")

    # 3. 兜底清理任何残留的 *Pad 键名，保持备用图标字典键集整洁。
    for bucket in (iphone_alt, ipad_alt):
        for stale_key in [k for k in bucket if k == "AppIconPad" or k.endswith("Pad") or k.startswith("PodIconPad")]:
            bucket.pop(stale_key, None)
            changed = True

    if changed:
        plist_path.write_bytes(plistlib.dumps(data, fmt=fmt, sort_keys=True))
    return changed


def verify_info_plist(plist_path: Path) -> None:
    """校验编译产物中的 CFBundleIcons 与 CFBundleIcons~ipad 主副图标映射完整性。"""
    data = plistlib.loads(plist_path.read_bytes())
    expected = {pair[0]: pair[1] for pair in FEATURED_PAIRS}
    expected.update({f"PodIcon{i:03}": f"PodIconPad{i:03}" for i in range(1, 130)})

    iphone_primary = data.get("CFBundleIcons", {}).get("CFBundlePrimaryIcon", {}).get("CFBundleIconName")
    ipad_primary = data.get("CFBundleIcons~ipad", {}).get("CFBundlePrimaryIcon", {}).get("CFBundleIconName")
    if iphone_primary != "AppIcon" or ipad_primary != "AppIconPad":
        raise SystemExit(f"主图标分流异常: iPhone={iphone_primary}, iPad={ipad_primary}")

    for key in ("CFBundleIcons", "CFBundleIcons~ipad"):
        alternate = data.get(key, {}).get("CFBundleAlternateIcons", {})
        missing = expected.keys() - alternate.keys()
        if missing:
            raise SystemExit(f"{key} 缺少备用图标: {', '.join(sorted(missing)[:5])}")
        leaked = [
            name for name in alternate if name == "AppIconPad" or name.endswith("Pad") or name.startswith("PodIconPad")
        ]
        if leaked:
            raise SystemExit(f"{key} 残留未清理的 Pad 键名: {leaked[:5]}")
        target_map = {k: (k if key == "CFBundleIcons" else v) for k, v in expected.items()}
        mismatch = [k for k, target in target_map.items() if not _points_to_asset(alternate.get(k), target)]
        if mismatch:
            raise SystemExit(f"{key} 目标图标资产映射错误: {mismatch[:5]}")
    print(f"[OK] 已校验 {len(expected)} 组 iPhone/iPad 备用图标及双主图标映射 ({plist_path})")


def main() -> None:
    args = sys.argv[1:]
    verify_mode = False
    if args and args[0] == "--verify":
        verify_mode = True
        args = args[1:]
    if len(args) != 1:
        raise SystemExit("用法: python3 tools/patch_ipad_icons.py [--verify] <Info.plist 路径>")
    plist_path = Path(args[0])
    if not plist_path.is_file():
        raise SystemExit(f"找不到目标 Info.plist: {plist_path}")
    if verify_mode:
        verify_info_plist(plist_path)
        return
    changed = patch_info_plist(plist_path)
    state = "已更新 iPad 专属图标分流" if changed else "iPad 图标分流已为最新"
    print(f"[OK] {state}: {plist_path}")


if __name__ == "__main__":
    main()
