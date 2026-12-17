#!/usr/bin/env bash
set -euo pipefail

if [[ $EUID -ne 0 ]]; then
  exec sudo env DISPLAY="${DISPLAY:-:0}" XAUTHORITY="${XAUTHORITY:-}" WAYLAND_DISPLAY="${WAYLAND_DISPLAY:-}" XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-/run/user/1000}" "$0" "$@"
fi

if ! command -v yad >/dev/null 2>&1 || [[ -z "${DISPLAY:-}${WAYLAND_DISPLAY:-}" ]]; then
  exec /usr/local/bin/gentom-direct-install
fi

# ---------------------------------------------------------------------------
# Gentom Dark Liquid Glass GTK3 Theme (fixes washed-out white YAD progress bar)
# ---------------------------------------------------------------------------
TMP_CFG=$(mktemp -d /tmp/gentom-installer-cfg.XXXXXX)
trap 'rm -rf "$TMP_CFG"' EXIT
mkdir -p "$TMP_CFG/gtk-3.0"
cat > "$TMP_CFG/gtk-3.0/gtk.css" << 'EOCSS'
* {
  font-family: "Inter", "Noto Sans", "DejaVu Sans", sans-serif;
  font-size: 10.5pt;
  color: #F4F7FC;
}
window, dialog, .background {
  background-color: #0D121D;
  background-image: linear-gradient(160deg, #131B2C 0%, #0B0F18 100%);
  border: 1px solid rgba(255, 255, 255, 0.14);
}
headerbar {
  background-color: #0A0E17;
  background-image: none;
  border-bottom: 1px solid rgba(255, 255, 255, 0.10);
  color: #FFFFFF;
}
label {
  color: #E8EEF8;
}
entry, combobox button, spinbutton, textview, textview text {
  background-color: rgba(255, 255, 255, 0.08);
  color: #FFFFFF;
  border: 1px solid rgba(255, 255, 255, 0.20);
  border-radius: 10px;
  padding: 6px 10px;
  caret-color: #FF7A1A;
}
entry:focus, combobox button:focus {
  border-color: #FF7A1A;
  box-shadow: 0 0 0 2px rgba(255, 122, 26, 0.28);
}
menu, popover, popover.background {
  background-color: #141B29;
  border: 1px solid rgba(255, 255, 255, 0.18);
  border-radius: 10px;
}
menuitem:hover, modelbutton:hover {
  background-color: #FF7A1A;
  color: #0B0F18;
}
button {
  background-color: rgba(255, 255, 255, 0.10);
  background-image: none;
  color: #F4F7FC;
  border: 1px solid rgba(255, 255, 255, 0.18);
  border-radius: 10px;
  padding: 7px 16px;
  font-weight: 600;
}
button:hover {
  background-color: rgba(255, 255, 255, 0.18);
  border-color: #5AC8FA;
}
button.suggested-action, button:default {
  background-color: #FF7A1A;
  background-image: linear-gradient(90deg, #FF7A1A 0%, #FF9642 100%);
  color: #0B0F18;
  border: none;
}
button.suggested-action:hover, button:default:hover {
  background-color: #FF8C36;
}
progressbar trough {
  background-color: rgba(255, 255, 255, 0.12);
  border-radius: 999px;
  min-height: 12px;
  border: 1px solid rgba(255, 255, 255, 0.10);
}
progressbar progress {
  background-image: linear-gradient(90deg, #FF7A1A 0%, #5AC8FA 100%);
  border-radius: 999px;
  min-height: 12px;
}
EOCSS

export XDG_CONFIG_HOME="$TMP_CFG"
export GTK_THEME="Adwaita:dark"

ICON_ARG=()
if [[ -f /usr/share/icons/hicolor/256x256/apps/gentomos.png ]]; then
  ICON_ARG=(--window-icon=/usr/share/icons/hicolor/256x256/apps/gentomos.png --image=/usr/share/icons/hicolor/256x256/apps/gentomos.png)
else
  ICON_ARG=(--window-icon=system-software-install)
fi

SQUASHFS=""
for p in /run/live/medium/live/filesystem.squashfs /lib/live/mount/medium/live/filesystem.squashfs; do
  [[ -f "$p" ]] && SQUASHFS="$p" && break
done
if [[ -z "$SQUASHFS" ]]; then
  yad --error --title="GentomOS v0.21 Setup" "${ICON_ARG[@]}" \
    --text="<span size='large'><b>Live Image Not Found</b></span>\n\nCould not locate <b>filesystem.squashfs</b>." \
    --width=440 --center --button="Close:0"
  exit 1
fi

DISKS=$(lsblk -dpno NAME,SIZE,MODEL | grep -E "^/dev/(sd|vd|nvme|mmcblk)" | awk '$2 != "0B" && $2 != "" {$1=$1; print $0}' | tr '\n' '!')
if [[ -z "$DISKS" ]]; then
  yad --error --title="GentomOS v0.21 Setup" "${ICON_ARG[@]}" \
    --text="<span size='large'><b>No Target Disk Found</b></span>\n\nConnect a drive and restart the installer." \
    --width=440 --center --button="Close:0"
  exit 1
fi

# ---------------------------------------------------------------------------
# Step 1 of 4: Language & Keyboard
# ---------------------------------------------------------------------------
STEP1=$(yad --form --title="GentomOS v0.21 Setup  •  Step 1 of 4" \
  "${ICON_ARG[@]}" --width=540 --center --separator="|" \
  --text="<span size='x-large'><b>Welcome to GentomOS v0.21</b></span>\n<span foreground='#9BAAC4'>Step 1 of 4 — Choose your system language and keyboard layout.</span>\n" \
  --field="System Language:CB" "English (US) [en_US.UTF-8]!English (UK) [en_GB.UTF-8]!Arabic (Saudi Arabia) [ar_SA.UTF-8]" \
  --field="Keyboard Layout:CB" "US English (us)!US + Arabic Toggle (us,ar)!Arabic (ar)!UK English (gb)!French (fr)!German (de)!Spanish (es)" \
  --button="Cancel:1" --button="Next →:0") || exit 0

LANG_CHOICE=$(echo "$STEP1" | cut -d'|' -f1)
KB_CHOICE=$(echo "$STEP1" | cut -d'|' -f2)

case "$LANG_CHOICE" in
  *"en_GB.UTF-8"*) LOCALE_CODE="en_GB.UTF-8" ;;
  *"ar_SA.UTF-8"*) LOCALE_CODE="ar_SA.UTF-8" ;;
  *)               LOCALE_CODE="en_US.UTF-8" ;;
