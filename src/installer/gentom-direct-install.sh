#!/usr/bin/env bash
set -euo pipefail

if [[ $EUID -ne 0 ]]; then
  exec sudo "$0" "$@"
fi

echo "============================================"
echo "  GentomOS v0.21 Direct Disk Installer"
echo "============================================"
lsblk -d -o NAME,SIZE,MODEL,TYPE | grep -E "NAME|disk"
echo ""
read -rp "Enter target disk (e.g. /dev/sda or /dev/nvme0n1): " DISK
[[ -b "$DISK" ]] || { echo "Invalid disk: $DISK"; exit 1; }

read -rp "WARNING: ALL DATA ON $DISK WILL BE ERASED! Type YES to continue: " CONFIRM
[[ "$CONFIRM" == "YES" ]] || { echo "Aborted."; exit 1; }

read -rp "Username [user]: " USERNAME
USERNAME="${USERNAME:-user}"
USERNAME="$(echo "$USERNAME" | tr '[:upper:]' '[:lower:]' | tr -cd 'a-z0-9_-')"
[[ -n "$USERNAME" && "$USERNAME" != "gentom" && "$USERNAME" != "root" ]] || { echo "Invalid username (cannot be empty, root, or gentom)."; exit 1; }
read -rsp "Password for $USERNAME: " USERPASS
echo ""
[[ -n "$USERPASS" ]] || { echo "Password cannot be empty."; exit 1; }

SQUASHFS=""
for p in /run/live/medium/live/filesystem.squashfs /lib/live/mount/medium/live/filesystem.squashfs; do
  [[ -f "$p" ]] && SQUASHFS="$p" && break
done
[[ -n "$SQUASHFS" ]] || { echo "filesystem.squashfs not found!"; exit 1; }

IS_EFI=0
[[ -d /sys/firmware/efi ]] && IS_EFI=1

MNT="/mnt/gentom-target"
mkdir -p "$MNT"

if [[ $IS_EFI -eq 1 ]]; then
  echo "[1/5] Partitioning $DISK (UEFI / GPT)..."
  wipefs -af "$DISK" >/dev/null 2>&1 || true
  parted -s "$DISK" mklabel gpt
  parted -s "$DISK" mkpart ESP fat32 1MiB 513MiB
  parted -s "$DISK" set 1 esp on
  parted -s "$DISK" mkpart primary ext4 513MiB 100%
  partprobe "$DISK" 2>/dev/null || true
  udevadm settle 2>/dev/null || true
  sleep 1

  if [[ "$DISK" == *"nvme"* || "$DISK" == *"mmcblk"* ]]; then
    EFI_PART="${DISK}p1"
    ROOT_PART="${DISK}p2"
  else
    EFI_PART="${DISK}1"
    ROOT_PART="${DISK}2"
  fi

  mkfs.fat -F32 "$EFI_PART"
  mkfs.ext4 -F "$ROOT_PART"

  echo "[2/5] Mounting UEFI filesystems..."
  mount "$ROOT_PART" "$MNT"
  mkdir -p "$MNT/boot/efi"
  mount "$EFI_PART" "$MNT/boot/efi"
else
  echo "[1/5] Partitioning $DISK (Legacy BIOS / MBR)..."
  wipefs -af "$DISK" >/dev/null 2>&1 || true
  parted -s "$DISK" mklabel msdos
  parted -s "$DISK" mkpart primary ext4 1MiB 100%
  parted -s "$DISK" set 1 boot on
  partprobe "$DISK" 2>/dev/null || true
  udevadm settle 2>/dev/null || true
  sleep 1

  if [[ "$DISK" == *"nvme"* || "$DISK" == *"mmcblk"* ]]; then
    ROOT_PART="${DISK}p1"
  else
    ROOT_PART="${DISK}1"
  fi

  mkfs.ext4 -F "$ROOT_PART"

  echo "[2/5] Mounting BIOS filesystem..."
  mount "$ROOT_PART" "$MNT"
fi

echo "[3/5] Extracting GentomOS system (please wait)..."
unsquashfs -f -d "$MNT" "$SQUASHFS"

echo "[4/5] Configuring user, fstab, SDDM, and bootloader..."
UUID_ROOT=$(blkid -s UUID -o value "$ROOT_PART")
printf 'UUID=%s / ext4 defaults,noatime 0 1\n' "$UUID_ROOT" > "$MNT/etc/fstab"

if [[ $IS_EFI -eq 1 ]]; then
  UUID_EFI=$(blkid -s UUID -o value "$EFI_PART")
  printf 'UUID=%s /boot/efi vfat umask=0077 0 2\n' "$UUID_EFI" >> "$MNT/etc/fstab"
fi

