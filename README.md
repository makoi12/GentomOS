<div align="center">

<img src="theme/logo/gentomos-wordmark-transparent.png" alt="GentomOS Logo" width="440" />

<h3>A sleek Debian 13 Linux distribution with Liquid Glass UI, Honeycomb DE, Flathub, and integrated Android 17 support.</h3>
<p>Created by <strong>Yazeed Ammar Al-Harbi</strong> (<strong>يزيد عمار الحربي</strong>)</p>

<p>
  <img src="https://img.shields.io/badge/Version-v0.21_Stable-FF7A1A?style=for-the-badge" alt="Version v0.21 Stable" />
  <img src="https://img.shields.io/badge/Base-Debian_13_Trixie-A81D33?style=for-the-badge&logo=debian&logoColor=white" alt="Debian 13 Trixie" />
  <img src="https://img.shields.io/badge/Desktop-Honeycomb_DE-38BDF8?style=for-the-badge" alt="Honeycomb DE" />
  <img src="https://img.shields.io/badge/Display-X11_%2B_Wayland-0EA5E9?style=for-the-badge" alt="X11 + Wayland" />
  <img src="https://img.shields.io/badge/Flatpak-Flathub_Ready-4A90E2?style=for-the-badge&logo=flatpak&logoColor=white" alt="Flathub Ready" />
  <img src="https://img.shields.io/badge/Android-17_QPR1_Engine-3DDC84?style=for-the-badge&logo=android&logoColor=white" alt="Android 17 Engine" />
  <img src="https://img.shields.io/badge/AI_Assisted-Hydrogen_4-8B5CF6?style=for-the-badge" alt="Hydrogen 4" />
</p>

<p>
  <a href="https://archive.org/details/gentomos-v021-stable">
    <img src="https://img.shields.io/badge/Download_ISO-Internet_Archive-2B2B2B?style=for-the-badge&logo=internetarchive&logoColor=white" alt="Download GentomOS v0.21 ISO (Internet Archive)" />
  </a>
  <a href="https://drive.google.com/file/d/1hd7vTOj4nz0OuVJvnz0wMMbDC9BH7jK_/view?usp=drivesdk">
    <img src="https://img.shields.io/badge/Mirror-Google_Drive-4285F4?style=for-the-badge&logo=googledrive&logoColor=white" alt="Mirror (Google Drive)" />
  </a>
</p>

<p>
  <a href="#download">Download</a> •
  <a href="#screenshots">Screenshots</a> •
  <a href="#features">Features</a> •
  <a href="#build-from-source">Build</a> •
  <a href="#العربية">العربية</a> •
  <a href="#ai-development-disclosure">AI Disclosure</a>
</p>

</div>

---

## Download

Download the latest bootable **GentomOS v0.21 Stable (`amd64`)** ISO image directly:

