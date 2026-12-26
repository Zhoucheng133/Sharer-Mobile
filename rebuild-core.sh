#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
case "$(uname -s)" in
  Darwin) host=darwin-x86_64; sdk="$HOME/Library/Android/sdk" ;;
  Linux) host=linux-x86_64; sdk="$HOME/Android/Sdk" ;;
  *) echo "Use a macOS or Linux build host." >&2; exit 1 ;;
esac
ndk="${ANDROID_NDK_HOME:-${ANDROID_HOME:-$sdk}/ndk/28.2.13676358}"
bin="$ndk/toolchains/llvm/prebuilt/$host/bin"
(
  cd core/frontend
  bun install --frozen-lockfile
  bun run build
)
(cd core && go test ./...)

build_library() {
  local abi=$1 arch=$2 compiler=$3
  local out="build/$abi" cc="$bin/${compiler}24-clang"
  if [[ "$abi" == arm64-v8a ]]; then out=build; fi
  [[ -x "$cc" ]] || { echo "Missing NDK compiler: $cc" >&2; exit 1; }
  (
    cd core
    mkdir -p "$out"
    export CGO_ENABLED=1 GOOS=android GOARCH="$arch" CC="$cc"
    if [[ "$arch" == arm ]]; then export GOARM=7; fi
    go build -trimpath -buildmode=c-shared -ldflags="-s -w" -o "$out/libserver.so" .
    grep -F 'extern int StartServices(char* port, char* path, char* users, int readonly, int services);' "$out/libserver.h"
    grep -F 'extern void StopServer(void);' "$out/libserver.h"
    exports=$("$bin/llvm-nm" -D --defined-only "$out/libserver.so")
    for symbol in StartServices StopServer; do
      grep -E " T ${symbol}$" <<< "$exports"
    done
  )
  local dest="android/app/src/main/jniLibs/$abi"
  mkdir -p "$dest"
  install -m 644 "core/$out/libserver.so" "$dest/libserver.so"
}

build_library arm64-v8a arm64 aarch64-linux-android
build_library armeabi-v7a arm armv7a-linux-androideabi
build_library x86_64 amd64 x86_64-linux-android
