#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"

case "$(uname -s)" in
  Darwin) host=darwin-x86_64; sdk="$HOME/Library/Android/sdk" ;;
  Linux)  host=linux-x86_64; sdk="$HOME/Android/Sdk" ;;
  *) echo "请在 macOS 或 Linux 上运行此脚本" >&2; exit 1 ;;
esac
sdk="${ANDROID_HOME:-${ANDROID_SDK_ROOT:-$sdk}}"
ndk="${ANDROID_NDK_HOME:-$sdk/ndk/28.2.13676358}"
bin="$ndk/toolchains/llvm/prebuilt/$host/bin"
abis=(arm64-v8a armeabi-v7a x86_64)

[[ -x "$bin/llvm-nm" ]] || {
  echo "找不到 $bin/llvm-nm，请设置 ANDROID_NDK_HOME 指向 Android NDK" >&2
  exit 1
}

[[ -e core/.git ]] || git submodule update --init -- core
[[ -e core/frontend/.git ]] || git -C core submodule update --init --recursive -- frontend
(
  cd core/frontend
  bun install --frozen-lockfile
  bun run build
  test -s dist/index.html
)
(cd core && go test ./...)

build_library() (
  cd core
  abi=$1
  case "$abi" in
    arm64-v8a)   arch=arm64; target=aarch64-linux-android ;;
    armeabi-v7a) arch=arm; target=armv7a-linux-androideabi; export GOARM=7 ;;
    x86_64)      arch=amd64; target=x86_64-linux-android ;;
  esac
  export CGO_ENABLED=1 GOOS=android GOARCH="$arch" CC="$bin/${target}24-clang"
  [[ -x "$CC" ]] || { echo "找不到编译器 $CC" >&2; exit 1; }

  echo "正在编译 Android $abi"
  out="build/$abi"
  mkdir -p "$out"
  go build -trimpath -buildmode=c-shared -ldflags="-s -w" -o "$out/libserver.so" .
  grep -F 'extern int StartServices(char* port, char* path, char* users, int readonly, int services);' "$out/libserver.h"
  grep -F 'extern void StopServer(void);' "$out/libserver.h"
  exports=$("$bin/llvm-nm" -D --defined-only "$out/libserver.so")
  for symbol in StartServer StartServices StopServer; do
    grep -Eq " T ${symbol}$" <<< "$exports" || {
      echo "$abi 缺少导出符号 $symbol" >&2
      exit 1
    }
  done
)

# 全部架构通过检查后再更新应用中的库。
for abi in "${abis[@]}"; do
  build_library "$abi"
done
for abi in "${abis[@]}"; do
  dest="android/app/src/main/jniLibs/$abi"
  mkdir -p "$dest"
  install -m 644 "core/build/$abi/libserver.so" "$dest/libserver.so"
  echo "已更新 $dest/libserver.so"
done
