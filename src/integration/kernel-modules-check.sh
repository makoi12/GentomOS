#!/usr/bin/env bash
set -euo pipefail

KVER="$(uname -r)"
if [[ -e /dev/kvm ]]; then
  echo "[OK] Kernel ${KVER}: /dev/kvm active (Hardware acceleration enabled)."
else
  echo "[WARN] Kernel ${KVER}: /dev/kvm unavailable (Falling back to QEMU TCG)."
fi
