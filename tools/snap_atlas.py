"""Карта қайта салынғанда, суда қалған орындар мен жаратылыстарды жағаға тартады.
    python3 tools/snap_atlas.py"""
import json, pathlib, re
import cv2, numpy as np
A = pathlib.Path(__file__).parent.parent / "atlas"; p = A / "world.js"; s = p.read_text(); B = json.loads((A / "shapes.js").read_text().split("SHAPES = ")[1].rstrip().rstrip(";"))["borders"]; H, W = 1600, 3300; yy, xx = np.mgrid[0:H, 0:W]; D = {}
MAGIC = ("tylsym", "ajdar", "griffin", "pyraq", "wyvern", "qus")
def dist(keys):
    if keys not in D:
        m = np.zeros((H + 2, W + 2), "u1"); [cv2.fillPoly(m, [np.array(b["p"]).round().astype(int) + 1], 255) for b in B if b["r"] in keys]
        if len(keys) > 1: m = cv2.morphologyEx(m, cv2.MORPH_CLOSE, np.ones((9, 9), "u1"))
        D[keys] = cv2.distanceTransform(m, cv2.DIST_L2, 5)[1:-1, 1:-1]
    return D[keys]
def snap(keys, x, y, gap, name):
    d = dist(keys)
    if d[y, x] >= gap: return x, y
    i = np.unravel_index((np.hypot(xx - x, yy - y) + (d < gap) * 1e6).argmin(), d.shape); print(name, (x, y), "->", (int(i[1]), int(i[0]))); return int(i[1]), int(i[0])
def place(m): x, y = (int(m[3]), int(m[4])) if m[2] == "dauyl" else snap((m[6],), int(m[3]), int(m[4]), 11, m[2]); return f"{m[1]}at: [{x}, {y}]{m[5]}{m[6]}"
s = re.sub(r'(\{ id: "(\w+)", t: "\w+", )at: \[(\d+), (\d+)\](, n: "[^"]*", r: ")(\w+)', place, s); out = []
for l in s.split("\n"):
    if l.startswith("const DRAGONS"): l = re.sub(r"\[(\d+),(\d+)\]", lambda m: "[%d,%d]" % snap(MAGIC, int(m[1]), int(m[2]), 14, "айдаһар"), l)
    elif " at: [[" in l and "Теңіз жаратылысы" not in l: h, t = l.split(" at: [[", 1); n = re.search(r'n: "([^"]*)', h)[1]; l = h + " at: [" + re.sub(r"\[(\d+), (\d+)\]", lambda m: "[%d, %d]" % snap(MAGIC, int(m[1]), int(m[2]), 14, n), "[" + t)
    out.append(l)
p.write_text("\n".join(out))
