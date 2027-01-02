"""Ұсақ бөлшектер: жонылған бөрене, шеге, арқан, құрсау, сақина. props_a, props_b, props_e осыны пайдаланады."""
from kit import *
IRON, STEEL, BRASS, OAK, DARKW, HEMP, HIDE = (.62, .62, .66), (1.75, 1.80, 1.95), (.92, .80, .58), (1.0, .88, .72), (.62, .54, .46), (1.15, 1.02, .78), (.62, .50, .42)
T = lambda c, k: np.clip(np.asarray(c, float) * k, 0, 2)
def stick(k, a, b, w, h=None, lay="log", tint=(1, 1, 1), c=.008, up=(0, 1, 0), cap=.8):
    """Қыры жонылған тақтай не бөрене: a мен b екі ұшының ортасы, өрнегі ұзына бойымен."""
    a, b, h = V(*a), V(*b), h or w; d = b - a; L = np.linalg.norm(d); d = d / L; u = V(*up); u = V(1, 0, 0) if abs(u @ d) > .98 else u; x = np.cross(u, d); x /= np.linalg.norm(x); y = np.cross(d, x); c = min(c, w * .3, h * .3); W, H = w / 2, h / 2
    o = [(-W + c, -H), (W - c, -H), (W, -H + c), (W, H - c), (W - c, H), (-W + c, H), (-W, H - c), (-W, -H + c)]; p = [x * i + y * j for i, j in o]; r0, r1 = k.r.uniform(0, 3, 2); s = 0.
    for i in range(8):
        j = (i + 1) % 8; l = math.hypot(o[j][0] - o[i][0], o[j][1] - o[i][1]); k.poly([a + p[i], a + p[j], b + p[j], b + p[i]], lay, tint, [(r0 + s, r1), (r0 + s + l, r1), (r0 + s + l, r1 + L), (r0 + s, r1 + L)], out=p[i] + p[j]); s += l
    if cap: k.poly([a + q for q in p], lay, T(tint, cap), out=-d); k.poly([b + q for q in p], lay, T(tint, cap), out=d)
def dome(k, p, n=(0, 1, 0), r=.012, lay="metal", tint=IRON, m=7):          # шегенің басы
    n = V(*n) / np.linalg.norm(n)
    with k.at(*p, yaw=math.degrees(math.atan2(n[0], n[2])), pitch=0), k.at(pitch=math.degrees(math.acos(np.clip(n[1], -1, 1)))): k.lathe([(r, 0), (r * .82, r * .42), (r * .42, r * .62), (0, r * .68)], m, lay, tint, cap=False)
def helix(k, pts, r, off, lay, tint, turn, n=5, ph=0., step=8):
    """Жолдың бойымен оралған жіп: off жолдан қашықтығы, turn бір айналымның ұзындығы."""
    P = np.asarray(pts, float); s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]); m = max(3, int(s[-1] / turn * step) + 1); q = np.linspace(0, s[-1], m); C = np.stack([np.interp(q, s, P[:, i]) for i in range(3)], 1); t = np.gradient(C, axis=0); t /= np.linalg.norm(t, axis=1, keepdims=True); u = V(0, 1, 0) if abs(t[0][1]) < .9 else V(1, 0, 0); o = []
    for i in range(m): u = u - t[i] * (u @ t[i]); u /= np.linalg.norm(u); w = np.cross(t[i], u); a = q[i] / turn * 2 * np.pi + ph; o.append(C[i] + (u * math.cos(a) + w * math.sin(a)) * off)
    k.tube(o, r, n, lay, tint)
def rope(k, pts, r, tint=HEMP, turn=None): [helix(k, pts, r * .62, r * .5, "cloth", T(tint, .9 + .15 * i), turn or r * 9, 5, math.pi * i) for i in (0, 1)]
def lash(k, a, b, r, tint=HEMP, w=.011): helix(k, [a, V(*a) * .5 + V(*b) * .5, b], w, r + w * .6, "cloth", tint, w * 2.1, 5, 0, 10)          # байлаған арқан
def ring(k, c, r, th, n=(0, 1, 0), lay="metal", tint=IRON, m=14, s=6):
    n = V(*n) / np.linalg.norm(n); x = np.cross(n, (0, 0, 1) if abs(n[2]) < .9 else (0, 1, 0)); x /= np.linalg.norm(x); y = np.cross(n, x); k.tube([V(*c) + (x * math.cos(a) + y * math.sin(a)) * r for a in np.linspace(0, 2 * np.pi, m + 1)], th, s, lay, tint, cap=False)
def band(k, r, y0, y1, th=.010, lay="metal", tint=IRON, n=24, arc=360, a0=0.): k.lathe([(r - th, y0), (r, y0 + .003), (r, y1 - .003), (r - th, y1), (r - th, y0)], n, lay, tint, arc, True, 1., False, a0)
