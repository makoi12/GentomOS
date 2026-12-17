#!/usr/bin/env python3
"""GentomOS Settings & Customization Hub — Liquid Glass Dark GTK3 UI."""

import configparser
import glob
import os
import subprocess
import sys

import gi
gi.require_version("Gtk", "3.0")
from gi.repository import Gdk, GdkPixbuf, Gtk

SHELL_CONF = os.path.expanduser("~/.config/honeycomb-de/HoneycombDE/Shell.conf")
LOCK_CONF = os.path.expanduser("~/.config/kscreenlockerrc")
WALL_DIR = "/usr/share/wallpapers/GentomOS/contents/images"

CSS = b"""
window {
    background-color: #0B101B;
    color: #F1F5F9;
}
headerbar {
    background: linear-gradient(135deg, #101828, #0D1422);
    border-bottom: 1px solid rgba(90, 200, 250, 0.22);
    color: #F8FAFC;
    padding: 6px 10px;
}
notebook {
    background-color: #0B101B;
}
notebook > header {
    background-color: #0F1625;
    border-bottom: 1px solid rgba(255, 255, 255, 0.08);
}
notebook > header tab {
    padding: 9px 18px;
    color: #94A3B8;
    font-weight: 600;
}
notebook > header tab:checked {
    color: #FFFFFF;
    border-bottom: 2px solid #FF7A1A;
}
frame.card {
    background-color: #11192A;
    border: 1px solid rgba(255, 255, 255, 0.09);
    border-radius: 14px;
    padding: 12px;
}
frame.card > border {
    border: none;
}
label.section-title {
    color: #F8FAFC;
    font-size: 12.5pt;
    font-weight: 700;
}
label.muted {
    color: #94A3B8;
    font-size: 9.5pt;
}
button {
    background-color: #182338;
    color: #F1F5F9;
    border: 1px solid rgba(255, 255, 255, 0.12);
    border-radius: 10px;
    padding: 7px 14px;
    font-weight: 600;
}
button:hover {
    background-color: #21304C;
    border-color: rgba(90, 200, 250, 0.45);
}
button.suggested-action {
    background: linear-gradient(135deg, #FF7A1A, #EA580C);
    color: #FFFFFF;
    border: none;
}
button.destructive-action {
    background-color: #7F1D1D;
    color: #FECACA;
    border: 1px solid #991B1B;
}
entry {
    background-color: #131C2E;
    color: #F8FAFC;
    border: 1px solid rgba(90, 200, 250, 0.25);
    border-radius: 10px;
    padding: 7px 12px;
}
"""

ACCENT_PRESETS = [
    ("Gentom Orange", "#FF7A1A"),
    ("Cyan Glow", "#38BDF8"),
    ("Electric Blue", "#3B82F6"),
    ("Emerald", "#10B981"),
    ("Violet", "#8B5CF6"),
    ("Rose", "#F43F5E"),
]


def read_shell_conf():
    cp = configparser.ConfigParser(interpolation=None)
    cp.optionxform = str
    if os.path.exists(SHELL_CONF):
        cp.read(SHELL_CONF, encoding="utf-8")
    if "General" not in cp:
        cp["General"] = {}
    return cp


def write_shell_conf(cp):
    os.makedirs(os.path.dirname(SHELL_CONF), exist_ok=True)
    with open(SHELL_CONF, "w", encoding="utf-8") as f:
        cp.write(f, space_around_delimiters=False)


