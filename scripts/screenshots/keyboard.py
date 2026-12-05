#!/usr/bin/env python3
"""Reads the keyboard's state from a screenshot (Pixel 6, 1080×2400), since its own buttons are not in the
accessibility tree:
  keyboard.py bar   shot.png  -> "open" or "closed": the row above the keys shows its buttons («‹») or the
                                 suggestions («›»), told by which side the chevron's tip is on
  keyboard.py space shot.png  -> the width of the label on the space bar (it changes with the layout's language)"""
import sys
from PIL import Image

def bar(path, x0=54, y0=1621, r=22):
    px = Image.open(path).convert("L").crop((x0 - r, y0 - r, x0 + r, y0 + r)).load()
    vals = sorted(px[i, j] for i in range(2 * r) for j in range(2 * r)); bg = vals[len(vals) // 2]
    cols = {}
    for i in range(2 * r):
        for j in range(2 * r):
            if abs(px[i, j] - bg) > 50: cols.setdefault(i, []).append(j)
    if not cols: return "none"
    xs = sorted(cols); span = lambda c: max(cols[c]) - min(cols[c])
    return "open" if span(xs[0]) < span(xs[-1]) else "closed"

def space(path, y0=2196):
    im = Image.open(path).convert("L"); px = im.load(); xs = range(440, 880)
    vals = sorted(px[x, y0] for x in xs); bg = vals[len(vals) // 2]
    dark = [x for x in xs for y in range(y0 - 15, y0 + 15) if abs(px[x, y] - bg) > 60]
    return max(dark) - min(dark) if dark else 0

print(bar(sys.argv[2]) if sys.argv[1] == "bar" else space(sys.argv[2]))
