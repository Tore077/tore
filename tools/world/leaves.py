"""Жапырақ пен өсімдік суреттері. Бұрын бір картада он шақты ірі жапырақ болатын: ағаш ойыншық сияқты көрінетін.
Енді әр картада ұсақ жапырақты бұтақтар шоғыры бар. Алыстағы ағаштың суреті де осыдан қайта түсіріледі.
  python3 leaves.py [spray|thin|crown|far|plants]          (бастапқы төрт бұтақ: tools/world/leaf_src.webp, EZ-Tree, MIT)"""
from common import *
from PIL import Image
HERE = pathlib.Path(__file__).parent; N = 1024
def over(im, nm, s, g, x, y, ang, k, lum, foot, tilt, warm=0.):
    """s бұтағын (x, y) нүктесінен ang бұрышпен өсіреді; астына көлеңке түсіреді. nm: беттің бұрышы (x, y) мен тереңдігі"""
    h, w = s.shape[:2]; c, q = math.cos(ang) * k, math.sin(ang) * k; M = np.array([[c, -q, x - c * foot * w + q * h], [q, c, y - q * foot * w - c * h]], "f4"); R = int(h * k * 1.25) + 24; x0, x1, y0, y1 = max(0, int(x) - R), min(N, int(x) + R), max(0, int(y) - R), min(N, int(y) + R)
    if x1 - x0 < 8 or y1 - y0 < 8: return
    M = M - np.array([[0, 0, x0], [0, 0, y0]], "f4"); W = lambda a: cv2.warpAffine(a, M, (x1 - x0, y1 - y0), flags=cv2.INTER_AREA); a, d = W(s), W(g); I, J = im[y0:y1, x0:x1], nm[y0:y1, x0:x1]; al = a[..., 3:]; sh = cv2.GaussianBlur(np.roll(a[..., 3], (7, 3), (0, 1)), (0, 0), 6)[..., None]
    I[..., :3] *= 1 - .34 * sh; J[..., 2:] *= 1 - .30 * sh; t = np.array([lum * (1 + warm), lum, lum * (1 - warm)], "f4"); I[..., :3] = I[..., :3] * (1 - al) + a[..., :3] * t; I[..., 3:] = I[..., 3:] * (1 - al) + al
    e = np.maximum(al, 1e-3); u, v = d[..., :1] / e, d[..., 1:2] / e; ca, sa = math.cos(ang), math.sin(ang); n = np.concatenate([u * ca - v * sa + tilt[0], u * sa + v * ca + tilt[1], np.ones_like(u)], 2); J[...] = J * (1 - al) + n * al
