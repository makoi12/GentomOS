#!/usr/bin/env bash
set -euo pipefail

TARGET="${1:-}"
if [[ -z "$TARGET" || ! -e "$TARGET" ]]; then
  echo "Usage: gentom-run <file.apk | file.AppImage | file.deb | file.flatpak | file.flatpakref | binary.elf>" >&2
  exit 1
fi

ABS_PATH="$(realpath "$TARGET")"
LOWER_NAME="$(basename "$ABS_PATH" | tr '[:upper:]' '[:lower:]')"

notify_msg() {
  local title="$1" body="$2"
  if command -v notify-send >/dev/null 2>&1; then
    notify-send "$title" "$body" 2>/dev/null || true
  elif command -v yad >/dev/null 2>&1 && [[ -n "${DISPLAY:-}${WAYLAND_DISPLAY:-}" ]]; then
    yad --info --title="$title" --text="$body" --width=400 --center --timeout=6 2>/dev/null || true
  fi
}

case "$LOWER_NAME" in
  *.apk)
    exec /usr/local/bin/gentom-apk-installer "$ABS_PATH"
    ;;
  *.flatpak|*.flatpakref)
    exec /usr/local/bin/gentom-flatpak-manager "$ABS_PATH"
    ;;
  *.appimage)
    chmod +x "$ABS_PATH" 2>/dev/null || true
    exec "$ABS_PATH" "${@:2}"
    ;;
  *.deb)
    notify_msg "GentomOS Package Runner" "Installing $(basename "$ABS_PATH")..."
    if command -v pkexec >/dev/null 2>&1; then
      exec pkexec apt-get install -y "$ABS_PATH"
    else
      exec sudo apt-get install -y "$ABS_PATH"
    fi
    ;;
  *)
    if file "$ABS_PATH" 2>/dev/null | grep -qiE "ELF|executable"; then
      chmod +x "$ABS_PATH" 2>/dev/null || true
      exec "$ABS_PATH" "${@:2}"
    else
      exec xdg-open "$ABS_PATH"
    fi
    ;;
esac