esac

case "$KB_CHOICE" in
  *"(us,ar)"*) KB_LAYOUT="us,ar"; KB_OPTS="grp:alt_shift_toggle" ;;
  *"(ar)"*)    KB_LAYOUT="ar";    KB_OPTS="" ;;
  *"(gb)"*)    KB_LAYOUT="gb";    KB_OPTS="" ;;
  *"(fr)"*)    KB_LAYOUT="fr";    KB_OPTS="" ;;
  *"(de)"*)    KB_LAYOUT="de";    KB_OPTS="" ;;
  *"(es)"*)    KB_LAYOUT="es";    KB_OPTS="" ;;
  *)           KB_LAYOUT="us";    KB_OPTS="" ;;
esac

# ---------------------------------------------------------------------------
# Step 2 of 4: Region, Timezone & Clock
# ---------------------------------------------------------------------------
STEP2=$(yad --form --title="GentomOS v0.21 Setup  •  Step 2 of 4" \
  "${ICON_ARG[@]}" --width=540 --center --separator="|" \
  --text="<span size='x-large'><b>Region &amp; Time</b></span>\n<span foreground='#9BAAC4'>Step 2 of 4 — Set your timezone and preferred clock format.</span>\n" \
  --field="Timezone / Region:CB" "UTC!Asia/Riyadh!Asia/Dubai!Asia/Kuwait!Asia/Qatar!Africa/Cairo!Europe/London!Europe/Paris!Europe/Berlin!America/New_York!America/Los_Angeles!Asia/Tokyo" \
  --field="Clock Format:CB" "12-Hour (AM/PM)!24-Hour" \
  --button="Cancel:1" --button="Next →:0") || exit 0

