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
if ! command -v cmake >/dev/null || [[ ! -f "$source_dir/CMakeLists.txt" ]]; then
  printf 'Install CMake 3.28 or newer and run bash tools/prepare_project.sh first.\n' >&2
  exit 1
fi

sdk="$(xcrun --sdk "$PLATFORM_NAME" --show-sdk-path)"
build_slice() {
  local arch="$1" build_dir="$TARGET_TEMP_DIR/llama-$1" archive library
  local archives=()
  shift
  if [[ "$PLATFORM_NAME" == macosx && "$arch" == x86_64 ]]; then
    # ggml 的原生构建可能默认启用 AVX2 等扩展，固定分发包的 Intel 指令基线。
    set -- -DGGML_SSE42=ON -DGGML_AVX=OFF -DGGML_AVX2=OFF -DGGML_BMI2=OFF \
      -DGGML_FMA=OFF -DGGML_F16C=OFF
  fi
  # 使用 MinSizeRel (-Os) 与按节拆分编译，便于链接器裁剪未使用的量化与模型加载代码。
  cmake -S "$source_dir" -B "$build_dir" -G "Unix Makefiles" \
    -DCMAKE_BUILD_TYPE=MinSizeRel -DCMAKE_SYSTEM_NAME="$system" -DCMAKE_SYSTEM_PROCESSOR="$arch" \
    -DCMAKE_C_FLAGS="-Os -DNDEBUG -ffunction-sections -fdata-sections" \
    -DCMAKE_CXX_FLAGS="-Os -DNDEBUG -ffunction-sections -fdata-sections" \
    -DCMAKE_OSX_SYSROOT="$sdk" -DCMAKE_OSX_ARCHITECTURES="$arch" \
    -DCMAKE_OSX_DEPLOYMENT_TARGET="$deployment" \
    -DBUILD_SHARED_LIBS=OFF -DGGML_CPU=ON -DGGML_CPU_ALL_VARIANTS=OFF -DGGML_METAL=OFF -DGGML_ACCELERATE=OFF \
    -DGGML_NATIVE=OFF -DGGML_BLAS=OFF -DGGML_OPENMP=OFF -DGGML_BACKEND_DL=OFF \
    -DLLAMA_BUILD_COMMON=OFF -DLLAMA_BUILD_TESTS=OFF -DLLAMA_BUILD_TOOLS=OFF \
    -DLLAMA_BUILD_EXAMPLES=OFF -DLLAMA_BUILD_SERVER=OFF -DLLAMA_BUILD_APP=OFF \
    -DLLAMA_BUILD_MTMD=OFF "$@"
  cmake --build "$build_dir" --target llama --parallel 3
  for library in llama ggml ggml-base ggml-cpu; do
    archive="$(find "$build_dir" -type f -name "lib$library.a" -print -quit)"
    if [[ -z "$archive" ]]; then
      printf 'Missing %s static library: lib%s.a\n' "$arch" "$library" >&2
      return 1
    fi
    archives+=("$archive")
  done
  xcrun libtool -static -o "$build_dir/libPodsStatsLlama.a" "${archives[@]}"
  [[ "$(xcrun lipo -archs "$build_dir/libPodsStatsLlama.a")" == "$arch" ]]
}

# ggml 按单个目标架构选择 CPU 后端；通用构建需先分别编译后再合并。
read -ra architectures <<< "$ARCHS"
slices=()
for arch in "${architectures[@]}"; do
  build_slice "$arch"
  slices+=("$TARGET_TEMP_DIR/llama-$arch/libPodsStatsLlama.a")
done
output="$TARGET_TEMP_DIR/libPodsStatsLlama.a"
if [[ "${#slices[@]}" -eq 1 ]]; then
  cp "${slices[0]}" "$output"
else
  xcrun lipo -create "${slices[@]}" -output "$output"
fi
