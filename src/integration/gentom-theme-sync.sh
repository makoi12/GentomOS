#!/usr/bin/env bash
set -euo pipefail

MODE="${1:-dark}"
[[ "${MODE}" == "light" ]] || MODE="dark"

GTK3_DIR="${HOME}/.config/gtk-3.0"
GTK4_DIR="${HOME}/.config/gtk-4.0"
KV_DIR="${HOME}/.config/Kvantum"
mkdir -p "${GTK3_DIR}" "${GTK4_DIR}" "${KV_DIR}"

if [[ "${MODE}" == "dark" ]]; then
  PREFER_DARK=1
  GTK_THEME="WhiteSur-Dark"
  COLOR_SCHEME="prefer-dark"
  KDE_SCHEME="MacSonomaDark"
  KV_THEME="MacSonomaDark"
  BG="#0E1420"
  BG_ALT="#131B2B"
  BG_BTN="#1A2438"
  BG_BTN_HOVER="#24334F"
  FG="#F2F6FF"
  BORDER="rgba(255, 255, 255, 0.12)"
  SEL_BG="#2563EB"
  SEL_FG="#FFFFFF"
  WIN_RGB="14,20,32"
  TXT_RGB="242,246,255"
else
  PREFER_DARK=0
  GTK_THEME="WhiteSur-Light"
  COLOR_SCHEME="prefer-light"
  KDE_SCHEME="BreezeLight"
  KV_THEME="KvGnome"
  BG="#F4F7FC"
  BG_ALT="#FFFFFF"
  BG_BTN="#E6ECF5"
  BG_BTN_HOVER="#D7E2F2"
  FG="#111622"
  BORDER="rgba(17, 22, 34, 0.14)"
  SEL_BG="#2563EB"
  SEL_FG="#FFFFFF"
  WIN_RGB="244,247,252"
  TXT_RGB="17,22,34"
fi

for dir in "${GTK3_DIR}" "${GTK4_DIR}"; do
  cat > "${dir}/settings.ini" << EOS
[Settings]
gtk-theme-name=${GTK_THEME}
gtk-icon-theme-name=Fluent-dark
gtk-cursor-theme-name=ModestDark
gtk-application-prefer-dark-theme=${PREFER_DARK}
EOS

  cat > "${dir}/gtk.css" << EOCSS
window, window.background, dialog, .background,
scrolledwindow, viewport, box, frame, stack, paned,
placessidebar, placessidebar list, placessidebar row,
treeview, treeview.view, iconview, list, listbox, row,
toolbar, actionbar, statusbar, notebook, notebook > stack {
  background-color: ${BG};
  color: ${FG};
}
treeview.view:selected, iconview:selected, list row:selected,
listbox row:selected, placessidebar row:selected {
  background-color: ${SEL_BG};
  color: ${SEL_FG};
}
entry, textview, textview text {
  background-color: ${BG_ALT};
  color: ${FG};
  border: 1px solid ${BORDER};
  border-radius: 8px;
}
button, combobox button, toolbutton button {
  background-image: none;
  background-color: ${BG_BTN};
  color: ${FG};
  border: 1px solid ${BORDER};
  border-radius: 8px;
}
button:hover, combobox button:hover {
  background-color: ${BG_BTN_HOVER};
  color: ${FG};
}
label, checkbutton, radiobutton, menuitem, menu label {
  color: ${FG};
}
menu, popover, popover.background {
  background-color: ${BG_ALT};
  color: ${FG};
  border: 1px solid ${BORDER};
}
headerbar {
  background-image: none;
  background-color: ${BG};
  color: ${FG};
  border-bottom: 1px solid ${BORDER};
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
  color: ${FG};
}
headerbar button.titlebutton.close:hover {
  background-color: rgba(232, 17, 35, 0.88);
  color: #FFFFFF;
}
headerbar button.titlebutton.maximize:hover,
headerbar button.titlebutton.minimize:hover {
  background-color: ${BG_BTN_HOVER};
}
progressbar trough {
  background-color: ${BORDER};
  border-radius: 6px;
}
progressbar progress {
  background-color: #5AC8FA;
  border-radius: 6px;
}
EOCSS
done

# Sync Kvantum & gsettings (forces Firefox, Electron, and GTK portal apps)
cat > "${KV_DIR}/kvantum.kvconfig" << EOKV
[General]
theme=${KV_THEME}
EOKV

if command -v gsettings >/dev/null 2>&1; then
  gsettings set org.gnome.desktop.interface color-scheme "${COLOR_SCHEME}" 2>/dev/null || true
  gsettings set org.gnome.desktop.interface gtk-theme "${GTK_THEME}" 2>/dev/null || true
fi

# Update KDE color scheme cleanly
if command -v kwriteconfig6 >/dev/null 2>&1; then
  kwriteconfig6 --file kdeglobals --group General --key ColorScheme "${KDE_SCHEME}" 2>/dev/null || true
  kwriteconfig6 --file kdeglobals --group Colors:Window --key BackgroundNormal "${WIN_RGB}" 2>/dev/null || true
  kwriteconfig6 --file kdeglobals --group Colors:Window --key ForegroundNormal "${TXT_RGB}" 2>/dev/null || true
  kwriteconfig6 --file kdeglobals --group Colors:View --key BackgroundNormal "${WIN_RGB}" 2>/dev/null || true
  kwriteconfig6 --file kdeglobals --group Colors:View --key ForegroundNormal "${TXT_RGB}" 2>/dev/null || true
  kwriteconfig6 --file kdeglobals --group Colors:Button --key BackgroundNormal "${WIN_RGB}" 2>/dev/null || true
  kwriteconfig6 --file kdeglobals --group Colors:Button --key ForegroundNormal "${TXT_RGB}" 2>/dev/null || true
elif command -v kwriteconfig5 >/dev/null 2>&1; then
  kwriteconfig5 --file kdeglobals --group General --key ColorScheme "${KDE_SCHEME}" 2>/dev/null || true
fi
