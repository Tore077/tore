"""Үйдің материалдарын нағыз фотоға ауыстырады (Poly Haven, CC0): сабан шатыр, дала тасы, кесме тас, тақтай, жаңқа шатыр, сылақ. Сабанның шеті мен бөрене walls.py жасаған күйінде қалады.
Реті: алдымен walls.py, сосын осы. Фотолар репозиторийде жоқ: PHOTO қалтасына https://polyhaven.com сайтынан 2k jpg жүктеледі."""
from common import *
import os
from PIL import Image
SRC = pathlib.Path(os.environ.get("PHOTO", "/tmp/dl/ph/tex")); N = 1024
#       қабаты: (фото, өз түсінің үлесі, жарықтығы)
MAP = {0: ("thatch_roof_angled", .15, 1.), 1: ("castle_wall_slates", .75, 1.), 2: ("medieval_wall_02", .45, .95), 3: ("old_planks_02", .5, 1.05), 4: ("grey_roof_tiles_02", .45, 1.05), 5: ("plastered_stone_wall", .25, .92)}
def main():
    A = np.asarray(Image.open(DATA / "walls.webp").convert("RGBA")).copy(); B = np.asarray(Image.open(DATA / "walls_n.webp").convert("RGBA")).copy()
    for l, (n, own, lum) in MAP.items():
        g = lambda k: cv2.resize(cv2.imread(str(SRC / n / f"{k}.jpg"))[..., ::-1], (N, N), interpolation=cv2.INTER_AREA).astype("f4") / 255; y, x = l // 2 * N, l % 2 * N; old = (A[y:y + N, x:x + N, :3] / 255.) ** 2.2; om = old.mean((0, 1)); d, r, h, m = g("Diffuse") ** 2.2, g("arm"), g("Displacement")[..., 0], g("nor_gl"); w = np.array([.3, .59, .11]); pm = d.mean((0, 1)); k = (om @ w) / (pm @ w)
        rel = d / pm; lr = (rel @ w)[..., None]; c = (lr + (rel - lr) * (.35 + .65 * own)) * (om * (1 - own) + pm * k * own) * lum; lo, hi = np.quantile(h, (.004, .996)); u = lambda q: np.clip(q * 255 + .5, 0, 255).astype("u1")
        A[y:y + N, x:x + N] = u(np.dstack([np.clip(c, 0, 1) ** (1 / 2.2), np.clip((h - lo) / (hi - lo), 0, 1)])); B[y:y + N, x:x + N] = u(np.dstack([m[..., 0], 1 - m[..., 1], r[..., 0], np.clip(r[..., 1], .35, 1)])); say(l, n, np.round(c.mean((0, 1)) ** (1 / 2.2), 2))
    Image.fromarray(A, "RGBA").save(DATA / "walls.webp", quality=90, alpha_quality=90, method=4, exact=True); Image.fromarray(B, "RGBA").save(DATA / "walls_n.webp", quality=88, alpha_quality=90, method=4, exact=True)
if __name__ == "__main__": main()
