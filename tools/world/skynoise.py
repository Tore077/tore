"""Бұлтқа арналған көлемді шу: 128x128x64 пішін (R) және 48 текшелік майда (R)."""
from common import *
import numba as nb
@nb.njit(parallel=True, cache=True)
def worley(nx, ny, nz, c, px, py, pz):
    o = np.zeros((ny, nz, nx), np.float32); cz = c; cy = max(1, c * ny // nx)
    for j in nb.prange(ny):
        for k in range(nz):
            for i in range(nx):
                x, y, z = i / nx * c, j / ny * cy, k / nz * cz; a, b, d = int(x), int(y), int(z); m = 9.
                for u in range(-1, 2):
                    for v in range(-1, 2):
                        for w in range(-1, 2):
                            q = ((b + v) % cy) * c * cz + ((d + w) % cz) * c + (a + u) % c; e = (a + u + px[q] - x) ** 2 + (b + v + py[q] - y) ** 2 + (d + w + pz[q] - z) ** 2
                            if e < m: m = e
                o[j, k, i] = 1 - min(1., m ** .5)
    return o
@nb.njit(parallel=True, cache=True)
def perlin(nx, ny, nz, c, g):
    o = np.zeros((ny, nz, nx), np.float32); cy = max(1, c * ny // nx)
    for j in nb.prange(ny):
        for k in range(nz):
            for i in range(nx):
                x, y, z = i / nx * c, j / ny * cy, k / nz * c; a, b, d = int(x), int(y), int(z); fx, fy, fz = x - a, y - b, z - d; s = 0.
                for u in range(2):
                    for v in range(2):
                        for w in range(2):
                            q = ((b + v) % cy) * c * c + ((d + w) % c) * c + (a + u) % c; t = g[q, 0] * (fx - u) + g[q, 1] * (fy - v) + g[q, 2] * (fz - w); X, Y, Z = abs(fx - u), abs(fy - v), abs(fz - w); s += t * (1 - X * X * X * (X * (X * 6 - 15) + 10)) * (1 - Y * Y * Y * (Y * (Y * 6 - 15) + 10)) * (1 - Z * Z * Z * (Z * (Z * 6 - 15) + 10))
                o[j, k, i] = s
    return o
def W_(nx, ny, nz, c, s): r = np.random.default_rng(s); n = c ** 3; return worley(nx, ny, nz, c, r.random(n), r.random(n), r.random(n))
def P_(nx, ny, nz, c, s): g = np.random.default_rng(s).normal(size=(c ** 3, 3)); g /= np.linalg.norm(g, axis=1, keepdims=True); return perlin(nx, ny, nz, c, g)
if __name__ == "__main__":
    D = (128, 64, 128); p = sum(P_(*D, 4 * 2 ** i, i) * .5 ** i for i in range(4)); p = (p - p.min()) / np.ptp(p); w = W_(*D, 4, 11) * .6 + W_(*D, 8, 12) * .28 + W_(*D, 16, 13) * .12; s = p * .55 + w * .62; s = (s - np.quantile(s, .01)) / (np.quantile(s, .995) - np.quantile(s, .01))
    d = W_(48, 48, 48, 4, 21) * .55 + W_(48, 48, 48, 8, 22) * .3 + W_(48, 48, 48, 12, 23) * .15; d = (d - d.min()) / np.ptp(d); q = lambda a: np.clip(a * 255, 0, 255).astype("u1").tobytes(); (DATA / "cloud.dat").write_bytes(q(s) + q(d)); say("бұлт шуы", (DATA / "cloud.dat").stat().st_size)
