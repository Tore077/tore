"""Әлем картасының суретін салады: atlas/map.webp және atlas/shapes.js (шекара, өзен, жол).
    python3 tools/make_atlas.py
Координат: 3300 x 1600 бірлік, сол жоғарғы бұрыштан. Әр табиғат бөлек құрлық, шығыста Тылсым құрлығы."""
import json, math, multiprocessing, os, pathlib
import numpy as np, cv2
OUT = pathlib.Path(__file__).parent.parent / "atlas"; W, H, K = 3300, 1600, 1.7; PW, PH = int(W * K), int(H * K); rng = np.random.default_rng(5)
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
# әр құрлық дөңгелектерден құралады: (x, y, радиус). Құрлықтардың арасында әрқашан теңіз қалады.
LAND = dict(
    muztan=[(1080, 170, 185), (820, 205, 150), (1340, 190, 155), (610, 190, 95), (960, 260, 125), (1210, 255, 125)],
    terentau=[(490, 375, 112), (575, 455, 118), (660, 545, 108), (700, 430, 88)],
    alyp=[(1530, 405, 72), (1650, 425, 125), (1790, 430, 112), (1910, 400, 84), (1995, 360, 66), (1700, 530, 72), (1890, 485, 66)],
    sybyr=[(260, 740, 180), (190, 830, 135), (330, 860, 140), (390, 750, 110)],
    taj=[(1080, 700, 210), (1230, 765, 185), (1010, 820, 170), (1180, 880, 140), (930, 700, 115)],
    dala=[(1780, 850, 175), (1930, 870, 150), (1650, 870, 125), (1890, 760, 110)],
    shamshyraq=[(420, 1230, 170), (300, 1180, 115), (520, 1290, 125), (560, 1180, 90), (330, 1310, 100)],
    tuman=[(860, 1200, 130), (800, 1275, 105), (930, 1285, 100)],
    shol=[(1330, 1250, 180), (1240, 1340, 130), (1450, 1310, 130), (1300, 1420, 90)],
    kuldi=[(1850, 1250, 150), (1935, 1340, 140), (1800, 1385, 120), (1995, 1230, 90)],
    tylsym=[(x + 470, y + 170, r) for x, y, r in [(2240, 580, 250), (2080, 430, 170), (2390, 400, 200), (2440, 660, 190), (2080, 720, 170), (2270, 860, 190), (2500, 300, 110), (2420, 830, 120), (2150, 300, 90)]])
