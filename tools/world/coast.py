"""1-қадам: жағалау мен өлкелер (картамен бірдей)."""
from common import *
if __name__ == "__main__":
    x, y, n1, n2, n3, wx, wy, land, main_, isl, reg, di, do = A.shape(K); say("жағалау", land.shape, "құрлық", round(float(land.mean()), 3))
    save("land", land); save("reg", reg); save("di", di.astype("f4")); save("do", do.astype("f4")); save("isl", isl)
    for n, a in (("n1", n1), ("n2", n2), ("n3", n3)): save(n, a)
    lm = land.astype("f4"); w = np.stack([blur((reg == R[k]) * lm, 13) for k in MAGIC]); w = w / np.maximum(w.sum(0), 1e-6); save("wmagic", w.astype("f4")); say("салмақ")
    save("ridge18", A.field(.018, 6, 61, True)); save("ridge50", A.field(.05, 4, 71, True)); save("ice", (ss(260, 60, y) * ss(.02, .22, A.field(.0067, 5, 241) + n2 * .45)).astype("f4")); save("pool", A.field(.045, 4, 121)); save("crack", A.field(.03, 4, 111, True)); save("n4", A.field(.012, 5, 91)); save("n5", A.field(.09, 3, 101)); say("дайын")