def layer(l):
    s = np.asarray(Image.open(HERE / "leaf_src.webp").convert("RGBA"), "f4")[512 * l:512 * l + 512] / 255; s[..., :3] = s[..., :3] ** 2.2; s[..., 3] = SM_(.30, .62, s[..., 3]); lum = s[..., :3] @ np.array([.3, .59, .11], "f4"); s[..., :3] *= s[..., 3:]; al = s[..., 3:]; r = np.random.default_rng(11 + l); foot = [.48, .47, .49, .45][l]; pine = l == 3
    m = lum[al[..., 0] > .5].mean(); hgt = blur(np.log(lum / m + .15) * al[..., 0], 1.6); gx, gy = cv2.Sobel(hgt, cv2.CV_32F, 1, 0) * .55, cv2.Sobel(hgt, cv2.CV_32F, 0, 1) * .55; ramp = (np.arange(512, dtype="f4") / 512 - foot) * 1.5; g = np.dstack([(-gx + ramp[None, :]) * al[..., 0], (-gy - np.clip(lum / m - 1, -.8, 1) * .45) * al[..., 0]]).astype("f4")
    im, nm = np.zeros((N, N, 4), "f4"), np.dstack([np.zeros((N, N, 2), "f4"), np.ones((N, N, 1), "f4")]); col = np.array([[.10, .075, .05], [.06, .05, .045], [.16, .11, .07], [.11, .07, .045]][l]); T, L = [], []; stem = lambda v: np.array([N * (.5 + .020 * math.sin(v * 5 + l)), N * (1 - .86 * v)]); size = [.35, .37, .36, .37][l]; nb = 13
    L.append([stem(v) for v in np.linspace(0, 1, 30)])
    for i in range(nb):          # сабақ -> бұтақ -> бұтақша: ұшына қарай қысқара береді
        v = .05 + .83 * i / (nb - 1); sd = 1 if i % 2 else -1; a0 = sd * math.radians((80 if pine else 74) - 34 * v + r.uniform(-8, 8)); ln = N * (.50 - .34 * v) * r.uniform(.84, 1.10); p0 = stem(v); be = -sd * r.uniform(.10, .45); q = [p0]; m_ = max(3, int(ln / (N * .056)))
        for j in range(1, m_ + 1): a = a0 + be * j / m_; q.append(q[-1] + np.array([math.sin(a), -math.cos(a)]) * ln / m_)
        L.append(q); z = r.random()
        for j in range(1, m_ + 1):
            a = a0 + be * j / m_; w = (1 if j % 2 else -1); T.append((z + r.uniform(-.25, .25), *q[j], a + (w * math.radians(r.uniform(28, 62)) if j < m_ else 0), size * r.uniform(.78, 1.14) * (1.06 if j == m_ else 1)))
    for j in range(9): v = .30 + .70 * j / 8; T.append((1. + j * .1, *stem(v), (1 if j % 2 else -1) * r.uniform(.3, .9) if j < 8 else 0., size * r.uniform(.9, 1.1)))
    for q, w in zip(L, [8] + [4] * 99):
        for i in range(len(q) - 1): cv2.line(im, tuple(int(t) for t in q[i]), tuple(int(t) for t in q[i + 1]), (*map(float, col), 1.), max(1, int(w * (1 - .75 * i / len(q)))), cv2.LINE_AA)
    T.sort()
    for j, (_, x, y, a, k) in enumerate(T): over(im, nm, s, g, x, y, a, k * r.choice([1, 1, .8]), (.62 + .50 * j / len(T)) * r.uniform(.80, 1.18), foot, r.normal(0, .42, 2), r.uniform(-.05, .12))
    m = im[..., 3] > .5; rgb = im[..., :3] / np.maximum(im[..., 3:], 1e-3); c, w = rgb * m[..., None], m[..., None] * 1.; f = al[..., 0] > .5; k = s[..., :3][f].mean() / rgb[m].mean(); say("бұтақ", l, "бұтақша", len(T), "жабылуы", round(float(m.mean()), 2), "бұрын", round(float(f.mean()), 2))
    for z in (3, 9, 27, 81): bc, bw = blur(rgb * m[..., None], z), blur(m.astype("f4"), z)[..., None]; c = np.where(w > 0, c, np.where(bw > .01, bc / np.maximum(bw, 1e-5), 0)); w = np.maximum(w, bw > .01)
    nm[..., :2] = np.clip(nm[..., :2], -1.2, 1.2) / 1.2 * .5 + .5; nm[~m] = [.5, .5, .8]; return np.dstack([np.clip(c * k, 0, 1) ** (1 / 2.2), im[..., 3]]), nm
def spray():
    from multiprocessing import get_context
    with get_context("fork").Pool(4) as pool: out = pool.map(layer, range(4))
    u8 = lambda a: (np.clip(a, 0, 1) * 255).astype("u1"); Image.fromarray(u8(np.vstack([o[0] for o in out])), "RGBA").save(DATA / "leaves.webp", quality=90, alpha_quality=95, exact=True); Image.fromarray(u8(np.vstack([o[1] for o in out]))).save(DATA / "leaves_n.webp", quality=90)
    if not (DATA / "leaves_n.webp.import").exists(): (DATA / "leaves_n.webp.import").write_text("\n".join("slices/vertical=4" if x.startswith("slices/vertical") else x.replace("far_n.webp", "leaves_n.webp") for x in (DATA / "far_n.webp.import").read_text().split("\n") if not x.startswith(("uid=", "path", "dest_files"))))
    Image.fromarray(np.vstack([u8(np.hstack([o[..., :3] * o[..., 3:] + .8 * (1 - o[..., 3:]) for o, _ in out])), u8(np.hstack([n for _, n in out]))])).resize((1600, 800)).save("/tmp/spray.png")
