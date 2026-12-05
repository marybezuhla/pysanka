#!/usr/bin/env python3
"""Reads the keyboard's state from a raw screenshot (`adb exec-out screencap`, no -p: a small header with the
width and height, then RGBA pixels), since the keyboard's own buttons are not in the accessibility tree.
Plain Python, nothing to install:
  keyboard.py bar   shot.raw  -> "open" or "closed": the row above the keys shows its buttons («‹») or the
                                 suggestions («›»), told by which side the chevron's tip is on
  keyboard.py space shot.raw  -> the width of the label on the space bar (it changes with the layout's language)
Places are for a Pixel 6 (1080×2400)."""
import struct, sys

data = open(sys.argv[2], "rb").read()
W, H = struct.unpack_from("<II", data, 0)
HEAD = len(data) - W * H * 4

def lum(x, y):
    i = HEAD + (y * W + x) * 4
    r, g, b = data[i], data[i + 1], data[i + 2]
    return (r * 299 + g * 587 + b * 114) // 1000

def bar(x0=54, y0=1621, r=22):
    pts = {(i, j): lum(x0 - r + i, y0 - r + j) for i in range(2 * r) for j in range(2 * r)}
    vals = sorted(pts.values()); bg = vals[len(vals) // 2]
    cols = {}
    for (i, j), v in pts.items():
        if abs(v - bg) > 50: cols.setdefault(i, []).append(j)
    if not cols: return "none"
    xs = sorted(cols); span = lambda c: max(cols[c]) - min(cols[c])
    return "open" if span(xs[0]) < span(xs[-1]) else "closed"

def space(y0=2196):
    xs = range(440, 880)
    vals = sorted(lum(x, y0) for x in xs); bg = vals[len(vals) // 2]
    dark = [x for x in xs for y in range(y0 - 15, y0 + 15) if abs(lum(x, y) - bg) > 60]
    return max(dark) - min(dark) if dark else 0

print(bar() if sys.argv[1] == "bar" else space())