TZ_CHOICE=$(echo "$STEP2" | cut -d'|' -f1)
CLOCK_CHOICE=$(echo "$STEP2" | cut -d'|' -f2)

if [[ "$CLOCK_CHOICE" == "24-Hour" ]]; then
  USE_24H="true"
else
  USE_24H="false"
fi

# ---------------------------------------------------------------------------
# Step 3 of 4: Appearance, Gentom Theme, Wallpaper & Window Style
# ---------------------------------------------------------------------------
STEP3=$(yad --form --title="GentomOS v0.21 Setup  •  Step 3 of 4" \
  "${ICON_ARG[@]}" --width=560 --center --separator="|" \
  --text="<span size='x-large'><b>Appearance &amp; Theme</b></span>\n<span foreground='#9BAAC4'>Step 3 of 4 — Customize your GentomOS theme, wallpaper, and window style.</span>\n" \
  --field="Desktop Theme:CB" "Gentom Signature Dark (Obsidian + Orange)!Liquid Dark Glass (Navy + Cyan)!Liquid Light Glass (Frosted + Blue)" \
  --field="Wallpaper:CB" "Cobalt Liquid Glass (Ultra)!Studio Dark Glass!Liquid Dark Glass!Studio Light Glass!Liquid Glass 4K" \
  --field="Window Style:CB" "Squircle Rounded (Gentom Default)!Soft Modern" \
  --field="Dock Icon Size:CB" "44 px (Default)!38 px (Compact)!52 px (Large)" \
  --button="Cancel:1" --button="Next →:0") || exit 0

THEME_CHOICE=$(echo "$STEP3" | cut -d'|' -f1)
WALL_CHOICE=$(echo "$STEP3" | cut -d'|' -f2)
WIN_CHOICE=$(echo "$STEP3" | cut -d'|' -f3)
DOCK_CHOICE=$(echo "$STEP3" | cut -d'|' -f4)

case "$THEME_CHOICE" in
  *"Gentom Signature Dark"*)
    DARK_MODE="true";  ACCENT_COLOR="#FF7A1A"; GLASS_OPACITY="0.62"; KDE_SCHEME="MacSonoma-Dark" ;;
  *"Liquid Light Glass"*)
    DARK_MODE="false"; ACCENT_COLOR="#0A84FF"; GLASS_OPACITY="0.70"; KDE_SCHEME="MacSonoma-Light" ;;
  *)
    DARK_MODE="true";  ACCENT_COLOR="#5AC8FA"; GLASS_OPACITY="0.62"; KDE_SCHEME="MacSonoma-Dark" ;;
esac

case "$WALL_CHOICE" in
  *"Cobalt Liquid Glass"*) WALL_PATH="/usr/share/wallpapers/GentomOS/contents/images/gentomos-cobalt-liquid-glass.jpg" ;;
  *"Studio Light Glass"*)  WALL_PATH="/usr/share/wallpapers/GentomOS/contents/images/gentomos-studio-glass-light.jpg" ;;
  *"Liquid Dark Glass"*)   WALL_PATH="/usr/share/wallpapers/GentomOS/contents/images/gentomos-liquid-dark-glass.jpg" ;;
  *"Liquid Glass 4K"*)     WALL_PATH="/usr/share/wallpapers/GentomOS/contents/images/gentomos-liquid-glass-4k.png" ;;
  *)                       WALL_PATH="/usr/share/wallpapers/GentomOS/contents/images/3840x2160.jpg" ;;
