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

llama_commit=1579b02545274244eb159d204218d8dfab37baf0
llama_checksum=4dbb399c78926173db017bf6305c2293193d6701def327ecb886790ec8016862
llama_root="$PWD/build/local-ai"
mkdir -p "$llama_root"
if [[ ! -f "$llama_root/llama.cpp-$llama_commit/include/llama.h" ]]; then
  curl --fail --silent --show-error --location --retry 2 --connect-timeout 10 --max-time 120 \
    "https://codeload.github.com/ggml-org/llama.cpp/tar.gz/$llama_commit" --output "$scratch/llama.tar.gz"
  printf '%s  %s\n' "$llama_checksum" "$scratch/llama.tar.gz" | shasum -a 256 --check
  tar -xzf "$scratch/llama.tar.gz" -C "$scratch"
  mv "$scratch/llama.cpp-$llama_commit" "$llama_root/"
fi
ln -sfn "llama.cpp-$llama_commit" "$llama_root/source"

python3 tools/make_icon.py PodsStats/Assets.xcassets/AppIcon.appiconset/icon-1024.png
python3 tools/make_icon.py PodsStats/Assets.xcassets/AppIconJade.appiconset/icon-1024.png jade
python3 tools/make_icon.py PodsStats/Assets.xcassets/AppIconInk.appiconset/icon-1024.png ink
python3 tools/make_icon.py PodsStats/Assets.xcassets/AppIconPlum.appiconset/icon-1024.png plum
python3 tools/make_icon.py --variants PodsStats/Assets.xcassets
python3 tools/make_icon.py PodsStatsWatch/Assets.xcassets/AppIcon.appiconset/icon-1024.png
"$scratch/xcodegen/bin/xcodegen" generate