BAYS = [(1000, 20, 78), (1235, 40, 62), (705, 95, 72), (1330, 985, 62), (870, 810, 62), (1345, 640, 56), (320, 640, 54), (1605, 545, 48), (1790, 1015, 70), (1165, 1245, 62), (1890, 1475, 66), (575, 345, 40), (1430, 1190, 40)] + [(x + 470, y + 170, r) for x, y, r in [(1935, 575, 72), (2090, 930, 84), (2640, 520, 62), (2275, 235, 62), (2570, 850, 80), (2360, 1075, 50)]]
ISLES = [("aral", *i) for i in [(620, 1465, 50), (715, 1505, 38), (800, 1470, 44), (530, 1510, 30), (890, 1535, 32), (670, 1562, 22), (430, 1490, 26)]] + [("sybyr", 90, 1000, 28), ("sybyr", 60, 660, 18), ("alyp", 2095, 480, 24), ("dala", 2110, 930, 28), ("dala", 1560, 1010, 18), ("terentau", 360, 480, 20), ("taj", 1480, 700, 20), ("muztan", 480, 110, 24), ("kuldi", 2080, 1420, 24), ("shamshyraq", 160, 1290, 22), ("shol", 1560, 1440, 20)] + [(k, x + 470, y + 170, r) for k, x, y, r in [("pyraq", 1985, 985, 32), ("qus", 2120, 1070, 24), ("wyvern", 2590, 965, 40), ("ajdar", 2650, 205, 26), ("griffin", 1900, 330, 24), ("wyvern", 2690, 640, 24)]]
# Тылсым құрлығының ішкі бөліктері: осы нүктелердің қайсысы жақын болса, жер соған тиесілі
SEEDS = [(k, x + 470, y + 170) for k, x, y in [("tylsym", 2235, 600), ("tylsym", 2200, 540), ("griffin", 2060, 400), ("griffin", 2160, 330), ("pyraq", 2050, 700), ("pyraq", 2000, 780), ("ajdar", 2410, 370), ("ajdar", 2520, 290), ("wyvern", 2480, 660), ("wyvern", 2540, 560), ("wyvern", 2440, 800), ("qus", 2270, 880), ("qus", 2200, 820)]]
RID = ["muztan", "terentau", "alyp", "sybyr", "taj", "dala", "shamshyraq", "tuman", "shol", "kuldi", "tylsym", "aral", "griffin", "pyraq", "wyvern", "ajdar", "qus"]
sh = lambda dx, dy, pts: [(x + dx, y + dy) for x, y in pts]
RANGES = [(sh(60, 90, [(430, 260), (500, 330), (560, 400), (600, 470)]), 40, 1.0), (sh(60, 90, [(620, 250), (560, 330)]), 34, .9), (sh(280, 40, [(560, 190), (640, 210), (760, 235), (900, 245), (1020, 240)]), 30, .75), (sh(550, 70, [(1050, 420), (1140, 440), (1250, 430)]), 28, .5), (sh(550, 70, [(1080, 290), (1170, 320), (1300, 320)]), 42, .5), (sh(350, 420, [(880, 745), (960, 735), (1060, 745), (1140, 725)]), 24, .7), (sh(510, 510, [(1290, 700), (1310, 740), (1350, 800), (1330, 890)]), 30, .95), (sh(0, 430, [(300, 660), (430, 700), (540, 720)]), 22, .55)]
RANGES += [(sh(470, 170, q), a, b) for q, a, b in [([(1985, 455), (2030, 380), (2100, 350), (2160, 300)], 30, .95), ([(2075, 470), (2135, 410), (2190, 385)], 20, .7), ([(2335, 455), (2320, 385), (2365, 315), (2440, 290), (2510, 325), (2520, 395), (2470, 450), (2400, 470), (2335, 455)], 24, 1.2), ([(2505, 280), (2560, 250)], 20, .8)]]
VOLC = [(1862, 1292, 30), (1806, 1216, 20), (1828, 1382, 18), (2894, 548, 26)]
def curve(pts, n=60, wob=3., seed=0):
    p = np.array(pts, float); t = np.linspace(0, len(p) - 1, n); i = np.clip(t.astype(int), 0, len(p) - 2); u = (t - i)[:, None]; g = lambda k: p[np.clip(k, 0, len(p) - 1)]; a, b, c, d = g(i - 1), g(i), g(i + 1), g(i + 2); q = .5 * (2 * b + (c - a) * u + (2 * a - 5 * b + 4 * c - d) * u ** 2 + (3 * b - a - 3 * c + d) * u ** 3)
    e = np.sin(np.linspace(0, np.pi, n)) ** .5 * wob; q[:, 0] += e * perlin(q[:, 0] * .05, q[:, 1] * .05, 300 + seed) * 2; q[:, 1] += e * perlin(q[:, 0] * .05 + 9, q[:, 1] * .05, 301 + seed) * 2; return q
