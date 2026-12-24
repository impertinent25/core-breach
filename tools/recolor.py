"""Troca de cor de folhas prontas (matiz, saturação e brilho). stage_zones.py usa para as paredes das áreas novas."""
import colorsys, json, os, shutil
import numpy as np
from PIL import Image

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "sprites")
# novo: (origem, giro do matiz de 0 a 1, saturação, brilho). Os zumbis das áreas novas já têm boneco próprio em gen_dolls.py.
KINDS = {}


def shift(im, dh, ks, kv):
    a = np.asarray(im.convert("RGBA")).astype(float) / 255
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    mx, mn = a[..., :3].max(-1), a[..., :3].min(-1)
    d = mx - mn
    h = np.zeros_like(mx)
    m = d > 1e-6
    rc = np.where(m, (mx - r) / np.where(m, d, 1), 0); gc = np.where(m, (mx - g) / np.where(m, d, 1), 0); bc = np.where(m, (mx - b) / np.where(m, d, 1), 0)
    h = np.where(mx == r, bc - gc, np.where(mx == g, 2 + rc - bc, 4 + gc - rc)) / 6 % 1
    s = np.where(mx > 0, d / np.where(mx > 0, mx, 1), 0)
    # Só muda o que tem cor: contorno escuro, olhos e dentes ficam como estão.
    keep = s < .16
    h2 = (h + dh) % 1; s2 = np.clip(s * ks, 0, 1); v2 = np.clip(mx * kv, 0, 1)
    i = (h2 * 6).astype(int) % 6; f = h2 * 6 - np.floor(h2 * 6)
    p, q, t = v2 * (1 - s2), v2 * (1 - s2 * f), v2 * (1 - s2 * (1 - f))
    out = np.zeros_like(a)
    for k, (x, y, z) in enumerate(((v2, t, p), (q, v2, p), (p, v2, t), (p, q, v2), (t, p, v2), (v2, p, q))):
        sel = i == k
        out[..., 0][sel], out[..., 1][sel], out[..., 2][sel] = x[sel], y[sel], z[sel]
    out[..., :3][keep] = a[..., :3][keep]
    out[..., 3] = a[..., 3]
    return Image.fromarray((out * 255 + .5).astype(np.uint8))


if __name__ == "__main__":
    for new, (src, dh, ks, kv) in KINDS.items():
        shift(Image.open(f"{OUT}/{src}.png"), dh, ks, kv).save(f"{OUT}/{new}.png")
        shutil.copy(f"{OUT}/{src}.json", f"{OUT}/{new}.json")
        print(new)
