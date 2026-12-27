#!/usr/bin/env python3
"""Draws the colored lines from hotbar slots to offhand slots onto the raw
screenshots of tests/screenshots.sh, crops them and saves them as WebP.

Usage: draw_lines.py <raw dir> <output dir>

All positions are pixels in the 2560x1440 screenshots (Mineclonia, hud_scaling
and gui_scaling 2). Teal is the first offhand slot, orange the second one.
"""
import subprocess
import sys
from pathlib import Path

RAW, OUT = Path(sys.argv[1]), Path(sys.argv[2])
TEAL, ORANGE, DARK = "#14b8a6", "#f97316", "#10181c"


def line(d, color):
    style = 'fill="none" stroke-linecap="round" stroke-linejoin="round"'
    return (f'<path d="{d}" {style} stroke="{DARK}" stroke-opacity="0.85" stroke-width="15"/>'
            f'<path d="{d}" {style} stroke="{color}" stroke-width="9"/>')


def arrowhead(x, y, color, up):
    """Arrowhead with its tip at (x, y)."""
    base = y + 24 if up else y - 24
    return (f'<path d="M{x},{y} L{x - 15},{base} L{x + 15},{base} Z" fill="{color}" stroke="{DARK}" '
            f'stroke-width="4" stroke-linejoin="round"/>')


def dot(x, y, color):
    return f'<circle cx="{x}" cy="{y}" r="10" fill="{color}" stroke="{DARK}" stroke-width="4"/>'


def frame(x0, y0, x1, y1, color):
    rect = f'x="{x0}" y="{y0}" width="{x1 - x0}" height="{y1 - y0}" rx="5" fill="none"'
    return (f'<rect {rect} stroke="{DARK}" stroke-opacity="0.85" stroke-width="13"/>'
            f'<rect {rect} stroke="{color}" stroke-width="8"/>')


LOSSY = ["-quality", "90", "-define", "webp:method=6", "-define", "webp:use-sharp-yuv=true"]
# smaller than lossy for images with large flat areas
LOSSLESS = ["-quality", "100", "-define", "webp:lossless=true", "-define", "webp:method=6"]


def render(raw, name, shapes, crop, compression):
    svg, overlay = OUT / f"{name}.svg", OUT / f"{name}-overlay.png"
    svg.write_text('<svg xmlns="http://www.w3.org/2000/svg" width="2560" height="1440">' + "".join(shapes) + "</svg>")
    subprocess.run(["rsvg-convert", svg, "-o", overlay], check=True)
    subprocess.run(["convert", RAW / raw, overlay, "-composite", "-crop", crop, "+repage", "-strip",
                    *compression, OUT / f"{name}.webp"], check=True)
    svg.unlink()
    overlay.unlink()


# Inventory: hotbar slots 1 to 4, the first offhand slot below the second one
centers, top = [690, 837, 985, 1132], 1196
colors = [TEAL, ORANGE, TEAL, ORANGE]
shapes = [frame(x - 64, top, x + 64, 1324, c) for x, c in zip(centers, colors)]
shapes += [frame(1217, 557, 1345, 685, TEAL), frame(1217, 336, 1345, 464, ORANGE)]
for x in centers[0::2]:
    shapes.append(line(f"M{x},{top} C{x},900 1279,1010 1279,712", TEAL))
for x in centers[1::2]:
    # past the first offhand slot on its right and from above into the second one
    shapes.append(line(f"M{x},{top} C{x},930 1361,1040 1361,740 L1361,330 C1361,262 1281,255 1281,306", ORANGE))
shapes += [arrowhead(1279, 688, TEAL, True), arrowhead(1281, 332, ORANGE, False)]
shapes += [dot(x, top, c) for x, c in zip(centers, colors)]
render("inventory.png", "inventory-mineclonia", shapes, "1388x1290+588+74", LOSSLESS)

# Hotbar: an arc from the selected slot to the offhand slot on the left
offhand, top = 640, 1319
for raw, name, x, color, height in (("slot1.png", "slot1-mineclonia", 831, TEAL, 125),
                                    ("slot2.png", "slot2-mineclonia", 943, ORANGE, 170)):
    shapes = [
        frame(584, 1321, 696, 1433, color),
        line(f"M{x},{top - 4} C{x},{top - height} {offhand},{top - height} {offhand},{top - 26}", color),
        arrowhead(offhand, top - 2, color, False),
        dot(x, top - 4, color),
    ]
    render(raw, name, shapes, "1420x840+570+600", LOSSY)
