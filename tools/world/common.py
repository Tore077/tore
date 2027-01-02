"""Әлем генераторының ортақ бөлігі. 1 карта бірлігі = 10 м, биіктік торы 5 м."""
import json, math, os, pathlib, re, subprocess, sys, time
import numpy as np, cv2
ROOT = pathlib.Path(__file__).resolve().parents[2]; sys.path.insert(0, str(ROOT / "tools"))
import make_atlas as A
CACHE = ROOT / "build" / "world"; CACHE.mkdir(parents=True, exist_ok=True); DATA = ROOT / "world" / "data"; DATA.mkdir(parents=True, exist_ok=True)
MU = 10.; K = 2; W, H = 3300, 1600; PX = MU / K                # м: карта бірлігі, пиксель
RID = A.RID; R = {k: i for i, k in enumerate(RID)}; ss, mix = A.ss, A.mix; T0 = time.time()
MAGIC = ("tylsym", "griffin", "pyraq", "wyvern", "ajdar", "qus")
def say(*a): print(f"[{time.time() - T0:5.1f}]", *a, flush=True)
def load(n): return np.load(CACHE / f"{n}.npy")
def save(n, a): np.save(CACHE / f"{n}.npy", a)
def world():
    """atlas/world.js мәліметін Python сөздігіне айналдырады."""
    js = "const f=require('fs').readFileSync(process.argv[1],'utf8')+require('fs').readFileSync(process.argv[2],'utf8');new Function(f+';process.stdout.write(JSON.stringify({TIMES,FRIENDS,LANDS,REGIONS,PLACES,DRAGONS,CREATURES,PATHS,SHAPES}))')()"
    return json.loads(subprocess.run(["node", "-e", js, str(ROOT / "atlas/world.js"), str(ROOT / "atlas/shapes.js")], capture_output=True, text=True, check=True).stdout)
def up(a, k=K, i=cv2.INTER_CUBIC): return cv2.resize(a.astype("f4"), (W * k, H * k), interpolation=i)
def blur(a, s): return cv2.GaussianBlur(a.astype("f4"), (0, 0), s)
def noise(x, y, wave, o, seed, ridge=False): return A.fbm(x, y, 1 / wave, o, seed, ridge)          # wave карта бірлігімен
def shade(h, px=PX, k=1.):
    gx = cv2.Sobel(h.astype("f4"), cv2.CV_32F, 1, 0, scale=.125) / px * k; gy = cv2.Sobel(h.astype("f4"), cv2.CV_32F, 0, 1, scale=.125) / px * k; n = 1 / np.sqrt(gx * gx + gy * gy + 1); return np.clip((gx * .55 + gy * .45 + .70) * n, 0, 1.4)
