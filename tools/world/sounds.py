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
