#!/usr/bin/env python3
"""Riallinea l'immagine della mappa B al reticolo del gioco (come la mappa A) e sposta di conseguenza le coordinate 3D.
Misura i puntini al centro di ogni esagono (assets/maps/mappa_X.jpg), adatta una trasformazione affine per la B e per la A
e porta la B nel reticolo della A. Uso: python3 tools/riallinea_mappa_b.py"""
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
    A = adatta(misura("mappa_a")); B = adatta(misura("mappa_b"))
    # vecchio -> nuovo: p' = A B^-1 p
    avanti = A @ np.linalg.inv(B)
    indietro = np.linalg.inv(avanti)
    print("avanti", avanti.round(5).tolist())
    np.save("/tmp/avanti_b.npy", avanti)
    for nome, scala, est in [("mappa_b", 1.0, "jpg"), ("mappa_b_realistica", 1.0, "jpg"), ("mappa_b_maschere", 700 / 4200, "png")]:
        f = R / f"assets/maps/{nome}.{est}"
        im = cv2.imread(str(f), cv2.IMREAD_COLOR)
        k = np.diag([scala, scala, 1.0])
        inv = k @ indietro @ np.linalg.inv(k)  # per ogni pixel nuovo, dove andare a prendere il vecchio
        out = cv2.warpAffine(im, inv[:2], (im.shape[1], im.shape[0]), flags=cv2.INTER_CUBIC | cv2.WARP_INVERSE_MAP, borderMode=cv2.BORDER_REPLICATE)
        if est == "jpg":
            cv2.imwrite(str(f), out, [cv2.IMWRITE_JPEG_QUALITY, 90])
        else:
            cv2.imwrite(str(f), out)
        print("riallineata", f.name)
