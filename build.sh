#!/usr/bin/env bash
set -euo pipefail

VERSION="0.21"
SUITE="trixie"
TARGET_ARCH="${ARCH:-amd64}"
for arg in "$@"; do
  case "$arg" in
    --arch=*) TARGET_ARCH="${arg#*=}" ;;
    amd64|i386|arm64|all) TARGET_ARCH="$arg" ;;
  esac
done

if [[ $EUID -ne 0 ]]; then
  echo "[ERROR] build.sh must be run as root." >&2
  exit 1
fi

if [[ "$TARGET_ARCH" == "all" ]]; then
  for a in amd64 i386 arm64; do
    echo "=========================================="
    echo " Building GentomOS v${VERSION} for ${a}..."
    echo "=========================================="
    "$0" --arch="$a"
  done
  exit 0
fi

ARCH="$TARGET_ARCH"
case "$ARCH" in
  amd64)
    KERNEL_PKG="linux-image-amd64"
    GRUB_PKGS="grub-pc grub-pc-bin grub2-common grub-efi-amd64-bin grub-efi-ia32-bin"
    ;;
  i386)
    KERNEL_PKG="linux-image-686-pae"
    GRUB_PKGS="grub-pc grub-pc-bin grub2-common grub-efi-ia32-bin"
    ;;
  arm64)
    KERNEL_PKG="linux-image-arm64"
    GRUB_PKGS="grub-efi-arm64 grub-efi-arm64-bin grub2-common"
    ;;
  *)
    echo "[ERROR] Unsupported arch: $ARCH (use amd64, i386, arm64, or all)" >&2
    exit 1
    ;;
esac

WORK_DIR="$(pwd)/build-${ARCH}"
CHROOT_DIR="${WORK_DIR}/chroot"
ISO_DIR="${WORK_DIR}/iso"
DIST_DIR="$(pwd)/dist"
ISO_PATH="${DIST_DIR}/GentomOS-v${VERSION}-${ARCH}.iso" 

for cmd in debootstrap mksquashfs grub-mkrescue xorriso gcc mformat; do
  if ! command -v "$cmd" >/dev/null 2>&1; then
    echo "[ERROR] Missing required host tool: $cmd" >&2
    echo "Install with: sudo apt-get install -y debootstrap squashfs-tools grub-pc-bin grub-efi-amd64-bin xorriso mtools build-essential" >&2
    exit 1
  fi
done

cleanup() {
  umount -lf "${CHROOT_DIR}/dev/pts" "${CHROOT_DIR}/dev" "${CHROOT_DIR}/proc" "${CHROOT_DIR}/sys" 2>/dev/null || true
}
cleanup
trap cleanup EXIT

mkdir -p "${WORK_DIR}" "${ISO_DIR}/live" "${ISO_DIR}/boot/grub" "${DIST_DIR}"

echo "[1/5] Bootstrapping Debian 13 (${SUITE})..."
HOST_ARCH="$(dpkg --print-architecture 2>/dev/null || echo amd64)"
if [[ ! -d "${CHROOT_DIR}/bin" ]]; then
  if [[ "$ARCH" == "arm64" && "$HOST_ARCH" != "arm64" ]]; then
    if ! command -v qemu-aarch64-static >/dev/null 2>&1; then
      echo "[ERROR] Cross-building ARM64 requires qemu-user-static: sudo apt-get install -y qemu-user-static binfmt-support" >&2
      exit 1
    fi
    debootstrap --arch="${ARCH}" --foreign --variant=minbase "${SUITE}" "${CHROOT_DIR}" http://deb.debian.org/debian/
    cp "$(command -v qemu-aarch64-static)" "${CHROOT_DIR}/usr/bin/"
    chroot "${CHROOT_DIR}" /debootstrap/debootstrap --second-stage
  else
    debootstrap --arch="${ARCH}" --variant=minbase "${SUITE}" "${CHROOT_DIR}" http://deb.debian.org/debian/
  fi
fi

mount --bind /dev "${CHROOT_DIR}/dev"
mount --bind /dev/pts "${CHROOT_DIR}/dev/pts"
mount -t proc proc "${CHROOT_DIR}/proc"
mount -t sysfs sysfs "${CHROOT_DIR}/sys"

echo "[2/5] Installing KDE Plasma 6 (Wayland + X11), Liquid Glass (Kvantum/Blur), Audio, Refracta-style Installer, GRUB, and GentomDroid..."
rm -f "${CHROOT_DIR}/etc/resolv.conf"
printf "nameserver 1.1.1.1\nnameserver 8.8.8.8\n" > "${CHROOT_DIR}/etc/resolv.conf"

