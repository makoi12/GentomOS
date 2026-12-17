#!/usr/bin/env bash
set -euo pipefail

show_msg() {
  local kind="$1" title="$2" body="$3"
  if command -v yad >/dev/null 2>&1 && [[ -n "${DISPLAY:-}${WAYLAND_DISPLAY:-}" ]]; then
    yad --"$kind" --title="$title" --text="$body" --width=440 --center --window-icon=gentom-apk 2>/dev/null || true
  else
    echo "[$title] $body" >&2
  fi
}

APK_FILE="${1:-}"
if [[ -z "${APK_FILE}" ]]; then
  if command -v yad >/dev/null 2>&1 && [[ -n "${DISPLAY:-}${WAYLAND_DISPLAY:-}" ]]; then
    APK_FILE=$(yad --file --title="Open Android App (APK)" --window-icon=gentom-apk \
      --file-filter="Android Packages (*.apk)|*.apk" --width=640 --height=420 --center) || exit 0
  else
    echo "[ERROR] Usage: gentom-apk-installer <app.apk>" >&2
    exit 1
  fi
fi

if [[ ! -f "${APK_FILE}" ]]; then
  show_msg error "GentomDroid" "APK file not found:\n${APK_FILE}"
  exit 1
fi

SYS_IMG="/var/lib/gentomos/android17/system.img"
if [[ ! -f "${SYS_IMG}" ]]; then
  show_msg info "GentomDroid Setup Required" \
    "The hidden Android 17 engine image (system.img) is not ready yet.\n\nRun in Kitty:\n<b>sudo gentom-android-setup</b>"
  exit 1
fi

for cmd in adb scrcpy; do
  if ! command -v "$cmd" >/dev/null 2>&1; then
    show_msg error "GentomDroid" "Missing required component: <b>$cmd</b>."
    exit 1
  fi
done

APK_ABS="$(realpath "${APK_FILE}")"
ADB_TARGET="127.0.0.1:5555"

# Verify Android 17 boot components exist before starting QEMU/KVM runtime
if [[ ! -f /var/lib/gentomos/android17/kernel || ! -f /var/lib/gentomos/android17/ramdisk.img ]]; then
  show_msg info "GentomDroid Boot Image Missing" \
    "Android 17 system.img is present, but <b>kernel</b> and <b>ramdisk.img</b> are missing in:\n/var/lib/gentomos/android17/\n\nPlace matching Android 17 x86_64 kernel + ramdisk.img there, then try again."
  exit 1
fi

# Silently wake the hidden GentomDroid Android 17 runtime in the background
if ! systemctl is-active --quiet gentom-android17.service; then
  if ! sudo -n systemctl start gentom-android17.service 2>/dev/null; then
    pkexec systemctl start gentom-android17.service || {
      show_msg error "GentomDroid" "Could not start the hidden Android 17 engine.\nCheck: journalctl -u gentom-android17"
      exit 1
    }
  fi
fi

adb connect "${ADB_TARGET}" >/dev/null 2>&1 || true
if ! timeout 45 adb -s "${ADB_TARGET}" wait-for-device; then
  show_msg error "GentomDroid" "Timed out waiting for Android 17 engine.\nCheck: journalctl -u gentom-android17"
  exit 1
fi

PKG_NAME=""
if command -v aapt >/dev/null 2>&1; then
  PKG_NAME="$(aapt dump badging "${APK_ABS}" 2>/dev/null | awk -F"'" '/package: name=/{print $2; exit}')"
fi
[[ -z "${PKG_NAME}" ]] && PKG_NAME="$(basename "${APK_ABS}" .apk | tr -cd '[:alnum:]._')"

# Install only if not already installed (or upgrade silently)
if ! adb -s "${ADB_TARGET}" install -r "${APK_ABS}" >/dev/null 2>&1; then
  show_msg error "GentomDroid" "Failed to open/install:\n$(basename "${APK_ABS}")"
  exit 1
fi

/usr/local/bin/gentom-desktop-gen "${APK_ABS}" "${PKG_NAME}" 2>/dev/null || true

# Immediately open the app in its own seamless desktop window (like a native app)
nohup /usr/local/bin/gentom-android-launch "${PKG_NAME}" >/dev/null 2>&1 &
echo "[OK] Launched ${PKG_NAME} via hidden GentomDroid Android 17 engine."
