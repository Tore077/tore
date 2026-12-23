"""Тері, жүн, мата, былғары текстуралары (tiles.py сияқты RGBA: нормаль, биіктік, жарықтық)."""
from tiles import *
def scale_tile(cols, rows, seed, jit=.12):
    """Қабыршақ: бірінің үстіне бірі жатқан қатарлар."""
    r = np.random.default_rng(seed); y, x = np.mgrid[0:N, 0:N].astype("f4") / N; x = (x + pn(5, seed + 1, 3) * .010) % 1; y = (y + pn(5, seed + 2, 3) * .010) % 1; H_ = np.zeros((N, N), "f4") - 1; L = np.zeros((N, N), "f4"); lum = r.random((rows, cols)).astype("f4"); sz = r.uniform(1 - jit, 1 + jit, (rows, cols)).astype("f4")
    for d in (2, 1, 0, -1):
        rw = np.floor(y * rows).astype(int) + d; off = (rw % 2) * .5; cx = x * cols - off
        for e in (-1, 0, 1):
            cc = np.floor(cx).astype(int) + e; u = cx - cc - .5; v = y * rows - rw; k = rw % rows, cc % cols; s = sz[k]; w = np.sqrt(np.clip(1 - (u / (.62 * s)) ** 2, 0, 1)); tip = 1.45 * s * w ** .8; ok = (v > -.2) & (v < tip) & (np.abs(u) < .62 * s); q = v / np.maximum(tip, .01); h = (-d * .0 + q * .55 + .35 * (1 - (np.abs(u) / (.62 * s)) ** 2) - .5 * ss(.86, 1, q) + .10 * (1 - np.abs(u) * 9).clip(0, 1)); z = h + (-rw + np.floor(y * rows)) * -.0; t = ok & (H_ < 0) if d != 2 else ok
            t = ok & ((H_ < -.5) | (v / 3 + .001 > 9)); H_ = np.where(t, h, H_); L = np.where(t, lum[k], L)
    return np.maximum(H_, 0), L
def main():
    h, l = scale_tile(22, 30, 3); h2 = h + pn(60, 5, 3) * .05 + pn(6, 6, 3) * .2; sc = pack("scales", h2, l * .6 + h * .9 + pn(5, 7, 4) * .5, 5.5)
    z = np.zeros((N, N), "f4"); c = np.full((N, N), .3, "f4"); r = np.random.default_rng(6); H3, L3 = np.pad(z, 96, "wrap"), np.pad(c, 96, "wrap")
    for i in range(30000): x, y, a, l_ = r.uniform(96, N + 96), r.uniform(96, N + 96), 1.57 + r.normal(0, .22), r.uniform(20, 56); q = .2 + .8 * i / 30000; g = float(r.uniform(.2, 1)); p, e = (int(x), int(y)), (int(x + math.cos(a) * l_), int(y + math.sin(a) * l_)); cv2.line(H3, p, e, q, 2); cv2.line(L3, p, e, g * (.6 + .4 * q), 2)
    f = lambda A_: A_[96:N + 96, 96:N + 96].copy(); fur = pack("fur", f(H3) + pn(5, 11, 3) * .4, f(L3) + pn(4, 12, 4) * .3, 1.1); y, x = np.mgrid[0:N, 0:N].astype("f4") / N; w = pn(6, 21, 3) * .004; a, b = np.sin((x + w) * 6.2832 * 90), np.sin((y + w) * 6.2832 * 90); ch = ((np.floor(x * 90) + np.floor(y * 90)) % 2); wv = np.where(ch > 0, np.abs(a), np.abs(b)); cloth = pack("cloth", wv * .5 + pn(7, 22, 5) * 1.2, wv * .3 + pn(5, 23, 6) * .9 + pn(128, 24, 1) * .3, 2.4)
    f1, f2, k = cells(46, 31, .05); lea = pack("leather", ss(0, .3, f2 - f1) * .5 + pn(7, 32, 5) * .9 - ss(.35, .5, pn(5, 33, 4, True)) * .3, pn(6, 34, 6) * 1.2 + ss(0, .3, f2 - f1) * .25, 4.2)
    f1, f2, k = cells(7, 41, .12); vein = np.minimum(ss(0, .10, f2 - f1), 1); f3, f4, _ = cells(23, 42, .10); v2 = ss(0, .12, f4 - f3); web = pack("web", -(1 - vein) * .9 - (1 - v2) * .35 + pn(9, 43, 5) * .6, vein * .7 + v2 * .35 + pn(6, 44, 5) * .5, 4.5)
    wd = pn(3, 51, 5); g_ = np.sin((x + wd * .05) * 6.2832 * 26 + wd * 5) * .5 + np.roll(pn(64, 52, 2), 0, 0) * 0; pl = (x * 8) % 1; gap = np.minimum(ss(0, .035, pl), ss(1, .965, pl)); br = (np.floor(x * 8) * 37.7) % 1; wood = pack("wood", gap * 1.4 + g_ * .16 + pn(8, 53, 5) * .25, br * .5 + g_ * .22 + pn(4, 54, 6) * .5 + gap * .6, 3.6)
    rw = np.floor(y * 14); ox = (x * 7 + (rw % 2) * .5 + pn(6, 61, 2) * .06); by = (y * 14 + pn(6, 62, 2) * .10) % 1; bx = ox % 1; id_ = (rw * 13.7 + np.floor(ox) % 7 * 5.3) % 1; e = np.minimum(np.minimum(ss(0, .05, bx), ss(1, .95, bx)), np.minimum(ss(0, .09, by), ss(1, .91, by))); brick = pack("wall", e * 1.0 + pn(24, 63, 5) * .45 + id_ * .30, e * .55 + id_ * .75 + pn(9, 64, 6) * .55, 4.8)
    rw = np.floor(y * 16); ox = x * 14 + (rw % 2) * .5; by = (y * 16) % 1; bx = ox % 1; id_ = (rw * 7.31 + np.floor(ox) % 14 * 3.77) % 1; roof = pack("roof", (by * .9 + id_ * .25) * np.minimum(ss(0, .06, bx), ss(1, .94, bx)) - ss(.94, 1, by) * .8 + pn(20, 71, 4) * .15, id_ * .8 + by * .35 + pn(7, 72, 6) * .6, 4.2); say("тері")
    T = [sc, fur, cloth, lea, web, wood, brick, roof]; from PIL import Image; Image.fromarray(np.vstack([np.hstack(T[i:i + 2]) for i in range(0, 8, 2)]), "RGBA").save(DATA / "skins.webp", quality=92, alpha_quality=92, method=4, exact=True); S = []
    for t in T: n = t[..., :2] / 255. * 2 - 1; nz = np.sqrt(np.clip(1 - (n ** 2).sum(-1), 0, 1)); s = np.clip(n[..., 0] * -.5 + n[..., 1] * -.5 + nz * .7, 0, 1.3); S.append(np.clip(t[..., 3] * s, 0, 255).astype("u1")[:512, :512])
    cv2.imwrite("/tmp/skins.png", np.vstack([np.hstack(S[:4]), np.hstack(S[4:])])); say("дайын")
if __name__ == "__main__": main()
