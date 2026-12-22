# -*- coding: utf-8 -*-
"""FreshGuard AI launcher icon + in-app logo generator.

Generates:
  - Android adaptive icons (background gradient + foreground art, all densities)
  - Android legacy mipmaps (rounded square, all densities)
  - assets/images/freshguard_logo.png        (in-app rounded logo)
  - assets/images/freshguard_logo_mark.png   (transparent white mark for headers)

Art direction: Deep Forest diagonal gradient, white shield outline, fresh leaf
with central vein, and a monitoring arc — the FreshGuard "guarded freshness"
motif. Pure PIL, no network, deterministic output.
"""

import math
import os
import sys

from PIL import Image, ImageDraw

RES = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..",
                   "android", "app", "src", "main", "res")
ASSETS = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..",
                      "assets", "images")

DEEP = (13, 53, 41)          # #0D3529 gradient start
EMERALD = (23, 105, 76)      # #17694C gradient end
WHITE = (255, 255, 255, 255)
VEIN = (16, 62, 48, 255)     # #103E30
MINT = (231, 242, 235, 255)  # #E7F2EB

LEGACY = {"mdpi": 48, "hdpi": 72, "xhdpi": 96, "xxhdpi": 144, "xxxhdpi": 192}
ADAPTIVE = {"mdpi": 108, "hdpi": 162, "xhdpi": 216, "xxhdpi": 324,
            "xxxhdpi": 432}


def lerp(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))


