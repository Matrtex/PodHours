#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

version=2.49.1
checksum=85a9fc411a8d0c1679093b9cd56f6cc4d6b360758eb8a0819cc730e10730f63b
scratch="$(mktemp -d)"
trap 'rm -r -- "$scratch"' EXIT

curl --fail --silent --show-error --location --retry 2 --connect-timeout 10 --max-time 60 \
  "https://github.com/yonaskolb/XcodeGen/releases/download/$version/xcodegen.zip" \
  --output "$scratch/xcodegen.zip"
printf '%s  %s\n' "$checksum" "$scratch/xcodegen.zip" | shasum -a 256 --check
unzip -q "$scratch/xcodegen.zip" -d "$scratch"

python3 tools/make_icon.py PodsStats/Assets.xcassets/AppIcon.appiconset/icon-1024.png
python3 tools/make_icon.py PodsStats/Assets.xcassets/AppIconJade.appiconset/icon-1024.png jade
python3 tools/make_icon.py PodsStats/Assets.xcassets/AppIconInk.appiconset/icon-1024.png ink
python3 tools/make_icon.py PodsStats/Assets.xcassets/AppIconPlum.appiconset/icon-1024.png plum
python3 tools/make_icon.py --variants PodsStats/Assets.xcassets
python3 tools/make_icon.py PodsStatsWatch/Assets.xcassets/AppIcon.appiconset/icon-1024.png
"$scratch/xcodegen/bin/xcodegen" generate
