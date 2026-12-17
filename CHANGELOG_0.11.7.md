# GentomOS v0.11.7 — سجل الإصلاحات الشامل

تجمع نسخة **0.11.7** جميع إصلاحات البناء والإقلاع ومثبت Calamares والشاشة الوامضة في نسخة واحدة جاهزة للبناء المباشر:

1. **إصلاح الشاشة الوامضة (Blinking Screen) بعد GRUB:**
   - ضبط `SDDM` على `DisplayServer=x11` مع الإبقاء على تسجيل الدخول التلقائي إلى جلسة `plasma` (KDE Plasma 6 Wayland).
   - إضافة `KWIN_DRM_NO_AMS=1` في `/etc/environment` لتعطيل Atomic Modesetting المسبب للوميض في VirtualBox وQEMU.
   - تثبيت `kwin-x11`، `qt6-wayland`، `libgl1-mesa-dri`، `mesa-utils`، `xserver-xorg-core`، `xserver-xorg-video-vmware`، `xserver-xorg-input-libinput`، و`dbus-user-session`.
   - إزالة `splash` من `grub.cfg` وإضافة خيار `VirtualBox / Safe Graphics Mode (nomodeset)`.

2. **ضمان إقلاع النظام بعد تثبيت Calamares:**
   - تضمين مجلد `/boot` بالكامل داخل `filesystem.squashfs` (إزالة `-e boot` من `mksquashfs`) مع تحديث `update-initramfs -u -k all` قبل الضغط.
   - حذف وحدة `sources-media` من `/etc/calamares/settings.conf` وحذف `sources-media.conf` لتفادي خطأ `/run/live/medium` في `apt-get`.
   - تثبيت DNS العام (`1.1.1.1` و`8.8.8.8`) داخل `chroot` لتفادي تعطل `127.0.0.53` أثناء `calamares-bootloader-config`.
   - تهيئة `grub-pc/install_devices` على `/dev/sda` وتثبيت `grub-efi-amd64-bin` و`os-prober` وضبط `installEFIFallback: true` في `bootloader.conf` لدعم BIOS وUEFI.
   - تجاوز قيود كلمات المرور الضعيفة (`allowWeakPasswords: True`) ووضع أيقونة المثبت على سطح مكتب `gentom`.

## طريقة البناء
```bash
unzip GentomOS-v0.11.7.zip && cd GentomOS-v0.11.7 && chmod +x build.sh && sudo ./build.sh
```
