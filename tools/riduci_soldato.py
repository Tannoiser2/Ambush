"""Riduce un soldato o un'arma Meshy (FBX in posa a T) a pochi triangoli e ricalcola la texture su un nuovo atlante.
Uso: python3 riduci_soldato.py origine.fbx texture.jpg|auto uscita_senza_estensione facce lato_texture"""
import sys, numpy as np, pymeshlab
from PIL import Image, ImageFilter
from scipy.spatial import cKDTree

src, tex, out, facce, lato = sys.argv[1], sys.argv[2], sys.argv[3], int(sys.argv[4]), int(sys.argv[5])
if tex == "auto":
	# texture incorporata nell'FBX: il JPEG o PNG più grande
	import re, io
	b = open(src, "rb").read(); migliore = None
	for m in re.finditer(rb"\xff\xd8\xff|\x89PNG", b):
		try:
			im = Image.open(io.BytesIO(b[m.start():])); im.load()
			if migliore is None or im.size[0] * im.size[1] > migliore.size[0] * migliore.size[1]:
				migliore = im
		except Exception:
			pass
	tex = out + "_originale.png"
	migliore.convert("RGB").save(tex)
ms = pymeshlab.MeshSet(); ms.load_new_mesh(src)
m0 = ms.current_mesh()
V0 = m0.vertex_matrix(); F0 = m0.face_matrix(); W0 = m0.wedge_tex_coord_matrix().reshape(-1, 3, 2)
img = np.asarray(Image.open(tex).convert("RGB"), dtype=np.float32)
H, Wd = img.shape[:2]
def campiona(uv):
	x = np.clip((uv[:, 0] % 1.0) * (Wd - 1), 0, Wd - 1).astype(int)
	y = np.clip((1.0 - (uv[:, 1] % 1.0)) * (H - 1), 0, H - 1).astype(int)
	return img[y, x]
# punti campione sull'originale: vertici di ogni faccia, baricentri e punti medi dei lati
P = [V0[F0].reshape(-1, 3)]; C = [campiona(W0.reshape(-1, 2))]
for pesi in ([1/3, 1/3, 1/3], [0.5, 0.5, 0], [0, 0.5, 0.5], [0.5, 0, 0.5], [2/3, 1/6, 1/6], [1/6, 2/3, 1/6], [1/6, 1/6, 2/3]):
	w = np.array(pesi)[None, :, None]
	P.append((V0[F0] * w).sum(1)); C.append(campiona((W0 * w).sum(1)))
P = np.concatenate(P); C = np.concatenate(C)
albero = cKDTree(P)
print("campioni", len(P))
# riduzione
ms.meshing_decimation_quadric_edge_collapse(targetfacenum=facce, preservenormal=True, preservetopology=True, qualitythr=0.4, planarquadric=True)
ms.compute_texcoord_parametrization_triangle_trivial_per_wedge(textdim=lato, border=2, method="Basic")
m1 = ms.current_mesh()
V1 = m1.vertex_matrix(); F1 = m1.face_matrix(); W1 = m1.wedge_tex_coord_matrix().reshape(-1, 3, 2)
print("facce ridotte", len(F1))
atlante = np.zeros((lato, lato, 3), np.float32); pieno = np.zeros((lato, lato), bool)
qx, qy, qp = [], [], []
for i in range(len(F1)):
	t = W1[i] * [lato, lato]; t[:, 1] = lato - t[:, 1]
	x0, y0 = np.floor(t.min(0)).astype(int) - 1; x1, y1 = np.ceil(t.max(0)).astype(int) + 1
	xs, ys = np.meshgrid(np.arange(max(x0, 0), min(x1, lato)), np.arange(max(y0, 0), min(y1, lato)))
	pts = np.stack([xs.ravel() + 0.5, ys.ravel() + 0.5], 1)
	a, b, c = t
	den = (b[1] - c[1]) * (a[0] - c[0]) + (c[0] - b[0]) * (a[1] - c[1])
	if abs(den) < 1e-9:
		continue
	l1 = ((b[1] - c[1]) * (pts[:, 0] - c[0]) + (c[0] - b[0]) * (pts[:, 1] - c[1])) / den
	l2 = ((c[1] - a[1]) * (pts[:, 0] - c[0]) + (a[0] - c[0]) * (pts[:, 1] - c[1])) / den
	l3 = 1 - l1 - l2
	dentro = (l1 >= -0.08) & (l2 >= -0.08) & (l3 >= -0.08)
	if not dentro.any():
		continue
	L = np.clip(np.stack([l1, l2, l3], 1)[dentro], 0, 1); L /= L.sum(1, keepdims=True)
	pos = L @ V1[F1[i]]
	qx.append(xs.ravel()[dentro]); qy.append(ys.ravel()[dentro]); qp.append(pos)
qx = np.concatenate(qx); qy = np.concatenate(qy); qp = np.concatenate(qp)
d, idx = albero.query(qp, k=3)
w = 1.0 / (d + 1e-6); w /= w.sum(1, keepdims=True)
col = (C[idx] * w[:, :, None]).sum(1)
atlante[qy, qx] = col; pieno[qy, qx] = True
im = Image.fromarray(np.clip(atlante, 0, 255).astype(np.uint8))
# allarga i bordi per evitare cuciture
for _ in range(4):
	m = Image.fromarray((pieno * 255).astype(np.uint8))
	dil = im.filter(ImageFilter.MaxFilter(3))
	a = np.asarray(im).copy(); dd = np.asarray(dil)
	a[~pieno] = dd[~pieno]; im = Image.fromarray(a)
	pieno = np.asarray(m.filter(ImageFilter.MaxFilter(3))) > 0
nome_tex = out.split("/")[-1] + ".jpg"
im.save(out + ".jpg", quality=90)
# OBJ con materiale
with open(out + ".mtl", "w") as f:
	f.write("newmtl soldato\nKa 1 1 1\nKd 1 1 1\nKs 0 0 0\nmap_Kd %s\n" % nome_tex)
with open(out + ".obj", "w") as f:
	f.write("mtllib %s.mtl\nusemtl soldato\n" % out.split("/")[-1])
	s = 0.01 if (V1.max(0) - V1.min(0)).max() > 20 else 1.0  # da centimetri a metri
	for v in V1 * s: f.write("v %.5f %.5f %.5f\n" % tuple(v))
	for uv in W1.reshape(-1, 2): f.write("vt %.6f %.6f\n" % tuple(uv))
	for i, fc in enumerate(F1):
		f.write("f %d/%d %d/%d %d/%d\n" % (fc[0] + 1, 3 * i + 1, fc[1] + 1, 3 * i + 2, fc[2] + 1, 3 * i + 3))
print("scritto", out, "altezza m", round(float((V1.max(0) - V1.min(0))[1] * s), 2))
