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
cc="$bin/aarch64-linux-android24-clang"
[[ -x "$cc" ]] || { echo "Set ANDROID_NDK_HOME to your NDK installation." >&2; exit 1; }
(
  cd core/frontend
  bun install --frozen-lockfile
  bun run build
)
(
  cd core
  go test ./...
  mkdir -p build
  CGO_ENABLED=1 GOOS=android GOARCH=arm64 CC="$cc" \
    go build -trimpath -buildmode=c-shared -ldflags="-s -w" -o build/libserver.so .
  grep -F 'extern void StartServer(char* port, char* path, char* users, int* readonly);' build/libserver.h
  grep -F 'extern void StopServer(void);' build/libserver.h
  exports=$("$bin/llvm-nm" -D --defined-only build/libserver.so)
  for symbol in StartServer StopServer; do
    grep -E " T ${symbol}$" <<< "$exports"
  done
)
install -m 644 core/build/libserver.so android/app/src/main/jniLibs/arm64-v8a/libserver.so