- **Primary (Internet Archive):** [GentomOS-v0.21-amd64.iso](https://archive.org/details/gentomos-v021-stable)
- **Mirror (Google Drive):** [GentomOS-v0.21-amd64.iso](https://drive.google.com/file/d/1hd7vTOj4nz0OuVJvnz0wMMbDC9BH7jK_/view?usp=drivesdk)

> Flash the ISO to a USB drive using **Ventoy**, **Rufus**, or **BalenaEtcher**, or boot it directly in **VirtualBox** / **VMware** / **QEMU**.

---

## Screenshots

<p align="center">
  <img src="screenshots/dark-desktop.jpg" alt="GentomOS Dark Liquid Glass Desktop" width="49%" />
  <img src="screenshots/fastfetch-v021.jpg" alt="GentomOS v0.21 Stable fastfetch" width="49%" />
</p>
<p align="center">
  <img src="screenshots/quick-settings.jpg" alt="GentomOS Quick Settings" width="49%" />
  <img src="screenshots/launcher.jpg" alt="GentomOS App Launcher" width="49%" />
</p>
<p align="center">
  <img src="screenshots/calendar.jpg" alt="GentomOS Calendar Drawer" width="49%" />
  <img src="screenshots/firefox.png" alt="GentomOS Firefox ESR" width="49%" />
</p>

---

## Features

| Component | Details |
| :--- | :--- |
| **Desktop Shell** | **Honeycomb DE** — frosted Liquid Glass TopBar, Dock, Launcher, Control Center, Calendar Drawer, smooth animations |
| **Icons & Cursor** | Original **Fluent-dark** icon theme + **ModestDark** cursor |
| **Theme Engine** | **`gentom-theme-sync`** keeps Liquid Glass, GTK3/4, KDE/Dolphin, Kvantum, and Firefox visually consistent in Dark/Light mode |
| **Settings Hub** | **`gentom-settings`** for Desktop & Lock Screen wallpapers, theme mode, accent colors, glass opacity, and dock sizing |
| **App Store & Updater** | **`gentom-flatpak-manager`** (dark GTK3 UI) pre-configured with **Flathub** |
| **Universal Runner** | **`gentom-run`** handles `.apk`, `.flatpak`, `.flatpakref`, `.AppImage`, `.deb`, and `ELF` binaries |
| **Android 17 Engine** | Hidden headless **GentomDroid** runtime staged for **Android 17 QPR1 (`CP3A.260905.010`, API 37)** |
| **Boot Splash** | Custom **Plymouth** splash with high-DPI **`[G]enTom`** wordmark |
| **Installer** | 4-step dark Liquid Glass `yad` GUI installer with automatic live-session cleanup |
| **System Info** | Pre-configured **`fastfetch`** with GentomOS ASCII logo and **`GentomOS v0.21 Stable`** branding |

---

## Build from Source

```bash
# Standard build (downloads & verifies Android 17 QPR1 AOSP x86_64 GSI)
sudo ./build.sh

# Build using a local pre-downloaded GSI zip or system.img
sudo GENTOM_ANDROID_GSI_PATH=/path/to/aosp_x86_64-exp-CP3A.260905.010-16176746-81e37ae9.zip ./build.sh

# Fast Debian-only build (skip GSI embedding)
sudo GENTOM_SKIP_ANDROID_GSI=1 ./build.sh
```

> **Disk Space Tip:** Ensure you have at least **4–6 GB+** free disk space before building the ISO with Android 17 GSI embedded.

---

<div dir="rtl" align="right">

<h2 dir="rtl" align="right">العربية</h2>

<p dir="rtl" align="right">
‏<strong>نظام جينتوم (GentomOS v0.21 Stable)</strong> هو توزيعة لينكس مبنية على دبيان 13 (<code>trixie</code>).
</p>

<ul dir="rtl" align="right">
  <li>‏<strong>المطوّر وصاحب المشروع:</strong> يزيد عمار الحربي</li>
  <li>‏<strong>الواجهة:</strong> <code>Honeycomb DE</code> بتصميم <code>Liquid Glass</code></li>
  <li>‏<strong>العرض:</strong> دعم كامل لنظامي <code>X11</code> و <code>Wayland</code></li>
  <li>‏<strong>التطبيقات:</strong> متجر ومحدّث <code>Flatpak</code> / <code>Flathub</code> مدمج</li>
  <li>‏<strong>التخصيص:</strong> تطبيق إعدادات شامل للثيم وخلفية سطح المكتب وشاشة القفل</li>
  <li>‏<strong>التشغيل:</strong> مشغّل موحّد لصيغ <code>APK</code> / <code>Flatpak</code> / <code>AppImage</code> / <code>DEB</code> / <code>ELF</code></li>
  <li>‏<strong>الإقلاع:</strong> شاشة <code>Plymouth</code> بشعار <code>[G]enTom</code></li>
  <li>‏<strong>تحميل الآيزو الأساسي (<code>amd64</code>):</strong> <a href="https://archive.org/details/gentomos-v021-stable">Internet Archive (مباشر)</a></li>
  <li>‏<strong>رابط بديل (مرآة):</strong> <a href="https://drive.google.com/file/d/1hd7vTOj4nz0OuVJvnz0wMMbDC9BH7jK_/view?usp=drivesdk">Google Drive</a></li>
</ul>

<div dir="ltr" align="left">

```bash
sudo ./build.sh
```

</div>

</div>

---

## AI Development Disclosure

AI-assisted development tools were used during the creation, debugging, and documentation of this project.
- **Model used:** **Hydrogen 4**

> تم استخدام أدوات ذكاء اصطناعي للمساعدة في تطوير وتصحيح وتوثيق هذا المشروع.
> - **النموذج المستخدم:** **Hydrogen 4**

---

## License

Custom project scripts and configurations are created and released by **Yazeed Ammar Al-Harbi** (**يزيد عمار الحربي** — **gentom project**). Third-party open-source components (Debian, KDE Plasma, Fluent icons, ModestDark cursor, Firefox ESR, Kitty, AOSP) remain under their respective licenses.
