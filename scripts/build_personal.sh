#!/usr/bin/env bash
# Usage: scripts/build_personal.sh /path/to/U-King.rpx /path/to/private-build-folder
# Keep RPX, generated code, ccache, key and final APK private; never upload to a public repository.
set -euo pipefail
umask 077
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
RPX="$(realpath "${1:?Specify your own USA v208 U-King.rpx}")"
PRIVATE="$(realpath -m "${2:?Specify private persistent folder}")"
case "$PRIVATE/" in "$ROOT/"*) echo "Private output must be outside checkout."; exit 1;; esac
EXPECTED=ba58da5b95ce929e005d058ceb08b9b2788d1ab2bbc8a6c189bbadca0bb34d30
test -f "$RPX"
[ "$(sha256sum "$RPX" | cut -d' ' -f1)" = "$EXPECTED" ] || { echo "Incorrect RPX: expected USA v208 (1.6.0)."; exit 1; }
source "$ROOT/.botw-apk-env"
cd "$ROOT"
mkdir -p "$PRIVATE/signing" "$PRIVATE/apks" "$ROOT/work"
# Never use public Actions cache for game-derived code.
export CCACHE_DIR="${BOTW_CCACHE_DIR:-$HOME/.cache/botw-personal-ccache}"
mkdir -p "$CCACHE_DIR"
export CCACHE_BASEDIR="$ROOT"
export CMAKE_C_COMPILER_LAUNCHER=ccache CMAKE_CXX_COMPILER_LAUNCHER=ccache
ccache --max-size "${BOTW_CCACHE_SIZE:-6G}"
CACHE="$PRIVATE/ccache.tar"
if [ "${BOTW_RESTORE_CACHE:-1}" = 1 ] && [ -f "$CACHE" ] && [ ! -f "$CCACHE_DIR/.botw-restored" ]; then
  tar -xf "$CACHE" -C "$CCACHE_DIR"
  touch "$CCACHE_DIR/.botw-restored"
fi
# Flush the private cache even on a normal build failure. A forcibly terminated VM may lose the latest cache.
save_cache() {
  if [ "${BOTW_SAVE_CACHE:-1}" = 1 ]; then
    ccache --show-stats || true
    if tar -cf "$CACHE.tmp" -C "$CCACHE_DIR" .; then mv -f "$CACHE.tmp" "$CACHE"; else rm -f "$CACHE.tmp"; echo "Cache archive failed." >&2; fi
  fi
}
trap save_cache EXIT
scripts/fetch_deps.sh
scripts/apply_patches.sh
ENGINE="$(git -C engine rev-parse HEAD)"
GENKEY="$EXPECTED:$ENGINE"
if [ ! -f work/generated/.botw-generation-key ] || [ "$(cat work/generated/.botw-generation-key)" != "$GENKEY" ]; then
  rm -rf work/generated
  scripts/recompile_dump.sh "$RPX"
  printf '%s\n' "$GENKEY" > work/generated/.botw-generation-key
fi
export JOBS="${JOBS:-2}"
# Avoid inheriting aggressive CPU/PGO flags from other tests; V1 baseline uses upstream Cortex-A78.
export BOTW_CPU=cortex-a78
unset BOTW_PGO BOTW_PGO_DATA
scripts/build_native.sh
bash ./gradlew --no-daemon assembleDebug
APK=app/build/outputs/apk/debug/app-debug.apk
test -f "$APK"
unzip -Z1 "$APK" > work/apk-entries.txt
for lib in libmain.so libSDL3.so libhook_impl.so libmain_hook.so libfile_redirect_hook.so libgsl_alloc_hook.so; do
  grep -Fx "lib/arm64-v8a/$lib" work/apk-entries.txt >/dev/null || { echo "Missing $lib"; exit 1; }
done
# Signing key generated once and retained on private storage. Password passed only through environment.
: "${BOTW_KEY_PASSWORD:?Set the private signing password through a secure prompt}"
KEY="$PRIVATE/signing/botw-personal.p12"
ALIAS=botw-personal
if [ ! -f "$KEY" ]; then
  "$JAVA_HOME/bin/keytool" -genkeypair -storetype PKCS12 -keystore "$KEY" -alias "$ALIAS" \
    -keyalg RSA -keysize 3072 -validity 10000 -dname "CN=BotWRecomp Personal" \
    -storepass:env BOTW_KEY_PASSWORD -keypass:env BOTW_KEY_PASSWORD
fi
OUT="$PRIVATE/apks/BotWRecomp-V1.2-$(git rev-parse --short HEAD).apk"
SIGNER="$ANDROID_HOME/build-tools/35.0.0/apksigner"
"$SIGNER" sign --ks "$KEY" --ks-key-alias "$ALIAS" --ks-pass env:BOTW_KEY_PASSWORD \
  --key-pass env:BOTW_KEY_PASSWORD --out "$OUT" "$APK"
"$SIGNER" verify --verbose --print-certs "$OUT"
sha256sum "$OUT" > "$OUT.sha256"
echo "Personal APK: $OUT"
