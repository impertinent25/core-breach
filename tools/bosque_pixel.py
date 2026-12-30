"""Acabamento em pixel das peças lisas do Bosque: poucos tons por material, borda dura e contorno escuro.
Uso: python3 tools/bosque_pixel.py ORIGINAIS   (pasta com arvores.png, nuvens.png e ceu.png como saíram do render)
Grava por cima em assets/bosque_v035 e assets/bosque_v038. As normais (arvores_nra.png) não mudam."""
import sys
from pathlib import Path
import numpy as np
from PIL import Image

SRC = Path(sys.argv[1])
OUT = Path(__file__).resolve().parents[1] / "assets"
INK = (22, 15, 43)
BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16.0 - 0.47


def tons(rgb, mask, n, trama):
    """Reduz a n tons. A trama desloca o brilho antes de escolher o tom, como no resto do jogo."""
    h, w, _ = rgb.shape
    pal = Image.fromarray(rgb[mask].reshape(-1, 1, 3), "RGB").quantize(n, method=Image.Quantize.MAXCOVERAGE, kmeans=3, dither=Image.Dither.NONE)
    bias = np.tile(BAYER, (h // 4 + 1, w // 4 + 1))[:h, :w, None] * trama
    moved = np.clip(rgb.astype(float) + bias, 0, 255).astype(np.uint8)
    return np.asarray(Image.fromarray(moved, "RGB").quantize(palette=pal, dither=Image.Dither.NONE).convert("RGB"))


def contorno(solid):
    near = np.zeros_like(solid)
    near[1:] |= solid[:-1]; near[:-1] |= solid[1:]; near[:, 1:] |= solid[:, :-1]; near[:, :-1] |= solid[:, 1:]
    return near & ~solid


def arvores():
    a = np.asarray(Image.open(SRC / "arvores.png").convert("RGBA"))
    solid = a[..., 3] > 110
    out = np.zeros_like(a)
    for x0 in range(0, a.shape[1], 180):          # uma árvore por coluna: cada uma com a sua paleta curta
        s = (slice(None), slice(x0, x0 + 180))
        out[s][..., :3] = tons(a[s][..., :3], solid[s], 18, 16.0)
    out[..., 3] = np.where(solid, 255, 0)
    line = contorno(solid)
    out[line] = (*INK, 255)
    out[~solid & ~line] = 0
    Image.fromarray(out, "RGBA").save(OUT / "bosque_v035" / "arvores.png")


def nuvens():
    a = np.asarray(Image.open(SRC / "nuvens.png").convert("RGBA"))
    solid = a[..., 3] > 96
    out = np.zeros_like(a)
    out[..., :3] = tons(a[..., :3], solid, 4, 0.0)
    out[..., 3] = np.where(solid, 255, 0)
    out[~solid] = 0
    Image.fromarray(out, "RGBA").save(OUT / "bosque_v038" / "nuvens.png")


def ceu():
    a = np.asarray(Image.open(SRC / "ceu.png").convert("RGBA"))
    out = a.copy()
    out[..., :3] = tons(a[..., :3], np.ones(a.shape[:2], bool), 9, 0.0)
    Image.fromarray(out, "RGBA").save(OUT / "bosque_v035" / "ceu.png")


arvores(); nuvens(); ceu()
