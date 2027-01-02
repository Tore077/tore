"""Нағыз фотодан алынған материалдар (Poly Haven, CC0): жер, жартас, қар, құм. photo.webp: түсі + биіктігі, photo_n.webp: нормаль, көлеңке, бұдыры.
Фотолар репозиторийде жоқ (ауыр): PHOTO қалтасына https://polyhaven.com сайтынан 2k jpg жүктеледі (Diffuse, nor_gl, arm, Displacement).
LIST реті шейдермен бірдей болсын (photo.gdshaderinc); орташа түсі де сонда жазылады."""
from common import *
import os, re
from pathlib import Path
SRC = Path(os.environ.get("PHOTO", "/tmp/dl/ph/tex")); N = 1024
#        аты, жалпақтау (ірі дағын азайту: қайталанғаны білінбейді), бедерінің күші
LIST = [("leafy_grass", .75, 1.3), ("sparse_grass", .75, 1.2), ("withered_grass", .8, 1.2), ("forest_leaves_02", .7, 1.2), ("brown_mud_leaves_01", .7, 1.1), ("dry_ground_rocks", .8, 1.2), ("rocks_ground_01", .5, 1.1), ("coast_sand_01", .9, 1.2),
        ("snow_02", .9, 1.), ("rock_face_03", .55, 1.3), ("cliff_side", .45, 1.2), ("rock_boulder_dry", .6, 1.3), ("marble_cliff_03", .5, 1.4), ("aerial_rocks_02", .4, 1.3), ("dark_rock_02", .6, 1.5), ("burned_ground_01", .7, 1.2)]
lin = lambda c: np.where(c <= .04045, c / 12.92, ((c + .055) / 1.055) ** 2.4); srgb = lambda c: np.where(c <= .0031308, c * 12.92, 1.055 * np.clip(c, 0, None) ** (1 / 2.4) - .055)
def rd(a, k, f=cv2.IMREAD_COLOR): i = cv2.imread(str(SRC / a / f"{k}.jpg"), f); assert i is not None, a; return cv2.resize(i, (N, N), interpolation=cv2.INTER_AREA).astype("f4") / 255
def wblur(a, s): m = N // 2; return cv2.GaussianBlur(np.pad(a, ((m, m), (m, m)) + ((0, 0),) * (a.ndim - 2), "wrap"), (0, 0), s)[m:-m, m:-m]
def one(a, flat, bump):
    c = lin(rd(a, "Diffuse")[..., ::-1]); mean = c.mean((0, 1)); low = wblur(c, N / 9.); c = c * (mean / np.maximum(low, 1e-3)) ** flat; c = c * mean / c.mean((0, 1)); c = np.clip(c, 0, 1)
    h = rd(a, "Displacement", 0); h = h - wblur(h, N / 5.) * .7; lo, hi = np.quantile(h, (.01, .99)); h = np.clip((h - lo) / (hi - lo), 0, 1)
    n = rd(a, "nor_gl")[..., ::-1] * 2 - 1; n = n / np.maximum(np.linalg.norm(n, axis=-1, keepdims=True), 1e-4); xy = np.clip(n[..., :2] / np.maximum(n[..., 2:], .2) * bump, -3, 3); z = 1 / np.sqrt(1 + (xy ** 2).sum(-1)); xy = xy * z[..., None]; r = rd(a, "arm")[..., ::-1]
    q = lambda x: np.clip(x * 255 + .5, 0, 255).astype("u1"); return q(np.dstack([srgb(c), h])), q(np.dstack([xy[..., 0] * .5 + .5, .5 - xy[..., 1] * .5, r[..., 0], r[..., 1]])), mean          # y: жердің осімен бірдей, төмен қарай
def main():
    from PIL import Image; A, B, M = zip(*(one(*q) for q in LIST)); g = lambda L: np.vstack([np.hstack(L[i:i + 4]) for i in range(0, 16, 4)])
    for n, L, q in (("photo", A, 90), ("photo_n", B, 92)): Image.fromarray(g(L), "RGBA").save(DATA / f"{n}.webp", quality=q, alpha_quality=88, method=4, exact=True); say(n, round((DATA / f"{n}.webp").stat().st_size / 1e6, 1), "МБ")
    inc = ROOT / "world/photo.gdshaderinc"; t = inc.read_text(); t = re.sub(r"const vec3 PMEAN\[16\] = \{.*?\};", "const vec3 PMEAN[16] = { " + ", ".join("vec3(%.4f, %.4f, %.4f)" % tuple(m) for m in M) + " };", t, flags=re.S); inc.write_text(t); print([tuple(np.round(m, 3)) for m in M])
if __name__ == "__main__": main()
