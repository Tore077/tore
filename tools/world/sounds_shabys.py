"""Шабыс көрінісінің дыбыстары (world/agash.gd): элфтің мүйізі, оттың ұшуы мен жарылуы, ағаштың құлауы. python3 tools/world/sounds_shabys.py -> sounds/"""
import sys, pathlib; sys.path.insert(0, str(pathlib.Path(__file__).parent))
import numpy as np, wave
R = 22050; OUT = pathlib.Path(__file__).parent.parent.parent / "sounds"; rng = np.random.default_rng(41); t = lambda s: np.arange(int(R * s)) / R; TAU = 2 * np.pi
def save(n, x, g=.8):
    x = np.asarray(x, float); x = x / (np.abs(x).max() + 1e-9) * g
    with wave.open(str(OUT / f"{n}.wav"), "wb") as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(R); w.writeframes((x * 32767).astype("<i2").tobytes())
def band(s, lo, hi): n = int(R * s); f = np.fft.rfft(rng.normal(size=n)); q = np.fft.rfftfreq(n, 1 / R); f *= np.exp(-(np.log2((q + 1) / np.sqrt(lo * hi)) / (np.log2(hi / lo) / 2)) ** 2); y = np.fft.irfft(f, n); return y / np.abs(y).max()
def hall(y, tail=2.2, mix=.5, d=2.6): n = int(R * tail); h = rng.normal(size=n) * np.exp(-np.arange(n) / R * 6.9 / d) * np.minimum(np.arange(n) / (.03 * R), 1); z = np.concatenate([y, np.zeros(n)]); m = len(z) + n; w = np.fft.irfft(np.fft.rfft(z, m) * np.fft.rfft(h, m), m)[:len(z)]; return z / np.abs(z).max() + mix * w / np.abs(w).max()
# Мүйіз: екі үн, екіншісі жоғары. Үрлеген сайын үні ашылады
def horn(f, s): x = t(s); a = np.minimum(x / .16, 1) * np.minimum((s - x) / .35, 1); fr = f * (1 - .05 * np.exp(-x * 14)) * (1 + .004 * np.sin(TAU * 4.6 * x) * np.minimum(x / .8, 1)); ph = TAU * np.cumsum(fr) / R; return sum(np.sin(k * ph + k) * k ** -.9 * a ** (1 + k * .22) for k in range(1, 13)) * a + band(s, 400, 2400) * .10 * a
save("horn", hall(np.concatenate([horn(146.8, 1.0), horn(220., 2.1)])), .8)
# От ұшып келеді
x = t(1.1); save("flame", band(1.1, 90, 900) * np.minimum(x / .25, 1) * np.exp(-np.maximum(x - .5, 0) * 3) * (1 + .5 * band(1.1, 9, 34)) + band(1.1, 1200, 5200) * np.minimum(x / .4, 1) * np.exp(-np.maximum(x - .5, 0) * 4) * .35, .7)
# Оттың жерге соғылуы: төмен дүрс, сосын шытырлау
x = t(1.8); f = 48 + 90 * np.exp(-x * 16); y = np.sin(TAU * np.cumsum(f) / R) * np.exp(-x * 5.5) * 1.3 + band(1.8, 50, 600) * np.exp(-x * 5) + band(1.8, 900, 6000) * np.exp(-x * 13) * .5 + band(1.8, 1500, 7000) * (rng.random(len(x)) > .996).astype(float).cumsum() * 0
for i in range(30): h = t(.03); k = int((.15 + 1.5 * rng.random() ** 1.4) * R); k = min(k, len(y) - len(h)); y[k:k + len(h)] += band(.03, 1200, 6000) * np.exp(-h * 160) * rng.uniform(.05, .28)
save("blast", np.tanh(1.8 * y), .85)
# Ағаштың құлауы: сықырлап сынады, ауаны тіледі, жерге соғылады
x = t(2.6); y = np.zeros(len(x))
for i in range(22): h = t(.12); k = int((.02 + 1.0 * rng.random() ** .7) * R); y[k:k + len(h)] += (np.sin(TAU * rng.uniform(120, 520) * h) * np.exp(-h * 42) + band(.12, 700, 4200) * np.exp(-h * 60) * .8) * rng.uniform(.15, .8)
y += band(2.6, 200, 1500) * np.exp(-((x - 1.05) / .28) ** 2) * .55
for k0, a in ((1.35, 1.5), (1.47, .7), (1.66, .4)): k = int(k0 * R); h = t(.8); y[k:k + len(h)] += (np.sin(TAU * np.cumsum(34 + 60 * np.exp(-h * 14)) / R) * np.exp(-h * 8) + band(.8, 60, 700) * np.exp(-h * 11) * .9 + band(.8, 900, 4800) * np.exp(-h * 16) * .35) * a
save("slam", np.tanh(1.5 * y), .85)
