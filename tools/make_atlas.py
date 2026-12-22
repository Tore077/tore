"""Әлем картасының суретін салады: atlas/map.webp және atlas/shapes.js (шекара, өзен, жол).
    python3 tools/make_atlas.py
Координат: 1600 x 1200 бірлік, сол жоғарғы бұрыштан."""
import json, math, multiprocessing, os, pathlib
import numpy as np, cv2
OUT = pathlib.Path(__file__).parent.parent / "atlas"; W, H, K = 1600, 1200, 2.5; PW, PH = int(W * K), int(H * K); rng = np.random.default_rng(5)
def perlin(x, y, seed):
    r = np.random.default_rng(seed); p = r.permutation(256); p = np.concatenate([p, p]); g = r.uniform(0, 2 * np.pi, 256); gx, gy = np.cos(g).astype("f4"), np.sin(g).astype("f4"); xi, yi = np.floor(x).astype(int), np.floor(y).astype(int); xf, yf = (x - xi).astype("f4"), (y - yi).astype("f4"); xi &= 255; yi &= 255; f = lambda t: t * t * t * (t * (t * 6 - 15) + 10); u, v = f(xf), f(yf)
    def d(ix, iy, dx, dy): a = p[p[ix & 255] + (iy & 255)]; return gx[a] * dx + gy[a] * dy
    a = d(xi, yi, xf, yf); b = d(xi + 1, yi, xf - 1, yf); c = d(xi, yi + 1, xf, yf - 1); e = d(xi + 1, yi + 1, xf - 1, yf - 1); return ((a + u * (b - a)) * (1 - v) + (c + u * (e - c)) * v) * 1.5
def _band(a): f, o, s, rg, i = a; y, x = np.mgrid[i:min(i + 250, PH), 0:PW] / K; return fbm(x, y, f, o, s, rg)
def fbm(x, y, f, o, s, rg=False):
    t = 0; a = 1; n = 0
    for i in range(o): v = perlin(x * f + 31.7 * i, y * f - 17.3 * i, s + i); t = t + ((1 - 2 * np.abs(v)) if rg else v) * a; n += a; a *= .5; f *= 2.03
    return (t / n).astype("f4")
