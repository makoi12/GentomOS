#!/usr/bin/env bash
set -euo pipefail

CONFIG_FILE="/etc/gentomos/config.yaml"
read -r IMG_DIR SYS_IMG USER_IMG KERNEL_IMG RAMDISK_IMG ADB_PORT MEM CPUS < <(python3 - "${CONFIG_FILE}" <<'PY'
import sys, yaml
a = yaml.safe_load(open(sys.argv[1]))["android17"]
print(
    a["image_dir"],
    a["system_image"],
    a["userdata_image"],
    a.get("kernel_image", "/var/lib/gentomos/android17/kernel"),
    a.get("ramdisk_image", "/var/lib/gentomos/android17/ramdisk.img"),
    a["adb_port"],
    a["memory"],
    a["cpus"],
)
PY
)

if [[ ! -f "${SYS_IMG}" ]]; then
  echo "[ERROR] Android 17 system.img missing. Run 'sudo gentom-android-setup' first." >&2
  exit 1
fi

if [[ ! -f "${USER_IMG}" ]]; then
  mkdir -p "${IMG_DIR}"
  qemu-img create -f qcow2 "${USER_IMG}" 16G
fi

if [[ ! -f "${KERNEL_IMG}" || ! -f "${RAMDISK_IMG}" ]]; then
  echo "[INFO] Android 17 system.img is staged at ${SYS_IMG}."
  echo "[INFO] Place matching Android kernel + ramdisk.img in ${IMG_DIR} to boot the hidden GentomDroid runtime."
  exit 0
fi

ACCEL_ARGS="-accel tcg"
if [[ -e /dev/kvm ]]; then
  ACCEL_ARGS="-enable-kvm -cpu host"
fi

exec qemu-system-x86_64 \
  ${ACCEL_ARGS} \
  -m "${MEM}" \
  -smp "${CPUS}" \
  -kernel "${KERNEL_IMG}" \
  -initrd "${RAMDISK_IMG}" \
  -append "console=ttyS0 androidboot.hardware=ranchu androidboot.selinux=permissive" \
  -drive file="${SYS_IMG}",format=raw,if=virtio,readonly=on \
  -drive file="${USER_IMG}",format=qcow2,if=virtio \
  -device virtio-vga-gl \
  -display egl-headless \
  -netdev user,id=net0,hostfwd=tcp:127.0.0.1:${ADB_PORT}-:5555 \
  -device virtio-net-pci,netdev=net0 \
  -nographic
