"""6-қадам: Godot-қа арналған файлдар (world/data)."""
from common import *
from PIL import Image
def towns():
    """Қала алаңдары: бұл жерде ірі тас жатпайды."""
    m = np.zeros((H, W), "f4"); y, x = np.mgrid[0:H, 0:W]; inf = json.loads((CACHE / "info.json").read_text())["places"]; t = {p["id"]: p["t"] for p in world()["PLACES"]}
    for k, v in inf.items():
        if v.get("r") and t[k] not in ("wonder", "nest", "ruin"): m = np.maximum(m, np.clip((v["r"] + 2 - np.hypot(x + .5 - v["at"][0], y + .5 - v["at"][1])) / 2, 0, 1))
    return m
def storm(r=64):
    """Дауыл қабырғасы: Тылсымның жағасынан ~640 м қашықтықтағы тұйық сызық."""
    m = np.isin(cv2.resize(load("reg"), (W, H), interpolation=cv2.INTER_NEAREST), [R[k] for k in MAGIC]) & (cv2.resize(load("land").astype("u1"), (W, H), interpolation=cv2.INTER_NEAREST) > 0); p = 120; m = np.pad(m, p); d = cv2.GaussianBlur(cv2.distanceTransform((~m).astype("u1"), cv2.DIST_L2, 5), (0, 0), 14); c = max(cv2.findContours((d < r).astype("u1"), cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE)[0], key=len)[:, 0].astype(float) - p; L = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(c, axis=0), axis=1))]); n = 260; t = np.linspace(0, L[-1], n, endpoint=False); q = np.stack([np.interp(t, L, c[:, i]) for i in (0, 1)], 1); k = np.hanning(9)[1:-1]; k /= k.sum(); q = np.stack([np.convolve(np.r_[q[-3:, i], q[:, i], q[:3, i]], k, "valid") for i in (0, 1)], 1); return np.round(q, 1).tolist()
def main():
    h = load("h"); land, do, water, rv, reg, ice, cliff = (load(n) for n in ("land2", "do2", "water", "rv", "reg", "ice", "cliff")); info = json.loads((CACHE / "info.json").read_text()); w = world()
    q = np.clip(np.round((h + 256) * 32), 0, 65535).astype("<u2"); Image.fromarray(np.dstack([(q & 255).astype("u1"), (q >> 8).astype("u1")]), "LA").save(DATA / "height.dat", "PNG", compress_level=9); say("биіктік", round((DATA / "height.dat").stat().st_size / 1e6, 1), "МБ")
    gx = cv2.Sobel(blur(h, .6), cv2.CV_32F, 1, 0, scale=.125) / PX; gy = cv2.Sobel(blur(h, .6), cv2.CV_32F, 0, 1, scale=.125) / PX; n = 1 / np.sqrt(gx * gx + gy * gy + 1); N_ = np.dstack([-gx * n, -gy * n, n * 0]) * .5 + .5; N_[..., 2] = 1; cv2.imwrite(str(DATA / "normal.webp"), np.clip(N_ * 255 + .5, 0, 255).astype("u1")[..., ::-1], [cv2.IMWRITE_WEBP_QUALITY, 93])
    c = cv2.imread(str(CACHE / "color.png")); cv2.imwrite(str(DATA / "color.webp"), c, [cv2.IMWRITE_WEBP_QUALITY, 91]); m1, m2 = load("m1"), load("m2")
    for n_, m in (("m1", m1), ("m2", m2)): Image.fromarray((np.round(cv2.GaussianBlur(m, (3, 3), .6) / 17.) * 17).astype("u1"), "RGBA").save(DATA / f"{n_}.webp", lossless=True, quality=60, method=4, exact=True)
    L = load("light"); cv2.imwrite(str(DATA / "light.png"), L[..., ::-1], [cv2.IMWRITE_PNG_COMPRESSION, 9]); e = np.zeros_like(land, "u1"); e[:, int(2250 * K):] = land[:, int(2250 * K):]; big = cv2.connectedComponentsWithStats(e, connectivity=4); e = np.isin(big[1], [i for i in range(1, big[0]) if big[2][i, 4] > 200000]).astype("u1"); ds = cv2.distanceTransform(1 - e, cv2.DIST_L2, 5) / K
    r = lambda a: cv2.resize(a.astype("f4"), (W, H), interpolation=cv2.INTER_AREA); M = np.dstack([np.sqrt(np.clip(r(do) / 60, 0, 1)), r(ice * (~land)), towns(), r(cliff)]); Image.fromarray(np.clip(M * 255, 0, 255).astype("u1"), "RGBA").save(DATA / "misc.png", compress_level=9)
    rg = np.where(land, reg + 1, 0).astype("u1")[2::4, 2::4]; (DATA / "region.dat").write_bytes(rg.tobytes())
    step = 32                                   # терең ағаш үшін: әр 32 пиксель (160 м) шаршының ең төмен, ең биігі
    hp = np.pad(h, ((0, (-h.shape[0]) % step), (0, (-h.shape[1]) % step)), "edge"); b = hp.reshape(hp.shape[0] // step, step, hp.shape[1] // step, step); lo, hi = b.min((1, 3)), b.max((1, 3)); np.stack([lo, hi], -1).astype("<f4").tofile(DATA / "bounds.dat")
    def mesh(m, lv, name):                       # көл бетінің торы
        ys, xs = np.nonzero(m); return dict(n=name, level=lv, box=[float(xs.min() / K), float(ys.min() / K), float((xs.max() + 1) / K), float((ys.max() + 1) / K)])
    lakes = []
    for l in info["lakes"]: x0, y0, x1, y1 = l["box"]; s = water[y0:y1, x0:x1] > -50; m = np.zeros(water.shape, bool); m[y0:y1, x0:x1] = s; g = cv2.resize(m[y0:y1, x0:x1].astype("u1"), None, fx=.5, fy=.5, interpolation=cv2.INTER_NEAREST); ys, xs = np.nonzero(g); lakes.append(dict(n=l["n"], level=round(l["level"], 2), at=[x0 / K, y0 / K], cells=np.stack([xs, ys], 1).ravel().tolist()))
    pl = [dict(id=p["id"], n=p["n"], t=p["t"], land=p["r"], x=p["x"], k=p.get("k"), **info["places"][p["id"]]) for p in w["PLACES"]]
    (DATA / "world.json").write_text(json.dumps(dict(places=pl, regions={k: dict(n=v["name"], trait=v["trait"], text=v["text"]) for k, v in w["REGIONS"].items()}, rid=RID, rivers=info["rivers"], lakes=lakes, roads=info["roads"], bridges=info["bridges"], craters=info["craters"], lava=info["lava"], storm=storm(), pillars=info["pillars"], creatures=w["CREATURES"], times=w["TIMES"], friends=w["FRIENDS"]), ensure_ascii=False, separators=(",", ":")))
    for f in sorted(DATA.iterdir()): print("  ", f.name, round(f.stat().st_size / 1e6, 2), "МБ")
    say("дайын")
if __name__ == "__main__": main()
