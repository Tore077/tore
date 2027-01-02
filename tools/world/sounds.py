"""Сыртқы әлемнің дыбыстары (бәрі синтезделген): қанат, теңіз, орман, түн, дауыл, айдаһар дауысы."""
import wave, numpy as np
from common import DATA, say
R = 32000; rng = np.random.default_rng(3)
def save(n, x, g=.8): x = np.asarray(x, float); x = x / (np.abs(x).max() + 1e-9) * g; w = wave.open(str(DATA / f"{n}.wav"), "wb"); w.setnchannels(1); w.setsampwidth(2); w.setframerate(R); w.writeframes((x * 32767).astype("<i2").tobytes()); w.close(); say(n, round(len(x) / R, 1), "с")
t = lambda s: np.arange(int(R * s)) / R
def band(s, lo, hi, roll=1.):
    n = int(R * s); f = np.fft.rfft(rng.normal(size=n)); q = np.fft.rfftfreq(n, 1 / R); f *= np.exp(-(np.log2((q + 1) / np.sqrt(lo * hi)) / (np.log2(hi / lo) / 2)) ** 2) * (q + 1) ** -(roll - 1); y = np.fft.irfft(f, n); return y / np.abs(y).max()
def loop(x, s=1.): n = int(R * s); k = np.linspace(0, 1, n); y = x[n:].copy(); y[-n:] = y[-n:] * np.sqrt(1 - k) + x[:n] * np.sqrt(k); return y
x = t(.75); e = np.minimum(x / .07, 1) * np.exp(-np.maximum(x - .07, 0) * 8.5); save("flap", band(.75, 55, 260, 1.4) * e + band(.75, 300, 1400) * e ** 2.2 * .35 + band(.75, 1500, 5200) * np.exp(-((x - .10) / .05) ** 2) * .10)
s = 14; x = t(s + 1); a = .45 + .55 * np.clip(np.sin(2 * np.pi * x / 5.) ** 3, 0, 1) + .35 * np.clip(np.sin(2 * np.pi * x / 7.5 + 1) ** 3, 0, 1); save("sea", loop(band(s + 1, 90, 900, 1.2) * a + band(s + 1, 1200, 6000) * a ** 2.5 * .22), .7)
y = band(17, 260, 1500, 1.1) * (.10 + .06 * np.sin(2 * np.pi * t(17) / 8))
for _ in range(46):
    p = rng.uniform(.3, 15.4); f0 = rng.uniform(2300, 5200); n = rng.integers(2, 7); d = rng.uniform(.05, .13); vol = rng.uniform(.04, .30) ** 1.2
    for j in range(n): i = int((p + j * d * rng.uniform(1.05, 1.5)) * R); u = t(d * .8); f = f0 * (1 + .18 * np.sin(np.pi * u / u[-1] * rng.uniform(.6, 1.6)) * rng.choice([-1, 1])); c = np.sin(2 * np.pi * np.cumsum(f) / R) * np.sin(np.pi * u / u[-1]) ** 1.5 * vol; y[i:i + len(c)] += c[:max(0, len(y) - i)]
save("birds", loop(y), .5)
x = t(11); y = band(11, 200, 900, 1.2) * .05
for f, r, v in ((4300, 2.7, .30), (3900, 2.2, .20), (4750, 3.4, .16)): g = (np.sin(2 * np.pi * r * x + f) > .15) * (.5 + .5 * np.sin(2 * np.pi * 38 * x)); g = np.convolve(g, np.ones(60) / 60, "same"); y += np.sin(2 * np.pi * f * x) * g * v * (.7 + .3 * np.sin(2 * np.pi * x / 5.5 + r))
save("night", loop(y), .4)
x = t(19); y = band(19, 45, 420, 1.35) * (.55 + .25 * np.sin(2 * np.pi * x / 6.)) + band(19, 900, 5200) * .16
for p in (2.2, 7.6, 12.1): i = int(p * R); u = t(5.); c = band(5., 28, 190, 1.6) * np.exp(-u * .75) * (1 + 2.2 * np.exp(-u * 7)) + band(5., 300, 2400) * np.exp(-u * 11) * .5; y[i:i + len(c)] += c * 1.5
save("storm", loop(y), .85)
x = t(2.6); f = 62 + 34 * np.exp(-((x - .7) / .5) ** 2) + 5 * np.sin(2 * np.pi * 7 * x); ph = 2 * np.pi * np.cumsum(f) / R; y = sum(np.sin(k * ph + rng.uniform(0, 6)) * a for k, a in enumerate([1, .9, .8, .62, .55, .4, .33, .26, .2, .16, .12], 1)); y = np.tanh(y * 1.4) * (1 + .5 * np.sin(2 * np.pi * 27 * x)); en = np.minimum(x / .22, 1) * np.clip((2.6 - x) / 1.3, 0, 1) ** 1.2; save("roar2", y * en + band(2.6, 200, 2600) * en * .8, .9)
x = t(5); y = band(5, 60, 700, 1.2) * (1 + .4 * band(5, 6, 22)) + band(5, 800, 5000) * .3 * (1 + .8 * band(5, 10, 40)); save("flame", loop(y, .6), .8)
#  айдаһарлардың даусы: әр түрдікі бөлек. f0: тамақ үні, tr: діріл, шу: демі
def voice(n, s, f, amps, tr, air, lo, hi, drive=1.4, up=.25, down=.45, ex=None):
    x = t(s); u = x / s; fq = np.interp(u, np.linspace(0, 1, len(f)), f) * (1 + .012 * np.sin(2 * np.pi * 5.3 * x)); ph = 2 * np.pi * np.cumsum(fq) / R; y = sum(np.sin(k * ph + rng.uniform(0, 6)) * a for k, a in enumerate(amps, 1)); y = np.tanh(y * drive) * (1 + tr[1] * np.sin(2 * np.pi * tr[0] * x)); en = np.minimum(u / up, 1) ** 1.2 * np.clip((1 - u) / down, 0, 1) ** 1.3; y = y * en + band(s, lo, hi) * en * air
    if ex is not None: y = y + ex(x, en)
    d = int(.19 * R); z = np.concatenate([y, np.zeros(int(1.4 * R))])                 # таудан қайтқан жаңғырық
    for k, g in ((1, .34), (2, .20), (3.4, .12), (5, .07)): i = int(d * k); z[i:i + len(y)] += y[:len(z) - i] * g
    save("v_" + n, z, .9)
