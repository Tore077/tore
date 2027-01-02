"""Орман: әр ағаштың орны, түрі, бойы, реңкі. 320 м шаршылармен сақталады."""
from common import *
import struct, zlib
KINDS = ["oak", "ash", "aspen", "pine", "giant", "dead"]; O, S, B, P, G, D = range(6)
#            реңк: 0 өз түсі, 1 қою, 2 қайың жасыл, 3 алтын, 4 көгілдір-жасыл, 5 күлгін, 6 құрғақ, 7 қарлы, 8 күйген, 9 құлпырған
MIX = dict(sybyr=(8.4, [(O, .44, 1.45, (0, 1)), (S, .40, 1.4, (1, 0)), (B, .16, 1.35, (2,))]), taj=(9.2, [(O, .55, 1.05, (0, 9)), (S, .25, 1., (9, 0)), (B, .20, 1., (3, 2))]), terentau=(7.6, [(P, 1., 1.05, (1, 0))]), alyp=(8.6, [(P, .4, .95, (0,)), (B, .4, 1., (3,)), (O, .2, .9, (6, 0))]), shamshyraq=(8.2, [(P, .45, .95, (0, 1)), (B, .35, .95, (2,)), (S, .2, .8, (0,))]),
    tuman=(10.5, [(D, .72, .85, (0,)), (S, .28, .62, (6, 1))]), muztan=(8.2, [(P, 1., .85, (7,))]), aral=(8.4, [(S, .6, .85, (9,)), (O, .4, .85, (9, 0))]), tylsym=(9.0, [(S, .6, 1.05, (4,)), (O, .4, 1.1, (4, 9))]), pyraq=(9.5, [(S, 1., .72, (5,))]), qus=(14.0, [(S, .5, 1.3, (1, 9)), (O, .5, 1.35, (1,))]), griffin=(8.4, [(P, .8, .6, (0, 6)), (O, .2, .5, (6,))]), ajdar=(8.2, [(P, .8, .95, (1,)), (D, .2, .8, (0,))]), wyvern=(11.0, [(D, .35, .55, (0,)), (O, .65, .42, (6,))]), kuldi=(12.0, [(D, 1., .75, (8,))]), dala=(9.5, [(B, 1., .8, (3,))]))
def main():
    h, F, reg, di, sl = load("h"), load("forest"), load("reg"), load("di2"), load("sl"); info = json.loads((CACHE / "info.json").read_text()); rng = np.random.default_rng(9); al = []
    def put(X, Y, k, s, t): al.append(np.stack([X, Y, np.full(len(X), k, "f8") if np.isscalar(k) else k, s, t], 1))
    pick = lambda a, X, Y: a[np.clip((Y * K).astype(int), 0, H * K - 1), np.clip((X * K).astype(int), 0, W * K - 1)]
    for r, (gap, mixv) in MIX.items():
        m = reg == R[r]; ys, xs = np.nonzero(m[::8, ::8]); y0, y1, x0, x1 = ys.min() * 4, ys.max() * 4 + 4, xs.min() * 4, xs.max() * 4 + 4; g = gap / MU; ny, nx = int((y1 - y0) / g), int((x1 - x0) / g); yy, xx = np.mgrid[0:ny, 0:nx]; X = (x0 + (xx + .5 * (yy % 2) + rng.uniform(-.36, .36, xx.shape)) * g).ravel(); Y = (y0 + (yy + rng.uniform(-.36, .36, xx.shape)) * g).ravel(); ok = (X > 0) & (X < W - 1) & (Y > 0) & (Y < H - 1); X, Y = X[ok], Y[ok]; f = pick(F, X, Y) * (pick(reg, X, Y) == R[r]); z = pick(h, X, Y); u = rng.random(len(X)); k_ = 1. if r != "qus" else .34; q = (u < f * k_) & (z > 1.5); X, Y = X[q], Y[q]; n = len(X); c = rng.random(n); acc = 0; K_, S_, T_ = np.zeros(n), np.zeros(n), np.zeros(n); grp = pick(load("n5") if False else F, X, Y)
        for k, w, s, ts in mixv: e = (c >= acc) & (c < acc + w); acc += w; K_[e] = k; S_[e] = s * np.clip(rng.normal(1, .17, e.sum()), .55, 1.5); T_[e] = rng.choice(ts, e.sum())
        put(X, Y, K_, S_, T_); say(r, n)
    m = reg == R["qus"]; g = 5.6; ys, xs = np.nonzero(m[::8, ::8]); yy, xx = np.mgrid[ys.min() * 4:ys.max() * 4:g, xs.min() * 4:xs.max() * 4:g]; X, Y = (xx + rng.uniform(-1.7, 1.7, xx.shape)).ravel(), (yy + rng.uniform(-1.7, 1.7, xx.shape)).ravel(); q = (pick(F, X, Y) > .35) & (pick(reg, X, Y) == R["qus"]) & (pick(di, X, Y) > 4) & (pick(sl, X, Y) < .6); X, Y = X[q], Y[q]; put(X, Y, G, rng.uniform(.78, 1.25, len(X)), rng.choice([1, 0], len(X))); say("алып ағаш", len(X))
    if (CACHE / 'extra.npy').exists(): e = np.load(CACHE / 'extra.npy'); put(e[:, 0], e[:, 1], e[:, 2], e[:, 3], e[:, 4]); say('қаладағы ағаш', len(e))
    a = np.vstack(al); X, Y, k, s, t = a.T; zz = cv2.remap(h, (X * K - .5).astype("f4").reshape(1, -1), (Y * K - .5).astype("f4").reshape(1, -1), cv2.INTER_LINEAR) if len(X) < 32000 else np.concatenate([cv2.remap(h, (X[i:i + 30000] * K - .5).astype("f4").reshape(1, -1), (Y[i:i + 30000] * K - .5).astype("f4").reshape(1, -1), cv2.INTER_LINEAR).ravel() for i in range(0, len(X), 30000)]); zz = zz.ravel(); n = len(X); yaw = np.round(rng.random(n) * 64) / 64 * 6.2832; q16 = lambda v, d: np.round(v * d) / d; f = np.zeros((n, 16), "<f4"); s = q16(s, 32); f[:, 0] = f[:, 5] = f[:, 10] = s; f[:, 3] = q16(X * MU - 16500, 8); f[:, 7] = q16(zz - .25 - s * .2, 16); f[:, 11] = q16(Y * MU - 8000, 8); f[:, 12] = k; f[:, 13] = q16(yaw, 64); f[:, 14] = t; f[:, 15] = rng.integers(0, 2, n)
    cw, ch = math.ceil(W / 32), math.ceil(H / 32); cx, cy = (X / 32).astype(int), (Y / 32).astype(int); cell = cy * cw + cx; od = np.argsort(cell, kind="stable"); f = f[od]; cnt = np.bincount(cell, minlength=cw * ch); st = np.concatenate([[0], np.cumsum(cnt)]); blob, head = bytearray(), []
    for i in range(cw * ch):
        if cnt[i]: z = zlib.compress(f[st[i]:st[i + 1]].tobytes(), 9); head += [len(blob), len(z), int(cnt[i])]; blob += z
        else: head += [0, 0, 0]
    (DATA / "forest.dat").write_bytes(struct.pack(f"<{len(head)}i", *head) + bytes(blob)); say("барлығы", n, "ағаш,", round(len(blob) / 1e6, 1), "МБ, ең тығыз шаршыда", int(cnt.max()))
if __name__ == "__main__": main()
