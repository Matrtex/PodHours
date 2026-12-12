#!/usr/bin/env bash
set -euo pipefail

export PATH="/opt/homebrew/bin:/usr/local/bin:/Applications/CMake.app/Contents/bin:$PATH"

case "$PLATFORM_NAME" in
  iphoneos|iphonesimulator) system=iOS; deployment="$IPHONEOS_DEPLOYMENT_TARGET" ;;
  macosx) system=Darwin; deployment="$MACOSX_DEPLOYMENT_TARGET" ;;
  xros|xrsimulator) system=visionOS; deployment="$XROS_DEPLOYMENT_TARGET" ;;
  *) printf 'Unsupported model build platform: %s\n' "$PLATFORM_NAME" >&2; exit 1 ;;
esac

source_dir="$SRCROOT/build/local-ai/source"
build_dir="$TARGET_TEMP_DIR/llama"
if ! command -v cmake >/dev/null || [[ ! -f "$source_dir/CMakeLists.txt" ]]; then
  printf 'Install CMake 3.28 or newer and run bash tools/prepare_project.sh first.\n' >&2
  exit 1
fi

sdk="$(xcrun --sdk "$PLATFORM_NAME" --show-sdk-path)"
cmake -S "$source_dir" -B "$build_dir" -G "Unix Makefiles" \
  -DCMAKE_BUILD_TYPE=Release -DCMAKE_SYSTEM_NAME="$system" \
  -DCMAKE_OSX_SYSROOT="$sdk" -DCMAKE_OSX_ARCHITECTURES="${ARCHS// /;}" \
  -DCMAKE_OSX_DEPLOYMENT_TARGET="$deployment" \
  -DBUILD_SHARED_LIBS=OFF -DGGML_CPU=ON -DGGML_METAL=OFF -DGGML_ACCELERATE=OFF \
  -DGGML_NATIVE=OFF -DGGML_BLAS=OFF -DGGML_OPENMP=OFF -DGGML_BACKEND_DL=OFF \
  -DLLAMA_BUILD_COMMON=OFF -DLLAMA_BUILD_TESTS=OFF -DLLAMA_BUILD_TOOLS=OFF \
  -DLLAMA_BUILD_EXAMPLES=OFF -DLLAMA_BUILD_SERVER=OFF -DLLAMA_BUILD_APP=OFF \
  -DLLAMA_BUILD_MTMD=OFF
cmake --build "$build_dir" --target llama --parallel 3

archives=()
for library in llama ggml ggml-base ggml-cpu; do
  archive="$(find "$build_dir" -type f -name "lib$library.a" -print -quit)"
  if [[ -z "$archive" ]]; then
    printf 'Missing static library: lib%s.a\n' "$library" >&2
    exit 1
  fi
  archives+=("$archive")
done
xcrun libtool -static -o "$TARGET_TEMP_DIR/libPodsStatsLlama.a" "${archives[@]}"
