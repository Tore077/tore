"""5-қадам: жердің бояуы. Түс картасы, материал маскалары, көлеңке, жарық."""
from common import *
import numba as nb
from ground import R
C = lambda *q: np.array(q, "f4")
#  өлке: шөп 1, шөп 2 (құрғақ), тас 1, тас 2, қар сызығы м, тас шыға бастайтын беткей
PAL = dict(muztan=(C(112, 112, 92), C(134, 132, 118), C(96, 98, 104), C(124, 126, 132), -80, .95), terentau=(C(84, 94, 54), C(120, 112, 74), C(104, 100, 94), C(134, 128, 120), 640, .72), alyp=(C(98, 108, 58), C(132, 116, 72), C(118, 112, 100), C(146, 138, 122), 9999, .72), sybyr=(C(62, 74, 38), C(84, 82, 46), C(92, 90, 80), C(116, 112, 98), 9999, .85),
    taj=(C(92, 106, 52), C(136, 124, 72), C(122, 116, 104), C(150, 142, 124), 9999, .72), dala=(C(154, 134, 80), C(178, 152, 94), C(140, 124, 100), C(166, 148, 118), 9999, .66), shamshyraq=(C(82, 102, 50), C(118, 114, 70), C(80, 80, 80), C(112, 110, 106), 330, .82), tuman=(C(72, 78, 44), C(92, 84, 52), C(70, 66, 58), C(90, 84, 74), 9999, .9),
    shol=(C(206, 172, 118), C(222, 190, 136), C(150, 110, 80), C(178, 136, 98), 9999, .66), kuldi=(C(86, 79, 74), C(104, 93, 82), C(68, 64, 63), C(96, 88, 84), 9999, .6), tylsym=(C(74, 108, 58), C(104, 122, 70), C(110, 112, 106), C(140, 140, 130), 9999, .72), aral=(C(92, 116, 50), C(134, 134, 74), C(116, 108, 94), C(144, 134, 114), 9999, .8),
    griffin=(C(98, 104, 62), C(132, 122, 82), C(150, 142, 126), C(176, 168, 150), 9999, .62), pyraq=(C(104, 106, 74), C(126, 116, 84), C(128, 120, 116), C(154, 146, 140), 9999, .74), wyvern=(C(144, 100, 66), C(168, 118, 76), C(150, 78, 48), C(188, 112, 72), 9999, .5), ajdar=(C(78, 82, 74), C(96, 94, 86), C(66, 72, 84), C(94, 100, 112), 700, .6), qus=(C(52, 74, 38), C(78, 86, 46), C(92, 92, 84), C(116, 114, 102), 9999, .85))
@nb.njit(parallel=True, fastmath=True, cache=True)
def suns(h, dx, th, dirs):
    """Күн жолының әр нүктесінде таудың көлеңкесі түсе ме: таңғы ашылу және кешкі жабылу бұрышы."""
    ny, nx = h.shape; o = np.zeros((2, ny, nx), np.float32); st = np.array([1, 2, 3, 4, 6, 8, 11, 15, 20, 27, 36, 48, 64, 85, 113, 150, 200, 260, 340], np.float64)
    for i in nb.prange(ny):
        for j in range(nx):
            for side in range(2):
                r = th[0]
                for q in range(len(th) - 1, -1, -1):
                    ux, uy, uz = dirs[side, q]; hit = False; hz = (ux * ux + uy * uy) ** .5; tx, ty = ux / hz, uy / hz; sl = uz / hz * dx; z = h[i, j] + 2.
                    for s in st:
                        a, b = int(i + ty * s + .5), int(j + tx * s + .5)
                        if a < 0 or b < 0 or a >= ny or b >= nx: break
                        if h[a, b] > z + sl * s: hit = True; break
                        if z + sl * s > 1300: break
                    if hit: r = th[min(q + 1, len(th) - 1)]; break
                o[side, i, j] = r
    return o