POOL = None
def field(f, o, s, rg=False): return np.concatenate(POOL.map(_band, [(f, o, s, rg, i) for i in range(0, PH, 250)]))
def ss(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
mix = lambda a, b, t: a + (b - a) * t
rgb = lambda h: np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], "f4")
# ---------------------------------------------------------------- құрлық
LAND = [(800, 170, 250), (560, 200, 150), (1060, 190, 170), (860, 380, 230), (1130, 350, 215), (560, 350, 185), (350, 510, 185), (420, 640, 170), (760, 590, 260), (1120, 590, 240), (390, 800, 150), (520, 830, 130), (700, 830, 170), (1010, 840, 205), (1290, 700, 130), (1370, 800, 145), (1290, 880, 110), (900, 960, 100), (300, 380, 90)]
BAYS = [(165, 655, 88), (820, 1000, 92), (1405, 520, 74), (1165, 1015, 74), (985, 40, 78), (455, 55, 95), (1215, 95, 70), (1000, 684, 46), (640, 1000, 50), (250, 385, 44), (1330, 300, 50), (560, 20, 40)]
ISLES = [(560, 1050, 50), (655, 1090, 38), (735, 1055, 44), (480, 1105, 30), (820, 1125, 34), (610, 1155, 24), (395, 1040, 27), (150, 700, 36), (1500, 560, 30), (1455, 330, 26), (190, 300, 24)]
SEEDS = [("muztan", 800, 120), ("muztan", 560, 170), ("muztan", 1060, 150), ("terentau", 540, 345), ("terentau", 420, 300), ("alyp", 1130, 340), ("alyp", 1240, 400), ("sybyr", 310, 490), ("sybyr", 420, 590), ("taj", 760, 590), ("taj", 620, 560), ("taj", 880, 640), ("dala", 1100, 580), ("dala", 1230, 590), ("shamshyraq", 370, 780), ("shamshyraq", 500, 800), ("tuman", 690, 830), ("shol", 1010, 850), ("shol", 900, 930), ("kuldi", 1350, 790), ("kuldi", 1290, 720), ("kuldi", 1290, 880), ("taj", 790, 450), ("muztan", 900, 220)]
RID = ["muztan", "terentau", "alyp", "sybyr", "taj", "dala", "shamshyraq", "tuman", "shol", "kuldi", "tylsym", "aral"]
RANGES = [([(430, 260), (500, 330), (560, 400), (600, 470)], 40, 1.0), ([(620, 250), (560, 330)], 34, .9), ([(795, 345), (840, 318), (895, 322), (930, 362), (926, 410), (884, 440), (828, 436), (794, 402), (795, 345)], 21, 1.15), ([(640, 210), (760, 235), (900, 245), (1020, 240)], 30, .75), ([(1050, 420), (1140, 440), (1250, 460)], 30, .55), ([(880, 740), (960, 730), (1060, 745), (1140, 720)], 26, .8), ([(1260, 640), (1290, 740), (1350, 800), (1330, 890)], 30, .95), ([(300, 660), (430, 700), (540, 720)], 22, .55), ([(1080, 280), (1170, 320), (1230, 350)], 42, .5)]
VOLC = [(1352, 782, 30), (1296, 706, 20), (1318, 872, 18)]
def curve(pts, n=60, wob=3., seed=0):
    p = np.array(pts, float); t = np.linspace(0, len(p) - 1, n); i = np.clip(t.astype(int), 0, len(p) - 2); u = (t - i)[:, None]; g = lambda k: p[np.clip(k, 0, len(p) - 1)]; a, b, c, d = g(i - 1), g(i), g(i + 1), g(i + 2); q = .5 * (2 * b + (c - a) * u + (2 * a - 5 * b + 4 * c - d) * u ** 2 + (3 * b - a - 3 * c + d) * u ** 3)
    e = np.sin(np.linspace(0, np.pi, n)) ** .5 * wob; q[:, 0] += e * perlin(q[:, 0] * .05, q[:, 1] * .05, 300 + seed) * 2; q[:, 1] += e * perlin(q[:, 0] * .05 + 9, q[:, 1] * .05, 301 + seed) * 2; return q