RIVERS = {"Ұзынсу": [(1130, 600), (1090, 660), (1120, 730), (1130, 800), (1080, 870), (1030, 930), (1000, 1000)], "Қарасу": [(930, 670), (1010, 725), (1080, 760), (1130, 800)], "Жапырақты": [(380, 730), (300, 775), (240, 830), (170, 880), (90, 910)], "Желсу": [(1880, 690), (1840, 775), (1800, 830), (1825, 920), (1800, 1010)], "Мұзарық": sh(280, 40, [(760, 235), (720, 160), (740, 70), (735, 0)]), "Кері өзен": sh(470, 170, [(2335, 440), (2290, 500), (2245, 590), (2190, 660), (2215, 740), (2160, 790), (2090, 800), (1990, 850), (1930, 870)]), "Шағала": sh(0, 430, [(430, 700), (400, 760), (330, 800), (240, 830)]), "Ұйқысу": [(905, 1130), (860, 1200), (830, 1270), (850, 1380)]}
ROADS = [["aqjar", "tasqaqpa", "ordatas"], ["ordatas", "eskikopir", "qaqpatau"], ["ordatas", "jelqala"], ["ordatas", "tuzaqala"], ["tuzaqala", "aqjar"], ["jelqala", "oshaq"], ["ordatas", "sarqyt"], ["sarqyt", "shynyqala"], ["jelqala", "iyq"], ["qaqpatau", "qyraukent"], ["aqjar", "shamqorgan"], ["tasqaqpa", "atagash"], ["sarqyt", "tuiyqport"], ["eskikopir", "ushyrau"], ["shynyqala", "atbazar"], ["kesh", "jetikapitan"], ["qyraukent", "algashqy"], ["algashqy", "aiazana"], ["shynyqala", "shaiqas"], ["atbazar", "tottemir"], ["iyq", "alaqan"], ["qaqpatau", "korikti"]]
def shape(k=None):
    """Жағалау мен өлкелер. 3D әлем де осыны пайдаланады (tools/world), сондықтан жер картамен дәл келеді."""
    global POOL, K, PW, PH
    if k: K = k; PW, PH = int(W * K), int(H * K)
    POOL = multiprocessing.get_context("fork").Pool(os.cpu_count()); y, x = np.mgrid[0:PH, 0:PW].astype("f4") / K
    n1, n2, n3 = field(.006, 6, 11), field(.03, 5, 21), field(.004, 3, 31); wx, wy = x + n1 * 70 + n2 * 16, y + field(.006, 6, 41) * 70 + n2 * 14
    ks = list(LAND); L = np.full((PH, PW), -1e3, "f4"); L2 = L.copy(); reg = np.zeros((PH, PW), "u1")
    for k in ks:
        q = np.full((PH, PW), -1e3, "f4")
        for a, b, r in LAND[k]: q = np.maximum(q, r - np.hypot(wx - a, wy - b))
        up = q > L; L2 = np.where(up, L, np.maximum(L2, q)); L = np.where(up, q, L); reg[up] = RID.index(k)
    for a, b, r in BAYS: L = np.minimum(L, (np.hypot(x + n1 * 60 + n2 * 26 - a, y + n2 * 34 - b) - r) * .9)
    L = np.minimum(L, (L - L2 - 70) * .6) - ss(60, 8, y) * 90          # екі құрлық тиіссе, арасынан бұғаз ашылады
    fj = np.exp(-(np.hypot(x - 390, y - 1240) / 200) ** 2) + np.exp(-(np.hypot(x - 900, y - 90) / 260) ** 2) * .6 + (reg == 7) * .55; L = L - fj * np.clip(field(.022, 4, 51, True) - .38, 0, 1) * 250
    L = L + field(.0085, 5, 211) * 74 + field(.028, 4, 221) * 26
    main_ = L > 3; big = cv2.connectedComponentsWithStats(main_.astype("u1"), connectivity=4); keep = np.zeros(big[0], bool); keep[1:] = big[2][1:, 4] > 6000; main_ = keep[big[1]]; I = np.full((PH, PW), -9., "f4")
    ir = np.zeros((PH, PW), 'u1')
    for k, a, b, r in ISLES: q = 1 - np.hypot(x + n1 * 20 + n2 * 24 - a, y + n2 * 24 - b) / r; ir[q > I] = RID.index(k); I = np.maximum(I, q)
    isl = (I > 0) & (cv2.dilate(main_.astype('u1'), np.ones((13, 13), 'u1')) == 0); land = main_ | isl; di = cv2.distanceTransform(land.astype("u1"), cv2.DIST_L2, 5) / K; do = cv2.distanceTransform((~land).astype("u1"), cv2.DIST_L2, 5) / K
    # аймақтар
    vx, vy = x + n1 * 60 + n2 * 18, y + n3 * 50 + n2 * 18; best = np.full((PH, PW), 1e9, "f4"); ty = np.zeros((PH, PW), "u1")
    for k, a, b in SEEDS: d = np.hypot(vx - a, vy - b); m = d < best; best[m] = d[m]; ty[m] = RID.index(k)
    m = reg == RID.index("tylsym"); reg[m] = ty[m]; m = isl | (~land & (do < 9) & (I > -.4)); reg[m] = ir[m]
    return x, y, n1, n2, n3, wx, wy, land, main_, isl, reg, di, do