@nb.njit(parallel=True, fastmath=True, cache=True)
def openness(h, dx):
    ny, nx = h.shape; o = np.zeros((ny, nx), np.float32); st = np.array([1, 2, 3, 5, 8, 13, 21, 34, 55]); A_ = np.arange(12) * np.pi / 6
    for i in nb.prange(ny):
        for j in range(nx):
            s = 0.
            for q in range(12):
                c, d = np.cos(A_[q]), np.sin(A_[q]); m = 0.
                for r in st:
                    a, b = int(i + d * r + .5), int(j + c * r + .5)
                    if a < 0 or b < 0 or a >= ny or b >= nx: break
                    t = (h[a, b] - h[i, j]) / (r * dx)
                    if t > m: m = t
                s += 1 - m / (1 + m * m) ** .5
            o[i, j] = s / 12
    return o
def main():
    h = load("h"); land, reg, di, do, ar, rv, road, water, giant, dune, glass, keep = (load(n) for n in ("land2", "reg", "di2", "do2", "ar", "rv", "road", "water", "giant", "dune", "glass", "keep")); n1, n2, n3, n4, n5 = (load(n) for n in ("n1", "n2", "n3", "n4", "n5")); info = json.loads((CACHE / "info.json").read_text()); is_ = lambda k: reg == R[k]; say("жүктелді"); y, x = np.mgrid[0:H * K, 0:W * K].astype("f4") / K
    sl = np.hypot(*np.gradient(blur(h, .8), PX)); w = np.zeros((len(RID), H * K // 4, W * K // 4), "f4"); rs = reg[2::4, 2::4]; ls = land[2::4, 2::4]
    for i in range(len(RID)): w[i] = blur((rs == i) * ls * 1., 3.2)
    w /= np.maximum(w.sum(0), 1e-6); pick = lambda j: np.dstack([cv2.resize(sum(w[R[k]] * np.float32(PAL[k][j][c]) for k in PAL), (W * K, H * K), interpolation=cv2.INTER_LINEAR) for c in range(3)]); num = lambda j: cv2.resize(sum(w[R[k]] * np.float32(PAL[k][j]) for k in PAL), (W * K, H * K), interpolation=cv2.INTER_LINEAR)
    heath = (ss(.02, .22, n4 + n5 * .5) * blur(is_('pyraq') * 1., 5))[..., None]
    site, town = np.zeros(h.shape, 'f4'), np.zeros(h.shape, 'f4'); kinds = {p['id']: (p['t'], p['r']) for p in world()['PLACES']}
    for k_, v_ in info['places'].items():
        if v_.get('r'): r_ = v_['r']; q_ = 1 - ss(r_, r_ + 2.5, np.hypot(x - v_['at'][0], y - v_['at'][1]) * (1 + n2 * .12)); site = np.maximum(site, q_); t_ = kinds[k_][0]; town = np.maximum(town, q_ * (.35 if t_ == 'village' or kinds[k_][1] == 'sybyr' else 0 if t_ in ('wonder', 'nest') else .93))
    wet = ss(3.3, 5.2, ar) * land; dry = np.clip(.42 + n4 * 1.5 + n1 * .8 - wet * .55 + n5 * .25, 0, 1)[..., None]; img = mix(pick(0), pick(1), dry); f = A.fbm(x, y, .33, 3, 811); rk = ss(num(5) - .10, num(5) + .16, sl + f * .30 + n5 * .10); r1, r2 = pick(2), pick(3); band = A.fbm(x * .05, h.astype("f4") * .055 + n2 * 1.2, 1., 3, 821); rock = mix(r1, r2, np.clip(.5 + f * .9 + band * 1.1, 0, 1)[..., None]); img = mix(img, C(128, 96, 112), heath * .62); say("түс")
    m = blur(is_("wyvern") * 1., 6)[..., None]; st = np.clip(.5 + 1.6 * np.sin(h * .21 + n2 * 3 + n4 * 4) * (.5 + band), 0, 1)[..., None]; rock = mix(rock, mix(C(122, 58, 40), C(206, 146, 100), st), m * .8); img = mix(img, rock, rk[..., None])
    scree = ss(.42, .60, sl) * (1 - ss(.66, .9, sl)) * ss(150, 420, h) * (1 - rk); img = mix(img, mix(r1, r2, .6) * 1.04, scree[..., None] * .75)
    sand = (1 - ss(3.0, 9.5, h + n5 * 3)) * (1 - ss(5, 11, di)) * (1 - ss(.25, .5, sl)) * land; sand *= 1 - np.isin(reg, [R["muztan"], R["kuldi"], R["tuman"]]) * .85; sand = np.maximum(sand, is_("shol") * (1 - rk) * (1 - glass * .9)); sand = np.maximum(sand, ss(1.4, .2, rv) * .8 * land); img = mix(img, mix(C(196, 178, 138), C(216, 200, 162), np.clip(.5 + f, 0, 1)[..., None]), (sand * (1 - is_("shol") * 1.))[..., None] * .92)
    line = num(4); snow = ss(-55, 75, h - line + n5 * 60 + f * 50 - sl * 120) * (1 - ss(.95, 1.5, sl)); snow = np.where(line > 5000, 0, snow); fl = is_("muztan"); snow = np.where(fl, np.maximum(snow, 1 - ss(.7, 1.25, sl + f * .3)) * (1 - ss(5, 0, di) * .5), snow); img = mix(img, mix(C(214, 226, 238), C(240, 244, 250), np.clip(.6 + f * .5 + n5, 0, 1)[..., None]), snow[..., None] * .96); ic = fl * ss(3.4, 5.4, ar) * (1 - rk); img = mix(img, C(176, 206, 222), (ic * .5)[..., None]); say("қар, құм")
    # арнайы жерлер: егіс, күл, лава, шыны, батпақ, жол
    a = .6; u, v = (x * math.cos(a) + y * math.sin(a) + n2 * 1.5) / 7.5, (-x * math.sin(a) + y * math.cos(a) + n1 * 2) / 4.6; cu, cv = np.floor(u).astype(int), np.floor(v).astype(int); hsh = (np.sin(cu * 127.1 + cv * 311.7) * 43758.5453) % 1; pl = {k: v_["at"] for k, v_ in info["places"].items()}; near = np.full(h.shape, 1e6, "f4")
    for k in ("ordatas", "tuzaqala", "ushyrau", "sarqyt", "eskikopir"): near = np.minimum(near, np.hypot(x - pl[k][0], y - pl[k][1]) * (1 + n2 * .5) - (SITE_R := info["places"][k]["r"]) * 1.02)
    fu, fv = u - cu, v - cv; edge = np.minimum(np.minimum(fu, 1 - fu) * 7.5, np.minimum(fv, 1 - fv) * 4.6); field = is_("taj") * ss(2, 5, near) * (1 - ss(34, 60, near)) * (1 - ss(.10, .2, blur(sl, 4))) * (rv > 3) * (keep < .1) * (hsh > .14) * (road > .8) * (water < -50); fc = np.stack([np.interp(hsh, (.14, .4, .6, .8, 1), q) for q in ((196, 172, 128, 104, 150), (164, 150, 112, 118, 124), (92, 84, 74, 58, 78))], -1).astype("f4"); row = .94 + .10 * (np.sin((np.where(hsh > .55, fu * 7.5, fv * 4.6)) * 22) > 0); img = mix(img, fc * row[..., None], (field * ss(.12, .3, edge))[..., None] * .85); img = mix(img, C(52, 66, 34), (field * (1 - ss(.10, .28, edge)))[..., None] * .8)
    ku = blur(is_("kuldi") * land * 1., 3); cr = load("crack"); lav = (1 - site) * ss(.80, .93, cr) * ss(-.16, .2, n4 + .1) * ku * (1 - ss(.35, .7, sl)); lv = np.zeros(h.shape, "u1")
    for q in info["lava"]:
        for i in range(len(q) - 1): cv2.line(lv, tuple(int(c * K * 16) for c in q[i]), tuple(int(c * K * 16) for c in q[i + 1]), 255, max(1, int(3 + 3 * i / len(q))), cv2.LINE_AA, 4)
    flow = blur(lv / 255., 1.0) * (1 - site); lav = np.clip(np.maximum(lav, flow * 1.4 * (.55 + .8 * ss(-.2, .3, n5 + f))), 0, 1); near_l = blur(np.maximum(lav, flow), 5); img = mix(img, C(48, 43, 42), np.clip(near_l * 2.2, 0, 1)[..., None] * .75); sulf = ku * ss(.22, .4, n5) * ss(.0, .3, n3 + .1); img = mix(img, C(132, 116, 66), sulf[..., None] * .35)
    gl = glass * land; img = mix(img, mix(C(74, 96, 88), C(120, 150, 138), np.clip(.5 + n5 * 1.5, 0, 1)[..., None]), np.clip(gl * 1.1, 0, 1)[..., None] * .9); du = dune * is_("shol"); img = img * (1 + (np.clip((h - blur(h, 9)) * .02, -.12, .1) * du))[..., None]
    path = (1 - ss(.28, .55, road + n5 * .2)) * land; img = mix(img, C(142, 122, 92) * (1 - is_("kuldi") * .5)[..., None], (path * (1 - snow * .6))[..., None] * .85); pass
    street = load('street').astype('f4') / 255 * land if (CACHE / 'street.npy').exists() else site * 0; earth = mix(C(116, 100, 76), C(146, 130, 104), np.clip(.5 + f + n5, 0, 1)[..., None])
    for k_, c_ in dict(sybyr=C(98, 92, 66), terentau=C(118, 112, 104), shamshyraq=C(104, 100, 92), shol=C(206, 176, 130), kuldi=C(66, 58, 54), muztan=C(196, 204, 212), dala=C(158, 136, 98)).items(): earth = np.where(is_(k_)[..., None], c_ * np.clip(.92 + f * .25 + n5 * .2, .7, 1.15)[..., None], earth)
    yard = np.clip(town * ss(.3, .9, town) * (.36 + f * 1.0 + n5 * .8), 0, .75) * (1 - snow * .5); img = mix(img, earth, yard[..., None]); pave = np.broadcast_to(C(154, 142, 118), img.shape).copy()
    for k_, c_ in dict(taj=C(158, 149, 130), sybyr=C(122, 118, 88), terentau=C(140, 134, 126), shamshyraq=C(126, 122, 116), shol=C(224, 198, 154), kuldi=C(90, 80, 73), muztan=C(204, 211, 219), dala=C(182, 160, 122)).items(): pave[is_(k_)] = c_
    img = mix(img, pave * np.clip(.98 + f * .22 + n5 * .2, .75, 1.2)[..., None], np.clip(street * 1.25, 0, 1)[..., None] * .95)
    cav = np.clip((h - blur(h, 2.6)) * .10, -1, 1); img = img * (1 + cav * .16 * (1 - snow * .6) + n5 * .10 + f * .12)[..., None] * (1 + n3 * .22)[..., None]; img = np.where(land[..., None], img, mix(C(178, 168, 132), C(70, 84, 84), ss(2, 26, -h)[..., None]) * (1 + n5 * .25)[..., None]); under = (rv < .3) | (water > h); img = np.where((under & land)[..., None], img * .55 + C(48, 46, 34) * .45, img); cv2.imwrite(str(CACHE / "color.png"), np.clip(img, 0, 255).astype("u1")[..., ::-1]); say("бояу")
    # ---- орман тығыздығы: алыстан да, ағаш отырғызуға да
    dl = cv2.distanceTransform((water <= np.maximum(h, -50)).astype('u1'), cv2.DIST_L2, 5) / K; ok = land * (h > 1.6) * (1 - site) * (road > .75) * (rv > 1.1) * (dl > 1.3); lawn = land * (h > 1.3) * (1 - town) * (1 - np.clip(street * 1.4, 0, 1)) * (road > .42) * (rv > .4) * ss(.25, 1.1, dl)
    g = lambda lo, hi, q=n4: ss(lo, hi, q + n5 * .35); D = np.zeros(h.shape, "f4")
    for k, q in dict(sybyr=.55 + .45 * g(-.35, -.1), taj=g(.10, .24) * (field < .1) * .8, terentau=g(-.2, .1) * (1 - ss(430, 640, h + n5 * 90)) * (1 - ss(.8, 1.15, sl)), alyp=g(.08, .26) * .7 * (1 - giant * .92), shamshyraq=g(-.08, .18) * (1 - ss(.75, 1.15, sl)) * .9, tuman=g(-.05, .25) * .5, muztan=g(.02, .24) * (1 - ss(150, 330, h)) * (1 - ss(.6, .9, sl)) * .7, aral=g(-.12, .12) * (1 - ss(.8, 1.1, sl)), tylsym=g(.06, .24) * .75, pyraq=g(.16, .32) * .45, qus=.6 + .4 * g(-.4, -.15), griffin=g(.0, .22) * (1 - ss(.7, 1., sl)) * .7, ajdar=g(.02, .2) * (1 - ss(360, 560, h)) * (1 - ss(.7, 1., sl)) * .8, wyvern=g(.16, .36) * .25 * (1 - ss(.4, .7, sl)), kuldi=g(.2, .36) * .22 * (1 - ss(.5, .8, sl)) * (1 - near_l.clip(0, 1)), dala=g(.27, .4) * .3).items(): D = np.where(is_(k), q, D)
    D = D * ok * ss(1.5, 5, di); save("forest", D.astype("f4")); grass = lawn * (1 - rk) * (1 - snow) * (1 - sand) * (1 - scree) * (1 - np.isin(reg, [R["shol"], R["kuldi"]]) * .94) * (1 - gl) * (1 - near_l.clip(0, 1)); m8 = lambda *q: np.clip(np.dstack(q) * 255, 0, 255).astype("u1")
    A1 = m8(rk * land + (~land) * ss(.5, .9, sl), grass, np.maximum(sand, (~land) * 1.), snow); A2 = m8(blur(D, 1.5), np.clip(np.maximum(wet * .7, ss(2.5, -.5, rv)), 0, 1), lav, np.maximum(gl, 0)); save("m1", A1); save("m2", A2); save("sl", sl.astype("f4")); save("flow", (field > .3).astype("u1")); say("маска")
    # ---- жарық
    hs = cv2.resize(h, (W, H), interpolation=cv2.INTER_AREA).astype("f4"); th = np.radians(np.array([2, 4, 6.5, 9, 12, 15.5, 19, 23, 28, 34, 41, 50, 62, 75, 89.])); tilt = math.radians(33); E_ = np.stack([np.cos(th), np.sin(th) * math.sin(tilt), np.sin(th) * math.cos(tilt)], 1); W2 = E_ * [-1, 1, 1]; s_ = suns(np.maximum(hs, 0), MU, th, np.stack([E_, W2])); op = openness(np.maximum(hs, 0), MU); s_ = np.stack([blur(s_[0], .7), blur(s_[1], .7)]); L_ = np.dstack([s_[0] / (np.pi / 2), s_[1] / (np.pi / 2), op ** 1.25]); save("light", np.clip(L_ * 255, 0, 255).astype("u1")); say("көлеңке")
if __name__ == "__main__": main()