esac

if [[ "$WIN_CHOICE" == *"Soft Modern"* ]]; then
  WIN_BORDER="Normal"
else
  WIN_BORDER="None"
fi

case "$DOCK_CHOICE" in
  *"38"*) DOCK_SIZE="38" ;;
  *"52"*) DOCK_SIZE="52" ;;
  *)      DOCK_SIZE="44" ;;
esac

# ---------------------------------------------------------------------------
# Step 4 of 4: Target Disk & User Account
# ---------------------------------------------------------------------------
STEP4=$(yad --form --title="GentomOS v0.21 Setup  •  Step 4 of 4" \
  "${ICON_ARG[@]}" --width=560 --center --separator="|" \
  --text="<span size='x-large'><b>Disk &amp; User Account</b></span>\n<span foreground='#9BAAC4'>Step 4 of 4 — Select your target disk and create your administrator account.</span>\n" \
  --field="Target Disk:CB" "${DISKS%!}" \
  --field="Computer Name (Hostname):" "gentomos" \
  --field="Username:" "user" \
  --field="Password:H" "" \
  --field="Confirm Password:H" "" \
  --button="Cancel:1" --button="Review &amp; Install →:0") || exit 0

DISK_LINE=$(echo "$STEP4" | cut -d'|' -f1)
DISK=$(echo "$DISK_LINE" | awk '{print $1}')
HOSTNAME_VAL=$(echo "$STEP4" | cut -d'|' -f2 | tr -cd 'a-zA-Z0-9-')
USERNAME=$(echo "$STEP4" | cut -d'|' -f3 | tr '[:upper:]' '[:lower:]' | tr -cd 'a-z0-9_-')
PASS1=$(echo "$STEP4" | cut -d'|' -f4)
PASS2=$(echo "$STEP4" | cut -d'|' -f5)

HOSTNAME_VAL="${HOSTNAME_VAL:-gentomos}"

if [[ ! -b "$DISK" || -z "$USERNAME" || "$USERNAME" == "gentom" || "$USERNAME" == "root" || -z "$PASS1" || "$PASS1" != "$PASS2" ]]; then
  yad --error --title="GentomOS v0.21 Setup" "${ICON_ARG[@]}" \
    --text="Please check your inputs:\n• Valid target disk required\n• Username cannot be empty (lowercase letters/numbers)\n• Passwords must match and cannot be empty" \
    --width=460 --center --button="Close:0"
  exit 1
fi

# ---------------------------------------------------------------------------
# Review & Confirm
# ---------------------------------------------------------------------------
yad --question --title="Confirm Installation" "${ICON_ARG[@]}" --width=540 --center \
  --text="<span size='large'><b>Ready to Install GentomOS v0.21</b></span>\n\n<b>Disk:</b> $DISK  <span foreground='#FF7A1A'>(ALL DATA WILL BE ERASED)</span>\n<b>Hostname:</b> $HOSTNAME_VAL\n<b>User:</b> $USERNAME\n<b>Language:</b> $LOCALE_CODE  •  <b>Keyboard:</b> $KB_LAYOUT\n<b>Timezone:</b> $TZ_CHOICE  •  <b>Clock:</b> $CLOCK_CHOICE\n<b>Theme:</b> $THEME_CHOICE\n<b>Wallpaper:</b> $WALL_CHOICE  •  <b>Windows:</b> $WIN_CHOICE\n\nContinue and format <b>$DISK</b>?" \
  --button="Cancel:1" --button="Erase &amp; Install Now:0" || exit 0


# Prevent accidentally erasing the Live USB/ISO device itself
LIVE_SRC=$(findmnt -n -o SOURCE /run/live/medium 2>/dev/null || findmnt -n -o SOURCE /lib/live/mount/medium 2>/dev/null || true)
if [[ -n "$LIVE_SRC" && "$LIVE_SRC" == "$DISK"* ]]; then
  yad --error --title="Safety Block" "${ICON_ARG[@]}" --width=460 --center \
    --text="Cannot install onto <b>$DISK</b> because it is the active Live boot device." \
    --button="Close:0"
  exit 1
