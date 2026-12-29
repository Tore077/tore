"""Тұман мен Қайсар бөлігінің дыбыстары: қоңырау, қорыл, бесік жыры, тамшы, ояну. python3 tools/world/sounds_mist.py -> sounds/"""
import sys, pathlib; sys.path.insert(0, str(pathlib.Path(__file__).parent.parent))
import wave, numpy as np
R = 22050; OUT = pathlib.Path(__file__).parent.parent.parent / "sounds"; rng = np.random.default_rng(21); t = lambda s: np.arange(int(R * s)) / R; TAU = 2 * np.pi
def save(n, x, g=.8):
    x = np.asarray(x, float); x = x / (np.abs(x).max() + 1e-9) * g
    with wave.open(str(OUT / f"{n}.wav"), "wb") as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(R); w.writeframes((x * 32767).astype("<i2").tobytes())
def band(s, lo, hi): n = int(R * s); f = np.fft.rfft(rng.normal(size=n)); q = np.fft.rfftfreq(n, 1 / R); f *= np.exp(-(np.log2((q + 1) / np.sqrt(lo * hi)) / (np.log2(hi / lo) / 2)) ** 2); y = np.fft.irfft(f, n); return y / np.abs(y).max()
def hall(y, tail=1.6, mix=.45, d=2.4):          # үлкен бос жердің жаңғырығы
    n = int(R * tail); h = rng.normal(size=n) * np.exp(-np.arange(n) / R * 6.9 / d) * np.minimum(np.arange(n) / (.02 * R), 1); z = np.concatenate([y, np.zeros(n)]); m = len(z) + n; w = np.fft.irfft(np.fft.rfft(z, m) * np.fft.rfft(h, m), m)[:len(z)]; return z / np.abs(z).max() + w / np.abs(w).max() * mix
# Қоңырау: ескі үлкен қола. Әр үні өзінше сөнеді, екі-екіден сәл өзгеше: содан толқиды
x = t(7.5); y = sum(a * np.exp(-x * d) * (np.sin(TAU * f * x) + .8 * np.sin(TAU * f * 1.0021 * x + 1)) for f, a, d in ((98, .75, .42), (196, 1, .62), (233.5, .62, .85), (294, .40, 1.1), (392, .70, 1.25), (494, .26, 1.9), (588, .32, 2.1), (786, .22, 2.8), (1046, .12, 3.9), (1420, .08, 5.5), (2090, .05, 8)))
save("bell", hall(y + band(7.5, 700, 5000) * np.exp(-x * 60) * .9, 2.0, .30, 3.5), .9)
# Қорыл: ішке тартқанда дірілдеп, шығарғанда ысқырып
x = t(3.1); a = np.exp(-((x - .62) / .42) ** 4); c = np.exp(-((x - 2.1) / .55) ** 4); rough = .35 + .65 * (.5 + .5 * np.sin(TAU * np.cumsum(23 + 5 * x) / R)) ** 2
save("snore", (band(3.1, 80, 420) + .6 * band(3.1, 350, 1300)) * a * rough + (band(3.1, 500, 1500) * .14 + np.sin(TAU * np.cumsum(860 - 90 * x) / R) * .05) * c, .5)
# Ананың ыңылы: сөзі жоқ бесік жыры
def hum(notes, beat, base, total, vib=.011):
    y = np.zeros(int(R * total)); p = .05
    for semi, b in notes:
        if semi is not None:
            s = b * beat * 1.06; m = t(s); f = base * 2 ** (semi / 12) * (1 - .035 * np.exp(-m * 14)) * (1 + vib * np.sin(TAU * 5.1 * m) * np.minimum(m / .7, 1)); ph = TAU * np.cumsum(f) / R
            v = sum(np.sin(k * ph) * g for k, g in ((1, 1), (2, .34), (3, .13), (4, .05))) + band(s, 600, 2400) * .022; v *= np.minimum(m / .13, 1) * np.minimum((s - m) / .22, 1) * (.8 + .2 * np.sin(np.pi * m / s)); i = int(p * R); y[i:i + len(v)] += v[:len(y) - i]
        p += b * beat
    return y
LULL = [(0, 2), (3, 1), (5, 3), (3, 1), (0, 2), (-2, 1), (0, 3), (None, 1), (3, 2), (5, 1), (7, 3), (5, 1), (3, 2), (0, 1), (-2, 1), (-5, 1), (0, 4)]
save("lull", hall(hum(LULL, .42, 293.7, 14.2), 1.8, .55, 3.2), .5)
# Екі адамның күлкісі: бала мен балапан Ұлан (алыстан)
def ha(base, n, s=.17, form=(780, 1250)):
    o = []
    for i in range(n):
        m = t(s); f = base * (1.12 - .05 * i + .10 * np.sin(np.pi * m / s)); ph = TAU * np.cumsum(f) / R; src = sum(np.sin(k * ph) / k for k in range(1, 18)); F = np.fft.rfft(src); q = np.fft.rfftfreq(len(m), 1 / R)
        o += [np.fft.irfft(F * (np.exp(-((q - form[0]) / 170) ** 2) + .6 * np.exp(-((q - form[1]) / 230) ** 2) + .12), len(m)) * np.sin(np.pi * np.minimum(m / s * 1.25, 1)) ** .8 * (1 - .10 * i), np.zeros(int(R * .035))]
    return np.concatenate(o)
y = np.zeros(int(R * 2.6)); a, b, c = ha(395, 5), ha(150, 4, .24, (460, 900)), ha(420, 4, .15); y[:len(a)] += a * .8; y[int(.45 * R):int(.45 * R) + len(b)] += b * .8; y[int(1.55 * R):int(1.55 * R) + len(c)] += c * .7; save("laugh", hall(y, 1.6, .9, 2.6), .45)
# Тамшы
x = t(.35); save("drip", hall(np.sin(TAU * np.cumsum(620 + 900 * np.minimum(x / .05, 1) ** 2) / R) * np.exp(-x * 26) * np.minimum(x / .003, 1), 1.0, .5, 1.6), .45)
# Ояну: шыны үндер жоғары өрлейді
y = np.zeros(int(R * 2.6))
for i, semi in enumerate((0, 3, 7, 10, 12, 15, 19)): m = t(1.5); f = 523 * 2 ** (semi / 12); v = (np.sin(TAU * f * m) + .35 * np.sin(TAU * f * 2.76 * m) * np.exp(-m * 5)) * np.exp(-m * 3.2) * np.minimum(m / .004, 1); k = int(i * .115 * R); y[k:k + len(v)] += v * (.75 + .04 * i)
save("wake", hall(y, 1.6, .5, 2.8), .5)
# Албастының демі: сыбыр мен төменгі үн
x = t(2.8); save("albasty", hall((band(2.8, 900, 4200) * (.35 + .65 * np.sin(np.pi * x / 2.8) ** 3) * .5 + np.sin(TAU * np.cumsum(64 + 10 * np.sin(TAU * .35 * x)) / R) * .5) * np.sin(np.pi * x / 2.8), 1.2, .6, 2.4), .6)
print("дайын")