chroot "${CHROOT_DIR}" env KERNEL_PKG="${KERNEL_PKG}" GRUB_PKGS="${GRUB_PKGS}" TARGET_ARCH="${ARCH}" /bin/bash -c '
  set -euo pipefail
  export DEBIAN_FRONTEND=noninteractive
  printf "deb http://deb.debian.org/debian/ trixie main contrib non-free non-free-firmware\ndeb http://deb.debian.org/debian-security trixie-security main contrib non-free non-free-firmware\n" > /etc/apt/sources.list
  if [[ "${TARGET_ARCH:-amd64}" == "i386" ]]; then
    printf "deb http://deb.debian.org/debian/ bookworm main contrib non-free non-free-firmware\n" >> /etc/apt/sources.list
  fi
  if [[ "${TARGET_ARCH:-amd64}" == "amd64" ]]; then dpkg --add-architecture i386; fi
  apt-get update
  apt-get install -y --no-install-recommends \
    ${KERNEL_PKG} initramfs-tools live-boot live-config live-config-systemd \
    systemd-sysv network-manager sudo curl ca-certificates unzip dbus-x11 dbus-user-session locales \
    kde-plasma-desktop plasma-workspace sddm sddm-theme-breeze \
    kwin-wayland kwin-x11 xwayland qt6-wayland xdg-desktop-portal-kde \
    konsole dolphin plasma-nm plasma-pa polkit-kde-agent-1 \
    pipewire-audio wireplumber firmware-linux-free \
    libgl1-mesa-dri mesa-utils xauth xserver-xorg-core xserver-xorg-video-vmware xserver-xorg-video-fbdev xserver-xorg-video-vesa xserver-xorg-input-libinput \
    firefox-esr yad x11-xserver-utils \
    squashfs-tools rsync parted dosfstools gdisk fdisk e2fsprogs \
    ${GRUB_PKGS} efibootmgr os-prober \
    cracklib-runtime wamerican \
    plymouth plymouth-themes \
    kitty xfce4-taskmanager htop fastfetch file x11-xkb-utils zenity adb aapt \
    flatpak python3-gi gir1.2-gtk-3.0 xdg-desktop-portal \
    python3 python3-yaml gcc g++ libc6-dev cmake ninja-build extra-cmake-modules \
    qt6-base-dev qt6-declarative-dev qt6-svg-dev liblayershellqtinterface-dev libkf6windowsystem-dev \
    qml6-module-qtquick-controls qml6-module-qtquick-layouts qml6-module-qtquick-effects \
    dbus-bin bluez brightnessctl

  # Liquid Glass Qt styling (Kvantum) - non-fatal if package split differs
  apt-get install -y --no-install-recommends qt6-style-kvantum qt6-style-kvantum-themes 2>/dev/null \
    || apt-get install -y --no-install-recommends qt-style-kvantum qt-style-kvantum-themes 2>/dev/null \
    || true

  if ! apt-get install -y --no-install-recommends scrcpy; then
    SCRCPY_VER="v3.1"
    curl -fL "https://github.com/Genymobile/scrcpy/releases/download/${SCRCPY_VER}/scrcpy-linux-x86_64-${SCRCPY_VER}.tar.gz" -o /tmp/scrcpy.tar.gz
    tar -xzf /tmp/scrcpy.tar.gz -C /tmp
    install -m 0755 /tmp/scrcpy-linux-x86_64-${SCRCPY_VER}/scrcpy /usr/local/bin/scrcpy
    install -m 0644 /tmp/scrcpy-linux-x86_64-${SCRCPY_VER}/scrcpy-server /usr/local/bin/scrcpy-server
    rm -rf /tmp/scrcpy.tar.gz /tmp/scrcpy-linux-x86_64-${SCRCPY_VER}
  fi

  apt-get install -y --no-install-recommends qemu-system-x86 qemu-utils lxc 2>/dev/null || true
  apt-get install -y --no-install-recommends i3lock swaylock 2>/dev/null || true
  mkdir -p /etc/modules-load.d
  printf "binder_linux\nashmem_linux\n" > /etc/modules-load.d/gentom-android.conf
  apt-get install -y --no-install-recommends firmware-linux firmware-iwlwifi firmware-realtek firmware-atheros 2>/dev/null || true
  apt-get clean
'

echo "[3/5] Configuring Dual Wayland+X11 SDDM, Liquid Glass, Refracta-style Installer, GentomDroid, and Universal Runner..."
mkdir -p "${CHROOT_DIR}/etc/gentomos" "${CHROOT_DIR}/usr/local/bin" \
         "${CHROOT_DIR}/usr/share/applications" \
         "${CHROOT_DIR}/usr/share/plasma/look-and-feel/org.gentomos.liquidglass.desktop" \
         "${CHROOT_DIR}/usr/share/wallpapers/GentomOS/contents/images" \
         "${CHROOT_DIR}/usr/share/gentomos/installer" \
         "${CHROOT_DIR}/usr/share/gentomos/control-center" \
         "${CHROOT_DIR}/var/lib/gentomos/android17" \
         "${CHROOT_DIR}/etc/systemd/system"

cp config/config.yaml "${CHROOT_DIR}/etc/gentomos/config.yaml"

install -m 0755 src/android-bridge/apk-installer.sh "${CHROOT_DIR}/usr/local/bin/gentom-apk-installer"
install -m 0755 src/android-bridge/desktop-generator.sh "${CHROOT_DIR}/usr/local/bin/gentom-desktop-gen"
install -m 0755 src/android-bridge/android17-setup.sh "${CHROOT_DIR}/usr/local/bin/gentom-android-setup"
install -m 0755 src/android-bridge/android17-runtime.sh "${CHROOT_DIR}/usr/local/bin/gentom-android-runtime"
install -m 0755 src/android-bridge/android17-launch.sh "${CHROOT_DIR}/usr/local/bin/gentom-android-launch"
install -m 0644 src/android-bridge/apk-handler.desktop "${CHROOT_DIR}/usr/share/applications/gentom-apk-handler.desktop"
install -m 0644 src/android-bridge/gentom-android17.service "${CHROOT_DIR}/etc/systemd/system/gentom-android17.service"

