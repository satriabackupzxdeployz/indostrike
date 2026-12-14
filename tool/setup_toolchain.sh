#!/usr/bin/env bash
# Pasang toolchain build lokal di luar workspace snapshot.
# Berguna kalau sandbox direset; CI GitHub Actions tidak memakai script ini.
set -euo pipefail

PREFIX="${1:-/home/user/.cache}"
FLUTTER_VERSION="${FLUTTER_VERSION:-3.50.3}"
DART_VERSION="${DART_VERSION:-3.14.3}"
mkdir -p "$PREFIX/flutter-sdk" "$PREFIX/xdg-config" "$PREFIX/pub-cache"

if [ ! -x "$PREFIX/flutter-sdk/flutter/bin/flutter" ]; then
  curl -fsSL -o "$PREFIX/flutter.tar.xz" \
    "https://storage.googleapis.com/flutter_infra_release/releases/stable/linux/flutter_linux_${FLUTTER_VERSION}-stable.tar.xz"
  tar -xf "$PREFIX/flutter.tar.xz" -C "$PREFIX/flutter-sdk"
  rm -f "$PREFIX/flutter.tar.xz"
fi

export XDG_CONFIG_HOME="$PREFIX/xdg-config"
export PUB_CACHE="$PREFIX/pub-cache"
export PATH="$PREFIX/flutter-sdk/flutter/bin:$PATH"
flutter --version
flutter config --no-analytics
echo "Dart: ${DART_VERSION}"
echo "Gunakan: XDG_CONFIG_HOME=$XDG_CONFIG_HOME PUB_CACHE=$PUB_CACHE $PREFIX/flutter-sdk/flutter/bin/flutter pub get"
