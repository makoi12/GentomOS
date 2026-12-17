# CLAUDE.md — GentomOS v0.11 Engineering Manifest
- **Base OS**: Debian 13 (Trixie), Linux 6.12+, systemd, KDE Plasma 6 Wayland.
- **Display Manager**: SDDM running Breeze theme with Wayland greeter support and autologin (`gentom`).
- **Android 17 Layer (Waydroid-Free)**: `GentomDroid` — headless QEMU/KVM + VirGL Android 17 x86_64 GSI runtime with ADB + `scrcpy --new-display` native window forwarding.
- **XNU Layer**: User-supplied Darwin/XNU QCOW2 image booted via QEMU/KVM (`gentom_be_xnu`).
- **Installer**: Pre-configured Calamares with `squashfs-tools`, `parted`, `dosfstools`, `grub-pc`, `efibootmgr`, and password dictionary bypass.