SM_ = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
def far():
    """Алыс ағаштың 8x8 бұрыштан түсірілген суреттері: геометриясы trees.dat ішінен, жапырағы жаңа"""
    import zlib; from treepack import raster, hemi, KIND, BARK, G, FR
    L = np.asarray(Image.open(DATA / "leaves.webp").convert("RGBA").resize((512, 2048), Image.LANCZOS), "f4") / 255; B = np.asarray(Image.open(DATA / "bark.webp").convert("RGB"), "f4") / 255; ix = json.loads((DATA / "trees.json").read_text()); raw = zlib.decompress((DATA / "trees.dat").read_bytes()); FR = 256; S = FR * 3; Q0 = []; KK = [k for k in KIND if k != "bush"]
    for k in KK:
        d = ix[f"{k}0_0"]; g = []
        for q in d["s"]: A_ = lambda a, c, t="<f4", n=q["v"]: np.frombuffer(raw, t, n * c, q[a]).reshape(-1, c); u = A_("u", 2) * (2 if q["m"] == "leaf" else 1); t = (B[512 * d["bark"]:][:512] if q["m"] == "bark" else L[512 * d["leaf"]:][:512]); g.append((A_("p", 3), A_("n", 3), u.astype("f4"), np.dstack([t, np.ones((512, 512), "f4")]) if t.shape[2] == 3 else t, np.frombuffer(raw, "<i4", q["ni"], q["i"]).reshape(-1, 3)))
        Q0.append((d["rad"], d["cy"], g))
    def one(a):
        rad, cy, g, i, j = a; f = hemi(i, j); up_ = np.array([0, 1., 0]) if abs(f[1]) < .98 else np.array([0, 0, -1.]); x = np.cross(up_, f); x /= np.linalg.norm(x); y = np.cross(f, x); buf, z = np.zeros((S, S, 7), "f4"), np.full((S, S), 1e9, "f4")
        for p, n, u, tx, t in g: q = p - [0, cy, 0]; P = np.stack([(q @ x / rad * .5 + .5) * S, (.5 - q @ y / rad * .5) * S, -(q @ f)], 1).astype("f4"); raster(P, u, np.asarray(n, "f4"), np.asarray(t, "i4"), np.ascontiguousarray(tx, "f4"), 0, buf, z, S)
        k = z < 1e8; zz = np.where(k, z, 0).astype("f4"); ao = np.ones((S, S), "f4")          # бұтақ арасындағы қуыс қараңғы: алыстан да көлемді көрінеді
        for sg, w in ((10, .050), (38, .13)): b = cv2.GaussianBlur(zz, (0, 0), sg) / np.maximum(cv2.GaussianBlur(k.astype("f4"), (0, 0), sg), .05); ao *= np.clip(1 - .6 * (zz - b) / (rad * w), .60, 1.18)
        buf[..., :3] *= np.where(k, np.clip(ao, .25, 1.35), 1)[..., None]
        o = buf.reshape(FR, 3, FR, 3, 7).mean((1, 3)); m = np.maximum(o[..., 3:4], 1e-3); nn = o[..., 4:] / m; nn /= np.maximum(np.linalg.norm(nn, axis=-1, keepdims=True), 1e-3); return np.dstack([o[..., :3] / m, o[..., 3]]), nn * .5 + .5
    from multiprocessing import get_context; one_ = [(r, c, g, i, j) for r, c, g in Q0 for i in range(G) for j in range(G)]; globals()["ONE_"] = one; globals()["JOB_"] = one_
    with get_context("fork").Pool(4) as pool: R = pool.map(work, range(len(one_)), 8)
    A_, N__ = [], []
    for l, k in enumerate(KK):
        al, no = np.zeros((G * FR, G * FR, 4), "f4"), np.zeros((G * FR, G * FR, 3), "f4")
        for i in range(G):
            for j in range(G): al[j * FR:(j + 1) * FR, i * FR:(i + 1) * FR], no[j * FR:(j + 1) * FR, i * FR:(i + 1) * FR] = R[l * G * G + i * G + j]
        e = al[..., 3] > .15; c_ = al[..., :3] * e[..., None]
        for s in (2, 6, 18): bc, bw = blur(al[..., :3] * e[..., None], s), blur(e * 1., s)[..., None]; c_ = np.where((c_.sum(-1, keepdims=True) > 0), c_, np.where(bw > .02, bc / np.maximum(bw, 1e-5), 0))
        al[..., :3] = c_; A_.append(np.clip(al * 255, 0, 255).astype("u1")); N__.append(np.clip(no * 255, 0, 255).astype("u1"))
    Image.fromarray(np.vstack(A_), "RGBA").save(DATA / "far.webp", quality=88, alpha_quality=95, exact=True); Image.fromarray(np.vstack(N__)).save(DATA / "far_n.webp", quality=85); say("алыс ағаштар дайын"); a = np.hstack([q[768:1024, 768:1024] for q in A_]); a = np.where(a[..., 3:] > 110, a[..., :3], 200).astype("u1"); Image.fromarray(a).resize((1536, 256)).save("/tmp/far.png")
