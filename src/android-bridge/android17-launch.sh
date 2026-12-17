#!/usr/bin/env bash
set -euo pipefail

PKG_NAME="${1:?Usage: gentom-android-launch <package_name> [window_title]}"
APP_TITLE="${2:-${PKG_NAME}}"
ADB_TARGET="127.0.0.1:5555"

if [[ ! -f /var/lib/gentomos/android17/system.img ]]; then
  if command -v yad >/dev/null 2>&1 && [[ -n "${DISPLAY:-}${WAYLAND_DISPLAY:-}" ]]; then
    yad --info --title="Gentom Android 17" --window-icon=gentom-apk --width=420 --center \
      --text="Android 17 is not initialized yet.\nRun <b>sudo gentom-android-setup</b> in Kitty first."
  else
    echo "[ERROR] Android 17 system.img missing. Run 'sudo gentom-android-setup' first." >&2
  fi
  exit 1
fi

if ! systemctl is-active --quiet gentom-android17.service; then
  sudo -n systemctl start gentom-android17.service 2>/dev/null || pkexec systemctl start gentom-android17.service
fi

adb connect "${ADB_TARGET}" >/dev/null 2>&1 || true
timeout 45 adb -s "${ADB_TARGET}" wait-for-device

exec scrcpy \
  --tcpip="${ADB_TARGET}" \
  --new-display=1280x800 \
  --start-app="${PKG_NAME}" \
  --window-title="${APP_TITLE}" \
  --no-audio-playback