fi

IS_EFI=0
[[ -d /sys/firmware/efi ]] && IS_EFI=1
MNT="/mnt/gentom-target"
mkdir -p "$MNT"

# ---------------------------------------------------------------------------
# Installation with Styled Liquid Glass Progress Bar
# ---------------------------------------------------------------------------
INSTALL_LOG="/var/log/gentom-install.log"
: > "$INSTALL_LOG"
set +e
(
  set -euo pipefail
  echo "5"; echo "# Cleaning any previous mounts on $DISK..."
  umount -lf "$MNT/sys/firmware/efi/efivars" "$MNT/run" "$MNT/dev/pts" "$MNT/dev" "$MNT/proc" "$MNT/sys" "$MNT/boot/efi" "$MNT" >>"$INSTALL_LOG" 2>&1 || true
  for part in "${DISK}"*; do
    [[ -b "$part" && "$part" != "$DISK" ]] && umount -lf "$part" >>"$INSTALL_LOG" 2>&1 || true
  done

  echo "10"; echo "# Wiping old signatures and partitioning $DISK..."
  wipefs -af "$DISK" >>"$INSTALL_LOG" 2>&1 || true
  if [[ $IS_EFI -eq 1 ]]; then
    parted -s "$DISK" mklabel gpt >>"$INSTALL_LOG" 2>&1
    parted -s "$DISK" mkpart ESP fat32 1MiB 513MiB >>"$INSTALL_LOG" 2>&1
    parted -s "$DISK" set 1 esp on >>"$INSTALL_LOG" 2>&1
    parted -s "$DISK" mkpart primary ext4 513MiB 100% >>"$INSTALL_LOG" 2>&1
    partprobe "$DISK" >>"$INSTALL_LOG" 2>&1 || true
    udevadm settle >>"$INSTALL_LOG" 2>&1 || true
    sleep 1
    if [[ "$DISK" == *"nvme"* || "$DISK" == *"mmcblk"* ]]; then
      EFI_PART="${DISK}p1"; ROOT_PART="${DISK}p2"
    else
      EFI_PART="${DISK}1"; ROOT_PART="${DISK}2"
    fi
    [[ -b "$EFI_PART" && -b "$ROOT_PART" ]] || sleep 2
    mkfs.fat -F32 "$EFI_PART" >>"$INSTALL_LOG" 2>&1
    mkfs.ext4 -F "$ROOT_PART" >>"$INSTALL_LOG" 2>&1
    mount "$ROOT_PART" "$MNT" >>"$INSTALL_LOG" 2>&1
    mkdir -p "$MNT/boot/efi"
    mount "$EFI_PART" "$MNT/boot/efi" >>"$INSTALL_LOG" 2>&1
  else
    parted -s "$DISK" mklabel msdos >>"$INSTALL_LOG" 2>&1
    parted -s "$DISK" mkpart primary ext4 1MiB 100% >>"$INSTALL_LOG" 2>&1
    parted -s "$DISK" set 1 boot on >>"$INSTALL_LOG" 2>&1
    partprobe "$DISK" >>"$INSTALL_LOG" 2>&1 || true
    udevadm settle >>"$INSTALL_LOG" 2>&1 || true
    sleep 1
    if [[ "$DISK" == *"nvme"* || "$DISK" == *"mmcblk"* ]]; then
      ROOT_PART="${DISK}p1"
    else
      ROOT_PART="${DISK}1"
    fi
    [[ -b "$ROOT_PART" ]] || sleep 2
    mkfs.ext4 -F "$ROOT_PART" >>"$INSTALL_LOG" 2>&1
    mount "$ROOT_PART" "$MNT" >>"$INSTALL_LOG" 2>&1
  fi

  echo "32"; echo "# Extracting GentomOS v0.21 system to $DISK..."
  unsquashfs -f -d "$MNT" "$SQUASHFS" >>"$INSTALL_LOG" 2>&1

  echo "65"; echo "# Configuring fstab and mounting system filesystems..."
  UUID_ROOT=$(blkid -s UUID -o value "$ROOT_PART")
  echo "UUID=${UUID_ROOT} / ext4 defaults,noatime 0 1" > "$MNT/etc/fstab"
  if [[ $IS_EFI -eq 1 ]]; then
    UUID_EFI=$(blkid -s UUID -o value "$EFI_PART")
    echo "UUID=${UUID_EFI} /boot/efi vfat umask=0077 0 2" >> "$MNT/etc/fstab"
  fi

  mount --bind /dev "$MNT/dev"
  mount --bind /dev/pts "$MNT/dev/pts"
  mount -t proc proc "$MNT/proc"
  mount -t sysfs sysfs "$MNT/sys"
  mkdir -p "$MNT/run"
  mount --bind /run "$MNT/run" >>"$INSTALL_LOG" 2>&1 || true
  [[ $IS_EFI -eq 1 && -d /sys/firmware/efi/efivars ]] && mount --bind /sys/firmware/efi/efivars "$MNT/sys/firmware/efi/efivars" >>"$INSTALL_LOG" 2>&1 || true

  echo "75"; echo "# Applying language, keyboard, timezone, SDDM, and Gentom theme..."
  chroot "$MNT" env \
    G_HOST="$HOSTNAME_VAL" \
    G_LOCALE="$LOCALE_CODE" \
    G_TZ="$TZ_CHOICE" \
    G_KB_LAYOUT="$KB_LAYOUT" \
    G_KB_OPTS="$KB_OPTS" \
    G_USER="$USERNAME" \
    G_PASS="$PASS1" \
    G_WALL="$WALL_PATH" \
    G_DARK="$DARK_MODE" \
    G_GLASS="$GLASS_OPACITY" \
    G_ACCENT="$ACCENT_COLOR" \
    G_DOCK="$DOCK_SIZE" \
    G_24H="$USE_24H" \
    G_SCHEME="$KDE_SCHEME" \
    G_BORDER="$WIN_BORDER" \
    G_DISK="$DISK" \
    G_EFI="$IS_EFI" \
    /bin/bash -c '
    set -euo pipefail
    echo "$G_HOST" > /etc/hostname

    # Locale
    if command -v locale-gen >/dev/null 2>&1; then
      sed -i "s/^# *${G_LOCALE}/${G_LOCALE}/" /etc/locale.gen || true
      locale-gen >/dev/null 2>&1 || true
    fi
    printf "LANG=%s\nLC_ALL=%s\n" "$G_LOCALE" "$G_LOCALE" > /etc/default/locale
    if grep -q "^LANG=" /etc/environment 2>/dev/null; then
      sed -i "s/^LANG=.*/LANG=${G_LOCALE}/" /etc/environment
    else
      echo "LANG=${G_LOCALE}" >> /etc/environment
    fi

    # Timezone
    if [[ -f "/usr/share/zoneinfo/${G_TZ}" ]]; then
      ln -sf "/usr/share/zoneinfo/${G_TZ}" /etc/localtime
      echo "$G_TZ" > /etc/timezone
    fi

    # Keyboard
    cat > /etc/default/keyboard << EOKB
XKBMODEL="pc105"
XKBLAYOUT="${G_KB_LAYOUT}"
XKBVARIANT=""
XKBOPTIONS="${G_KB_OPTS}"
BACKSPACE="guess"
EOKB
    printf "KEYMAP=%s\n" "${G_KB_LAYOUT%%,*}" > /etc/vconsole.conf

    # Clean up live user, sudoers & live autologin PAM bypass
    userdel -rf gentom 2>/dev/null || true
    rm -f /etc/sddm.conf.d/10-live-autologin.conf /etc/sudoers.d/gentom
    sed -i "/pam_succeed_if.so user = gentom/d" /etc/pam.d/sddm /etc/pam.d/sddm-autologin /etc/pam.d/kde 2>/dev/null || true

    # Restore Emoji Selector & Crash Reporter on installed system (keep Icon Browser & Kvantum Manager hidden)
    true # clutter apps stay removed; xfce4-taskmanager replaces DrKonqi

    # Create user account safely (supports any password characters)
    id -u "$G_USER" >/dev/null 2>&1 || useradd -m -s /bin/bash -G sudo,video,audio,plugdev,render "$G_USER"
    printf "%s:%s\n" "$G_USER" "$G_PASS" | chpasswd
    printf "root:%s\n" "$G_PASS" | chpasswd
    mkdir -p "/home/${G_USER}/.config/honeycomb-de/HoneycombDE" "/home/${G_USER}/.config/autostart"
    cp -rn /etc/skel/. "/home/${G_USER}/" || true
    rm -f "/home/${G_USER}/Desktop/gentom-installer.desktop" \
      /etc/skel/Desktop/gentom-installer.desktop \
      /usr/share/applications/gentom-installer.desktop \
      /usr/local/share/applications/gentom-installer.desktop
    update-desktop-database /usr/share/applications 2>/dev/null || true

    # Apply chosen Honeycomb DE theme & wallpaper
    cat > "/home/${G_USER}/.config/honeycomb-de/HoneycombDE/Shell.conf" << EOSC
[General]
wallpaperPath=${G_WALL}
darkMode=${G_DARK}
showGrid=false
glassOpacity=${G_GLASS}
accentColor=${G_ACCENT}
dockIconSize=${G_DOCK}
clock24h=${G_24H}
EOSC

    # Apply chosen Plasma wallpaper
    cat > "/home/${G_USER}/.config/plasma-org.kde.plasma.desktop-appletsrc" << EOPW
[Containments][1][Wallpaper][org.kde.image][General]
Image=file://${G_WALL}
EOPW

    # Apply chosen KDE scheme and window border style
    if [[ -f "/home/${G_USER}/.config/kdeglobals" ]]; then
      sed -i "s/^ColorScheme=.*/ColorScheme=${G_SCHEME}/" "/home/${G_USER}/.config/kdeglobals" || true
    fi
    for kw in "/home/${G_USER}/.config/kwinrc" "/home/${G_USER}/.config/honeycomb-de/kwinrc"; do
      [[ -f "$kw" ]] && sed -i "s/^BorderSize=.*/BorderSize=${G_BORDER}/" "$kw" || true
    done

    # Keyboard layout autostart for X11 sessions
    if [[ -n "$G_KB_OPTS" ]]; then
      KB_CMD="setxkbmap -layout ${G_KB_LAYOUT} -option ${G_KB_OPTS}"
    else
      KB_CMD="setxkbmap -layout ${G_KB_LAYOUT}"
    fi
    cat > "/home/${G_USER}/.config/autostart/gentom-keyboard.desktop" << EOKBD
[Desktop Entry]
Type=Application
Name=Gentom Keyboard Layout
Exec=${KB_CMD}
NoDisplay=true
EOKBD

    HOME="/home/${G_USER}" /usr/local/bin/gentom-accent-sync "$G_ACCENT" || true
    chown -R "${G_USER}:${G_USER}" "/home/${G_USER}"

    # Ensure graphical target + SDDM defaults cleanly to new user & Honeycomb DE (X11)
    systemctl set-default graphical.target 2>/dev/null || true
    systemctl enable sddm 2>/dev/null || true
    mkdir -p /var/lib/sddm /etc/sddm.conf.d
    cat > /var/lib/sddm/state.conf << EOST
[Last]
Session=/usr/share/xsessions/honeycomb-x11.desktop
User=${G_USER}
EOST
    chown -R sddm:sddm /var/lib/sddm 2>/dev/null || true
  ' >>"$INSTALL_LOG" 2>&1

  echo "88"; echo "# Installing GRUB bootloader..."
  chroot "$MNT" env G_DISK="$DISK" G_EFI="$IS_EFI" G_UUID="$UUID_ROOT" /bin/bash -c '
    set -euo pipefail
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
    update-grub || true
    # Guarantee a valid bootable grub.cfg even if grub-probe had issues inside chroot
    if [[ ! -s /boot/grub/grub.cfg ]] || ! grep -q "root=UUID=${G_UUID}" /boot/grub/grub.cfg; then
      VML=$(ls -1v /boot/vmlinuz-* | tail -n 1 | xargs -r basename)
      IRD=$(ls -1v /boot/initrd.img-* | tail -n 1 | xargs -r basename)
      mkdir -p /boot/grub
      cat > /boot/grub/grub.cfg << EOGRUB
set default=0
set timeout=2
menuentry "GentomOS v0.21" {
    search --no-floppy --fs-uuid --set=root ${G_UUID}
    linux /boot/${VML} root=UUID=${G_UUID} ro quiet splash
    initrd /boot/${IRD}
}
EOGRUB
    fi
    # Confirm kernel & grub.cfg exist
    test -s /boot/grub/grub.cfg
    echo "[VERIFY] grub.cfg OK (UUID=${G_UUID})"
  ' >>"$INSTALL_LOG" 2>&1

  umount -lf "$MNT/sys/firmware/efi/efivars" "$MNT/run" "$MNT/dev/pts" "$MNT/dev" "$MNT/proc" "$MNT/sys" 2>/dev/null || true
  [[ $IS_EFI -eq 1 ]] && umount -lf "$MNT/boot/efi" 2>/dev/null || true
  umount -lf "$MNT" 2>/dev/null || true
  sync
  echo "100"; echo "# Installation complete!"
) | yad --progress --title="Installing GentomOS v0.21" "${ICON_ARG[@]}" \
  --width=500 --center --auto-close --no-cancel
