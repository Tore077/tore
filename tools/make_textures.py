"""Жер, тас, құм, шырша бұтағы мен бұлт суреттерін есептеп шығарады: python3 tools/make_textures.py"""
import pathlib, numpy as np
from PIL import Image, ImageDraw, ImageFilter
OUT = pathlib.Path(__file__).parent.parent / "textures"; OUT.mkdir(exist_ok=True)
N = 1024; rng = np.random.default_rng(3)

def noise(beta, lo=1, hi=N // 2, stretch=(1, 1)):
    """Жиектері түйісетін шу: спектрі 1/f^beta."""
    f = np.fft.fft2(rng.normal(size=(N, N)))
    y, x = np.meshgrid(np.fft.fftfreq(N) * N * stretch[0], np.fft.fftfreq(N) * N * stretch[1], indexing="ij")
    r = np.hypot(x, y); r[0, 0] = 1
    f *= np.where((r >= lo) & (r <= hi), r ** -beta, 0)
    v = np.fft.ifft2(f).real; v -= v.min(); return v / v.max()

def cells(n, second=False):
    """Жарықшақ пен қиыршық тасқа керек ұяшықтар."""
    p = rng.random((n, 2)) * N; best = np.full((N, N), 1e9); sec = best.copy()
    yy, xx = np.mgrid[0:N, 0:N]
    idx = np.zeros((N, N), int)
    for i, (a, b) in enumerate(p):
        dy = np.abs(yy - a); dx = np.abs(xx - b); d = np.hypot(np.minimum(dy, N - dy), np.minimum(dx, N - dx))
        closer = d < best; sec = np.where(closer, best, np.minimum(sec, d)); idx = np.where(closer, i, idx); best = np.minimum(best, d)
    return best, sec, idx

def ramp(h, stops):
    ks = [s[0] for s in stops]; cs = np.array([[int(s[1][i:i + 2], 16) for i in (0, 2, 4)] for s in stops], float)
    return np.stack([np.interp(h, ks, cs[:, c]) for c in range(3)], -1)

def save(name, rgb, h, bump):
    Image.fromarray(np.clip(rgb, 0, 255).astype("u1")).save(OUT / f"{name}_c.jpg", quality=90, subsampling=0)
    gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * bump; gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * bump
    n = np.stack([-gx, gy, np.ones_like(h)], -1); n /= np.linalg.norm(n, axis=-1, keepdims=True)
    # Көк арнада тегістік емес, биіктік тұрады: шейдер z-ті өзі есептейді
    Image.fromarray(np.dstack([(n[..., :2] * .5 + .5) * 255, h * 255]).astype("u1")).save(OUT / f"{name}_n.png", optimize=True)

def norm(v): v = v - v.min(); return v / v.max()

def rock():
    ridge = 1 - np.abs(noise(1.35, 2) * 2 - 1); ridge = norm(ridge) ** 3
    facet = cells(120)[2]; tone = rng.random(120)[facet]
    layers = noise(1.6, 1, 200, (.25, 3))
    h = norm(noise(1.5) * 1.4 + noise(1.0, 12) * .4 - ridge * .35 + tone * .1 + layers * .6)
    c = ramp(norm(h * .75 + layers * .45), [(0, "26241f"), (.35, "524e46"), (.6, "77726a"), (.85, "989286"), (1, "b3aea2")])
    moss = np.clip((noise(1.7) - .58) * 5, 0, 1)[..., None] * .45
    c = c * (1 - moss) + ramp(noise(.8), [(0, "3a4022"), (1, "7a7a45")]) * moss
    save("rock", c * (1 - .45 * ridge[..., None]), h, 26)

def wood():
    g = noise(1.3, 1, N // 2, (.12, 6)); f = noise(.8, 6, N // 2, (.06, 5)); h = norm(g + f * .7)
    save("wood", ramp(h, [(0, "221811"), (.4, "4f3b2a"), (.75, "7a6049"), (1, "9d846a")]), h, 14)

def soil():
    d, s, i = cells(900); stone = np.clip(1 - d / (5 + 9 * rng.random(900)[i]), 0, 1) ** .6 * (rng.random(900)[i] > .55)
    base = noise(1.35); h = norm(base * .9 + noise(.7, 40) * .25 + stone * .7)
    c = ramp(norm(base + noise(.5, 60) * .5), [(0, "33291f"), (.5, "5b4a37"), (1, "85704f")])
    c = np.where(stone[..., None] > .05, ramp(rng.random(900)[i], [(0, "5d5850"), (1, "9a9284")]) * (.55 + .45 * stone[..., None]), c)
    save("soil", c, h, 18)

def turf():
    im = Image.new("RGB", (N, N), "#39401f"); hm = Image.new("L", (N, N), 0); a = ImageDraw.Draw(im); b = ImageDraw.Draw(hm)
    pal = ["4b5628", "5a6630", "6d7638", "7f8244", "8f8a50", "44502a", "9a8e58", "37421f"]
    for k in range(26000):
        x, y = rng.random(2) * N; t = rng.random() * 6.283; l = rng.uniform(9, 30); z = k / 26000
        q = np.array([[0, 0], [np.cos(t) * l * .5, np.sin(t) * l * .5], [np.cos(t + .35) * l, np.sin(t + .35) * l]]) + [x, y]
        col = np.array([int(pal[rng.integers(8)][i:i + 2], 16) for i in (0, 2, 4)]) * (.5 + .55 * z)
        for ox in (-N, 0, N):
            for oy in (-N, 0, N):
                if -40 < x + ox < N + 40 and -40 < y + oy < N + 40:
                    p = [tuple(v + [ox, oy]) for v in q]; a.line(p, tuple(int(v) for v in col), 2); b.line(p, int(60 + 195 * z), 2)
    h = np.asarray(hm.filter(ImageFilter.GaussianBlur(.8)), float) / 255
    c = np.asarray(im, float); lum = c.mean(-1, keepdims=True)
    hue = np.asarray(im.filter(ImageFilter.GaussianBlur(5)), float); hue /= hue.mean(-1, keepdims=True)
    c = lum * hue * (.78 + .44 * noise(1.8))[..., None]     # тал-талдың жарығы бөлек, түсі ортақ
    save("turf", c, h, 5)

def sand():
    y = np.mgrid[0:N, 0:N][0] / N; w = noise(1.9, 1, 12)
    ripple = .5 + .5 * np.sin(2 * np.pi * (y * 22 + w * 5)); h = norm(ripple * .5 + noise(1.4) * .8 + noise(.2, 100) * .12)
    d, s, i = cells(260); peb = np.clip(1 - d / (3 + 8 * rng.random(260)[i]), 0, 1) ** .6 * (rng.random(260)[i] > .7)
    c = ramp(norm(h + noise(.1, 100) * .25), [(0, "8c7a5c"), (.5, "b19c78"), (1, "cdbb96")])
    c = np.where(peb[..., None] > .05, ramp(rng.random(260)[i], [(0, "5f5a52"), (1, "a79d8c")]), c)
    save("sand", c, norm(h + peb * .6), 9)

def branch():
    S = 512; im = Image.new("RGBA", (S, S), (38, 48, 30, 0)); a = ImageDraw.Draw(im)
    def twig(x, y, t, l, w):
        n = int(l / 3)
        for i in range(n):
            u = i / n; px = x + np.cos(t) * l * u; py = y + np.sin(t) * l * u
            for s in (-1, 1):
                nl = rng.uniform(15, 27) * (1 - u * .45); an = t + s * rng.uniform(.55, 1.05); g = rng.uniform(.6, 1.15) * (.72 + .4 * u)
                a.line([(px, py), (px + np.cos(an) * nl, py + np.sin(an) * nl)], (int(50 * g), int(70 * g), int(44 * g), 255), 2)
        a.line([(x, y), (x + np.cos(t) * l, y + np.sin(t) * l)], (58, 44, 32, 255), w)
    for i in range(11):
        y = 500 - i * 42; l = 215 * (1 - i / 12.5) + 24
        for s in (-1, 1): twig(256, y, -np.pi / 2 + s * rng.uniform(.95, 1.2), l * rng.uniform(.85, 1.05), 3)
    twig(256, 508, -np.pi / 2, 480, 6)
    im.save(OUT / "branch.png", optimize=True)

def scale():
    """Айдаһар қабыршағы: дөңес ұяшықтар."""
    d, q, i = cells(420); tone = rng.random(420)[i]; edge = np.clip((q - d) / 13, 0, 1)
    h = norm(edge ** .55 * .8 + tone * .15 + noise(1.1, 10) * .22)
    save("scale", ramp(norm(h * .7 + noise(1.6) * .5), [(0, "5a564f"), (.45, "a39d92"), (1, "e8e2d6")]), h, 11)

def weave():
    """Қолдан тоқылған мата."""
    y, x = np.mgrid[0:N, 0:N] / N * 2 * np.pi; w = noise(1.7, 1, 40) * .9
    a = np.sin(x * 96 + w * 3) ; b = np.sin(y * 96 + w * 3); k = (np.floor(x / 2 / np.pi * 96) + np.floor(y / 2 / np.pi * 96)) % 2
    h = norm(np.where(k > 0, np.abs(a), np.abs(b)) * .6 + noise(1.0, 8) * .5 + noise(1.7) * .7)
    save("weave", ramp(h, [(0, "706a62"), (.5, "b9b2a8"), (1, "eee8de")]), h, 6)

def leaves():
    """Бұтаға керек жапырақ шоғыры."""
    S = 512; im = Image.new("RGBA", (S, S), (44, 62, 34, 0)); a = ImageDraw.Draw(im)
    for k in range(230):
        r = (rng.random() ** .6) * 205; th = rng.random() * 6.283; x, y = 256 + np.cos(th) * r, 256 + np.sin(th) * r
        t = th + rng.normal() * .7; l = rng.uniform(34, 58); w = l * .36; g = rng.uniform(.62, 1.12) * (.7 + .45 * k / 230)
        d = np.array([np.cos(t), np.sin(t)]); n = np.array([-d[1], d[0]])
        pts = [tuple(np.array([x, y]) + d * l * u + n * w * np.sin(np.pi * u ** .8) * s) for s in (1, -1) for u in (np.linspace(0, 1, 9) if s > 0 else np.linspace(1, 0, 9))]
        a.polygon(pts, (int(66 * g), int(92 * g), int(48 * g), 255)); a.line([(x, y), tuple(np.array([x, y]) + d * l * .92)], (int(88 * g), int(116 * g), int(64 * g), 255), 2)
    im.save(OUT / "leaves.png", optimize=True)

def puff():
    S = 256; global N; keep, N = N, S; v = norm(noise(1.9) * .75 + noise(1.3, 5) * .25); N = keep
    y, x = np.mgrid[0:S, 0:S] / (S - 1) * 2 - 1; r = np.hypot(x, y)
    a = np.clip((1 - r) * 2.6 - (1 - v) * 1.15, 0, 1); a = a * a * (3 - 2 * a) * np.clip((1 - r) * 6, 0, 1)
    Image.fromarray((np.dstack([np.full((S, S, 3), 1.) * (.35 + .65 * v)[..., None], a]) * 255).astype("u1")).save(OUT / "puff.png", optimize=True)

def clouds():
    """Аспан мен дауылға керек төрт түрлі шу."""
    ch = [noise(1.75), noise(1.35, 3), 1 - np.abs(noise(1.6) * 2 - 1), noise(1.1, 8)]
    Image.fromarray((np.dstack([norm(c) for c in ch[:3]]) * 255).astype("u1")).save(OUT / "clouds.png", optimize=True)

if __name__ == "__main__":
    import sys
    for f in sys.argv[1:] or ["rock", "wood", "soil", "turf", "sand", "scale", "weave", "branch", "leaves", "puff", "clouds"]: globals()[f]()