def main():
    x, y, n1, n2, n3, wx, wy, land, main_, isl, reg, di, do = shape()
    # бедер
    n5_ = field(.05, 3, 151); mt = np.zeros((PH, PW), "f4"); rd = field(.018, 6, 61, True) * .5 + .5; rd2 = field(.05, 4, 71, True) * .5 + .5
    for pts, w, k in RANGES:
        q = curve(pts, 90, 0); mk = np.full((PH, PW), 255, "u1"); cv2.polylines(mk, [np.round(q * K).astype(int)], False, 0, 1); d = cv2.remap(cv2.distanceTransform(mk, cv2.DIST_L2, 5) / K, ((x + n2 * 14) * K).astype("f4"), (y * K).astype("f4"), cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE)
        mt = np.maximum(mt, np.exp(-(d / w) ** 2) * k)
    ice = reg == 0; can = np.floor(np.clip(field(.011, 5, 141, True) * .5 + .5, 0, 1) * 6 + n5_ * .5) / 6; wy = cv2.GaussianBlur((reg == 14).astype('f4'), (0, 0), 14); pil = np.clip(rd2 - .56, 0, 1) * 1.1 * cv2.GaussianBlur((reg == 12).astype('f4'), (0, 0), 14); hill = wy * can * .44 + pil + np.clip(n2 + .2, 0, 1) * .09 + (reg == 2) * np.clip(field(.012, 4, 81, True) * .5 + .35, 0, 1) ** 2 * .34 + ice * rd ** 3 * .22; E = (hill + mt * (.22 + .78 * (rd * .75 + rd2 * .25) ** 1.6)) * ss(0, 14, di)
    for a, b, r in VOLC: d = np.hypot(x - a, y - b) * (1 + n2 * .3); E = np.maximum(E, np.clip(1 - d / (r * 2.3), 0, 1) ** 1.5 * .95 - np.clip(1 - d / (r * .34), 0, 1) * .5)
    E = E * 1.; gx = cv2.Sobel(cv2.GaussianBlur(E, (0, 0), 1.1), cv2.CV_32F, 1, 0, scale=.125) * 62; gy = cv2.Sobel(cv2.GaussianBlur(E, (0, 0), 1.1), cv2.CV_32F, 0, 1, scale=.125) * 62; nz = 1 / np.sqrt(gx * gx + gy * gy + 1); shade = np.clip((gx * .62 + gy * .62 + .62) * nz, 0, 1.5) / .62
    # түстер: әр өлкенің өз реңкі
    PAL = dict(muztan=("dfe5e8", "b2c0c8"), terentau=("7b786a", "5b5c54"), alyp=("7a8157", "8a8263"), sybyr=("3e5938", "2e4732"), taj=("7f8c58", "697848"), dala=("a69360", "8e7c4c"), shamshyraq=("6b8055", "566c49"), tuman=("545f4c", "444f3f"), shol=("c0a778", "a68a5e"), kuldi=("453e3d", "302b2b"), tylsym=("4c8262", "356856"), aral=("80905c", "647a4f"), griffin=("8c8771", "6e6c5b"), pyraq=("8d8798", "9b878c"), wyvern=("8f573e", "6e3e2e"), ajdar=("545c6e", "3d4454"), qus=("2b5647", "1f423a"))
    n4 = field(.012, 5, 91); n5 = field(.09, 3, 101); base = np.zeros((PH, PW, 3), "f4"); C = np.stack([rgb(PAL[k][0]) for k in RID]); D = np.stack([rgb(PAL[k][1]) for k in RID]); t = ss(-.25, .3, n4 + n5 * .25)[..., None]; base = mix(C[reg], D[reg], t); base = cv2.GaussianBlur(base, (0, 0), 9)          # өлкелер бір-біріне жұмсақ ауысады
    base = base * (1 + n1 * .30 + n4 * .16)[..., None]; base = mix(base, base * np.array([1.10, .97, .80], 'f4'), (ss(16, 110, di) * np.clip(.55 + n3 * 1.6, 0, 1) * (reg != 0))[..., None])          # жаға ылғалды, ішкі жер құрғақ
    rock = ss(.17, .36, E)[..., None]; base = mix(base, mix(rgb("8c8273"), rgb("6d655c"), ss(-.2, .3, n5)[..., None]), rock * .85 * (1 - .8 * wy[..., None])); snow = ss(.52, .70, E + n5 * .05 + (reg == 0) * .3 - (reg == 9) * 1. - wy * 1.)[..., None]; base = mix(base, rgb("f3f6f8"), snow)
    m = reg == 8; dune = np.sin((x * .9 + y * .5) * .55 + n2 * 9 + n4 * 14); base[m] *= (1 + .07 * dune[m])[:, None]; gl = m & (n5 > .33); base[gl] = mix(base[gl], rgb("9fd6d0"), .55)
    m = reg == 9; crack = ss(.80, .93, field(.03, 4, 111, True)) * ss(-.16, .2, n4 + .1); base = mix(base, rgb("ff7a2c"), (crack * m)[..., None] * .95)
    m = reg == 7; pool = ss(.18, .26, field(.045, 4, 121)) * m; base = mix(base, rgb("4c6f70"), pool[..., None] * .85)
    beach = (1 - ss(1.2, 4.5, di))[..., None] * (reg != 0)[..., None] * (reg != 9)[..., None]; base = mix(base, rgb("dccb9a"), beach * .7); img = base * (np.clip(shade, .35, 1.4)[..., None] * .82 + .2)
    for a, b, r in VOLC: d = np.hypot(x - a, y - b); img = mix(img, rgb("ff8a30"), (1 - ss(r * .16, r * .42, d))[..., None])
    # теңіз
    dp = ss(0, 96, do + n1 * 30)[..., None]; sea = mix(mix(rgb("4d7f80"), rgb("2b5c68"), ss(0, 15, do + n2 * 6)[..., None]), rgb("143a49"), dp); sea *= (1 + .035 * np.sin(y * 1.7 + n2 * 16 + n1 * 22) * ss(8, 60, do) + n5 * .05)[..., None]
    for r in (4.5, 10, 17): sea = mix(sea, rgb("cfe8e0"), (np.exp(-((do - r + n2 * 1.8) / .55) ** 2) * (.17 - r * .007))[..., None])
    cold = (ss(260, 60, y) * ss(.02, .22, field(.0067, 5, 241) + n2 * .45))[..., None]; sea = mix(sea, rgb("dfeef2"), cold * .55); sea = mix(rgb("143a49"), sea, ss(4, 130, np.minimum(np.minimum(x, W - x), np.minimum(y, H - y)))[..., None]); img = np.where(land[..., None], img, sea); img *= np.where(land, 1, 1 - .28 * np.exp(-(do / 3.2) ** 2))[..., None]
    img = np.clip(img, 0, 255).astype("u1").copy()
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
    dots(185962, g("sybyr", -.3), tree((46, 86, 48), (86, 132, 66), 1.15)); dots(117450, g("shamshyraq", .1), tree((78, 118, 62), (122, 158, 84), .8)); dots(117450, g("taj", .16), tree((92, 122, 58), (138, 160, 82), .8)); dots(117450, g("terentau", -.02, .42), fir((48, 72, 58), (72, 100, 74))); dots(117450, g("alyp", .06), fir((62, 88, 58), (92, 118, 76))); dots(97875, g("muztan", .08), fir((84, 112, 122), (150, 176, 186))); dots(78300, g("tuman", .0), tree((62, 78, 58), (92, 108, 76), .7)); dots(162000, g("tylsym", .02, .2), tree((46, 96, 76), (106, 160, 130), .8)); dots(202500, g("qus", -.4, .4), tree((22, 66, 55), (52, 104, 82), 1.75)); dots(121500, g("pyraq", -.1), tree((140, 110, 128), (186, 160, 172), .5)); dots(94500, g("griffin", .05, .25), fir((78, 92, 62), (110, 124, 82))); dots(81000, g("ajdar", .1, .25), fir((52, 60, 88), (92, 102, 138)))
    # өзендер
    shapes = dict(rivers=[], borders=[])
    def okland(a, b): i, j = int(np.clip(b * K, 0, PH - 1)), int(np.clip(a * K, 0, PW - 1)); return land[i, j]
    for i, (n, pts) in enumerate(RIVERS.items()):
        q = curve(pts, 160, 9, i * 2); q = np.array([c for c in q if okland(*c)]); shapes["rivers"].append(dict(n=n, p=np.round(q[::4], 1).tolist())); w = np.linspace(2.2, 7.5, len(q))
        for a, b, ww in zip(q[:-1], q[1:], w): cv2.line(img, tuple((a * K * 16).astype(int).tolist()), tuple((b * K * 16).astype(int).tolist()), (52, 118, 134), max(1, int(ww)), cv2.LINE_AA, 4)
    cv2.ellipse(img, (int(2713 * K), int(762 * K)), (36, 22), 20, 0, 360, (62, 142, 146), -1, cv2.LINE_AA); cv2.ellipse(img, (int(1185 * K), int(905 * K)), (26, 15), -20, 0, 360, (52, 118, 134), -1, cv2.LINE_AA)
    img = cv2.GaussianBlur(img, (0, 0), .5); gr = rng.normal(0, 2.2, (PH, PW, 1)); img = img + gr; gy_ = img @ np.array([.3, .59, .11]); img = np.clip((gy_[..., None] + (img - gy_[..., None]) * .82) * np.array([1.0, .997, .99]), 0, 255).astype("u1"); cv2.imwrite(str(OUT / "map.webp"), img[..., ::-1], [cv2.IMWRITE_WEBP_QUALITY, 80])
    # дауыл қабырғасы: Тылсым құрлығын айнала тұрған бұлт
    e = np.zeros_like(land); e[:, int(2250 * K):] = main_[:, int(2250 * K):]; ds = cv2.distanceTransform((~e).astype("u1"), cv2.DIST_L2, 5) / K + n1 * 46 + n2 * 22; a = ss(34, 74, ds) * (1 - ss(120, 188, ds)) * np.clip(.74 + n4 * 1.1 + n2 * .7, 0, 1); lit = np.clip(.62 + (cv2.Sobel(cv2.GaussianBlur(n2 + n4 * .8 + n5 * .3, (0, 0), 2), cv2.CV_32F, 1, 1, ksize=3)) * 1.2 + (n2 + n5 * .6) * .5, .25, 1)[..., None]
    x0 = int(2100 * K); st = np.dstack([mix(rgb("3a4c5c"), rgb("dfe8ee"), lit), a * 238 * ss(0, 26, W - x) * ss(0, 20, y) * ss(0, 20, H - y)])[:, x0:]; st = cv2.resize(np.clip(st, 0, 255).astype("u1"), None, fx=.6, fy=.6, interpolation=cv2.INTER_AREA); cv2.imwrite(str(OUT / "storm.webp"), st[..., [2, 1, 0, 3]], [cv2.IMWRITE_WEBP_QUALITY, 72])
    # шекара сызықтары
    for i, k in enumerate(RID):
        mk = ((reg == i) & land).astype("u1"); mk = cv2.morphologyEx(mk, cv2.MORPH_OPEN, np.ones((9, 9), "u1")); cs, _ = cv2.findContours(mk, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE)
        for c in cs:
            if cv2.contourArea(c) > 1500: shapes["borders"].append(dict(r=k, p=np.round(cv2.approxPolyDP(c, 2.2, True)[:, 0] / K, 1).tolist()))
    cv2.imwrite("/tmp/atlas_land.png", cv2.resize(land.astype("u1") * 255, (W, H), interpolation=cv2.INTER_NEAREST))
    shapes["roadsBy"] = ROADS; (OUT / "shapes.js").write_text("// tools/make_atlas.py шығарады, қолмен өзгертпе\nconst SHAPES = " + json.dumps(shapes, ensure_ascii=False, separators=(",", ":")) + ";\n"); cv2.imwrite("/tmp/atlas_small.jpg", cv2.resize(img[..., ::-1], (W, H), interpolation=cv2.INTER_AREA))
    print("map.webp", round((OUT / "map.webp").stat().st_size / 1e6, 2), "МБ; shapes", round((OUT / "shapes.js").stat().st_size / 1e3), "КБ; аймақ", len(shapes["borders"]), "құрлық үлесі", round(float(land.mean()), 2))
if __name__ == "__main__": main()
