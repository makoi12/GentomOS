#!/usr/bin/env python3
"""GentomOS Flatpak Installer & Updater — Liquid Glass Dark GTK3 UI."""

import os
import subprocess
import sys
import threading

import gi
gi.require_version("Gtk", "3.0")
from gi.repository import Gdk, GLib, Gtk, Pango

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
    padding: 8px 18px;
    color: #94A3B8;
    font-weight: 600;
}
notebook > header tab:checked {
    color: #FFFFFF;
    border-bottom: 2px solid #FF7A1A;
}
entry {
    background-color: #131C2E;
    color: #F8FAFC;
    border: 1px solid rgba(90, 200, 250, 0.25);
    border-radius: 10px;
    padding: 8px 12px;
}
entry:focus {
    border-color: #FF7A1A;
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
button.suggested-action:hover {
    background: linear-gradient(135deg, #FF9240, #F97316);
}
button.destructive-action {
    background-color: #7F1D1D;
    color: #FECACA;
    border: 1px solid #991B1B;
}
treeview {
    background-color: #0F1726;
    color: #E2E8F0;
}
treeview:selected {
    background-color: rgba(255, 122, 26, 0.28);
    color: #FFFFFF;
}
treeview header button {
    background-color: #131D30;
    color: #94A3B8;
    border-radius: 0;
    border: none;
    border-bottom: 1px solid rgba(255, 255, 255, 0.08);
    padding: 6px 10px;
}
progressbar trough {
    background-color: #131C2E;
    border-radius: 8px;
    min-height: 8px;
}
progressbar progress {
    background: linear-gradient(90deg, #5AC8FA, #FF7A1A);
    border-radius: 8px;
    min-height: 8px;
}
textview, textview text {
    background-color: #080C15;
    color: #CBD5E1;
    font-family: monospace;
    font-size: 9.5pt;
}
label.status-label {
    color: #94A3B8;
    font-size: 9.5pt;
}
"""

FEATURED_APPS = [
    ("Visual Studio Code", "com.visualstudio.code", "Code Editor", "flathub"),
    ("Discord", "com.discordapp.Discord", "Chat & Voice", "flathub"),
    ("Spotify", "com.spotify.Client", "Music Streaming", "flathub"),
    ("VLC", "org.videolan.VLC", "Media Player", "flathub"),
    ("GIMP", "org.gimp.GIMP", "Image Editor", "flathub"),
    ("OBS Studio", "com.obsproject.Studio", "Streaming & Recording", "flathub"),
    ("Telegram Desktop", "org.telegram.desktop", "Messaging", "flathub"),
    ("LibreOffice", "org.libreoffice.LibreOffice", "Office Suite", "flathub"),
    ("Blender", "org.blender.Blender", "3D Creation", "flathub"),
    ("Steam", "com.valvesoftware.Steam", "Gaming Platform", "flathub"),
]


class FlatpakManagerWindow(Gtk.Window):
    def __init__(self, initial_file=None):
        super().__init__(title="Gentom Flatpak Manager")
        self.set_default_size(940, 640)
        self.set_position(Gtk.WindowPosition.CENTER)
        self._busy = False

        # Apply Liquid Glass dark CSS
        provider = Gtk.CssProvider()
        provider.load_from_data(CSS)
        Gtk.StyleContext.add_provider_for_screen(
            Gdk.Screen.get_default(), provider, Gtk.STYLE_PROVIDER_PRIORITY_APPLICATION
        )

        # HeaderBar
        hb = Gtk.HeaderBar()
        hb.set_show_close_button(True)
        hb.set_title("Gentom Flatpak Manager")
        hb.set_subtitle("Install, Update & Manage Flathub Apps")
        self.set_titlebar(hb)

        open_btn = Gtk.Button(label="Install File...")
        open_btn.set_tooltip_text("Install a local .flatpak or .flatpakref file")
        open_btn.connect("clicked", self.on_open_local_file)
        hb.pack_start(open_btn)

        update_all_btn = Gtk.Button(label="Update All")
        update_all_btn.get_style_context().add_class("suggested-action")
        update_all_btn.connect("clicked", self.on_update_all)
        hb.pack_end(update_all_btn)

        # Main layout
        outer = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=8)
        outer.set_border_width(12)
        self.add(outer)

        self.notebook = Gtk.Notebook()
        outer.pack_start(self.notebook, True, True, 0)

        self._build_install_tab()
        self._build_installed_tab()
        self._build_remotes_tab()

        # Progress & log footer
        self.progress = Gtk.ProgressBar()
        outer.pack_start(self.progress, False, False, 0)

        self.status_label = Gtk.Label(label="Ready")
        self.status_label.set_xalign(0.0)
        self.status_label.get_style_context().add_class("status-label")
        outer.pack_start(self.status_label, False, False, 0)

        expander = Gtk.Expander(label="Activity Log")
        log_scroll = Gtk.ScrolledWindow()
        log_scroll.set_min_content_height(110)
        self.log_view = Gtk.TextView()
        self.log_view.set_editable(False)
        self.log_view.set_wrap_mode(Gtk.WrapMode.WORD_CHAR)
        log_scroll.add(self.log_view)
        expander.add(log_scroll)
        outer.pack_start(expander, False, False, 0)

        self.refresh_installed()
        self.refresh_remotes()

        if initial_file and os.path.isfile(initial_file):
            GLib.idle_add(self.install_local_file, initial_file)

    # ---------- UI Tabs ----------
    def _build_install_tab(self):
        box = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=10)
        box.set_border_width(12)

        top = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=8)
        self.search_entry = Gtk.Entry()
        self.search_entry.set_placeholder_text("Search Flathub apps (e.g. firefox, vlc, blender, obs)...")
        self.search_entry.connect("activate", self.on_search)
        top.pack_start(self.search_entry, True, True, 0)

        search_btn = Gtk.Button(label="Search")
        search_btn.get_style_context().add_class("suggested-action")
        search_btn.connect("clicked", self.on_search)
        top.pack_start(search_btn, False, False, 0)

        featured_btn = Gtk.Button(label="Featured")
        featured_btn.connect("clicked", self.on_show_featured)
        top.pack_start(featured_btn, False, False, 0)
        box.pack_start(top, False, False, 0)

        # Model: Name, App ID, Description, Remote
        self.search_store = Gtk.ListStore(str, str, str, str)
        self.search_tree = self._make_tree(
            self.search_store, [("Name", 200), ("App ID", 270), ("Description", 300), ("Remote", 90)]
        )
        self.search_tree.connect("row-activated", lambda *_: self.on_install_selected())
        sc = Gtk.ScrolledWindow()
        sc.add(self.search_tree)
        box.pack_start(sc, True, True, 0)

        actions = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=8)
        install_btn = Gtk.Button(label="Install Selected App")
        install_btn.get_style_context().add_class("suggested-action")
        install_btn.connect("clicked", lambda *_: self.on_install_selected())
        actions.pack_end(install_btn, False, False, 0)
        box.pack_start(actions, False, False, 0)

        self.on_show_featured(None)
        self.notebook.append_page(box, Gtk.Label(label="Install Apps"))

    def _build_installed_tab(self):
        box = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=10)
        box.set_border_width(12)

        top = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=8)
        refresh_btn = Gtk.Button(label="Refresh")
        refresh_btn.connect("clicked", lambda *_: self.refresh_installed())
        top.pack_start(refresh_btn, False, False, 0)

        check_upd_btn = Gtk.Button(label="Check Updates")
        check_upd_btn.connect("clicked", lambda *_: self.on_check_updates())
        top.pack_start(check_upd_btn, False, False, 0)

        self.updates_badge = Gtk.Label(label="")
        self.updates_badge.get_style_context().add_class("status-label")
        top.pack_end(self.updates_badge, False, False, 0)
        box.pack_start(top, False, False, 0)

        # Model: Name, App ID, Version, Status
        self.inst_store = Gtk.ListStore(str, str, str, str)
        self.inst_tree = self._make_tree(
            self.inst_store, [("Name", 220), ("App ID", 300), ("Version", 140), ("Status", 160)]
        )
        sc = Gtk.ScrolledWindow()
        sc.add(self.inst_tree)
        box.pack_start(sc, True, True, 0)

        actions = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=8)
        run_btn = Gtk.Button(label="Launch")
        run_btn.connect("clicked", lambda *_: self.on_launch_selected())
        actions.pack_start(run_btn, False, False, 0)

        remove_btn = Gtk.Button(label="Uninstall")
        remove_btn.get_style_context().add_class("destructive-action")
        remove_btn.connect("clicked", lambda *_: self.on_uninstall_selected())
        actions.pack_end(remove_btn, False, False, 0)

        upd_btn = Gtk.Button(label="Update Selected")
        upd_btn.get_style_context().add_class("suggested-action")
        upd_btn.connect("clicked", lambda *_: self.on_update_selected())
        actions.pack_end(upd_btn, False, False, 0)
        box.pack_start(actions, False, False, 0)

        self.notebook.append_page(box, Gtk.Label(label="Installed & Updates"))

    def _build_remotes_tab(self):
        box = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=10)
        box.set_border_width(12)

        top = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=8)
        add_flathub = Gtk.Button(label="Ensure Flathub")
        add_flathub.get_style_context().add_class("suggested-action")
        add_flathub.connect(
            "clicked",
            lambda *_: self._run_task(
                "Adding Flathub repository...",
                ["flatpak", "remote-add", "--if-not-exists", "--user", "flathub", "https://dl.flathub.org/repo/flathub.flatpakrepo"],
                on_done=self.refresh_remotes,
            ),
        )
        top.pack_start(add_flathub, False, False, 0)

        add_beta = Gtk.Button(label="Add Flathub Beta")
        add_beta.connect(
            "clicked",
            lambda *_: self._run_task(
                "Adding Flathub Beta repository...",
                ["flatpak", "remote-add", "--if-not-exists", "--user", "flathub-beta", "https://flathub.org/beta-repo/flathub-beta.flatpakrepo"],
                on_done=self.refresh_remotes,
            ),
        )
        top.pack_start(add_beta, False, False, 0)
        box.pack_start(top, False, False, 0)

        # Model: Name, URL, Scope
        self.rem_store = Gtk.ListStore(str, str, str)
        self.rem_tree = self._make_tree(
            self.rem_store, [("Repository", 180), ("URL", 500), ("Scope", 140)]
        )
        sc = Gtk.ScrolledWindow()
        sc.add(self.rem_tree)
        box.pack_start(sc, True, True, 0)

        self.notebook.append_page(box, Gtk.Label(label="Repositories"))

    def _make_tree(self, store, columns):
        tree = Gtk.TreeView(model=store)
        tree.set_headers_visible(True)
        for idx, (title, width) in enumerate(columns):
            renderer = Gtk.CellRendererText()
            renderer.set_property("ellipsize", Pango.EllipsizeMode.END)
            col = Gtk.TreeViewColumn(title, renderer, text=idx)
            col.set_min_width(width)
            col.set_resizable(True)
            col.set_sort_column_id(idx)
            tree.append_column(col)
        return tree

    # ---------- Helpers ----------
    def _append_log(self, text):
        buf = self.log_view.get_buffer()
        buf.insert(buf.get_end_iter(), text.rstrip() + "\n")
        mark = buf.create_mark(None, buf.get_end_iter(), False)
        self.log_view.scroll_to_mark(mark, 0.0, True, 0.0, 1.0)

    def _set_status(self, msg, pulse=False):
        self.status_label.set_text(msg)
        if pulse:
            self.progress.pulse()
        else:
            self.progress.set_fraction(0.0)

    def _run_task(self, label, cmd, on_done=None):
        if self._busy:
            self._set_status("Another task is currently running...")
            return
        self._busy = True
        GLib.idle_add(self._set_status, label, True)
        GLib.idle_add(self._append_log, f"$ {' '.join(cmd)}")

        def pulse_timer():
            if self._busy:
                self.progress.pulse()
                return True
            self.progress.set_fraction(0.0)
            return False

        GLib.timeout_add(120, pulse_timer)

        def worker():
            rc = 1
            try:
                proc = subprocess.Popen(
                    cmd, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True
                )
                for line in proc.stdout:
                    GLib.idle_add(self._append_log, line)
                rc = proc.wait()
            except Exception as exc:
                GLib.idle_add(self._append_log, f"[ERROR] {exc}")
            finally:
                def finish():
                    self._busy = False
                    if rc == 0:
                        self._set_status("Done.")
                    else:
                        self._set_status(f"Completed with exit code {rc}.")
                    if on_done:
                        on_done()
                GLib.idle_add(finish)

        threading.Thread(target=worker, daemon=True).start()

    # ---------- Actions ----------
    def on_show_featured(self, _btn):
        self.search_store.clear()
        for row in FEATURED_APPS:
            self.search_store.append(list(row))
        self._set_status(f"Showing {len(FEATURED_APPS)} featured Flathub apps.")

    def on_search(self, _widget):
        query = self.search_entry.get_text().strip()
        if not query:
            self.on_show_featured(None)
            return
        self._set_status(f"Searching Flathub for '{query}'...", pulse=True)

        def worker():
            rows = []
            try:
                out = subprocess.check_output(
                    ["flatpak", "search", "--columns=name,application,description,remotes", query],
                    text=True,
                    stderr=subprocess.DEVNULL,
                )
                for line in out.splitlines()[:60]:
                    parts = line.split("\t")
                    if len(parts) >= 2:
                        name = parts[0].strip()
                        app_id = parts[1].strip()
                        desc = parts[2].strip() if len(parts) > 2 else ""
                        remote = parts[3].strip() if len(parts) > 3 else "flathub"
                        rows.append((name, app_id, desc, remote))
            except Exception:
                pass

            def apply_rows():
                self.search_store.clear()
                for r in rows:
                    self.search_store.append(list(r))
                self._set_status(f"Found {len(rows)} matching app(s).")

            GLib.idle_add(apply_rows)

        threading.Thread(target=worker, daemon=True).start()

    def on_install_selected(self):
        sel = self.search_tree.get_selection()
        model, it = sel.get_selected()
        if not it:
            self._set_status("Select an app from the list first.")
            return
        name, app_id, _desc, remote = model[it][:]
        remote = remote.split(",")[0].strip() or "flathub"
        self._run_task(
            f"Installing {name} ({app_id})...",
            ["flatpak", "install", "-y", "--user", remote, app_id],
            on_done=self.refresh_installed,
        )

    def on_open_local_file(self, _btn):
        dlg = Gtk.FileChooserDialog(
            title="Select Flatpak File",
            parent=self,
            action=Gtk.FileChooserAction.OPEN,
        )
        dlg.add_buttons(Gtk.STOCK_CANCEL, Gtk.ResponseType.CANCEL, Gtk.STOCK_OPEN, Gtk.ResponseType.OK)
        flt = Gtk.FileFilter()
        flt.set_name("Flatpak files (*.flatpak, *.flatpakref)")
        flt.add_pattern("*.flatpak")
        flt.add_pattern("*.flatpakref")
        dlg.add_filter(flt)
        resp = dlg.run()
        path = dlg.get_filename()
        dlg.destroy()
        if resp == Gtk.ResponseType.OK and path:
            self.install_local_file(path)

    def install_local_file(self, path):
        self._run_task(
            f"Installing {os.path.basename(path)}...",
            ["flatpak", "install", "-y", "--user", path],
            on_done=self.refresh_installed,
        )

    def refresh_installed(self):
        def worker():
            rows = []
            try:
                out = subprocess.check_output(
                    ["flatpak", "list", "--app", "--columns=name,application,version"],
                    text=True,
                    stderr=subprocess.DEVNULL,
                )
                for line in out.splitlines():
                    parts = line.split("\t")
                    if len(parts) >= 2:
                        rows.append((
                            parts[0].strip(),
                            parts[1].strip(),
                            parts[2].strip() if len(parts) > 2 else "",
                            "Installed",
                        ))
            except Exception:
                pass

            def apply_rows():
                self.inst_store.clear()
                for r in rows:
                    self.inst_store.append(list(r))

            GLib.idle_add(apply_rows)

        threading.Thread(target=worker, daemon=True).start()

    def on_check_updates(self):
        self._set_status("Checking for Flatpak updates...", pulse=True)

        def worker():
            updates = set()
            try:
                out = subprocess.check_output(
                    ["flatpak", "remote-ls", "--updates", "--columns=application"],
                    text=True,
                    stderr=subprocess.DEVNULL,
                )
                updates = {ln.strip() for ln in out.splitlines() if ln.strip()}
            except Exception:
                pass

            def apply_upd():
                for row in self.inst_store:
                    if row[1] in updates:
                        row[3] = "Update available"
                self.updates_badge.set_text(
                    f"{len(updates)} update(s) available" if updates else "Up to date"
                )
                self._set_status(
                    f"{len(updates)} Flatpak update(s) available." if updates else "All Flatpak apps are up to date."
                )

            GLib.idle_add(apply_upd)

        threading.Thread(target=worker, daemon=True).start()

    def on_update_all(self, _btn=None):
        self._run_task(
            "Updating all Flatpak apps and runtimes...",
            ["flatpak", "update", "-y"],
            on_done=self.refresh_installed,
        )

    def on_update_selected(self):
        sel = self.inst_tree.get_selection()
        model, it = sel.get_selected()
        if not it:
            self._set_status("Select an installed app first.")
            return
        name, app_id = model[it][0], model[it][1]
        self._run_task(
            f"Updating {name}...",
            ["flatpak", "update", "-y", app_id],
            on_done=self.refresh_installed,
        )

    def on_uninstall_selected(self):
        sel = self.inst_tree.get_selection()
        model, it = sel.get_selected()
        if not it:
            self._set_status("Select an installed app first.")
            return
        name, app_id = model[it][0], model[it][1]
        self._run_task(
            f"Uninstalling {name}...",
            ["flatpak", "uninstall", "-y", app_id],
            on_done=self.refresh_installed,
        )

    def on_launch_selected(self):
        sel = self.inst_tree.get_selection()
        model, it = sel.get_selected()
        if not it:
            return
        app_id = model[it][1]
        subprocess.Popen(["flatpak", "run", app_id], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)

    def refresh_remotes(self):
        def worker():
            rows = []
            try:
                out = subprocess.check_output(
                    ["flatpak", "remotes", "--show-details", "--columns=name,url,options"],
                    text=True,
                    stderr=subprocess.DEVNULL,
                )
                for line in out.splitlines():
                    parts = line.split("\t")
                    if parts and parts[0].strip():
                        rows.append((
                            parts[0].strip(),
                            parts[1].strip() if len(parts) > 1 else "",
                            parts[2].strip() if len(parts) > 2 else "",
                        ))
            except Exception:
                pass

            def apply_rows():
                self.rem_store.clear()
                for r in rows:
                    self.rem_store.append(list(r))

            GLib.idle_add(apply_rows)

        threading.Thread(target=worker, daemon=True).start()


def main():
    initial = sys.argv[1] if len(sys.argv) > 1 else None
    win = FlatpakManagerWindow(initial_file=initial)
    win.connect("destroy", Gtk.main_quit)
    win.show_all()
    Gtk.main()


if __name__ == "__main__":
    main()
