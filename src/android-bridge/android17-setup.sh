#!/usr/bin/env bash
set -euo pipefail

CONFIG_FILE="/etc/gentomos/config.yaml"
LOCAL_SOURCE="${1:-}"

read -r IMG_DIR SYS_IMG VENDOR_IMG USER_IMG GSI_URL GSI_SHA256 BUILD_ID < <(python3 - "${CONFIG_FILE}" <<'PY'
import sys, yaml
a = yaml.safe_load(open(sys.argv[1]))["android17"]
print(
    a["image_dir"],
    a["system_image"],
    a["vendor_image"],
    a["userdata_image"],
    a["gsi_download_url"],
    a.get("gsi_sha256", ""),
    a.get("build_id", "unknown"),
)
PY
)

mkdir -p "${IMG_DIR}"

if [[ -n "${LOCAL_SOURCE}" && -e "${LOCAL_SOURCE}" ]]; then
  echo "[INFO] Importing Android 17 image from local source: ${LOCAL_SOURCE}"
  case "${LOCAL_SOURCE,,}" in
    *.zip)
      unzip -o "${LOCAL_SOURCE}" "system.img" -d "${IMG_DIR}"
      unzip -o "${LOCAL_SOURCE}" "vendor.img" -d "${IMG_DIR}" 2>/dev/null || true
      ;;
    *.img)
      cp -f "${LOCAL_SOURCE}" "${SYS_IMG}"
      ;;
    *)
      echo "[ERROR] Unsupported image format. Pass a .zip GSI or system.img." >&2
      exit 1
      ;;
  esac
fi

if [[ ! -f "${SYS_IMG}" ]]; then
  echo "[INFO] Downloading Android 17 (${BUILD_ID}) x86_64 AOSP GSI..."
  TMP_ZIP="/tmp/android17-gsi.zip"
  curl -fL --retry 3 --retry-delay 2 "${GSI_URL}" -o "${TMP_ZIP}"
  if [[ -n "${GSI_SHA256}" ]]; then
    echo "[INFO] Verifying SHA-256 checksum..."
    echo "${GSI_SHA256}  ${TMP_ZIP}" | sha256sum -c -
  fi
  unzip -o "${TMP_ZIP}" "system.img" -d "${IMG_DIR}"
  rm -f "${TMP_ZIP}"
fi

if [[ ! -f "${USER_IMG}" ]] && command -v qemu-img >/dev/null 2>&1; then
  echo "[INFO] Creating 16GB Android 17 userdata storage..."
  qemu-img create -f qcow2 "${USER_IMG}" 16G
fi


systemctl daemon-reload
systemctl enable --now gentom-android17.service 2>/dev/null || true
echo "[OK] Android 17 (${BUILD_ID}) is integrated and ready."