def work(i): return globals()["ONE_"](globals()["JOB_"][i])
def thin():
    """Жаңа бұтақ суреті қоюырақ, сондықтан жапырақ картасының үштен бірі керек емес: видеокартаға жеңіл. Қайта іске қосуға болады."""
    import zlib; ix = json.loads((DATA / "trees.json").read_text()); raw = bytearray(zlib.decompress((DATA / "trees.dat").read_bytes()))
    for n, d in ix.items():
        k = {"oak": (.68, .66), "ash": (.70, .66), "aspen": (.86, 1.), "pine": (.62, .92), "giant": (.72, .80)}.get(n[:-3]) if n[-2:-1] == "_" else None
        for q in d["s"] if k else []:
            if q["m"] != "leaf": continue
            c = 4 if n.endswith("_0") else 2; m = q.setdefault("ni0", q["ni"]); I = np.frombuffer(bytes(raw[q["i"]:q["i"] + m * 4]), "<i4").reshape(-1, 3 * c); I = I[np.argsort(I[:, 0])]; o = np.random.default_rng(len(I)).permutation(len(I)); raw[q["i"]:q["i"] + m * 4] = I[o].tobytes(); q["ni"] = int(len(I) * k[int(n[-1])]) * 3 * c
    (DATA / "trees.dat").write_bytes(zlib.compress(bytes(raw), 9)); (DATA / "trees.json").write_text(json.dumps(ix, separators=(",", ":"), ensure_ascii=False)); say("сирету дайын")
