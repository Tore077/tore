"""Беттің бояуы: дайын тері суретінің үстіне бет ұшының қызылы, қабақтың көлеңкесі, еріннің түсі салынады; көздің қарашығы ірілеп, түсі ашылады.
people.py шақырады: WHO[...]["paint"] = dict(...). Орны суреттен емес, тордан (көзі мен аузының нақты орнынан) есептеледі, сондықтан беті өзгерсе де дәл түседі."""
import numpy as np, cv2
from PIL import Image
from scipy.interpolate import LinearNDInterpolator
SM = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((np.asarray(x, "f8") - a) / (b - a), 0, 1))
lin = lambda im: (np.asarray(im.convert("RGB")).astype("f4") / 255) ** 2.2
def save(a, out): Image.fromarray((np.clip(a, 0, 1) ** (1 / 2.2) * 255).astype("u1")).save(out, quality=94, method=6) if str(out).endswith("webp") else Image.fromarray((np.clip(a, 0, 1) ** (1 / 2.2) * 255).astype("u1")).save(out)
def where(p, uv, n, ey):
    """Суреттің әр нүктесі беттің қай жерінде: pos[n,n,3], беттен тыс жер NaN. uv: сурет осімен (жоғарыдан төмен)"""
    k = (p[:, 1] > ey - .16) & (p[:, 2] < p[:, 2].min() + .115) & (np.abs(p[:, 0]) < .085); u = uv[k]; lo, hi = np.floor(u.min(0) * n).astype(int), np.ceil(u.max(0) * n).astype(int); gx, gy = np.meshgrid(np.arange(lo[0], hi[0]) + .5, np.arange(lo[1], hi[1]) + .5); _, i = np.unique(np.round(u * 1e5), axis=0, return_index=True); f = LinearNDInterpolator(u[i], p[k][i]); return (slice(lo[1], hi[1]), slice(lo[0], hi[0])), f(np.stack([gx, gy], -1) / n)
def skin(src, out, p, uv, eye, lip_y, size=2048, lips=(.52, .135, .115), lips_k=.62, blush=(.80, .34, .28), blush_k=.34, lid=(.30, .135, .095), lid_k=.42, smooth=.5, tone=(1., 1., 1.)):
    """eye: оң жақтағы (+x) көздің ортасы, lip_y: ернінің түйісетін биіктігі"""
    a = lin(Image.open(src).resize((size, size), Image.LANCZOS)); ey = eye[1]; S_, P = where(p, uv, size, ey); c = a[S_].copy(); ok = np.isfinite(P[..., 0]); P = np.where(ok[..., None], P, 9.); x, y, z = np.abs(P[..., 0]), P[..., 1], P[..., 2]; zf = p[:, 2].min()
    sm = cv2.GaussianBlur(c, (0, 0), 9); c = c * (1 - smooth) + sm * (c / np.maximum(cv2.GaussianBlur(c, (0, 0), 3), 1e-3)) * smooth          # ірі дағы тегістеледі, ұсақ тесігі қалады
    l = c @ np.array([.3, .59, .11], "f4"); g = lambda dx, dy, sx, sy: np.exp(-((x - dx) / sx) ** 2 - ((y - dy) / sy) ** 2); mul = lambda c, col, k: c * (1 - k[..., None]) + c * k[..., None] * (np.array(col, "f4") / max(col))
    b = g(eye[0] + .012, ey - .038, .020, .017) + .45 * g(0, ey - .046, .011, .010) + .22 * g(0, lip_y - .034, .014, .009); c = mul(c, blush, np.clip(b * blush_k / .34 * .62, 0, .8))          # бет ұшы, мұрын ұшы, иегі
    dx, dy = (x - eye[0]) / .0185, (y - ey - .0015) / .0120; r = np.hypot(dx, dy); up = SM(-.25, .5, dy); c = mul(c, lid, np.clip(SM(1.75, .95, r) * (.25 + .75 * up) * lid_k * 1.5, 0, .9)); c *= (1 - .55 * lid_k * SM(1.25, .92, r) * up)[..., None]          # қабағы
    red = c[..., 0] / np.maximum(c[..., 1], 1e-3); base = np.median(red[ok & (x < .05) & (np.abs(y - lip_y) < .05)]); mouth = SM(.033, .026, x) * SM(.0165, .0125, np.abs(y - lip_y)) * SM(.030, .022, z - zf); q = np.clip(SM(base * 1.04, base * 1.22, red) * mouth, 0, 1); q = cv2.GaussianBlur(q.astype("f4"), (0, 0), 1.6)[..., None] * lips_k
    L = np.array(lips, "f4") * (l / max(np.median(l[(mouth > .5) & ok]), 1e-3))[..., None]; c = c * (1 - q) + L * q; c *= (1 - .40 * np.exp(-((y - lip_y) / .0009) ** 2) * SM(.030, .020, x) * (mouth > .3))[..., None]          # ерні мен түйіскен сызығы
    w = cv2.GaussianBlur(ok.astype("f4"), (0, 0), 6)[..., None] ** 2; a = a * np.array(tone, "f4"); c = c * np.array(tone, "f4"); a[S_] = a[S_] * (1 - w) + c * w; save(a, out); return q[..., 0].max()
def iris(src, out, big=1.30, pupil=1.0, col=(.10, .30, .78), k=.55, glow=1.5, size=512):
    """Көздің қарашығы мен нұрлы қабығы: big есе ірі, түсі col, шеті қою, асты ашық. Суретте екі көз бар"""
    a = lin(Image.open(src).resize((1000, 1000), Image.LANCZOS)); H = a.copy(); yy, xx = np.mgrid[0:1000, 0:1000].astype("f4")
    for cx, cy in ((705, 296), (293, 702)):
        dx, dy = xx - cx, yy - cy; r = np.hypot(dx, dy); R = 116.; m = r < 290; t = r / (R * big); src_r = np.where(t < 1, t * R, R + (r - R * big) * (290 - R) / (290 - R * big)); s = src_r / np.maximum(r, 1e-3); b = cv2.remap(a, (cx + dx * s).astype("f4"), (cy + dy * s).astype("f4"), cv2.INTER_LINEAR); l = b @ np.array([.3, .59, .11], "f4"); e = l / .16
        tint = np.array(col, "f4") * (e ** .75)[..., None] * glow; down = SM(-.9, .9, dy / (R * big)); tint = tint * (.55 + .75 * down)[..., None] + np.array([.05, .16, .22], "f4") * (down ** 2 * SM(.35, .7, t) * SM(1, .8, t))[..., None]; in_ = SM(1.02, .94, t)[..., None]; c = b * (1 - k * in_) + tint * k * in_
        c *= (1 - .80 * np.exp(-((t - .97) / .075) ** 2))[..., None]; c = c * SM(.24 * pupil, .31 * pupil, t)[..., None] + .003; w = np.maximum(b, .0) ; w = w * (1 - .35) + .35 * np.array([.62, .62, .64]); out_ = SM(.98, 1.06, t)[..., None]; c = c * (1 - out_) + w * out_; H = np.where(m[..., None], c, H)
    im = Image.fromarray((np.clip(H, 0, 1) ** (1 / 2.2) * 255).astype("u1")); im.putalpha(Image.open(src).convert("RGBA").resize(im.size).getchannel("A")); im.resize((size, size), Image.LANCZOS).convert("RGB" if str(out).endswith("webp") else "RGBA").save(out, **(dict(quality=94, method=6) if str(out).endswith("webp") else {}))