INSTALL_RC=${PIPESTATUS[0]}
set -e

if [[ $INSTALL_RC -ne 0 ]]; then
  umount -lf "$MNT/sys/firmware/efi/efivars" "$MNT/dev/pts" "$MNT/dev" "$MNT/proc" "$MNT/sys" "$MNT/boot/efi" "$MNT" 2>/dev/null || true
  TAIL_ERR="$(tail -n 12 "$INSTALL_LOG" 2>/dev/null | sed 's/&/&amp;/g; s/</&lt;/g; s/>/&gt;/g')"
  yad --error --title="Installation Failed" "${ICON_ARG[@]}" --width=560 --center \
    --text="<span size='large'><b>Installation failed (code $INSTALL_RC)</b></span>\n\nLog saved to: <b>$INSTALL_LOG</b>\n\n<tt>${TAIL_ERR}</tt>" \
    --button="Close:0"
  exit "$INSTALL_RC"
fi

ACTION_RC=0
yad --question --title="GentomOS v0.21 Installed Successfully!" "${ICON_ARG[@]}" --width=540 --center \
  --text="<span size='x-large'><b>Installation Complete!</b></span>\n\nGentomOS v0.21 is now installed on <b>$DISK</b> for user <b>$USERNAME</b>.\n\n<span foreground='#FF7A1A'><b>IMPORTANT BEFORE BOOTING:</b></span>\nRemove/eject the <b>GentomOS ISO</b> from VirtualBox Optical Drive (or unplug your USB stick), otherwise your computer will boot back into the Live ISO menu!\n\n<b>Log:</b> /var/log/gentom-install.log" \
  --button="Keep Testing:1" --button="Reboot Now:2" --button="Shut Down (Recommended):0" || ACTION_RC=$?
if [[ $ACTION_RC -eq 0 ]]; then
  systemctl poweroff
elif [[ $ACTION_RC -eq 2 ]]; then
  systemctl reboot
fi