def crown(show=False):
    """Ағаштың басын толтырады: бұтақтар арасы бос, шоқ-шоқ болып тұратын. Бар картаның бесіндісін діңді айналдыра көшіріп, екі есе үлкейтеді; суреті де екі рет ұсақ қайталанады, сондықтан жапырақтың өзі үлкеймейді. Үшбұрыш 20%-ға ғана өседі. Қайта іске қосуға болады: nf бастапқы нүктелердің саны."""
    import zlib; from meshio import Pack; ix = json.loads((DATA / "trees.json").read_text()); raw = zlib.decompress((DATA / "trees.dat").read_bytes()); pk = Pack(True)
    #  аты: (LOD0, LOD1 үлесі, картаның үлкеюі, діңге жақындауы)
    FILL = dict(oak=(.17, .20, 2., .84), ash=(.17, .20, 2., .84), aspen=(.17, .20, 1.8, .84), pine=(.24, .24, 1.6, .92), giant=(.15, .18, 1.9, .86))
    for n, d in ix.items():
        if n == "_z": continue
        k = FILL.get(n[:-3]) if n[-2:-1] == "_" and not n.startswith("clump") else None; sf, ex = [], []; get = lambda q, a, c, t="<f4", m=None: np.frombuffer(raw, t, (m or q["v"]) * c, q[a]).reshape(-1, c).copy(); lod = int(n[-1]); bark = next((q for q in d["s"] if q["m"] == "bark"), None)
        for q in d["s"]:
            m0 = q.get("ni0", q["ni"]); P, N_, U, C, I = get(q, "p", 3), get(q, "n", 3), get(q, "u", 2), get(q, "c", 4), get(q, "i", 1, "<i4", m0).ravel(); e = dict(ni=q["ni"], **({"ni0": m0} if "ni0" in q else {}))
            if k and q["m"] == "leaf":
                nf = q.get("nf", q["v"]); P, N_, U, C = P[:nf], N_[:nf], U[:nf], C[:nf]; g = 4 if lod else 8; c = 3 * g // 2; B_ = I.reshape(-1, c); used = np.arange(len(B_)) < q["ni"] // c; org = B_.max(1) < nf; B_, used = B_[org], used[org]; one = B_[0] - B_[0].min()
                y, W = get(bark, "p", 3)[:, 1], get(bark, "p", 3); J = get(bark, "i", 1, "<i4", bark["ni"]).reshape(-1, 3); lab = np.arange(len(W))          # діңінің осі: бірінші байланысқан бөлік
                for _ in range(400):
                    t = lab.copy(); mn = lab[J].min(1); [np.minimum.at(t, J[:, a], mn) for a in range(3)]; t = t[t]
                    if (t == lab).all(): break
                    lab = t
                st = lab == lab[J[0, 0]]; top = y[st].max(); hs = np.linspace(0, top, 14); near = [np.abs(y[st] - h) < top / 12 for h in hs]; ok = [i for i, a in enumerate(near) if a.any()]; ax_ = np.array([W[st][near[i]].mean(0) for i in ok]); hs = hs[ok]
                r = np.random.default_rng(17 + lod); s_ = r.permutation(nf // g)[:int(nf // g * k[lod])]; v = g * s_[:, None] + np.arange(g); p, nn = P[v].astype("f8"), N_[v].astype("f8"); ce = p.mean(1, keepdims=True); an = r.uniform(.7, 5.6, len(s_))[:, None, None]; co, si = np.cos(an), np.sin(an)
                rot = lambda a: np.concatenate([a[..., :1] * co + a[..., 2:] * si, a[..., 1:2], a[..., 2:] * co - a[..., :1] * si], 2); a = np.stack([np.interp(ce[..., 1], hs, ax_[:, 0]), ce[..., 1] * 0, np.interp(ce[..., 1], hs, ax_[:, 2])], 2); mid = np.median(P[:, 1]); w = rot(ce - a) * [k[3], 1, k[3]] + a; w[..., 1] = mid + (w[..., 1] - mid) * .92
                p = w + rot(p - ce) * k[2]; nn = rot(nn); cc = C[v].copy(); cc[..., 1] = (cc[..., 1] + .37) % 1; cc[..., 2] *= .88; F = one[None] + np.arange(len(s_))[:, None] * g + nf; on = np.concatenate([B_[used], F]); on = on[np.random.default_rng(3).permutation(len(on))]
                P, N_, U, C = np.concatenate([P, p.reshape(-1, 3)]), np.concatenate([N_, nn.reshape(-1, 3)]), np.concatenate([U, U[v].reshape(-1, 2) * 2]), np.concatenate([C, cc.reshape(-1, 4)]); I = np.concatenate([on, B_[~used]]).ravel(); e = dict(ni=int(on.size), ni0=int(I.size), nf=int(nf))
            sf.append((q["m"], P, N_, U, C, I)); ex.append(e)
        meta = {a: b for a, b in d.items() if a != "s"}
        if k and "rad" in meta: A_ = np.concatenate([a[1] for a in sf]); cy = float(A_[:, 1].min() + A_[:, 1].max()) / 2; meta.update(cy=cy, rad=float(np.linalg.norm(A_ - [0, cy, 0], axis=1).max()))
        pk.add(n, sf, **meta); [q.update(e) for q, e in zip(pk.idx[n]["s"], ex)]
        if k: say(n, "жапырақ үшбұрышы", [q["ni"] // 3 for q in pk.idx[n]["s"] if q["m"] == "leaf"], "радиус", round(meta.get("rad", 0), 1))
    pk.save("trees")
def plants():
    """plants.webp: төрт баған, әрқайсысы 256x1024: қырыққұлақ, жалпақ жапырақ, бұтақша, жусан"""
    W, H = 512, 2048; r = np.random.default_rng(4); out = []
    def blade(im, al, x, y, a, l, w, c, lit=.0, n=9, tooth=0.):          # бір жапырақша: ортасында сызығы бар
        t = np.linspace(0, 1, n); b = np.sin(np.pi * np.clip(t ** .8, 0, 1)) * w * (1 + tooth * np.where(np.arange(n) % 2, 1, -1)); dx, dy = math.sin(a), -math.cos(a); px, py = x + dx * l * t, y + dy * l * t
        for sd, k in ((1, 1 + lit), (-1, 1 - lit)): P = np.concatenate([np.stack([px, py], 1), np.stack([px + dy * -b * sd, py + dx * b * sd], 1)[::-1]]); q = [np.round(P * 8).astype("i4")]; cv2.fillPoly(im, q, tuple(float(v * k) for v in c), cv2.LINE_AA, 3); cv2.fillPoly(al, q, 1., cv2.LINE_AA, 3)
    im, al = np.zeros((H, W, 3), "f4"), np.zeros((H, W), "f4"); base = np.array([.060, .150, .032]); n = 34          # қырыққұлақ
    for i in range(n):
        v = i / (n - 1); y = H * (.93 - .90 * v); L = W * .47 * math.sin(math.pi * min(1, (v * .84 + .13))) ** .8 * r.uniform(.92, 1.06)
        for sd in (-1, 1):
            a = sd * math.radians(76 - 26 * v + r.uniform(-4, 4)); m = 13
            for j in range(m):
                t = (j + .5) / m; x_, y_ = W / 2 + math.sin(a) * L * t, y - math.cos(a) * L * t; ll = H * .020 * math.sin(math.pi * min(1, .16 + t * .80)) ** .7 * (1.15 - .4 * v); c = base * r.uniform(.72, 1.28) * (.80 + .5 * t) * (1 + .35 * v)
                for s2 in (-1, 1): blade(im, al, x_, y_, a + s2 * math.radians(62), ll, ll * .30, c, .16 * s2, 7)
            cv2.line(im, (W // 2, int(y)), (int(W / 2 + math.sin(a) * L), int(y - math.cos(a) * L)), (.10, .20, .05), 3, cv2.LINE_AA)
    cv2.line(im, (W // 2, H), (W // 2, int(H * .05)), (.12, .15, .05), 9, cv2.LINE_AA); cv2.line(al, (W // 2, H), (W // 2, int(H * .05)), 1., 9, cv2.LINE_AA); out.append((im, al))
    im, al = np.zeros((H, W, 3), "f4"), np.zeros((H, W), "f4"); t = np.linspace(0, 1, 60); b = np.sin(np.pi * t ** .62).clip(0) ** .8 * W * .40 * (1 + .035 * np.sin(t * 70)); y = H * (.86 - .84 * t); P = np.concatenate([np.stack([W / 2 - b, y], 1), np.stack([W / 2 + b, y], 1)[::-1]]); cv2.fillPoly(al, [np.round(P * 8).astype("i4")], 1., cv2.LINE_AA, 3)          # жалпақ жапырақ
    yy, xx = np.mgrid[0:H, 0:W].astype("f4"); u = np.abs(xx - W / 2) / (W * .4); ve = np.sin((yy / H * 13 + u * 1.6) * 2 * np.pi); mot = cv2.resize(r.random((64, 16)).astype("f4"), (W, H), interpolation=cv2.INTER_CUBIC); lum = .80 + .16 * np.abs(ve) + .32 * (mot - .5) - .30 * np.clip(u - .7, 0, 1); im = np.array([.075, .165, .040], "f4") * lum[..., None]; vein = (np.abs(ve) < .16) | (np.abs(xx - W / 2) < W * .018 * (1.3 - .8 * (1 - yy / H))); im = np.where(vein[..., None], im * [1.75, 1.45, 1.6], im); hole = cv2.resize(r.random((128, 32)).astype("f4"), (W, H), interpolation=cv2.INTER_CUBIC); al = al * (1 - ((hole > .985) & (u > .25))); im = np.where((hole > .93)[..., None], np.array([.19, .15, .05], "f4"), im); cv2.line(im, (W // 2, H), (W // 2, int(H * .84)), (.16, .20, .08), 26, cv2.LINE_AA); cv2.line(al, (W // 2, H), (W // 2, int(H * .84)), 1., 26, cv2.LINE_AA); out.append((im.astype("f4"), al.astype("f4")))
    s = np.asarray(Image.open(HERE / "leaf_src.webp").convert("RGBA"), "f4")[512:1024] / 255; q = cv2.resize(s, (W * 2, H), interpolation=cv2.INTER_CUBIC)[:, W // 2 - 40:W // 2 - 40 + W]; out.append(((np.clip(q[..., :3], 0, 1) ** 2.2 * [.95, 1., .7]).astype("f4"), SM_(.3, .6, q[..., 3]).astype("f4")))
    im, al = np.zeros((H, W, 3), "f4"), np.zeros((H, W), "f4")          # масақты шөп
    for i in range(9):
        x0, x1 = W / 2 + r.uniform(-20, 20), W / 2 + r.uniform(-.40, .40) * W; h = H * r.uniform(.55, .95); t = np.linspace(0, 1, 40); X, Y = x0 + (x1 - x0) * t ** 2, H - h * t; c = np.array([.34, .27, .11]) * r.uniform(.75, 1.25)
        for a, b in zip(range(39), range(1, 40)): p0, p1 = (int(X[a]), int(Y[a])), (int(X[b]), int(Y[b])); cv2.line(im, p0, p1, tuple(map(float, c * [.62, .86, .6])), 5, cv2.LINE_AA); cv2.line(al, p0, p1, 1., 5, cv2.LINE_AA)
        for j in range(26):
            k = 28 + int(11 * j / 26); an = math.atan2(X[k] - X[k - 1], Y[k - 1] - Y[k]); [blade(im, al, X[k] + r.uniform(-2, 2), Y[k] - j % 3 * 5, an + sd * .45, H * .021, 6.5, c * r.uniform(.8, 1.3), .2, 6) for sd in (-1, 1)]
    out.append((im, al)); R = []
    for im, al in out:
        im, al = cv2.resize(im, (256, 1024), interpolation=cv2.INTER_AREA), cv2.resize(al, (256, 1024), interpolation=cv2.INTER_AREA); m = al > .5; e = al > .02; rgb = im / np.maximum(np.where(e, 1, 1), 1e-3)[..., None]; c = rgb * m[..., None]; w = m[..., None] * 1.
        for z in (2, 6, 18, 54): bc, bw = blur(rgb * m[..., None], z), blur(m.astype("f4"), z)[..., None]; c = np.where(w > 0, c, np.where(bw > .01, bc / np.maximum(bw, 1e-5), 0)); w = np.maximum(w, bw > .01)
        R.append(np.dstack([np.clip(c, 0, 1) ** (1 / 2.2), al])); say("өсімдік", "жабылуы", round(float(m.mean()), 2), "түсі", rgb[m].mean(0).round(3))
    A = np.hstack(R); Image.fromarray((np.clip(A, 0, 1) * 255).astype("u1"), "RGBA").save(DATA / "plants.webp", quality=92, alpha_quality=95, exact=True); Image.fromarray((np.clip(A[..., :3] * A[..., 3:] + .8 * (1 - A[..., 3:]), 0, 1) * 255).astype("u1")).save("/tmp/plants.png")
if __name__ == "__main__": [dict(spray=spray, far=far, thin=thin, crown=crown, plants=plants)[a]() for a in (sys.argv[1:] or ["spray", "thin", "crown", "far", "plants"])]