def gradient(size):
    """Diagonal Deep Forest -> Emerald gradient."""
    w, h = size
    img = Image.new("RGB", size, DEEP)
    draw = ImageDraw.Draw(img)
    for y in range(h):
        for_row = y / max(1, h - 1)
        for x in range(0, w, max(1, w // 240)):
            t = (x / max(1, w - 1) * 0.45) + for_row * 0.55
            draw.rectangle([x, y, min(x + w // 240, w), y + 1],
                           fill=lerp(DEEP, EMERALD, t))
    return img


def bezier(p0, c, p1, samples):
    pts = []
    for i in range(samples + 1):
        t = i / samples
        x = (1 - t) ** 2 * p0[0] + 2 * (1 - t) * t * c[0] + t ** 2 * p1[0]
        y = (1 - t) ** 2 * p0[1] + 2 * (1 - t) * t * c[1] + t ** 2 * p1[1]
        pts.append((x, y))
    return pts


def arc_points(center, radius, start_deg, end_deg, samples):
    pts = []
    for i in range(samples + 1):
        a = math.radians(start_deg + (end_deg - start_deg) * i / samples)
        pts.append((center[0] + radius * math.cos(a),
                    center[1] + radius * math.sin(a)))
    return pts


def shield_points(s):
    """Shield outline points for a canvas of size s (art occupies ~62%)."""
    u = s / 1024.0
    left, right = 202 * u, 822 * u
    top, tip_y = 210 * u, 860 * u
    side_y = 540 * u
    corner = 38 * u
    pts = []
    # top-left rounded corner (180 -> 270 degrees, y-down clockwise)
    pts += arc_points((left + corner, top + corner), corner, 180, 270, 12)
    # left side down
    pts += [(left, side_y)]
    # left curve to bottom tip
    pts += bezier((left, side_y), (left, 770 * u), (512 * u, tip_y), 48)
    # right curve back up
    pts += bezier((512 * u, tip_y), (right, 770 * u), (right, side_y), 48)
    # right side up
    pts += [(right, top + corner)]
    # top-right rounded corner (270 -> 360)
    pts += arc_points((right - corner, top + corner), corner, 270, 360, 12)
    return pts


def leaf_points(s, scale=1.0):
    """Fresh leaf as a lens between base and tip with perpendicular bulges."""
    u = s / 1024.0
    base = (392 * u, 648 * u)
    tip = (648 * u, 360 * u)
    bulge = 96 * u * scale
    dx, dy = tip[0] - base[0], tip[1] - base[1]
    length = math.hypot(dx, dy)
    nx, ny = -dy / length, dx / length
    upper, lower = [], []
    for i in range(61):
        t = i / 60.0
        cx = base[0] + dx * t
        cy = base[1] + dy * t
        off = bulge * math.sin(math.pi * t)
        upper.append((cx + nx * off, cy + ny * off))
        lower.append((cx - nx * off, cy - ny * off))
    return upper + lower[::-1], base, tip


def draw_art(size):
    """Transparent RGBA canvas with shield + leaf + monitoring arc."""
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    u = size / 1024.0

    # monitoring arc + endpoint dot (subtle, white)
    arc_r = 336 * u
    bbox = [512 * u - arc_r, 500 * u - arc_r,
            512 * u + arc_r, 500 * u + arc_r]
    d.arc(bbox, start=-62, end=8, fill=(255, 255, 255, 168), width=int(13 * u))
    end_a = math.radians(8)
    dot_c = (512 * u + arc_r * math.cos(end_a),
             500 * u + arc_r * math.sin(end_a))
    dot_r = 17 * u
    d.ellipse([dot_c[0] - dot_r, dot_c[1] - dot_r,
               dot_c[0] + dot_r, dot_c[1] + dot_r], fill=WHITE)

    # shield outline
    pts = shield_points(size)
    d.line(pts + [pts[0]], fill=WHITE, width=max(3, int(15 * u)),
           joint="curve")

    # leaf + central vein inside the shield (clean at small sizes)
    lp, base, tip = leaf_points(size)
    d.polygon(lp, fill=WHITE)
    d.line([base, tip], fill=VEIN, width=max(3, int(12 * u)))
    return img


def rounded_mask(size, radius_ratio=0.185):
    mask = Image.new("L", (size, size), 0)
    d = ImageDraw.Draw(mask)
    r = int(size * radius_ratio)
    d.rounded_rectangle([0, 0, size - 1, size - 1], radius=r, fill=255)
    return mask


def legacy_icon(size):
    art = draw_art(2048)
    bg = gradient((2048, 2048)).convert("RGBA")
    bg.alpha_composite(art)
    icon = bg.resize((size, size), Image.LANCZOS)
    icon.putalpha(rounded_mask(size).point(lambda v: v))
    return icon


def adaptive_background(size):
    return gradient((size, size)).convert("RGBA")


def adaptive_foreground(size):
    """Art centered within the adaptive safe zone (~66%)."""
    fg = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    art = draw_art(1024)
    inner = int(size * 0.62)
    art = art.resize((inner, inner), Image.LANCZOS)
    offset = ((size - inner) // 2, (size - inner) // 2)
    fg.alpha_composite(art, offset)
    return fg


def write(img, path):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    img.save(path)
    print("wrote", os.path.relpath(path, os.path.join(os.path.dirname(
        os.path.abspath(__file__)), "..")))


def main():
    root = os.path.normpath(RES)

    # Legacy mipmaps.
    for density, px in LEGACY.items():
        write(legacy_icon(px), os.path.join(
            root, f"mipmap-{density}", "ic_launcher.png"))

    # Adaptive icons (Android 8+).
    for density, px in ADAPTIVE.items():
        write(adaptive_background(px), os.path.join(
            root, f"mipmap-{density}", "ic_launcher_background.png"))
        write(adaptive_foreground(px), os.path.join(
            root, f"mipmap-{density}", "ic_launcher_foreground.png"))

    anydpi = os.path.join(root, "mipmap-anydpi-v26", "ic_launcher.xml")
    os.makedirs(os.path.dirname(anydpi), exist_ok=True)
    with open(anydpi, "w", encoding="utf-8") as fh:
        fh.write(
            '<?xml version="1.0" encoding="utf-8"?>\n'
            '<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">\n'
            '    <background android:drawable="@mipmap/ic_launcher_background"/>\n'
            '    <foreground android:drawable="@mipmap/ic_launcher_foreground"/>\n'
            "</adaptive-icon>\n")
    print("wrote", os.path.relpath(anydpi, os.path.join(os.path.dirname(
        os.path.abspath(__file__)), "..")))

    # In-app logo (rounded, brand gradient) + transparent white mark.
    write(legacy_icon(512), os.path.join(ASSETS, "freshguard_logo.png"))

    mark = draw_art(1024)
    mark = mark.resize((512, 512), Image.LANCZOS)
    write(mark, os.path.join(ASSETS, "freshguard_logo_mark.png"))

    # Preview sheet for quick human review.
    preview = Image.new("RGBA", (760, 300), (245, 247, 244, 255))
    preview.alpha_composite(legacy_icon(240), (20, 30))
    preview.alpha_composite(legacy_icon(120), (300, 90))
    preview.alpha_composite(mark.resize((120, 120)), (460, 90))
    preview.alpha_composite(adaptive_foreground(120), (620, 90))
    write(preview, os.path.join(ASSETS, "freshguard_logo_preview.png"))
    print("done")


if __name__ == "__main__":
    sys.exit(main())
