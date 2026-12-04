#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SIGN_DIR="${HOME}/.crescent-command-signing"
KEYSTORE="${SIGN_DIR}/game-release-key.jks"
FINGERPRINT_FILE="${SIGN_DIR}/fingerprint.sha256"
ENV_FILE="${SIGN_DIR}/signing.env"
PRESET_TEMPLATE="${ROOT}/android/export_presets.template.cfg"
PRESET="${ROOT}/game/export_presets.cfg"
PRESET_BACKUP="${ROOT}/android/.export_presets.current.cfg"
VERSION_ENV="${ROOT}/android/version.env"
OUT_DIR="${ROOT}/builds/release"
APK="${OUT_DIR}/CrescentCommand.apk"

fail() { echo "BUILD FAILED: $*" >&2; exit 1; }
normalize_sha() { tr -d ' \t\r\n:' | tr '[:lower:]' '[:upper:]'; }

[ -f "$KEYSTORE" ] || fail "Release keystore missing at $KEYSTORE. Run tools/setup_signing.sh once on a trusted machine."
[ -f "$ENV_FILE" ] || fail "Signing credentials missing at $ENV_FILE."
[ -f "$FINGERPRINT_FILE" ] || fail "Recorded certificate fingerprint missing at $FINGERPRINT_FILE."
[ -f "$PRESET_TEMPLATE" ] || fail "Export preset template missing."
[ -f "$VERSION_ENV" ] || fail "Version file missing: $VERSION_ENV"

set -a
# shellcheck disable=SC1090
source "$ENV_FILE"
# shellcheck disable=SC1090
source "$VERSION_ENV"
set +a

[ "$KEYSTORE_PATH" = "$KEYSTORE" ] || fail "Keystore path in credentials does not match expected location."
[ "$KEYSTORE_ALIAS" = "game-release" ] || fail "Unexpected key alias."

EXPECTED_SHA="$(normalize_sha < "$FINGERPRINT_FILE")"
ACTUAL_SHA="$(keytool -list -v -keystore "$KEYSTORE" -alias "$KEYSTORE_ALIAS" -storepass "$STORE_PASSWORD" 2>/dev/null | grep -i 'SHA256:' | head -1 | sed 's/.*SHA256: *//' | normalize_sha)"
[ -n "$ACTUAL_SHA" ] || fail "Cannot read keystore certificate."
[ "$ACTUAL_SHA" = "$EXPECTED_SHA" ] || fail "Keystore certificate fingerprint changed. Refusing to sign."

GODOT_BIN="${GODOT_BIN:-}"
if [ -z "$GODOT_BIN" ]; then
  GODOT_BIN="$(command -v godot || command -v godot4 || true)"
fi
[ -n "$GODOT_BIN" ] || fail "Godot 4.x editor binary not found. Set GODOT_BIN=/path/to/godot."

SDK="${ANDROID_HOME:-${ANDROID_SDK_ROOT:-}}"
[ -n "$SDK" ] || fail "Android SDK not found. Set ANDROID_HOME (or ANDROID_SDK_ROOT)."
[ -d "$SDK" ] || fail "Android SDK directory does not exist: $SDK"
ls -d "$SDK"/platforms/android-* >/dev/null 2>&1 || fail "No Android platform installed in $SDK/platforms."
ls -d "$HOME/.local/share/godot/export_templates/"* >/dev/null 2>&1 || fail "Godot export templates not installed."

cp "$PRESET" "$PRESET_BACKUP" 2>/dev/null || true
restore_preset() {
  if [ -f "$PRESET_BACKUP" ]; then
    cp "$PRESET_BACKUP" "$PRESET"
    rm -f "$PRESET_BACKUP"
  else
    sed -e 's#^keystore/release=.*#keystore/release=""#' \
        -e 's#^keystore/release_user=.*#keystore/release_user=""#' \
        -e 's#^keystore/release_password=.*#keystore/release_password=""#' \
        "$PRESET_TEMPLATE" > "$PRESET"
  fi
  chmod 644 "$PRESET"
}
trap restore_preset EXIT

sed -e "s#__KEYSTORE_PATH__#${KEYSTORE_PATH}#" \
    -e "s#__KEY_ALIAS__#${KEYSTORE_ALIAS}#" \
    -e "s#__STORE_PASSWORD__#${STORE_PASSWORD}#" \
    -e "s#__VERSION_CODE__#${VERSION_CODE}#" \
    -e "s#__VERSION_NAME__#${VERSION_NAME}#" \
    "$PRESET_TEMPLATE" > "$PRESET"
chmod 600 "$PRESET"

mkdir -p "$OUT_DIR"
echo "Building Crescent Command ${VERSION_NAME} (versionCode ${VERSION_CODE})..."
"$GODOT_BIN" --headless --path "$ROOT/game" --export-release "Android" "$APK"

[ -s "$APK" ] || fail "Export produced no APK at $APK."
python3 -c "import zipfile,sys; z=zipfile.ZipFile(sys.argv[1]); bad=z.testzip(); sys.exit(1 if bad else 0)" "$APK" || fail "APK is not a valid ZIP archive."

if command -v apksigner >/dev/null 2>&1; then
  APK_SHA="$(apksigner verify --print-certs "$APK" | grep -i 'Signer #1 certificate SHA-256 digest' | head -1 | sed 's/.*digest: *//' | normalize_sha)"
else
  APK_SHA="$(keytool -printcert -jarfile "$APK" 2>/dev/null | grep -i 'SHA256:' | head -1 | sed 's/.*SHA256: *//' | normalize_sha)"
fi
[ -n "$APK_SHA" ] || fail "Cannot read APK signing certificate."
[ "$APK_SHA" = "$EXPECTED_SHA" ] || fail "APK certificate does not match permanent release fingerprint."

APK_SIZE="$(stat -c %s "$APK")"
echo "BUILD OK"
echo "Version: ${VERSION_NAME} (versionCode ${VERSION_CODE})"
echo "APK: $APK"
echo "Size: $APK_SIZE bytes"
echo "SHA-256 signer: $APK_SHA"
