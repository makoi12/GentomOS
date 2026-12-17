#!/usr/bin/env bash
set -euo pipefail

# 1. KDE Plasma ScreenSaver DBus lock (works on both X11 & Wayland when running)
if command -v qdbus6 >/dev/null 2>&1; then
  if qdbus6 org.freedesktop.ScreenSaver /ScreenSaver Lock >/dev/null 2>&1; then
    exit 0
  fi
fi
if command -v qdbus >/dev/null 2>&1; then
  if qdbus org.freedesktop.ScreenSaver /ScreenSaver Lock >/dev/null 2>&1; then
    exit 0
  fi
fi

# 2. Direct KDE kscreenlocker_greet fallback
for bin in \
  /usr/lib/x86_64-linux-gnu/libexec/kscreenlocker_greet \
  /usr/lib/aarch64-linux-gnu/libexec/kscreenlocker_greet \
  /usr/libexec/kscreenlocker_greet; do
  if [[ -x "${bin}" ]]; then
    "${bin}" --immediateLock &
    exit 0
  fi
done

# 3. Direct locker fallback on X11 / Wayland (always works immediately)
if [[ -n "${WAYLAND_DISPLAY:-}" ]] && command -v swaylock >/dev/null 2>&1; then
  exec swaylock -f -c 0B101B
fi
if command -v i3lock >/dev/null 2>&1; then
  exec i3lock -n -c 0B101B
fi

# 4. systemd logind fallback
if command -v loginctl >/dev/null 2>&1; then
  loginctl lock-session "${XDG_SESSION_ID:-}" 2>/dev/null || loginctl lock-session 2>/dev/null || true
fi
