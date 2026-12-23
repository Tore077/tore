"""Ойынның барлық дыбысын синтездейді: python3 tools/make_sounds.py"""
import wave, pathlib, numpy as np
R = 22050; out = pathlib.Path(__file__).parent.parent / "sounds"; rng = np.random.default_rng(7)
def save(n, x, gain=.8):
    x = np.asarray(x); x = x / (abs(x).max() + 1e-9) * gain
    with wave.open(str(out / f"{n}.wav"), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(R); w.writeframes((x * 32767).astype("<i2").tobytes())
t = lambda s: np.arange(int(R * s)) / R
def band(s, lo, hi):
    n = int(R * s); f = np.fft.rfft(rng.normal(size=n)); q = np.fft.rfftfreq(n, 1 / R)
    f *= np.exp(-((np.log2((q + 1) / np.sqrt(lo * hi))) / (np.log2(hi / lo) / 2)) ** 2); y = np.fft.irfft(f, n); return y / abs(y).max()
def sweep(s, a, b): x = t(s); return np.sin(2 * np.pi * np.cumsum(np.geomspace(a, b, len(x))) / R)
def string(f, s, bow=.12):  # қобызға ұқсас ысқыш үні
    x = t(s); vib = 1 + .006 * np.sin(2 * np.pi * 5.2 * x) * np.minimum(x / .6, 1); ph = 2 * np.pi * np.cumsum(f * vib) / R
    y = sum(np.sin(k * ph) * a for k, a in enumerate([1, .7, .55, .3, .28, .12, .1], 1)); y += band(s, 900, 2600) * .12
    return y * np.minimum(x / bow, 1) * np.minimum((s - x) / .35, 1)
x = t(8); w = band(8, 180, 700); save("wind", w * (1 + .5 * np.sin(2 * np.pi * x / 8) + .3 * np.sin(2 * np.pi * x * 3 / 8)), .5)
def song(notes, beat, drone, total):
    y = np.zeros(int(R * total)); p = 0
    for semi, b in notes:
        if semi is not None:
            s = string(146.8 * 2 ** (semi / 12), b * beat * 1.15); i = int(p * R); idx = (np.arange(len(s)) + i) % len(y); np.add.at(y, idx, s)
        p += b * beat
    x = t(total); fd = round(drone * total) / total
    y += .5 * (np.sin(2 * np.pi * fd * x) + .5 * np.sin(4 * np.pi * fd * x)) * (1 + .2 * np.sin(2 * np.pi * x * 4 / total))
    for d, a in ((.31, .35), (.57, .2)): y += np.roll(y, int(d * R)) * a
    return y
save("calm", song([(0,3),(3,1),(5,3),(3,1),(7,4),(5,2),(3,2),(0,3),(-2,1),(-5,4),(None,2),(0,2),(3,2),(5,1),(7,1),(10,4),(7,2),(5,2),(3,3),(0,1),(0,4),(None,2)], .6, 73.4, 30), .5)
b = song([(0,1),(0,1),(3,1),(0,1),(5,1),(3,1),(0,2),(0,1),(0,1),(7,1),(5,1),(3,1),(5,1),(-2,2)] * 2, .3, 73.4, 9.6)
for i in range(32):
    h = t(.25); d = np.sin(2 * np.pi * np.cumsum(55 + 90 * np.exp(-h * 30)) / R) * np.exp(-h * 14) * (3.2 if i % 4 == 0 else 1.6 if i % 4 != 1 else .5)
    k = int(i * .3 * R); b[k:k + len(d)] += d[:len(b) - k]
save("battle", b, .6)
e = lambda s, k: np.exp(-t(s) * k)
save("draw", band(.5, 300, 900) * np.linspace(.2, 1, len(t(.5))), .25)
save("shoot", sweep(.3, 420, 90) * e(.3, 14) + band(.3, 1500, 5000) * e(.3, 25) * .7, .6)
save("hit", band(.25, 200, 1200) * e(.25, 20) + sweep(.25, 240, 70) * e(.25, 16), .7)
save("hurt", sweep(.35, 200, 60) * e(.35, 8) + band(.35, 100, 600) * e(.35, 12), .8)
save("dodge", band(.35, 500, 2200) * np.sin(np.pi * t(.35) / .35), .35)
save("fire", band(1.1, 150, 1400) * np.minimum(t(1.1) / .1, 1) * e(1.1, 2.2), .8)
m = t(.8); save("metal", sum(np.sin(2 * np.pi * f * m) * np.exp(-m * k) for f, k in ((1130, 5), (1767, 7), (2890, 9), (4210, 12))), .4)
m = t(1.8); v = 700 + 500 * np.sin(np.pi * m / 1.8) + 40 * np.sin(2 * np.pi * 23 * m); p = 2 * np.pi * np.cumsum(v) / R
save("scream", (np.sin(p) + .6 * np.sin(2.01 * p) + .5 * np.sin(3.98 * p) + band(1.8, 1500, 5000) * .5) * np.sin(np.pi * m / 1.8) ** .5, .55)
m = t(.4); p = 2 * np.pi * np.cumsum(520 + 260 * np.sin(np.pi * m / .4) + 30 * np.sin(2 * np.pi * 30 * m)) / R
save("chirp", (np.sin(p) + .3 * np.sin(2 * p)) * np.sin(np.pi * m / .4), .35)
m = t(1.6); p = 2 * np.pi * np.cumsum(75 + 30 * np.sin(np.pi * m / 1.6)) / R
save("roar", np.tanh(3 * (np.sin(p) + .6 * np.sin(2 * p) + band(1.6, 80, 700))) * np.sin(np.pi * m / 1.6) ** .6, .8)
m = t(2.6); p = 2 * np.pi * np.cumsum(300 + 190 * np.minimum(m / .7, 1) - 120 * np.maximum(m - 1.8, 0)) / R
save("howl", (np.sin(p) + .25 * np.sin(2 * p)) * np.minimum(m / .3, 1) * np.minimum((2.6 - m) / .7, 1), .4)
save("step", band(.16, 700, 3000) * e(.16, 28), .2)
save("ice", sum(np.roll(np.pad(band(.3, 1800, 6000) * e(.3, 18), (0, R)), int(rng.random() * .8 * R)) for _ in range(9)), .6)
save("tick", sweep(.06, 900, 600) * e(.06, 50), .2)

# --- Бірінші бөлік: жайлау, дауыл, жаға ---
save("rain", band(5, 700, 5200) * (1 + .15 * np.sin(2 * np.pi * t(5) / 5)) + band(5, 60, 260) * .7, .45)
m = t(3.2); save("thunder", np.tanh(3 * band(3.2, 28, 190) * (np.exp(-m * 1.1) + .8 * np.exp(-((m - .7) / .22) ** 2) + .5 * np.exp(-((m - 1.4) / .3) ** 2))) + band(3.2, 500, 3000) * np.exp(-m * 14) * .8, .9)
def voice(s, f0, seq):  # сөзі түсініксіз адам даусы: дауыс ырғағы бар, бірақ сөз жоқ
    m = t(s); u = m / s; f = f0 * (1 + .09 * np.sin(2 * np.pi * u * 2.3) - .12 * u); ph = 2 * np.pi * np.cumsum(f) / R; y = np.zeros_like(m)
    src = sum(np.sin(k * ph) / k for k in range(1, 26)); F = np.fft.rfft(src); q = np.fft.rfftfreq(len(m), 1 / R)
    for i, (a, b) in enumerate(seq):
        g = np.exp(-((q - a) / 90) ** 2) + .6 * np.exp(-((q - b) / 130) ** 2); w = np.exp(-((u - (i + .5) / len(seq)) * len(seq) / .62) ** 4); y += np.fft.irfft(F * g, len(m)) * w
    y = y / abs(y).max() + band(s, 1500, 5000) * .05 * (abs(y) / abs(y).max())
    for d, a in ((.09, .5), (.21, .4), (.37, .3), (.61, .2)): y += np.roll(y, int(d * R)) * a
    return y * np.minimum(m / .2, 1) * np.minimum((s - m) / .6, 1)
a = voice(4.2, 118, [(700, 1150), (420, 900), (300, 2100), (640, 1200), (380, 800), (700, 1250)]); b = voice(4.2, 205, [(380, 2200), (760, 1300), (500, 1000), (820, 1400), (350, 2300)])
y = np.zeros(int(R * 6.4)); y[:len(a)] += a; y[int(2.1 * R):int(2.1 * R) + len(b)] += b * .85; save("whisper", y, .55)
y = np.zeros(int(R * 1.3))
for i in range(26):
    h = t(.05); k = int(rng.random() ** 1.6 * 1.15 * R); y[k:k + len(h)] += np.sin(2 * np.pi * rng.uniform(900, 2600) * h) * np.exp(-h * 90) * rng.uniform(.2, 1)
save("pebble", y + band(1.3, 1200, 4000) * e(1.3, 5) * .15, .5)
m = t(.5); save("stone", sum(np.sin(2 * np.pi * f * m) * np.exp(-m * d) for f, d in ((410, 28), (930, 40), (1720, 60))) + band(.5, 500, 2500) * e(.5, 30), .7)
m = t(.55); save("beat", band(.55, 70, 420) * np.sin(np.pi * np.minimum(m / .4, 1)) ** 2, .6)
m = t(1.7); save("purr", (band(1.7, 60, 240) * .8 + np.sin(2 * np.pi * 62 * m)) * (.55 + .45 * np.sin(2 * np.pi * 21 * m)) * np.sin(np.pi * m / 1.7), .4)
m = t(1.5); f = 520 + 420 * np.exp(-((m - .28) / .2) ** 2) - 180 * m + 45 * np.sin(2 * np.pi * 11 * m); p = 2 * np.pi * np.cumsum(f) / R
save("neigh", (np.sin(p) + .55 * np.sin(2 * p) + .3 * np.sin(3 * p) + band(1.5, 700, 2600) * .35) * np.minimum(m / .06, 1) * np.exp(-m * 1.5) * (.75 + .25 * np.sin(2 * np.pi * 11 * m)), .4)
save("slash", band(.4, 1800, 7000) * np.sin(np.pi * np.minimum(t(.4) / .22, 1)) ** 2 + sweep(.4, 2600, 1500) * e(.4, 12) * .12, .5)
save("dawn", song([(0,6),(None,3),(-2,2),(-5,6),(None,5),(3,4),(2,2),(0,7),(None,5),(-5,3),(-3,2),(-5,7),(None,6)], .62, 73.4, 36), .4)

# --- Сынақ алаңы: айдаһардың қанаты, салмағы, қирау ---
m = t(.9); save("gust", band(.9, 45, 380) * np.sin(np.pi * np.minimum(m / .62, 1)) ** 2 + band(.9, 300, 1400) * np.sin(np.pi * np.minimum(m / .5, 1)) ** 4 * .25, .75)
save("thud", np.tanh(2.4 * (sweep(.6, 95, 34) * e(.6, 9) + band(.6, 40, 260) * e(.6, 13) * .8)), .85)
y = np.zeros(int(R * .8))
for k0, a in ((0, 1), (.045, .7), (.11, .55), (.2, .4), (.33, .25)):
    h = t(.16); k = int(k0 * R); y[k:k + len(h)] += (band(.16, 500, 5200) * np.exp(-h * 45) + np.sin(2 * np.pi * rng.uniform(180, 420) * h) * np.exp(-h * 38) * .8) * a
save("crack", y, .75)
y = band(1.9, 60, 700) * np.exp(-t(1.9) * 2.0) * .9
for i in range(34):
    h = t(.09); k = int(rng.random() ** 1.5 * 1.7 * R); y[k:k + len(h)] += np.sin(2 * np.pi * rng.uniform(160, 900) * h) * np.exp(-h * 55) * rng.uniform(.2, .8)
save("crumble", y, .75)
