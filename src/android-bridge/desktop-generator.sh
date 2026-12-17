#!/usr/bin/env bash
set -euo pipefail

APK_PATH="${1:?Usage: gentom-desktop-gen <apk_path> <package_name>}"
PKG_NAME="${2:?Usage: gentom-desktop-gen <apk_path> <package_name>}"

APP_LABEL="${PKG_NAME}"
if command -v aapt >/dev/null 2>&1; then
  PARSED_LABEL="$(aapt dump badging "${APK_PATH}" 2>/dev/null | awk -F"'" '/application-label:/{print $2; exit}')"
  [[ -n "${PARSED_LABEL}" ]] && APP_LABEL="${PARSED_LABEL}"
fi

DESKTOP_DIR="${HOME}/.local/share/applications"
mkdir -p "${DESKTOP_DIR}"

cat > "${DESKTOP_DIR}/gentom-android-${PKG_NAME}.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=${APP_LABEL} (Android 17)
Comment=Launch ${APP_LABEL} via GentomDroid
Exec=/usr/local/bin/gentom-android-launch "${PKG_NAME}" "${APP_LABEL}"
Icon=android
Terminal=false
Categories=Android;Application;
EOF

chmod 0644 "${DESKTOP_DIR}/gentom-android-${PKG_NAME}.desktop"