install -m 0755 src/integration/gentom-universal-runner.sh "${CHROOT_DIR}/usr/local/bin/gentom-run"
install -m 0644 src/integration/gentom-universal.desktop "${CHROOT_DIR}/usr/share/applications/gentom-universal.desktop"
install -m 0755 src/integration/gentom-flatpak-manager.py "${CHROOT_DIR}/usr/local/bin/gentom-flatpak-manager"
install -m 0755 src/integration/gentom-theme-sync.sh "${CHROOT_DIR}/usr/local/bin/gentom-theme-sync"
install -m 0755 src/integration/gentom-lock-screen.sh "${CHROOT_DIR}/usr/local/bin/gentom-lock-screen"
install -m 0755 src/integration/gentom-settings.py "${CHROOT_DIR}/usr/local/bin/gentom-settings"
install -m 0644 src/integration/gentom-settings.desktop "${CHROOT_DIR}/usr/share/applications/gentom-settings.desktop"
install -m 0644 src/integration/gentom-flatpak-manager.desktop "${CHROOT_DIR}/usr/share/applications/gentom-flatpak-manager.desktop"

install -m 0755 src/integration/kernel-modules-check.sh "${CHROOT_DIR}/usr/local/bin/gentom-kernel-check"
cp src/integration/launcher.c "${CHROOT_DIR}/tmp/gentom-launcher.c"

