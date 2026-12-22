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