mount --bind /dev "$MNT/dev"
mount --bind /dev/pts "$MNT/dev/pts"
mount -t proc proc "$MNT/proc"
mount -t sysfs sysfs "$MNT/sys"
mkdir -p "$MNT/run"
mount --bind /run "$MNT/run" 2>/dev/null || true
[[ $IS_EFI -eq 1 && -d /sys/firmware/efi/efivars ]] && mount --bind /sys/firmware/efi/efivars "$MNT/sys/firmware/efi/efivars" 2>/dev/null || true

chroot "$MNT" env \
  G_DISK="$DISK" \
  G_EFI="$IS_EFI" \
  G_USER="$USERNAME" \
  G_PASS="$USERPASS" \
  /bin/bash -c '
  set -euo pipefail
  echo "gentomos" > /etc/hostname

  # Clean live-only user, sudoers, and autologin PAM bypass
  userdel -rf gentom 2>/dev/null || true
  rm -f /etc/sddm.conf.d/10-live-autologin.conf /etc/sudoers.d/gentom
  sed -i "/pam_succeed_if.so user = gentom/d" /etc/pam.d/sddm /etc/pam.d/sddm-autologin /etc/pam.d/kde 2>/dev/null || true

  # Re-enable Emoji Selector & Crash Reporter on installed system (keep Icon Browser & Kvantum Manager hidden)
  rm -f /usr/local/share/applications/org.kde.plasma.emojier.desktop \
        /usr/local/share/applications/kcharselect.desktop \
        /usr/local/share/applications/org.kde.drkonqi.coredump.gui.desktop \
        /usr/local/share/applications/drkonqi-coredump-gui.desktop \
        /usr/local/share/applications/kdesystemsettings.desktop 2>/dev/null || true

  # Create user account safely (no shell escaping issues)
  id -u "$G_USER" >/dev/null 2>&1 || useradd -m -s /bin/bash -G sudo,video,audio,plugdev,render "$G_USER"
  printf "%s:%s\n" "$G_USER" "$G_PASS" | chpasswd
  printf "root:%s\n" "$G_PASS" | chpasswd
  mkdir -p "/home/${G_USER}"
  cp -rn /etc/skel/. "/home/${G_USER}/" || true
  rm -f "/home/${G_USER}/Desktop/gentom-installer.desktop" \
        /etc/skel/Desktop/gentom-installer.desktop \
        /usr/share/applications/gentom-installer.desktop \
        /usr/local/share/applications/gentom-installer.desktop
  update-desktop-database /usr/share/applications 2>/dev/null || true
  chown -R "${G_USER}:${G_USER}" "/home/${G_USER}"

  # Ensure graphical boot & SDDM defaults to the new user + Honeycomb DE (X11)
  systemctl set-default graphical.target 2>/dev/null || true
  systemctl enable sddm 2>/dev/null || true
  mkdir -p /var/lib/sddm /etc/sddm.conf.d
  cat > /var/lib/sddm/state.conf << EOST
[Last]
Session=/usr/share/xsessions/honeycomb-x11.desktop
User=${G_USER}
EOST
  chown -R sddm:sddm /var/lib/sddm 2>/dev/null || true

  # Install GRUB bootloader (with --removable fallback for VirtualBox/QEMU UEFI)
  HOST_MACH="$(uname -m)"
  if [[ "$G_EFI" -eq 1 ]]; then
    if [[ "$HOST_MACH" == "aarch64" || "$HOST_MACH" == "arm64" ]]; then
      grub-install --target=arm64-efi --efi-directory=/boot/efi --bootloader-id=GentomOS --recheck || true
      grub-install --target=arm64-efi --efi-directory=/boot/efi --removable --recheck || true
    elif [[ "$HOST_MACH" == i*86 ]]; then
      grub-install --target=i386-efi --efi-directory=/boot/efi --bootloader-id=GentomOS --recheck || true
      grub-install --target=i386-efi --efi-directory=/boot/efi --removable --recheck || true
    else
      grub-install --target=x86_64-efi --efi-directory=/boot/efi --bootloader-id=GentomOS --recheck || true
      grub-install --target=x86_64-efi --efi-directory=/boot/efi --removable --recheck || true
    fi
  else
    grub-install --target=i386-pc "$G_DISK" --recheck
  fi
  update-grub
'

umount -lf "$MNT/sys/firmware/efi/efivars" "$MNT/run" "$MNT/dev/pts" "$MNT/dev" "$MNT/proc" "$MNT/sys" 2>/dev/null || true
[[ $IS_EFI -eq 1 ]] && umount -lf "$MNT/boot/efi" 2>/dev/null || true
umount -lf "$MNT" 2>/dev/null || true
sync
echo "[5/5] Installation complete! Remove the ISO/USB and reboot."
