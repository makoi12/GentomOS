#!/usr/bin/env python3
"""GentomOS v0.18 Dynamic Wallpaper-Adaptive Color Harmony Sync.
Updates Kitty, GTK3/GTK4, and KDE config accents whenever the wallpaper changes.
"""
import os
import re
import sys


def clamp(v, lo, hi):
    return max(lo, min(hi, int(v)))


def hex_to_rgb(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i+2], 16) for i in (0, 2, 4))


def update_file_regex(path, pattern, replacement):
    if not os.path.isfile(path):
        return
    try:
        with open(path, "r", encoding="utf-8") as f:
            txt = f.read()
        new_txt = re.sub(pattern, replacement, txt, flags=re.MULTILINE)
        if new_txt != txt:
            with open(path, "w", encoding="utf-8") as f:
                f.write(new_txt)
    except Exception:
        pass


def main():
    if len(sys.argv) < 2:
        return
    accent = sys.argv[1].strip()
    if not re.match(r"^#[0-9A-Fa-f]{6}$", accent):
        return
    r, g, b = hex_to_rgb(accent)
    # Subtle harmonious dark glass tint derived from the wallpaper accent
    tr = clamp(8 + r * 0.08, 6, 40)
    tg = clamp(12 + g * 0.08, 8, 44)
    tb = clamp(20 + b * 0.10, 12, 56)

    home = os.environ.get("HOME", os.path.expanduser("~"))
    bases = [
        os.path.join(home, ".config"),
        os.path.join(home, ".config", "honeycomb-de"),
    ]
    for base in bases:
        # 1. Kitty cursor & border accent
        kitty_conf = os.path.join(base, "kitty", "kitty.conf")
        update_file_regex(kitty_conf, r"^cursor\s+#[0-9A-Fa-f]{6}", f"cursor {accent}")
        update_file_regex(kitty_conf, r"^background\s+#[0-9A-Fa-f]{6}", f"background #{tr:02X}{tg:02X}{tb:02X}")

        # 2. GTK3 & GTK4 translucent glass tint + progressbar accent
        for gdir in ("gtk-3.0", "gtk-4.0"):
            gcss = os.path.join(base, gdir, "gtk.css")
            update_file_regex(
                gcss,
                r"background-color:\s*rgba\(\d+,\s*\d+,\s*\d+,\s*0\.64\);",
                f"background-color: rgba({tr}, {tg}, {tb}, 0.64);",
            )
            update_file_regex(
                gcss,
                r"background-color:\s*#[0-9A-Fa-f]{6};\s*\n(\s*border-radius:\s*6px;)",
                f"background-color: {accent};\n\\1",
            )

        # 3. KDE active window titlebar tint
        kdeg = os.path.join(base, "kdeglobals")
        update_file_regex(
            kdeg,
            r"^activeBackground=\d+,\d+,\d+",
            f"activeBackground={tr},{tg},{tb}",
        )


if __name__ == "__main__":
    main()