cp -r src/installer/* "${CHROOT_DIR}/usr/share/gentomos/installer/"
cp -r src/control-center/* "${CHROOT_DIR}/usr/share/gentomos/control-center/"
cp -r theme/liquid-glass/* "${CHROOT_DIR}/usr/share/plasma/look-and-feel/org.gentomos.liquidglass.desktop/"
mkdir -p "${CHROOT_DIR}/usr/share/sddm/themes/gentom-glass"
cp -r theme/sddm-gentom-glass/* "${CHROOT_DIR}/usr/share/sddm/themes/gentom-glass/"
mkdir -p "${CHROOT_DIR}/usr/share/icons/ModestDark" "${CHROOT_DIR}/usr/share/icons/default" "${CHROOT_DIR}/usr/share/themes"
cp -r theme/modest-dark-cursor/* "${CHROOT_DIR}/usr/share/icons/ModestDark/"
cp theme/logo/gentom_ascii.txt "${CHROOT_DIR}/etc/gentomos/gentom_ascii.txt"
cp -r theme/macsonoma-kde "${CHROOT_DIR}/tmp/macsonoma-kde"
cp -r theme/whitesur-gtk "${CHROOT_DIR}/tmp/whitesur-gtk"
mkdir -p "${CHROOT_DIR}/usr/share/pixmaps" "${CHROOT_DIR}/usr/share/icons/hicolor/256x256/apps"
cp theme/logo/gentomos-logo-transparent.png "${CHROOT_DIR}/usr/share/pixmaps/gentomos-logo.png"
cp theme/logo/gentomos-wordmark-transparent.png "${CHROOT_DIR}/usr/share/pixmaps/gentomos-wordmark.png"
cp theme/logo/gentomos-logo-orange.png "${CHROOT_DIR}/usr/share/pixmaps/gentomos-logo-orange.png"
cp theme/logo/gentomos-logo-black.png "${CHROOT_DIR}/usr/share/pixmaps/gentomos-logo-black.png"
cp theme/logo/gentomos-logo-transparent.png "${CHROOT_DIR}/usr/share/icons/hicolor/256x256/apps/gentomos.png"
mkdir -p "${CHROOT_DIR}/usr/share/plymouth/themes/gentom"
cp -r theme/plymouth-gentom/* "${CHROOT_DIR}/usr/share/plymouth/themes/gentom/"

cp -r src/honeycomb-os-shell "${CHROOT_DIR}/usr/src/honeycomb-os-shell"
cp -r theme/fluent-icons "${CHROOT_DIR}/tmp/fluent-icons"
install -m 0755 src/installer/gentom-direct-install.sh "${CHROOT_DIR}/usr/local/bin/gentom-direct-install"
install -m 0755 src/installer/gentom-gui-installer.sh "${CHROOT_DIR}/usr/local/bin/gentom-install"
install -m 0755 src/integration/gentom-accent-sync.py "${CHROOT_DIR}/usr/local/bin/gentom-accent-sync"
cp theme/liquid-glass/contents/wallpapers/gentomos-liquid-dark-glass.jpg "${CHROOT_DIR}/usr/share/wallpapers/GentomOS/contents/images/3840x2160.jpg"
cp theme/liquid-glass/contents/wallpapers/gentomos-studio-glass-dark.jpg "${CHROOT_DIR}/usr/share/wallpapers/GentomOS/contents/images/gentomos-studio-glass-dark.jpg"
cp theme/liquid-glass/contents/wallpapers/gentomos-studio-glass-light.jpg "${CHROOT_DIR}/usr/share/wallpapers/GentomOS/contents/images/gentomos-studio-glass-light.jpg"
cp theme/liquid-glass/contents/wallpapers/gentomos-liquid-dark-glass.jpg "${CHROOT_DIR}/usr/share/wallpapers/GentomOS/contents/images/gentomos-liquid-dark-glass.jpg"
cp theme/liquid-glass/contents/wallpapers/gentomos-liquid-glass.jpg "${CHROOT_DIR}/usr/share/wallpapers/GentomOS/contents/images/gentomos-liquid-glass.jpg"
cp theme/liquid-glass/contents/wallpapers/gentomos-liquid-glass-4k.png "${CHROOT_DIR}/usr/share/wallpapers/GentomOS/contents/images/gentomos-liquid-glass-4k.png"
cp theme/liquid-glass/contents/wallpapers/gentomos-cobalt-liquid-glass.jpg "${CHROOT_DIR}/usr/share/wallpapers/GentomOS/contents/images/gentomos-cobalt-liquid-glass.jpg"

chroot "${CHROOT_DIR}" /bin/bash -c '
  set -euo pipefail
  # Default system locale: English (en_US.UTF-8) for first boot; also pre-generate ar_SA.UTF-8 for installer
  if command -v locale-gen >/dev/null 2>&1; then
    sed -i "s/^# *en_US.UTF-8 UTF-8/en_US.UTF-8 UTF-8/" /etc/locale.gen
    sed -i "s/^# *ar_SA.UTF-8 UTF-8/ar_SA.UTF-8 UTF-8/" /etc/locale.gen
    locale-gen || true
  fi
  printf "LANG=en_US.UTF-8\nLC_ALL=en_US.UTF-8\n" > /etc/default/locale
  printf "LANG=en_US.UTF-8\nQT_QPA_PLATFORMTHEME=kde\nGTK_THEME=WhiteSur-Dark\n" > /etc/environment
  id -u gentom >/dev/null 2>&1 || useradd -m -s /bin/bash -G sudo,video,audio,plugdev,kvm,render gentom
  echo "gentom:gentom" | chpasswd
  echo "root:gentom" | chpasswd
  echo "gentom ALL=(ALL) NOPASSWD: ALL" > /etc/sudoers.d/gentom
  chmod 0440 /etc/sudoers.d/gentom

  # Wayland + X11 + Liquid Glass environment defaults
  grep -q "^KWIN_DRM_NO_AMS=1" /etc/environment 2>/dev/null || echo "KWIN_DRM_NO_AMS=1" >> /etc/environment

  # Liquid Glass default KDE Plasma 6 settings in /etc/skel (inherited by gentom AND new installed users)
  mkdir -p /etc/skel/.config
  cat > /etc/skel/.config/kwinrc << "EOK"
[Compositing]
Enabled=true
LatencyPolicy=Low

[KDE]
AnimationDurationFactor=0.85

[Plugins]
blurEnabled=true
translucencyEnabled=true
scaleEnabled=true
magiclampEnabled=true
slideEnabled=true
fadeEnabled=true
wobblywindowsEnabled=false

[Effect-blur]
BlurStrength=15
NoiseStrength=1

[Effect-translucency]
ComboboxPopups=68
Dialogs=68
Inactive=66
Menus=66
MoveResize=74

[org.kde.kdecoration2]
library=org.kde.kwin.aurorae
theme=__aurorae__svg__Honeycomb-Glass
ButtonsOnLeft=
ButtonsOnRight=IAX
EOK

  # Install MacSonoma KDE theme (Aurorae, Kvantum, Color-schemes, Plasma theme, Look-and-Feel)
  if [[ -d /tmp/macsonoma-kde ]]; then
    (cd /tmp/macsonoma-kde && chmod +x install.sh && ./install.sh --round || ./install.sh || true)
    rm -rf /tmp/macsonoma-kde
  fi

  # Install WhiteSur GTK3/GTK4 themes from prebuilt release tarballs
  if [[ -d /tmp/whitesur-gtk/release ]]; then
    for txz in /tmp/whitesur-gtk/release/WhiteSur-Dark.tar.xz /tmp/whitesur-gtk/release/WhiteSur-Light.tar.xz; do
      [[ -f "$txz" ]] && tar -xf "$txz" -C /usr/share/themes/ || true
    done
    rm -rf /tmp/whitesur-gtk
  fi

  # Default system cursor: ModestDark
  cat > /usr/share/icons/default/index.theme << "EOIC"
[Icon Theme]
Inherits=ModestDark
EOIC

  mkdir -p /etc/skel/.config/Kvantum /etc/skel/.config/gtk-3.0 /etc/skel/.config/gtk-4.0
  cat > /etc/skel/.config/Kvantum/kvantum.kvconfig << "EOKV"
[General]
theme=MacSonomaDark
EOKV

  cat > /etc/skel/.config/kcminputrc << "EOKM"
[Mouse]
cursorTheme=ModestDark
cursorSize=24
EOKM

  cat > /etc/skel/.config/kdeglobals << "EOKG"
[General]
ColorScheme=MacSonomaDark
TerminalApplication=kitty
BrowserApplication=firefox-esr.desktop

[KDE]
LookAndFeelPackage=com.github.vinceliuice.MacSonoma-Dark
widgetStyle=kvantum-dark

[Icons]
Theme=Fluent-dark

[Colors:Window]
BackgroundNormal=14,20,32
BackgroundAlternate=18,25,40
ForegroundNormal=242,246,252
ForegroundInactive=165,178,198

[Colors:View]
BackgroundNormal=14,20,32
BackgroundAlternate=18,25,40
ForegroundNormal=242,246,252
ForegroundInactive=165,178,198

[Colors:Button]
BackgroundNormal=24,32,48
BackgroundAlternate=32,42,62
ForegroundNormal=242,246,252

[WM]
activeBackground=14,20,32
activeForeground=255,255,255
inactiveBackground=14,20,32
inactiveForeground=190,202,220
EOKG

  # Install Fluent icon theme (no Apple logos)
  if [[ -d /tmp/fluent-icons ]]; then
    (cd /tmp/fluent-icons && chmod +x install.sh && ./install.sh -d /usr/share/icons -n Fluent || true)
    rm -rf /tmp/fluent-icons
  fi

  # NetworkManager: manage all interfaces out of the box in Live ISO & installed system
  mkdir -p /etc/NetworkManager
  cat > /etc/NetworkManager/NetworkManager.conf << "EONM"
[main]
plugins=ifupdown,keyfile

[ifupdown]
managed=true
EONM
  systemctl enable NetworkManager 2>/dev/null || true

  # Default terminal: Kitty (Liquid Dark Glass translucent config)
  mkdir -p /etc/skel/.config/kitty
  cat > /etc/skel/.config/kitty/kitty.conf << "EOKIT"
font_family monospace
font_size 11.0
background_opacity 0.72
background_blur 32
dynamic_background_opacity yes
foreground #F8FAFC
background #070B14
cursor #5AC8FA
selection_background #1E3A5F
selection_foreground #FFFFFF
window_padding_width 12
confirm_os_window_close 0
EOKIT

  cat > /etc/skel/.config/gtk-3.0/settings.ini << "EOGTK"
[Settings]
gtk-theme-name=WhiteSur-Dark
gtk-icon-theme-name=Fluent-dark
gtk-cursor-theme-name=ModestDark
gtk-application-prefer-dark-theme=1
gtk-decoration-layout=:minimize,maximize,close
EOGTK
  cp /etc/skel/.config/gtk-3.0/settings.ini /etc/skel/.config/gtk-4.0/settings.ini

  # Global KWin translucency rule for all normal windows (Liquid Glass)
  cat > /etc/skel/.config/kwinrulesrc << "EOKR"
[1]
Description=Liquid Glass Global Window Translucency
opacityactive=94
opacityactiverule=2
opacityinactive=88
opacityinactiverule=2
types=1
wmclassmatch=0

[2]
Description=Kitty Native Glass Only (No Double Fade)
opacityactive=100
opacityactiverule=2
opacityinactive=96
opacityinactiverule=2
wmclass=kitty
wmclassmatch=2

[General]
count=3
rules=1,2,3
[3]
Description=Honeycomb Shell Dock & Bar Crisp Opacity
opacityactive=100
opacityactiverule=2
opacityinactive=100
opacityinactiverule=2
types=65535
wmclass=honeycomb
wmclassmatch=2

EOKR

  # Override GTK window corners (squircle 18px) + Liquid Glass translucency + Windows-style (─ □ ✕) buttons
  cat > /etc/skel/.config/gtk-3.0/gtk.css << "EOCSS"
window, window.background, dialog, .background,
scrolledwindow, viewport, box, frame, stack, paned,
placessidebar, placessidebar list, placessidebar row,
treeview, treeview.view, iconview, list, listbox, row,
toolbar, actionbar, statusbar, notebook, notebook > stack {
  background-color: #0E1420;
  color: #F2F6FF;
}
treeview.view:selected, iconview:selected, list row:selected,
listbox row:selected, placessidebar row:selected {
  background-color: #2563EB;
  color: #FFFFFF;
}
entry, textview, textview text {
  background-color: #131B2B;
  color: #F2F6FF;
  border: 1px solid rgba(255, 255, 255, 0.12);
  border-radius: 8px;
}
button, combobox button, toolbutton button {
  background-image: none;
  background-color: #1A2438;
  color: #F2F6FF;
  border: 1px solid rgba(255, 255, 255, 0.12);
  border-radius: 8px;
}
button:hover, combobox button:hover {
  background-color: #24334F;
  color: #F2F6FF;
}
label, checkbutton, radiobutton, menuitem, menu label {
  color: #F2F6FF;
}
menu, popover, popover.background {
  background-color: #131B2B;
  color: #F2F6FF;
  border: 1px solid rgba(255, 255, 255, 0.12);
}
headerbar {
  background-image: none;
  background-color: #0E1420;
  color: #F2F6FF;
  border-bottom: 1px solid rgba(255, 255, 255, 0.12);
}
headerbar button.titlebutton.close,
headerbar button.titlebutton.maximize,
headerbar button.titlebutton.minimize {
  min-width: 24px;
  min-height: 24px;
  border-radius: 7px;
  background-image: none;
  background-color: transparent;
  border: none;
  color: #F2F6FF;
}
headerbar button.titlebutton.close:hover {
  background-color: rgba(232, 17, 35, 0.88);
  color: #FFFFFF;
}
headerbar button.titlebutton.maximize:hover,
headerbar button.titlebutton.minimize:hover {
  background-color: #24334F;
}
progressbar trough {
  background-color: rgba(255, 255, 255, 0.14);
  border-radius: 6px;
}
progressbar progress {
  background-color: #5AC8FA;
  border-radius: 6px;
}
EOCSS
  cp /etc/skel/.config/gtk-3.0/gtk.css /etc/skel/.config/gtk-4.0/gtk.css

  # fastfetch / neofetch config & wrapper with GentomOS ASCII logo
  mkdir -p /etc/skel/.config/fastfetch
  cat > /etc/skel/.config/fastfetch/config.jsonc << "EOFF"
{
  "$schema": "https://github.com/fastfetch-cli/fastfetch/raw/dev/doc/json_schema.json",
  "logo": {
    "type": "file",
    "source": "/etc/gentomos/gentom_ascii.txt",
    "color": {
      "1": "cyan",
      "2": "white"
    }
  },
  "modules": [
    "title",
    "separator",
    "os",
    "host",
    "kernel",
    "uptime",
    "packages",
    "shell",
    "display",
    "de",
    "wm",
    "terminal",
    "cpu",
    "gpu",
    "memory",
    "disk",
    "localip",
    "battery",
    "colors"
  ]
}
EOFF

  cat > /usr/local/bin/neofetch << "EONF"
#!/usr/bin/env bash
exec fastfetch --logo /etc/gentomos/gentom_ascii.txt --logo-color-1 cyan --logo-color-2 white "$@"
EONF
  chmod 0755 /usr/local/bin/neofetch

  cat > /etc/skel/.config/plasmarc << "EOP"
[Theme]
name=MacSonoma-Dark
EOP

  cat > /etc/skel/.config/plasma-org.kde.plasma.desktop-appletsrc << "EOW"
[Containments][1][Wallpaper][org.kde.image][General]
Image=file:///usr/share/wallpapers/GentomOS/contents/images/3840x2160.jpg
EOW

  gcc -O2 -Wall -Wextra /tmp/gentom-launcher.c -o /usr/local/bin/gentom-launcher && chmod 0755 /usr/local/bin/gentom-launcher && rm -f /tmp/gentom-launcher.c

  # Build and install Honeycomb DE v3.0 (Wayland primary shell, with Plasma X11 & Wayland also available in SDDM)
  if [[ -d /usr/src/honeycomb-os-shell ]]; then
    (
      cd /usr/src/honeycomb-os-shell
      chmod +x build-and-install.sh session/start-honeycomb-wayland session/start-honeycomb-x11 session/honeycomb-session-init
      ./build-and-install.sh
    )
    rm -rf /usr/src/honeycomb-os-shell/build
  fi

  mkdir -p /usr/share/gentomos/themes
  cat > /usr/share/gentomos/themes/gentom-dark.conf << "EOGT"
[Theme]
name=Gentom Signature Dark
darkMode=true
accentColor=#FF7A1A
secondaryColor=#5AC8FA
glassOpacity=0.62
wallpaperPath=/usr/share/wallpapers/GentomOS/contents/images/3840x2160.jpg
kdeColorScheme=MacSonoma-Dark
EOGT
  mkdir -p /etc/skel/.config/honeycomb-de/HoneycombDE
  cat > /etc/skel/.config/honeycomb-de/HoneycombDE/Shell.conf << "EOHC"
[General]
wallpaperPath=/usr/share/wallpapers/GentomOS/contents/images/3840x2160.jpg
darkMode=true
showGrid=false
glassOpacity=0.62
dockIconSize=44
accentColor=#5AC8FA
EOHC
  cat > /etc/skel/.config/kscreenlockerrc << "EOKL"
[Daemon]
Autolock=false
LockOnResume=false
EOKL

  # Mirror theme configs into honeycomb-de XDG_CONFIG_HOME so apps launched in Honeycomb DE inherit them
  for cfg in kdeglobals kcminputrc kwinrulesrc Kvantum gtk-3.0 gtk-4.0 plasmarc kscreenlockerrc kitty fastfetch; do
    [[ -e "/etc/skel/.config/${cfg}" ]] && cp -r "/etc/skel/.config/${cfg}" /etc/skel/.config/honeycomb-de/ || true
  done

  cp -r /etc/skel/.config /home/gentom/
  chown -R gentom:gentom /home/gentom/.config

  # SDDM: Keep BOTH Wayland (plasma.desktop) & X11 (plasmax11.desktop) selectable;
  # default to X11 greeter + plasmax11 for 100% VirtualBox & GPU stability.
  rm -f /etc/sddm.conf.d/10-gentom-wayland.conf /etc/sddm.conf.d/zzz-gentom.conf
  mkdir -p /etc/sddm.conf.d

  cat > /etc/sddm.conf.d/00-gentom-session.conf << "EOS"
[General]
DisplayServer=x11

[Theme]
Current=gentom-glass
CursorTheme=ModestDark
EOS

  # Live-only autologin & passwordless PAM for live user gentom (removed on installed target by installer)
  LIVE_SESS="honeycomb-x11.desktop"
  if [[ ! -f /usr/share/xsessions/honeycomb-x11.desktop ]]; then
    if [[ -f /usr/share/xsessions/plasmax11.desktop ]]; then
      LIVE_SESS="plasmax11.desktop"
    elif [[ -f /usr/share/wayland-sessions/honeycomb-wayland.desktop ]]; then
      LIVE_SESS="honeycomb-wayland.desktop"
    elif [[ -f /usr/share/wayland-sessions/plasma.desktop ]]; then
      LIVE_SESS="plasma.desktop"
    fi
  fi
  cat > /etc/sddm.conf.d/10-live-autologin.conf << EOA
[Autologin]
User=gentom
Session=${LIVE_SESS}
Relogin=false
EOA

  for pamf in /etc/pam.d/sddm /etc/pam.d/sddm-autologin /etc/pam.d/kde; do
    if [[ -f "$pamf" ]] && ! grep -q "pam_succeed_if.so user = gentom" "$pamf"; then
      sed -i "1i auth sufficient pam_succeed_if.so user = gentom quiet_success" "$pamf"
    fi
  done

  # Remove/hide clutter apps in BOTH /usr/share/applications and /usr/local/share/applications
  # (Keep Kitty as primary terminal; xfce4-taskmanager replaces DrKonqi Crash Process Viewer)
  mkdir -p /usr/local/share/applications
  for hdesk in     org.kde.konsole.desktop     org.kde.iconexplorer.desktop     icon-browser.desktop     cuttlefish.desktop     org.kde.cuttlefish.desktop     kvantummanager.desktop     org.kde.plasma.emojier.desktop     kcharselect.desktop     org.kde.drkonqi.coredump.gui.desktop     drkonqi-coredump-gui.desktop; do
    rm -f "/usr/share/applications/${hdesk}" "/usr/local/share/applications/${hdesk}"
    printf "[Desktop Entry]\nType=Application\nName=Hidden\nHidden=true\nNoDisplay=true\n" > "/usr/local/share/applications/${hdesk}"
  done

  gtk-update-icon-cache -f /usr/share/icons/hicolor 2>/dev/null || true
  systemctl set-default graphical.target 2>/dev/null || true
  systemctl enable sddm 2>/dev/null || true

  # Ensure GRUB menu shows briefly on installed systems too
  mkdir -p /etc/default
  if [[ -f /etc/default/grub ]]; then
    sed -i "s/^GRUB_TIMEOUT=.*/GRUB_TIMEOUT=2/" /etc/default/grub
    sed -i "s/^GRUB_TIMEOUT_STYLE=.*/GRUB_TIMEOUT_STYLE=menu/" /etc/default/grub || true
    grep -q "^GRUB_CMDLINE_LINUX_DEFAULT=" /etc/default/grub && sed -i "s/^GRUB_CMDLINE_LINUX_DEFAULT=.*/GRUB_CMDLINE_LINUX_DEFAULT=\"quiet splash\"/" /etc/default/grub || echo "GRUB_CMDLINE_LINUX_DEFAULT=\"quiet splash\"" >> /etc/default/grub
    grep -q "^GRUB_DISTRIBUTOR=" /etc/default/grub && sed -i "s/^GRUB_DISTRIBUTOR=.*/GRUB_DISTRIBUTOR=\"GentomOS\"/" /etc/default/grub || echo "GRUB_DISTRIBUTOR=\"GentomOS\"" >> /etc/default/grub
  else
    cat > /etc/default/grub << "EOG"
