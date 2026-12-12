#!/usr/bin/env python3
"""从 RELEASE_NOTES.md 提取对应版本的发行说明，供 GitHub Release 使用。"""

from __future__ import annotations

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
NOTES_PATH = ROOT / "RELEASE_NOTES.md"


def extract_notes(version: str) -> str:
    text = NOTES_PATH.read_text(encoding="utf-8")
    sections = re.split(r"(?m)^(?=##\s+)", text.strip())
    target_pattern = re.compile(rf"^##\s+PodsStats\s+{re.escape(version)}(?:\s|$)", re.IGNORECASE)
    for sec in sections:
        if target_pattern.match(sec.strip()):
            return sec.strip() + "\n"
    # 若尚未撰写该版本号条目，则回退使用最新一条或默认说明
    if sections and sections[0].strip().startswith("## "):
        return f"## PodsStats {version}\n\n{sections[0].strip()}\n"
    return f"## PodsStats {version}\n\nPodsStats / PodHours {version} 正式发布。\n"


if __name__ == "__main__":
    ver = (sys.argv[1] if len(sys.argv) > 1 else "").strip().lstrip("vV")
    if not ver:
        raise SystemExit("Usage: extract_release_notes.py <version>")
    out = Path(sys.argv[2]) if len(sys.argv) > 2 else ROOT / "release-notes-generated.md"
    out.write_text(extract_notes(ver), encoding="utf-8")
    print(f"Generated release notes for {ver} -> {out}")