RIVERS = {"Ұзынсу": [(905, 300), (985, 330), (990, 430), (930, 520), (870, 600), (780, 660), (700, 740), (660, 830), (640, 930)], "Қарасу": [(560, 420), (640, 480), (700, 560), (760, 650)], "Жапырақты": [(470, 380), (420, 460), (350, 540), (270, 590), (190, 600)], "Желсу": [(1160, 440), (1130, 520), (1180, 610), (1240, 670), (1330, 640), (1430, 640)], "Мұзарық": [(760, 235), (720, 160), (740, 70), (735, 20)], "Шағала": [(430, 700), (400, 760), (330, 800), (240, 830)]}
ROADS = [["aqjar", "tasqaqpa", "ordatas"], ["ordatas", "eskikopir", "qaqpatau"], ["ordatas", "jelqala"], ["ordatas", "tuzaqala"], ["tuzaqala", "aqjar"], ["jelqala", "oshaq"], ["ordatas", "sarqyt"], ["sarqyt", "shynyqala"], ["jelqala", "iyq"], ["qaqpatau", "qyraukent"], ["aqjar", "shamqorgan"], ["tasqaqpa", "atagash"], ["sarqyt", "tuiyqport"], ["eskikopir", "ushyrau"]]
def main():
    global POOL
    POOL = multiprocessing.get_context("fork").Pool(os.cpu_count()); y, x = np.mgrid[0:PH, 0:PW].astype("f4") / K
    n1, n2, n3 = field(.006, 6, 11), field(.03, 5, 21), field(.004, 3, 31); wx, wy = x + n1 * 70 + n2 * 16, y + field(.006, 6, 41) * 70 + n2 * 14
    L = np.full((PH, PW), -9., "f4")
    for a, b, r in LAND: L = np.maximum(L, 1 - np.hypot(wx - a, wy - b) / r)
    for a, b, r in BAYS: L = np.minimum(L, (np.hypot(x + n1 * 60 + n2 * 26 - a, y + n2 * 34 - b) / r - 1) * .9)
    L = L - ss(60, 8, y) * .8
    fj = np.exp(-(np.hypot(x - 330, y - 800) / 190) ** 2) + np.exp(-(np.hypot(x - 620, y - 60) / 260) ** 2) * .6; L = L - fj * np.clip(field(.022, 4, 51, True) - .38, 0, 1) * 1.7
    main_ = L > .02; big = cv2.connectedComponentsWithStats(main_.astype("u1"), connectivity=4); keep = np.zeros(big[0], bool); keep[1:] = big[2][1:, 4] > 9000; main_ = keep[big[1]]; I = np.full((PH, PW), -9., "f4")
    for a, b, r in ISLES: I = np.maximum(I, 1 - np.hypot(x + n1 * 20 + n2 * 24 - a, y + n2 * 24 - b) / r)
    isl = (I > 0) & ~main_; land = main_ | isl; di = cv2.distanceTransform(land.astype("u1"), cv2.DIST_L2, 5) / K; do = cv2.distanceTransform((~land).astype("u1"), cv2.DIST_L2, 5) / K
    # аймақтар
    vx, vy = x + n1 * 60 + n2 * 18, y + n3 * 50 + n2 * 18; best = np.full((PH, PW), 1e9, "f4"); reg = np.zeros((PH, PW), "u1")
    for k, a, b in SEEDS: d = np.hypot(vx - a, vy - b); m = d < best; best[m] = d[m]; reg[m] = RID.index(k)
    ty = np.hypot(vx - 862, (vy - 380) * 1.1) < 64; reg[ty] = 10; reg[isl] = 11
    for a, b, c in ((150, 700, 3), (1500, 560, 5), (1455, 330, 2), (190, 300, 1)): reg[isl & (np.hypot(x - a, y - b) < 60)] = c
    # бедер
    mt = np.zeros((PH, PW), "f4"); rd = field(.018, 6, 61, True) * .5 + .5; rd2 = field(.05, 4, 71, True) * .5 + .5
    for pts, w, k in RANGES:
        q = curve(pts, 90, 0); mk = np.full((PH, PW), 255, "u1"); cv2.polylines(mk, [np.round(q * K).astype(int)], False, 0, 1); d = cv2.remap(cv2.distanceTransform(mk, cv2.DIST_L2, 5) / K, ((x + n2 * 14) * K).astype("f4"), (y * K).astype("f4"), cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE)
        mt = np.maximum(mt, np.exp(-(d / w) ** 2) * k)
    ice = reg == 0; hill = np.clip(n2 + .2, 0, 1) * .09 + (reg == 2) * np.clip(field(.012, 4, 81, True) * .5 + .35, 0, 1) ** 2 * .34 + ice * rd ** 3 * .22; E = (hill + mt * (.22 + .78 * (rd * .75 + rd2 * .25) ** 1.6)) * ss(0, 14, di)
    for a, b, r in VOLC: d = np.hypot(x - a, y - b) * (1 + n2 * .3); E = np.maximum(E, np.clip(1 - d / (r * 2.3), 0, 1) ** 1.5 * .95 - np.clip(1 - d / (r * .34), 0, 1) * .5)
    E = E * 1.; gx = cv2.Sobel(cv2.GaussianBlur(E, (0, 0), 1.1), cv2.CV_32F, 1, 0, scale=.125) * 62; gy = cv2.Sobel(cv2.GaussianBlur(E, (0, 0), 1.1), cv2.CV_32F, 0, 1, scale=.125) * 62; nz = 1 / np.sqrt(gx * gx + gy * gy + 1); shade = np.clip((gx * .62 + gy * .62 + .62) * nz, 0, 1.5) / .62
    # түстер: әр өлкенің өз реңкі
    PAL = dict(muztan=("dfe9ee", "b9cfda"), terentau=("8d8a78", "6b6c62"), alyp=("8f9a63", "a39a72"), sybyr=("4f7342", "3b5f3b"), taj=("9fae62", "86994f"), dala=("c9b26a", "b79a58"), shamshyraq=("86a562", "6f8f58"), tuman=("6e8060", "586b58"), shol=("e3c78d", "d2ab72"), kuldi=("544a48", "3b3434"), tylsym=("5fae6c", "3f9a7a"), aral=("9fb56a", "7f9f5e"))
    n4 = field(.012, 5, 91); n5 = field(.09, 3, 101); base = np.zeros((PH, PW, 3), "f4"); C = np.stack([rgb(PAL[k][0]) for k in RID]); D = np.stack([rgb(PAL[k][1]) for k in RID]); t = ss(-.25, .3, n4 + n5 * .25)[..., None]; base = mix(C[reg], D[reg], t); base = cv2.GaussianBlur(base, (0, 0), 9)          # өлкелер бір-біріне жұмсақ ауысады
    rock = ss(.17, .36, E)[..., None]; base = mix(base, mix(rgb("8c8273"), rgb("6d655c"), ss(-.2, .3, n5)[..., None]), rock * .85); snow = ss(.52, .70, E + n5 * .05 + (reg == 0) * .3 - (reg == 9) * 1.)[..., None]; base = mix(base, rgb("f3f6f8"), snow)
    m = reg == 8; dune = np.sin((x * .9 + y * .5) * .55 + n2 * 9 + n4 * 14); base[m] *= (1 + .07 * dune[m])[:, None]; gl = m & (n5 > .33); base[gl] = mix(base[gl], rgb("9fd6d0"), .55)
    m = reg == 9; crack = ss(.80, .93, field(.03, 4, 111, True)) * ss(-.16, .2, n4 + .1); base = mix(base, rgb("ff7a2c"), (crack * m)[..., None] * .95)
    m = reg == 7; pool = ss(.18, .26, field(.045, 4, 121)) * m; base = mix(base, rgb("4c6f70"), pool[..., None] * .85)
    beach = (1 - ss(1.2, 4.5, di))[..., None] * (reg != 0)[..., None] * (reg != 9)[..., None]; base = mix(base, rgb("dccb9a"), beach * .7); img = base * (np.clip(shade, .35, 1.4)[..., None] * .82 + .2)
    for a, b, r in VOLC: d = np.hypot(x - a, y - b); img = mix(img, rgb("ff8a30"), (1 - ss(r * .16, r * .42, d))[..., None])
    # теңіз
    dp = ss(0, 150, do + n1 * 26)[..., None]; sea = mix(mix(rgb("63a9a8"), rgb("2f7f8a"), ss(0, 26, do + n2 * 6)[..., None]), rgb("12475a"), dp); sea *= (1 + .035 * np.sin(y * 1.7 + n2 * 16 + n1 * 22) * ss(8, 60, do) + n5 * .05)[..., None]
    for r in (4.5, 10, 17): sea = mix(sea, rgb("cfe8e0"), (np.exp(-((do - r + n2 * 1.8) / .55) ** 2) * (.5 - r * .02))[..., None])
    cold = (ss(260, 60, y) * ss(.0, .25, n1 + n2 * .6))[..., None]; sea = mix(sea, rgb("dfeef2"), cold * .55); img = np.where(land[..., None], img, sea); img *= np.where(land, 1, 1 - .28 * np.exp(-(do / 3.2) ** 2))[..., None]
    img = np.clip(img, 0, 255).astype("u1").copy()
    # өзендер
    shapes = dict(rivers=[], borders=[])
    def okland(a, b): i, j = int(np.clip(b * K, 0, PH - 1)), int(np.clip(a * K, 0, PW - 1)); return land[i, j]
    for i, (n, pts) in enumerate(RIVERS.items()):
        q = curve(pts, 160, 9, i * 2); q = np.array([c for c in q if okland(*c)]); shapes["rivers"].append(dict(n=n, p=np.round(q[::4], 1).tolist())); w = np.linspace(2.2, 7.5, len(q))
        for a, b, ww in zip(q[:-1], q[1:], w): cv2.line(img, tuple((a * K * 16).astype(int).tolist()), tuple((b * K * 16).astype(int).tolist()), (52, 118, 134), max(1, int(ww)), cv2.LINE_AA, 4)
    cv2.ellipse(img, (int(872 * K), int(374 * K)), (26, 17), 20, 0, 360, (70, 190, 190), -1, cv2.LINE_AA); cv2.ellipse(img, (int(705 * K), int(700 * K)), (30, 18), -20, 0, 360, (52, 118, 134), -1, cv2.LINE_AA)
    # ағаштар мен белгілер: қолмен салынғандай
    def dots(n, test, draw):
        xs, ys = rng.uniform(0, PW - 1, n).astype(int), rng.uniform(0, PH - 1, n).astype(int); o = np.argsort(ys)
        for a, b in zip(xs[o], ys[o]):
            if land[b, a] and di[b, a] > 4 and test(a, b): draw(a, b)
    def tree(c, h, s=1.):
        def f(a, b): r = int(rng.uniform(4, 7) * s); cv2.ellipse(img, (a + r // 2, b + r // 2), (r, r // 2), 0, 0, 360, tuple(int(v * .45) for v in c), -1, cv2.LINE_AA); cv2.circle(img, (a, b), r, c, -1, cv2.LINE_AA); cv2.circle(img, (a - r // 3, b - r // 3), max(1, r // 2), h, -1, cv2.LINE_AA)
        return f
    def fir(c, h):
        def f(a, b): r = int(rng.uniform(4, 6)); cv2.fillPoly(img, [np.array([(a - r, b + r), (a + r, b + r), (a, b - 2 * r)])], c, cv2.LINE_AA); cv2.fillPoly(img, [np.array([(a - r, b + r), (a, b + r), (a, b - 2 * r)])], h, cv2.LINE_AA)
        return f
    g = lambda k, lo, em=.3: (lambda a, b: RID[reg[b, a]] == k and n4[b, a] > lo and E[b, a] < em)
    dots(95000, g("sybyr", -.3), tree((46, 86, 48), (86, 132, 66), 1.15)); dots(60000, g("shamshyraq", .1), tree((78, 118, 62), (122, 158, 84), .8)); dots(60000, g("taj", .16), tree((92, 122, 58), (138, 160, 82), .8)); dots(60000, g("terentau", -.02, .42), fir((48, 72, 58), (72, 100, 74))); dots(60000, g("alyp", .06), fir((62, 88, 58), (92, 118, 76))); dots(50000, g("muztan", .08), fir((84, 112, 122), (150, 176, 186))); dots(40000, g("tuman", .0), tree((62, 78, 58), (92, 108, 76), .7)); dots(50000, g("tylsym", -.05, .2), tree((46, 140, 104), (146, 226, 170), .8))
    img = cv2.GaussianBlur(img, (0, 0), .5); gr = rng.normal(0, 2.2, (PH, PW, 1)); img = np.clip(img + gr, 0, 255).astype("u1"); cv2.imwrite(str(OUT / "map.webp"), img[..., ::-1], [cv2.IMWRITE_WEBP_QUALITY, 80])
    # шекара сызықтары
    for i, k in enumerate(RID):
        mk = ((reg == i) & land).astype("u1"); mk = cv2.morphologyEx(mk, cv2.MORPH_OPEN, np.ones((9, 9), "u1")); cs, _ = cv2.findContours(mk, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE)
        for c in cs:
            if cv2.contourArea(c) > 1500: shapes["borders"].append(dict(r=k, p=np.round(cv2.approxPolyDP(c, 2.2, True)[:, 0] / K, 1).tolist()))
    cv2.imwrite("/tmp/atlas_land.png", cv2.resize(land.astype("u1") * 255, (W, H), interpolation=cv2.INTER_NEAREST))
    shapes["roadsBy"] = ROADS; (OUT / "shapes.js").write_text("// tools/make_atlas.py шығарады, қолмен өзгертпе\nconst SHAPES = " + json.dumps(shapes, ensure_ascii=False, separators=(",", ":")) + ";\n"); cv2.imwrite("/tmp/atlas_small.jpg", cv2.resize(img[..., ::-1], (1600, 1200), interpolation=cv2.INTER_AREA))
    print("map.webp", round((OUT / "map.webp").stat().st_size / 1e6, 2), "МБ; shapes", round((OUT / "shapes.js").stat().st_size / 1e3), "КБ; аймақ", len(shapes["borders"]), "құрлық үлесі", round(float(land.mean()), 2))
if __name__ == "__main__": main()