GRUB_DEFAULT=0
GRUB_TIMEOUT_STYLE=menu
GRUB_TIMEOUT=2
GRUB_DISTRIBUTOR="GentomOS"
GRUB_CMDLINE_LINUX_DEFAULT="quiet splash psi=1"
GRUB_CMDLINE_LINUX=""
EOG
  fi

  # Enable GentomDroid Android 17 auto-start service (starts only when system.img exists)
  systemctl enable gentom-android17.service 2>/dev/null || true
  # Configure Flathub repository for Flatpak apps (system-wide)
  if command -v flatpak >/dev/null 2>&1; then
    flatpak remote-add --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo 2>/dev/null || true
  fi
  update-desktop-database /usr/share/applications 2>/dev/null || true

  # Keep valid DNS in chroot
  rm -f /etc/resolv.conf
  printf "nameserver 1.1.1.1\nnameserver 8.8.8.8\n" > /etc/resolv.conf

  # Refracta-style GUI + TUI Installer (zero Calamares!)
  ln -sf /usr/local/bin/gentom-install /usr/local/bin/refractainstaller
  echo "grub-pc grub-pc/install_devices multiselect /dev/sda" | debconf-set-selections
  echo "grub-pc grub-pc/install_devices_empty boolean false" | debconf-set-selections
  xdg-settings set default-web-browser firefox-esr.desktop 2>/dev/null || true

  if command -v plymouth-set-default-theme >/dev/null 2>&1 && [[ -f /usr/share/plymouth/themes/gentom/gentom.plymouth ]]; then
    plymouth-set-default-theme gentom || true
  fi
  update-initramfs -u -k all

  cat > /usr/share/applications/gentom-installer.desktop << "EOD"
