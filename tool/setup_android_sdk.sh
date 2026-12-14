#!/usr/bin/env bash
# Installer Android SDK command-line untuk build lokal di sandbox.
# CI memakai setup-java + Flutter Action, jadi script ini opsional.
set -euo pipefail

SDK_ROOT="${1:-/home/user/.cache/android-sdk}"
TOOLS_ZIP="commandlinetools-linux-9862592_latest.zip"
TOOLS_URL="https://dl.google.com/android/repository/${TOOLS_ZIP}"
mkdir -p "$SDK_ROOT/cmdline-tools" "$SDK_ROOT/licenses"

if [ ! -x "$SDK_ROOT/cmdline-tools/latest/bin/sdkmanager" ]; then
  curl -fsSL -o "/tmp/${TOOLS_ZIP}" "$TOOLS_URL"
  rm -rf "$SDK_ROOT/cmdline-tools/latest"
  unzip -q -o "/tmp/${TOOLS_ZIP}" -d "$SDK_ROOT/cmdline-tools"
  mv "$SDK_ROOT/cmdline-tools/cmdline-tools" "$SDK_ROOT/cmdline-tools/latest"
  rm -f "/tmp/${TOOLS_ZIP}"
fi

SDKMANAGER="$SDK_ROOT/cmdline-tools/latest/bin/sdkmanager"
yes | "$SDKMANAGER" --sdk_root="$SDK_ROOT" --licenses >/dev/null 2>&1 || true
"$SDKMANAGER" --sdk_root="$SDK_ROOT" \
  "platform-tools" "platforms;android-36" "platforms;android-37.1" "build-tools;36.0.0" "build-tools;37.0.0"

printf 'ANDROID_HOME=%s\n' "$SDK_ROOT"
printf 'ANDROID_SDK_ROOT=%s\n' "$SDK_ROOT"