voice("ice", 3.4, [150, 310, 285, 190, 120], [1, .35, .6, .2, .35, .1, .2], (11, .15), .35, 1500, 7000, 1.0, ex=lambda x, en: sum(np.sin(2 * np.pi * f * x + p) * np.exp(-((x - c) / .5) ** 2) * .10 for f, p, c in ((2310, 0, 1.1), (3170, 1, 1.5), (4280, 2, 1.9), (2750, 3, 2.3))))
voice("stone", 4.2, [30, 38, 34, 26], [1, .95, .9, .8, .7, .6, .5, .4, .35, .3, .2, .2, .15], (17, .55), .9, 60, 420, 1.8, .35, .5)
voice("fire", 3.0, [58, 108, 92, 70, 48], [1, .9, .85, .7, .6, .5, .4, .35, .3, .24, .2, .15, .12], (29, .6), 1.1, 250, 3200, 2.2, .12, .55, ex=lambda x, en: band(3.0, 900, 5000) * en * (rng.random(len(x)) > .993).astype(float).cumsum() % .4 * .5)
voice("wood", 2.6, [420, 560, 470, 620, 380], [1, .12, .22, .05], (7, .12), .22, 500, 2600, .8, .3, .5)
voice("steppe", 3.8, [82, 124, 165, 164, 124], [1, .8, .95, .5, .6, .3, .35, .2, .15], (5.5, .10), .30, 300, 1800, 1.1, .3, .4)
voice("ulan", 3.6, [52, 70, 64, 46], [1, .9, .6, .55, .4, .3, .2, .12], (13, .25), .4, 90, 900, 1.3, .3, .5)
x = t(13); y = sum(np.sin(2 * np.pi * f * x + p + .6 * np.sin(2 * np.pi * r * x)) * a * (.6 + .4 * np.sin(2 * np.pi * x / q + p)) for f, p, a, r, q in ((49, 0, 1, .13, 6), (73.5, 1, .7, .11, 4), (98.3, 2, .5, .17, 3), (147, 3, .22, .19, 12), (196.6, 4, .12, .23, 6))); save("hum", loop(y + band(13, 60, 260, 1.3) * .5), .8)
# Тұяқ: hoof0..2 шөп пен топырақта (бәсең дүрс, сәл сыбдыр), klok0..2 тақтай мен таста
for i in range(3):
    x = t(.30); f = 52 + 62 * np.exp(-x / (.016 + .004 * i)); y = np.sin(2 * np.pi * np.cumsum(f) / R) * np.exp(-x * (21 + 3 * i)) + band(.30, 110, 620) * np.exp(-x * 46) * .75 + band(.30, 1400, 6000) * np.exp(-((x - .022) / .03) ** 2) * .10; save(f"hoof{i}", y * np.minimum(x / .002, 1), .85)
    x = t(.22); g0 = (760, 690, 830)[i]; y = sum(np.sin(2 * np.pi * g0 * m * x + m) * a * np.exp(-x * d) for m, a, d in ((1, 1, 62), (1.52, .55, 80), (2.31, .35, 110), (.34, .8, 42))) + band(.22, 900, 4200) * np.exp(-x * 150) * .8; save(f"klok{i}", y * np.minimum(x / .001, 1), .7)