[Desktop Entry]
Type=Application
Name=Install GentomOS v0.21
Comment=Install GentomOS v0.21 to Disk
Exec=/usr/local/bin/gentom-install
Icon=system-software-install
Terminal=false
Categories=System;
EOD

  mkdir -p /home/gentom/Desktop
  cp /usr/share/applications/gentom-installer.desktop /home/gentom/Desktop/gentom-installer.desktop
  chown -R gentom:gentom /home/gentom/Desktop
  chmod +x /home/gentom/Desktop/gentom-installer.desktop
'

echo "[3.5/5] Integrating Android 17 QPR1 (CP3A.260905.010) AOSP x86_64 GSI into GentomOS..."
A17_CACHE_DIR="${PWD}/.cache/android17"
A17_TARGET_DIR="${CHROOT_DIR}/var/lib/gentomos/android17"
A17_GSI_FILE="aosp_x86_64-exp-CP3A.260905.010-16176746-81e37ae9.zip"
A17_GSI_URL="https://dl.google.com/developers/android/cinnamonbun/images/gsi/${A17_GSI_FILE}"
A17_GSI_SHA256="81e37ae9e9280497c92fbda758b998a7dfab91ab9de000021622afa868a43b70"
mkdir -p "${A17_CACHE_DIR}" "${A17_TARGET_DIR}"

