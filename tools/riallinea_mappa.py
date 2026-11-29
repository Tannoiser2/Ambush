#!/usr/bin/env python3
"""Riallinea l'immagine di una mappa (b, be…) al reticolo del gioco (come la mappa A) e sposta di conseguenza le coordinate 3D.
Misura i puntini al centro di ogni esagono (assets/maps/mappa_X.jpg), adatta una trasformazione affine per la B e per la A
e porta la mappa nel reticolo della A. Uso: python3 tools/riallinea_mappa.py be [senza_realistica]
(la B era già allineata nella versione realistica: lì si usa «senza_realistica»; per la BE le due immagini derivano insieme)."""
import json, pathlib
import numpy as np, cv2
from scipy.ndimage import gaussian_filter
from PIL import Image
Image.MAX_IMAGE_PIXELS = None
R = pathlib.Path(__file__).resolve().parent.parent
S = 0.6; ORIG = (307 * S, 272 * S); P = (270.8 * S, 314 * S)

def misura(nome):
    a = np.asarray(Image.open(R / f"assets/maps/{nome}.jpg").convert("L"), dtype=np.float32)
    dog = gaussian_filter(a, 2.5) - gaussian_filter(a, 9)
    rows = []
    for q in range(25):
        for r in range(19):
            x = ORIG[0] + q * P[0]; y = ORIG[1] + r * P[1] + (q & 1) * P[1] * 0.5
            if x < 60 or y < 60 or x > 4140 or y > 3780:
                continue
            x0, y0 = int(x - 60), int(y - 60)
            w = dog[y0:y0 + 120, x0:x0 + 120]
            iy, ix = np.unravel_index(np.argmin(w), w.shape)
            if w[iy, ix] < -25:
                rows.append((x, y, x0 + ix, y0 + iy))
    return np.array(rows)

def adatta(rows):
    E = np.c_[rows[:, 0], rows[:, 1], np.ones(len(rows))]
    keep = np.ones(len(rows), bool)
    for _ in range(6):
        cx = np.linalg.lstsq(E[keep], rows[keep, 2], rcond=None)[0]
        cy = np.linalg.lstsq(E[keep], rows[keep, 3], rcond=None)[0]
        res = np.hypot(E @ cx - rows[:, 2], E @ cy - rows[:, 3])
        keep = res < max(3 * np.median(res[keep]), 4)
    return np.array([cx, cy, [0, 0, 1]])  # atteso -> misurato

if __name__ == "__main__":
    import sys
    lettera = sys.argv[1] if len(sys.argv) > 1 else "b"
    senza_real = "senza_realistica" in sys.argv
    A = adatta(misura("mappa_a")); B = adatta(misura("mappa_" + lettera))
    # vecchio -> nuovo: p' = A B^-1 p
    avanti = A @ np.linalg.inv(B)
    indietro = np.linalg.inv(avanti)
    print("avanti", avanti.round(5).tolist())
    elenco = [("mappa_" + lettera, "jpg"), ("mappa_%s_maschere" % lettera, "png")]
    if not senza_real:
        elenco.insert(1, ("mappa_%s_realistica" % lettera, "jpg"))
    for nome, est in elenco:
        f = R / f"assets/maps/{nome}.{est}"
        im = cv2.imread(str(f), cv2.IMREAD_COLOR)
        scala = im.shape[1] / 4200.0
        k = np.diag([scala, scala, 1.0])
        inv = k @ indietro @ np.linalg.inv(k)  # per ogni pixel nuovo, dove andare a prendere il vecchio
        out = cv2.warpAffine(im, inv[:2], (im.shape[1], im.shape[0]), flags=cv2.INTER_CUBIC | cv2.WARP_INVERSE_MAP, borderMode=cv2.BORDER_REPLICATE)
        cv2.imwrite(str(f), out, [cv2.IMWRITE_JPEG_QUALITY, 90] if est == "jpg" else [])
        print("riallineata", f.name)
    # coordinate 3D: stessa trasformazione
    def T(x, y):
        v = avanti @ np.array([x, y, 1.0]); return round(float(v[0]), 1), round(float(v[1]), 1)
    def pt(p):
        x, y = T(p[0], p[1]); return [x, y] + list(p[2:])
    f3 = R / f"data/mappa_{lettera}_3d.json"
    d = json.load(open(f3))
    for k in ["alberi", "cespugli", "ciuffi", "massi", "monumenti", "serbatoi"]:
        if k in d:
            d[k] = [pt(p) for p in d[k]]
    for k in ["case", "edifici", "muri"]:
        for e in d.get(k, []):
            for kk in ["angoli", "poly"]:
                if kk in e:
                    e[kk] = [pt(p) for p in e[kk]]
            if "rett" in e:
                e["rett"] = list(T(e["rett"][0], e["rett"][1])) + e["rett"][2:]
    json.dump(d, open(f3, "w"), separators=(",", ":"), ensure_ascii=False)
    ft = R / f"data/mappa_{lettera}.json"
    t = json.load(open(ft))
    print("terreno: curve", len(t.get("curve", [])), "gallerie", len(t.get("gallerie", [])))
