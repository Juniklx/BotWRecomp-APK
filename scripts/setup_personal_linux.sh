#!/usr/bin/env bash
# Personal Linux x86_64 / Colab setup. No game files or credentials used here.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
[ "$(uname -m)" = x86_64 ] || { echo "Requires Linux x86_64."; exit 1; }
SUDO=()
if [ "$(id -u)" -ne 0 ]; then SUDO=(sudo); fi
"${SUDO[@]}" apt-get update -q
"${SUDO[@]}" apt-get install -y openjdk-17-jdk ninja-build ccache unzip curl git build-essential python3-pip
python3 -m pip install --quiet uv 'cmake>=3.24'
export PATH="$HOME/.local/bin:$PATH"
command -v uv
cmake --version
SDK="${BOTW_SDK_DIR:-$HOME/android-sdk}"
mkdir -p "$SDK/cmdline-tools"
if [ ! -x "$SDK/cmdline-tools/latest/bin/sdkmanager" ]; then
  tmp="$(mktemp -d)"
  trap 'rm -rf "$tmp"' EXIT
  curl -fL --retry 3 https://dl.google.com/android/repository/commandlinetools-linux-11076708_latest.zip -o "$tmp/tools.zip"
  unzip -q "$tmp/tools.zip" -d "$tmp"
  mv "$tmp/cmdline-tools" "$SDK/cmdline-tools/latest"
fi
export JAVA_HOME=/usr/lib/jvm/java-17-openjdk-amd64
export ANDROID_HOME="$SDK"
export ANDROID_SDK_ROOT="$SDK"
export ANDROID_NDK_HOME="$SDK/ndk/27.2.12479018"
export PATH="$JAVA_HOME/bin:$SDK/cmdline-tools/latest/bin:$PATH"
SDKMANAGER="$SDK/cmdline-tools/latest/bin/sdkmanager"
[ "${BOTW_ACCEPT_SDK_LICENSES:-}" = yes ] || { echo "Read and accept Android SDK licenses before setting BOTW_ACCEPT_SDK_LICENSES=yes."; exit 1; }
set +o pipefail
yes | "$SDKMANAGER" --sdk_root="$SDK" --licenses >/dev/null
set -o pipefail
"$SDKMANAGER" --sdk_root="$SDK" "platforms;android-35" "build-tools;35.0.0" "ndk;27.2.12479018"
test -x "$ANDROID_HOME/build-tools/35.0.0/apksigner"
test -f "$ANDROID_NDK_HOME/build/cmake/android.toolchain.cmake"
{
  printf 'export JAVA_HOME=%q\n' "$JAVA_HOME"
  printf 'export ANDROID_HOME=%q\n' "$ANDROID_HOME"
  printf 'export ANDROID_SDK_ROOT=%q\n' "$ANDROID_SDK_ROOT"
  printf 'export ANDROID_NDK_HOME=%q\n' "$ANDROID_NDK_HOME"
  printf 'export PATH=%q:$PATH\n' "$HOME/.local/bin:$JAVA_HOME/bin:$SDK/cmdline-tools/latest/bin"
} > "$ROOT/.botw-apk-env"
printf 'sdk.dir=%s\n' "$SDK" > "$ROOT/local.properties"
echo "Toolchain ready."