if [[ "${GENTOM_SKIP_ANDROID_GSI:-0}" == "1" ]]; then
  echo "[INFO] GENTOM_SKIP_ANDROID_GSI=1 set; skipping build-time Android 17 GSI embedding."
elif [[ -n "${GENTOM_ANDROID_GSI_PATH:-}" && -e "${GENTOM_ANDROID_GSI_PATH}" ]]; then
  echo "[INFO] Embedding Android 17 GSI from local path: ${GENTOM_ANDROID_GSI_PATH}"
  case "${GENTOM_ANDROID_GSI_PATH,,}" in
    *.zip)
      unzip -o "${GENTOM_ANDROID_GSI_PATH}" "system.img" -d "${A17_TARGET_DIR}"
      unzip -o "${GENTOM_ANDROID_GSI_PATH}" "vendor.img" -d "${A17_TARGET_DIR}" 2>/dev/null || true
      ;;
    *.img)
      cp -f "${GENTOM_ANDROID_GSI_PATH}" "${A17_TARGET_DIR}/system.img"
      ;;
  esac
else
  A17_ZIP_PATH="${A17_CACHE_DIR}/${A17_GSI_FILE}"
  if [[ ! -f "${A17_ZIP_PATH}" ]]; then
    echo "[INFO] Downloading official Android 17 QPR1 AOSP x86_64 GSI (cached for future rebuilds)..."
    if ! curl -fL --retry 3 --retry-delay 3 "${A17_GSI_URL}" -o "${A17_ZIP_PATH}"; then
      echo "[WARN] Could not download Android 17 GSI automatically (network/region block)."
      echo "[WARN] ISO build will continue; run 'sudo gentom-android-setup' after install or pass GENTOM_ANDROID_GSI_PATH."
      rm -f "${A17_ZIP_PATH}"
    fi
  fi
  if [[ -f "${A17_ZIP_PATH}" ]]; then
    if echo "${A17_GSI_SHA256}  ${A17_ZIP_PATH}" | sha256sum -c -; then
      echo "[INFO] Extracting Android 17 system.img into rootfs..."
      unzip -o "${A17_ZIP_PATH}" "system.img" -d "${A17_TARGET_DIR}"
      unzip -o "${A17_ZIP_PATH}" "vendor.img" -d "${A17_TARGET_DIR}" 2>/dev/null || true
      echo "[OK] Android 17 system.img embedded into GentomOS ISO!"
    else
      echo "[WARN] Android 17 GSI SHA-256 mismatch; removing corrupt cache file."
      rm -f "${A17_ZIP_PATH}"
    fi
  fi