def set_lock_wallpaper(path):
    os.makedirs(os.path.dirname(LOCK_CONF), exist_ok=True)
    if subprocess.call(["which", "kwriteconfig6"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL) == 0:
        subprocess.call([
            "kwriteconfig6", "--file", LOCK_CONF,
            "--group", "Greeter", "--group", "Wallpaper",
            "--group", "org.kde.image", "--group", "General",
            "--key", "Image", f"file://{path}",
        ])
    else:
        cp = configparser.ConfigParser(interpolation=None)
        cp.optionxform = str
        if os.path.exists(LOCK_CONF):
            cp.read(LOCK_CONF, encoding="utf-8")
        sec = "Greeter][Wallpaper][org.kde.image][General"
        if sec not in cp:
            cp[sec] = {}
        cp[sec]["Image"] = f"file://{path}"
        with open(LOCK_CONF, "w", encoding="utf-8") as f:
            cp.write(f, space_around_delimiters=False)


def get_lock_wallpaper():
    if os.path.exists(LOCK_CONF):
        with open(LOCK_CONF, "r", encoding="utf-8", errors="ignore") as f:
            for line in f:
                if line.strip().startswith("Image="):
                    val = line.strip().split("=", 1)[1].replace("file://", "")
                    if os.path.exists(val):
                        return val
    return ""


class GentomSettingsWindow(Gtk.Window):
    def __init__(self):
        super().__init__(title="GentomOS Settings")
        self.set_default_size(940, 650)
        self.set_position(Gtk.WindowPosition.CENTER)

        provider = Gtk.CssProvider()
        provider.load_from_data(CSS)
        Gtk.StyleContext.add_provider_for_screen(
            Gdk.Screen.get_default(), provider, Gtk.STYLE_PROVIDER_PRIORITY_APPLICATION
        )

        hb = Gtk.HeaderBar()
        hb.set_show_close_button(True)
        hb.set_title("GentomOS Settings")
        hb.set_subtitle("Appearance, Wallpapers, Lock Screen & System")
        self.set_titlebar(hb)

        apply_btn = Gtk.Button(label="Apply & Save")
        apply_btn.get_style_context().add_class("suggested-action")
        apply_btn.connect("clicked", lambda *_: self.save_all())
        hb.pack_end(apply_btn)

        outer = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=8)
        outer.set_border_width(12)
        self.add(outer)

        self.cp = read_shell_conf()
        self.notebook = Gtk.Notebook()
        outer.pack_start(self.notebook, True, True, 0)

        self._build_appearance_tab()
        self._build_wallpaper_tab()
        self._build_apps_tab()
        self._build_system_tab()

        self.status_lbl = Gtk.Label(label="Ready")
        self.status_lbl.set_xalign(0.0)
        self.status_lbl.get_style_context().add_class("muted")
        outer.pack_start(self.status_lbl, False, False, 0)

    def _card(self, title, subtitle=""):
        frame = Gtk.Frame()
        frame.get_style_context().add_class("card")
        box = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=8)
        box.set_border_width(12)
        lbl = Gtk.Label(label=title)
        lbl.set_xalign(0.0)
        lbl.get_style_context().add_class("section-title")
        box.pack_start(lbl, False, False, 0)
        if subtitle:
            sub = Gtk.Label(label=subtitle)
            sub.set_xalign(0.0)
            sub.get_style_context().add_class("muted")
            box.pack_start(sub, False, False, 0)
        frame.add(box)
        return frame, box

    def _set_status(self, msg):
        self.status_lbl.set_text(msg)

    # ---------- Tab 1: Appearance ----------
    def _build_appearance_tab(self):
        tab = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=12)
        tab.set_border_width(14)

        f1, b1 = self._card("Theme Mode", "Forces Liquid Glass, GTK3/4, KDE/Dolphin, and Firefox to match instantly.")
        row = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=10)
        dark_btn = Gtk.Button(label="Dark Mode")
        dark_btn.get_style_context().add_class("suggested-action")
        dark_btn.connect("clicked", lambda *_: self.apply_theme_mode("dark"))
        light_btn = Gtk.Button(label="Light Mode")
        light_btn.connect("clicked", lambda *_: self.apply_theme_mode("light"))
        row.pack_start(dark_btn, False, False, 0)
        row.pack_start(light_btn, False, False, 0)
        b1.pack_start(row, False, False, 0)
        tab.pack_start(f1, False, False, 0)

        f2, b2 = self._card("Accent Color", "Choose a preset or enter a custom hex color.")
        prow = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=8)
        for name, hx in ACCENT_PRESETS:
            btn = Gtk.Button(label=name)
            btn.connect("clicked", lambda _b, c=hx: self.apply_accent(c))
            prow.pack_start(btn, False, False, 0)
        b2.pack_start(prow, False, False, 0)

        crow = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=8)
        self.accent_entry = Gtk.Entry()
        self.accent_entry.set_text(self.cp["General"].get("accentColor", "#FF7A1A"))
        crow.pack_start(self.accent_entry, False, False, 0)
        abtn = Gtk.Button(label="Set Hex Accent")
        abtn.connect("clicked", lambda *_: self.apply_accent(self.accent_entry.get_text().strip()))
        crow.pack_start(abtn, False, False, 0)
        b2.pack_start(crow, False, False, 0)
        tab.pack_start(f2, False, False, 0)

        f3, b3 = self._card("Liquid Glass & Dock", "Fine-tune glass opacity, dock icon size, and desktop grid.")
        cur_op = float(self.cp["General"].get("glassOpacity", "0.62"))
        cur_sz = int(float(self.cp["General"].get("dockIconSize", "44")))
        cur_grid = self.cp["General"].get("showGrid", "false").lower() == "true"

        op_row = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=12)
        op_row.pack_start(Gtk.Label(label="Glass Opacity"), False, False, 0)
        self.op_scale = Gtk.Scale.new_with_range(Gtk.Orientation.HORIZONTAL, 0.30, 0.95, 0.02)
        self.op_scale.set_value(cur_op)
        self.op_scale.set_hexpand(True)
        op_row.pack_start(self.op_scale, True, True, 0)
        b3.pack_start(op_row, False, False, 0)

        sz_row = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=12)
        sz_row.pack_start(Gtk.Label(label="Dock Icon Size (px)"), False, False, 0)
        self.sz_scale = Gtk.Scale.new_with_range(Gtk.Orientation.HORIZONTAL, 32, 56, 2)
        self.sz_scale.set_value(cur_sz)
        self.sz_scale.set_hexpand(True)
        sz_row.pack_start(self.sz_scale, True, True, 0)
        b3.pack_start(sz_row, False, False, 0)

        self.grid_check = Gtk.CheckButton(label="Show subtle Honeycomb desktop grid")
        self.grid_check.set_active(cur_grid)
        b3.pack_start(self.grid_check, False, False, 0)
        tab.pack_start(f3, False, False, 0)

        self.notebook.append_page(tab, Gtk.Label(label="Appearance"))

    # ---------- Tab 2: Wallpapers & Lock Screen ----------
    def _build_wallpaper_tab(self):
        sc = Gtk.ScrolledWindow()
        tab = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=12)
        tab.set_border_width(14)

        f1, b1 = self._card("Current Desktop & Lock Screen", "Set independent images or apply one image to both.")
        pbox = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=18)

        self.desk_path = self.cp["General"].get("wallpaperPath", "")
        self.lock_path = get_lock_wallpaper() or self.desk_path

        # Desktop preview
        dcol = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=6)
        dcol.pack_start(Gtk.Label(label="Desktop Wallpaper"), False, False, 0)
        self.desk_img = Gtk.Image()
        self._load_preview(self.desk_img, self.desk_path)
        dcol.pack_start(self.desk_img, False, False, 0)
        dbtn = Gtk.Button(label="Choose Desktop Image...")
        dbtn.connect("clicked", lambda *_: self.choose_image("desktop"))
        dcol.pack_start(dbtn, False, False, 0)
        pbox.pack_start(dcol, True, True, 0)

        # Lock screen preview
        lcol = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=6)
        lcol.pack_start(Gtk.Label(label="Lock Screen Wallpaper"), False, False, 0)
        self.lock_img = Gtk.Image()
        self._load_preview(self.lock_img, self.lock_path)
        lcol.pack_start(self.lock_img, False, False, 0)
        lbtn = Gtk.Button(label="Choose Lock Screen Image...")
        lbtn.connect("clicked", lambda *_: self.choose_image("lock"))
        lcol.pack_start(lbtn, False, False, 0)
        pbox.pack_start(lcol, True, True, 0)

        b1.pack_start(pbox, False, False, 0)

        both_btn = Gtk.Button(label="Use Desktop Image for Lock Screen Too")
        both_btn.connect("clicked", self.sync_lock_to_desktop)
        b1.pack_start(both_btn, False, False, 0)
        tab.pack_start(f1, False, False, 0)

        # Built-in wallpapers
        f2, b2 = self._card("Built-in GentomOS Wallpapers", "Click a button to apply directly.")
        flow = Gtk.FlowBox()
        flow.set_selection_mode(Gtk.SelectionMode.NONE)
        flow.set_max_children_per_line(3)
        walls = sorted(glob.glob(os.path.join(WALL_DIR, "*.jpg")) + glob.glob(os.path.join(WALL_DIR, "*.png")))
        for w in walls:
            vb = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=4)
            im = Gtk.Image()
            self._load_preview(im, w, 180, 102)
            vb.pack_start(im, False, False, 0)
            name = os.path.splitext(os.path.basename(w))[0]
            hbtn = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=4)
            b_d = Gtk.Button(label="Desktop")
            b_d.connect("clicked", lambda _b, p=w: self.apply_wallpaper("desktop", p))
            b_l = Gtk.Button(label="Lock")
            b_l.connect("clicked", lambda _b, p=w: self.apply_wallpaper("lock", p))
            hbtn.pack_start(b_d, True, True, 0)
            hbtn.pack_start(b_l, True, True, 0)
            nl = Gtk.Label(label=name)
            nl.get_style_context().add_class("muted")
            vb.pack_start(nl, False, False, 0)
            vb.pack_start(hbtn, False, False, 0)
            flow.add(vb)
        b2.pack_start(flow, False, False, 0)
        tab.pack_start(f2, False, False, 0)

        sc.add(tab)
        self.notebook.append_page(sc, Gtk.Label(label="Wallpapers & Lock"))

    def _load_preview(self, img_widget, path, w=260, h=146):
        if path and os.path.exists(path):
            try:
                pb = GdkPixbuf.Pixbuf.new_from_file_at_scale(path, w, h, True)
                img_widget.set_from_pixbuf(pb)
                return
            except Exception:
                pass
        img_widget.set_from_icon_name("image-x-generic", Gtk.IconSize.DIALOG)

    def choose_image(self, target):
        dlg = Gtk.FileChooserDialog(
            title=f"Select {target.title()} Wallpaper",
            parent=self,
            action=Gtk.FileChooserAction.OPEN,
        )
        dlg.add_buttons(Gtk.STOCK_CANCEL, Gtk.ResponseType.CANCEL, Gtk.STOCK_OPEN, Gtk.ResponseType.OK)
        flt = Gtk.FileFilter()
        flt.set_name("Images (*.png, *.jpg, *.jpeg, *.webp)")
        for pat in ("*.png", "*.jpg", "*.jpeg", "*.webp"):
            flt.add_pattern(pat)
        dlg.add_filter(flt)
        resp = dlg.run()
        path = dlg.get_filename()
        dlg.destroy()
        if resp == Gtk.ResponseType.OK and path:
            self.apply_wallpaper(target, path)

    def apply_wallpaper(self, target, path):
        if target == "desktop":
            self.desk_path = path
            self.cp["General"]["wallpaperPath"] = path
            write_shell_conf(self.cp)
            self._load_preview(self.desk_img, path)
            self._set_status(f"Desktop wallpaper updated: {os.path.basename(path)}")
        else:
            self.lock_path = path
            set_lock_wallpaper(path)
            self._load_preview(self.lock_img, path)
            self._set_status(f"Lock screen wallpaper updated: {os.path.basename(path)}")

    def sync_lock_to_desktop(self, _btn):
        if self.desk_path:
            self.apply_wallpaper("lock", self.desk_path)

    # ---------- Tab 3: Apps & Store ----------
    def _build_apps_tab(self):
        tab = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=12)
        tab.set_border_width(14)

        f1, b1 = self._card("App Stores & Package Tools", "Manage Flatpak/Flathub, system info, and task monitoring.")
        row = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=10)
        for label, cmd in [
            ("Open Flatpak Manager", ["gentom-flatpak-manager"]),
            ("Task Manager", ["xfce4-taskmanager"]),
            ("System Info (Kitty)", ["kitty", "-e", "bash", "-c", "fastfetch; exec bash"]),
        ]:
            btn = Gtk.Button(label=label)
            btn.connect("clicked", lambda _b, c=cmd: subprocess.Popen(c))
            row.pack_start(btn, False, False, 0)
        b1.pack_start(row, False, False, 0)
        tab.pack_start(f1, False, False, 0)

        f2, b2 = self._card("GentomDroid Android 17 Status", "Hidden headless Android 17 runtime check.")
        sys_ok = os.path.exists("/var/lib/gentomos/android17/system.img")
        krn_ok = os.path.exists("/var/lib/gentomos/android17/kernel")
        rmd_ok = os.path.exists("/var/lib/gentomos/android17/ramdisk.img")
        status = (
            f"system.img: {'Ready' if sys_ok else 'Missing'}\n"
            f"kernel: {'Ready' if krn_ok else 'Missing'}\n"
            f"ramdisk.img: {'Ready' if rmd_ok else 'Missing'}"
        )
        sl = Gtk.Label(label=status)
        sl.set_xalign(0.0)
        b2.pack_start(sl, False, False, 0)
        tab.pack_start(f2, False, False, 0)

        self.notebook.append_page(tab, Gtk.Label(label="Apps & Android"))

    # ---------- Tab 4: System & Power ----------
    def _build_system_tab(self):
        tab = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=12)
        tab.set_border_width(14)

        f1, b1 = self._card("Session & Power", "Lock screen, log out, restart, or shut down safely.")
        row = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=10)
        for label, cmd, cls in [
            ("Lock Screen", ["/usr/local/bin/gentom-lock-screen"], None),
            ("Log Out", ["/bin/sh", "-c", 'qdbus6 org.kde.Shutdown /Shutdown logout 2>/dev/null || loginctl terminate-session "$XDG_SESSION_ID"'], None),
            ("Restart", ["systemctl", "reboot"], None),
            ("Shut Down", ["systemctl", "poweroff"], "destructive-action"),
        ]:
            btn = Gtk.Button(label=label)
            if cls:
                btn.get_style_context().add_class(cls)
            btn.connect("clicked", lambda _b, c=cmd: subprocess.Popen(c))
            row.pack_start(btn, False, False, 0)
        b1.pack_start(row, False, False, 0)
        tab.pack_start(f1, False, False, 0)

        self.notebook.append_page(tab, Gtk.Label(label="System & Power"))

    # ---------- Save & Sync ----------
    def apply_theme_mode(self, mode):
        self.cp["General"]["darkMode"] = "true" if mode == "dark" else "false"
        write_shell_conf(self.cp)
        subprocess.Popen(["/usr/local/bin/gentom-theme-sync", mode])
        self._set_status(f"Applied {mode.title()} mode system-wide.")

    def apply_accent(self, color):
        if color.startswith("#") and len(color) in (4, 7):
            self.accent_entry.set_text(color)
            self.cp["General"]["accentColor"] = color
            write_shell_conf(self.cp)
            subprocess.Popen(["/usr/local/bin/gentom-accent-sync", color])
            self._set_status(f"Accent color updated to {color}.")
        else:
            self._set_status("Enter a valid hex color like #FF7A1A.")

    def save_all(self):
        self.cp["General"]["glassOpacity"] = f"{self.op_scale.get_value():.2f}"
        self.cp["General"]["dockIconSize"] = str(int(self.sz_scale.get_value()))
        self.cp["General"]["showGrid"] = "true" if self.grid_check.get_active() else "false"
        write_shell_conf(self.cp)
        self._set_status("Settings saved. Re-login or restart shell to refresh live properties.")


def main():
    win = GentomSettingsWindow()
    win.connect("destroy", Gtk.main_quit)
    win.show_all()
    Gtk.main()


if __name__ == "__main__":
    main()
