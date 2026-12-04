#!/usr/bin/env bash
set -euo pipefail

# Petualang Untidar — Release Build Helper (Godot 4.7.2)
# Usage:
#   ./scripts/tools/build_release.sh web
#   ./scripts/tools/build_release.sh android-apk
#   ./scripts/tools/build_release.sh android-aab
#   ./scripts/tools/build_release.sh all

TARGET="${1:-web}"
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$ROOT_DIR"

if ! command -v godot >/dev/null 2>&1; then
  echo "[ERROR] 'godot' binary not found in PATH."
  exit 1
fi

mkdir -p builds/web builds/android

export_web() {
  echo ">>> Exporting Web (HTML5/WebGL 2.0) release build..."
  godot --headless --export-release "Web" "builds/web/index.html"
  echo "[OK] Web build ready at builds/web/index.html"
}

export_android_apk() {
  echo ">>> Exporting Android (APK) release build..."
  godot --headless --export-release "Android (APK)" "builds/android/petualang-untidar.apk"
  echo "[OK] Android APK ready at builds/android/petualang-untidar.apk"
}

export_android_aab() {
  echo ">>> Exporting Android (AAB) release build..."
  godot --headless --export-release "Android (AAB)" "builds/android/petualang-untidar.aab"
  echo "[OK] Android AAB ready at builds/android/petualang-untidar.aab"
}

case "$TARGET" in
  web)
    export_web
    ;;
  android-apk)
    export_android_apk
    ;;
  android-aab)
    export_android_aab
    ;;
  all)
    export_web
    export_android_apk
    ;;
  *)
    echo "Usage: $0 {web|android-apk|android-aab|all}"
    exit 1
    ;;
esac