fi

cat > "${CHROOT_DIR}/etc/gentomos/android17-build.json" << EOAM
{
  "android_version": "17 QPR1",
  "api_level": 37,
  "build_id": "CP3A.260905.010",
  "arch": "x86_64",
  "gsi_filename": "${A17_GSI_FILE}",
  "gsi_sha256": "${A17_GSI_SHA256}",
  "embedded": $( [[ -f "${A17_TARGET_DIR}/system.img" ]] && echo "true" || echo "false" )
}
EOAM

echo "[4/5] Unmounting virtual filesystems and building SquashFS (with /boot included)..."
cleanup
VMLINUZ=$(ls -1v "${CHROOT_DIR}"/boot/vmlinuz-* | tail -n 1)
INITRD=$(ls -1v "${CHROOT_DIR}"/boot/initrd.img-* | tail -n 1)
cp -L "${VMLINUZ}" "${ISO_DIR}/live/vmlinuz"
cp -L "${INITRD}" "${ISO_DIR}/live/initrd"
mksquashfs "${CHROOT_DIR}" "${ISO_DIR}/live/filesystem.squashfs" -comp zstd -Xcompression-level 15 -noappend

cp boot/grub/grub.cfg "${ISO_DIR}/boot/grub/grub.cfg"

echo "[5/5] Generating bootable hybrid ISO with xorriso..."
if [[ "$ARCH" == "arm64" && ! -d /usr/lib/grub/arm64-efi ]]; then
  echo "[ERROR] Missing /usr/lib/grub/arm64-efi for ARM64 ISO! Install with: sudo apt-get install -y grub-efi-arm64-bin" >&2
  exit 1
fi
grub-mkrescue -o "${ISO_PATH}" "${ISO_DIR}" -- -volid "GENTOM_OS_0_21"
echo "[SUCCESS] Built ${ISO_PATH}"
