#!/usr/bin/env bash
set -euo pipefail

cmake -B build -G Ninja -DCMAKE_BUILD_TYPE=Release
cmake --build build -j"$(nproc)"
cmake --install build

mkdir -p /usr/share/kwin/scripts/honeycomb-bridge /usr/share/aurorae/themes/Honeycomb-Glass
cp -r kwin-bridge/* /usr/share/kwin/scripts/honeycomb-bridge/

python3 - << 'PYEOF'
import os
aur_dir = "/usr/share/aurorae/themes/Honeycomb-Glass"
with open(os.path.join(aur_dir, "metadata.desktop"), "w") as f:
    f.write("[Desktop Entry]\nName=Honeycomb-Glass\nComment=Liquid Glass Frame\nX-KDE-PluginInfo-Name=Honeycomb-Glass\nX-KDE-PluginInfo-Version=3.0\n")
with open(os.path.join(aur_dir, "Honeycomb-Glassrc"), "w") as f:
    f.write("[General]\nTitleHeight=28\nTitleEdgeTop=4\nTitleEdgeBottom=2\nTitleEdgeLeft=10\nTitleEdgeRight=10\nTitleBorderLeft=0\nTitleBorderRight=0\nButtonWidth=26\nButtonHeight=26\nButtonSpacing=2\nButtonMarginTop=3\nBorderLeft=0\nBorderRight=0\nBorderBottom=0\nShadowLeft=18\nShadowRight=18\nShadowTop=12\nShadowBottom=26\nAnimation=150\nActiveTextColor=245,248,255\nInactiveTextColor=176,188,210\nTextShadowColor=0,0,0\nUseTextShadow=false\n")
with open(os.path.join(aur_dir, "decoration.svg"), "w") as f:
    f.write('''<?xml version="1.0" encoding="UTF-8"?>
<svg xmlns="http://www.w3.org/2000/svg" width="120" height="120" viewBox="0 0 120 120">
  <g id="decoration-topleft"><path d="M 10,18 Q 10,10 18,10 L 30,10 L 30,38 L 10,38 Z" fill="#0E1420" fill-opacity="0.96"/></g>
  <g id="decoration-top"><rect x="30" y="10" width="32" height="28" fill="#0E1420" fill-opacity="0.96"/></g>
  <g id="decoration-topright"><path d="M 62,10 L 74,10 Q 82,10 82,18 L 82,38 L 62,38 Z" fill="#0E1420" fill-opacity="0.96"/></g>
  <rect id="decoration-left" x="10" y="38" width="20" height="32" fill="#0E1420" fill-opacity="0.96"/>
  <rect id="decoration-center" x="30" y="38" width="32" height="32" fill="#0E1420" fill-opacity="0.96"/>
  <rect id="decoration-right" x="62" y="38" width="20" height="32" fill="#0E1420" fill-opacity="0.96"/>
  <rect id="decoration-bottomleft" x="10" y="70" width="20" height="20" fill="#0E1420" fill-opacity="0.96"/>
  <rect id="decoration-bottom" x="30" y="70" width="32" height="20" fill="#0E1420" fill-opacity="0.96"/>
  <rect id="decoration-bottomright" x="62" y="70" width="20" height="20" fill="#0E1420" fill-opacity="0.96"/>
</svg>''')

def make_btn_svg(kind):
    fg = "#F2F5FA"
    fg_inact = "#8B95A5"
    hover_bg = "rgba(232,17,35,0.88)" if kind == "close" else "rgba(255,255,255,0.16)"
    press_bg = "rgba(200,15,30,0.95)" if kind == "close" else "rgba(255,255,255,0.24)"
    def glyph(stroke):
        if kind == "close":
            return f'<path d="M9,9 L17,17 M17,9 L9,17" stroke="{stroke}" stroke-width="1.6" stroke-linecap="round"/>'
        elif kind == "minimize":
            return f'<path d="M8.5,14 L17.5,14" stroke="{stroke}" stroke-width="1.6" stroke-linecap="round"/>'
        elif kind == "maximize":
            return f'<rect x="8.5" y="8.5" width="9" height="9" rx="1.2" fill="none" stroke="{stroke}" stroke-width="1.5"/>'
        return f'<rect x="8" y="10" width="7.5" height="7.5" rx="1" fill="none" stroke="{stroke}" stroke-width="1.4"/><path d="M10.5,10 L10.5,8.5 L18,8.5 L18,16 L15.5,16" fill="none" stroke="{stroke}" stroke-width="1.4"/>'
    states = [
        ("active-center", 0, "none", fg),
        ("hover-center", 26, hover_bg, "#FFFFFF" if kind == "close" else fg),
        ("pressed-center", 52, press_bg, "#FFFFFF" if kind == "close" else fg),
        ("inactive-center", 78, "none", fg_inact),
        ("hover-inactive-center", 104, hover_bg, "#FFFFFF" if kind == "close" else fg),
        ("pressed-inactive-center", 130, press_bg, "#FFFFFF" if kind == "close" else fg),
        ("deactivated-center", 156, "none", fg_inact),
    ]
    groups = []
    for sid, x, bg, st in states:
        bg_rect = f'<rect x="2" y="2" width="22" height="22" rx="6" fill="{bg}"/>' if bg != "none" else '<rect x="0" y="0" width="26" height="26" fill="none"/>'
        groups.append(f'<g id="{sid}" transform="translate({x},0)">{bg_rect}{glyph(st)}</g>')
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="182" height="26" viewBox="0 0 182 26">{"".join(groups)}</svg>\n'

for btn in ["close", "minimize", "maximize", "restore"]:
    with open(os.path.join(aur_dir, f"{btn}.svg"), "w") as f:
        f.write(make_btn_svg(btn))
PYEOF

install -m 755 session/honeycomb-session-init /usr/local/bin/honeycomb-session-init
install -m 755 session/start-honeycomb-wayland /usr/local/bin/start-honeycomb-wayland
install -m 755 session/start-honeycomb-x11 /usr/local/bin/start-honeycomb-x11
mkdir -p /usr/share/wayland-sessions /usr/share/xsessions
install -m 644 session/honeycomb-wayland.desktop /usr/share/wayland-sessions/honeycomb-wayland.desktop
install -m 644 session/honeycomb-x11.desktop /usr/share/xsessions/honeycomb-x11.desktop
