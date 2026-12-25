"""Peças dos menus e painéis: moldura de bengala doce com lâmpadas, laços dos cantos e botões com desenho.
Uso: python3 ui32.py [nomes]"""
import json, sys
from math import sin, cos, pi
import fx32
from fx32 import *
from armas32 import frente

ROSA, ROSA2, CREME, OURO, OURO2 = "#f0609c", "#c83c7c", "#fff4f8", "#ffc84a", "#e89c2c"
AZUL, VERDE, ROXO, ROXO2, PRETO, VERM = "#4cc4e8", "#58c878", "#8c5cd8", "#6438a8", "#2a2038", "#f04050"


def caixa(d, x, y, z, a, b, c, cor, m=None):
    d.obj(unit("box"), T(x, y, z) @ (m or R("Z", 0)) @ S(a, b, c), M(cor))


def disco(d, r, cor, borda, y=0):
    d.ell((0, y + 2, 0), (r, 4, r), M(borda))
    d.ell((0, y, 0), (r - 3, 4.4, r - 3), M(cor))


def coracao(d, cor, k=1.0, y=0, z=0):
    for s_ in (-1, 1):
        d.ell((s_ * 4.6 * k, y, z + 3 * k), (6 * k, 4 * k, 5.8 * k), M(cor))
        d.cap((s_ * 5.6 * k, y, z + .6 * k), (0, y, z - 7.6 * k), 4.6 * k, 1.8 * k, M(cor))
    d.ell((0, y, z - 1.6 * k), (5 * k, 4 * k, 5 * k), M(cor))


def estrela(d, cor, k=1.0, y=0, z=0):
    d.ell((0, y, z), (5 * k, 3.4 * k, 5 * k), M(cor))
    for i in range(5):
        a = pi / 2 + i * 2 * pi / 5
        d.cap((cos(a) * 3 * k, y, z + sin(a) * 3 * k), (cos(a) * 10.4 * k, y, z + sin(a) * 10.4 * k), 4 * k, 1.5 * k, M(cor))


def laco(d, cor, cor2, k=1.0, x=0, y=0, z=0):
    for s_ in (-1, 1):
        d.ell((x + s_ * 7 * k, y, z + 1.6 * k), (6.6 * k, 4 * k, 5.4 * k), M(cor), R("Y", -s_ * 18))
        d.ell((x + s_ * 7.4 * k, y - 3.4 * k, z + 1.4 * k), (3 * k, 1.4 * k, 2.4 * k), M(cor2), R("Y", -s_ * 18))
        d.cap((x + s_ * 1.6 * k, y + 1, z - 2 * k), (x + s_ * 5.6 * k, y + 1, z - 10 * k), 2 * k, 3 * k, M(cor2))
    d.ell((x, y - 2 * k, z), (3.4 * k, 3.4 * k, 3.6 * k), M(cor))


def icone(d, p):
    """Botões grandes do menu."""
    n = p["n"]
    d.m = frente(12) @ S(*[p.get("k", 1.0)] * 3)
    if n == "jogar":
        disco(d, 25, ROSA, OURO)
        A = [(-7, -7, 11), (-7, -7, -11), (12, -7, 0)]
        for i in range(3):
            d.cap(A[i], A[(i + 1) % 3], 3.6, 3.6, M(CREME))
        for t in (.25, .5, .75):
            d.cap((-7 + 19 * t, -7, 11 * (1 - t)), (-7 + 19 * t, -7, -11 * (1 - t)), 3.4, 3.4, M(CREME))
    elif n == "roupas":
        d.chain([(0, 0, 18), (0, 0, 21), (2.6, 0, 23.4), (0, 0, 25.6), (-2.6, 0, 24)], [1.2] * 5, M(OURO))
        d.cap((-11, 0, 13), (0, 0, 18), 1.6, 1.6, M(OURO)); d.cap((11, 0, 13), (0, 0, 18), 1.6, 1.6, M(OURO))
        d.ell((0, 0, 6), (8.4, 6, 9), M(ROSA))
        for s_ in (-1, 1):
            d.ell((s_ * 10, 0, 10.6), (5.4, 5, 4.8), M(CREME))
        for i in range(9):
            a = pi + i / 8 * pi
            d.cap((cos(a) * 6, sin(a) * 5, 0), (cos(a) * 18, sin(a) * 9, -17), 3.4, 5.6, M(ROSA if i % 2 else "#ff8fb8"))
        d.ell((0, -2, -9), (14, 7, 9), M(ROSA))
        laco(d, VERM, "#a01c38", .72, 0, -8, 1)
    elif n == "salvos":
        caixa(d, 0, 3, 0, 17, 4.4, 21, ROXO2); caixa(d, 1.6, 0, 0, 15.6, 4, 19, CREME)
        caixa(d, 0, -5, 0, 17, 1.6, 21, ROXO)
        d.cap((-15.6, -4, 20), (-15.6, -4, -20), 3, 3, M(OURO))
        coracao(d, ROSA, 1.15, -8, 1)
        for x, z in ((13, 17), (13, -17)):
            d.ell((x, -7, z), (2.6, 1.6, 2.6), M(OURO))
    elif n == "ajuda":
        d.ell((0, 0, 2), (24, 7, 20), M(AZUL)); d.cap((-9, 0, -12), (-15, 0, -23), 6, 1.6, M(AZUL))
        d.chain([(-6.4, -8, 8), (-4, -8, 13), (1, -8, 14.6), (6, -8, 11.6), (6, -8, 6.6), (1, -8, 2.4), (0, -8, -2.6)], [3] * 7, M(CREME))
        d.ell((0, -8.4, -10), (3.4, 2.6, 3.4), M(CREME))
    elif n == "opcoes":
        for i in range(8):
            a = i * 45 + 10
            caixa(d, cos(a * pi / 180) * 20, 0, sin(a * pi / 180) * 20, 5.6, 5, 5, OURO2, R("Y", -a))
        d.ell((0, 0, 0), (19.5, 6, 19.5), M(OURO)); d.ell((0, -5, 0), (9, 3, 9), M(PRETO)); d.ell((0, -7, 0), (4.4, 2.4, 4.4), M(ROSA))
    elif n == "sair":
        caixa(d, 3, 3, 0, 16, 3, 23, OURO2); caixa(d, 3, 0, -1, 13, 3, 20.6, PRETO)
        caixa(d, 8.4, -4, -1, 9.6, 2, 20.6, ROXO, R("Z", -24)); d.ell((2, -8.6, -1), (2.2, 2.2, 2.2), M(OURO))
        d.cap((-3, -9, 0), (-21, -9, 0), 3, 3, M(VERDE))
        for s_ in (-1, 1):
            d.cap((-22, -9, 0), (-14, -9, s_ * 8), 3, 3, M(VERDE))


def sinal(d, p):
    """Desenhos pequenos: certo, errado, cadeado, coração, coração vazio, estrela, presente, seta."""
    n = p["n"]
    d.m = frente(8) @ S(*[p.get("k", 1.0)] * 3)
    if n == "certo":
        d.cap((-7, 0, 0), (-2, 0, -6), 3, 3, M(VERDE)); d.cap((-2, 0, -6), (8, 0, 7), 3, 3, M(VERDE))
    elif n == "errado":
        d.cap((-6.4, 0, -6.4), (6.4, 0, 6.4), 3, 3, M(VERM)); d.cap((-6.4, 0, 6.4), (6.4, 0, -6.4), 3, 3, M(VERM))
    elif n == "cadeado":
        d.chain([(-4.8, 1, 1), (-4.8, 1, 5), (-2.8, 1, 8.4), (2.8, 1, 8.4), (4.8, 1, 5), (4.8, 1, 1)], [1.7] * 6, M("#cfe4f8"))
        d.ell((0, 0, -4), (9, 5, 7.4), M(OURO)); d.ell((0, -5, -3), (2, 1.4, 2.2), M(PRETO)); d.cap((0, -5, -4), (0, -5, -7), 1.2, 1.2, M(PRETO))
    elif n in ("coracao", "vazio"):
        coracao(d, VERM if n == "coracao" else "#5a4a78", 1.05)
        if n == "coracao":
            d.ell((-4.6, -4.4, 5), (1.8, 1, 1.4), M(CREME))
    elif n == "estrela":
        estrela(d, OURO, 1.05)
    elif n == "presente":
        caixa(d, 0, 0, -4, 9, 8, 6, AZUL); caixa(d, 0, 0, 2.6, 10, 9, 2, "#8fe0f8")
        caixa(d, 0, -.6, -4, 2, 8.4, 6.2, ROSA); caixa(d, 0, -.6, 2.6, 2.2, 9.4, 2.2, ROSA)
        laco(d, ROSA, ROSA2, .62, 0, -1, 7.4)
    elif n == "seta":
        d.cap((-3, 0, 8), (5, 0, 0), 3, 3, M(OURO)); d.cap((5, 0, 0), (-3, 0, -8), 3, 3, M(OURO))


def canto(d, p):
    d.m = frente(0) @ R("Y", 0)
    d.ell((0, 3, 0), (8.6, 4, 8.6), M(OURO2))
    laco(d, ROSA, ROSA2, 1.12, 0, -2, .5)
    estrela(d, OURO, .42, -10, .5)


def bengala(d, p):
    """Barra de bengala doce: fatias inclinadas de rosa e creme. O desenho repete a cada 24 pixels."""
    d.m = frente(0) @ (R("Y", 90) if p["em_pe"] else R("Y", 0))
    passo = 6 * Q
    for i in range(-14, 15):
        d.obj(unit("cyl"), T((i + .5) * passo, 0, 0) @ R("Y", 62) @ S(p["r"] * .94, p["r"], passo * .62), M(ROSA if i % 2 else CREME))


def lampada(d, p):
    """Lâmpada de parque: apagada, morna e acesa."""
    c = ("#a8703c", "#ffc050", "#fff0a0")[p["i"]]
    d.m = frente(0)
    d.ell((0, 2, 0), (5.6, 2, 5.6), M("#6a3c5c"))
    d.ell((0, 0, 0), (4.6, 4.6, 4.6), M(c))


ICONES = ["jogar", "roupas", "salvos", "ajuda", "opcoes", "sair"]
SINAIS = ["certo", "errado", "cadeado", "coracao", "vazio", "estrela", "presente", "seta"]
PECAS = {
    "ui_icones": lambda: models("ui_icones", icone, [dict(n=n, k=1.42) for n in ICONES], 64, 64, 32, 33),
    "ui_icones_p": lambda: models("ui_icones_p", icone, [dict(n=n, k=.74) for n in ICONES], 32, 32, 16, 17),
    "ui_sinais": lambda: models("ui_sinais", sinal, [dict(n=n, k=1.1) for n in SINAIS], 26, 26, 13, 13),
    "ui_canto": lambda: models("ui_canto", canto, [{}], 36, 34, 18, 16),
    "ui_barra": lambda: models("ui_barra", bengala, [dict(em_pe=False, r=4.6)], 24, 12, 12, 6),
    "ui_barra_v": lambda: models("ui_barra_v", bengala, [dict(em_pe=True, r=4.6)], 12, 24, 6, 12),
    "ui_lampada": lambda: models("ui_lampada", lampada, [dict(i=i) for i in range(3)], 12, 12, 6, 6),
}

if __name__ == "__main__":
    for nome in sys.argv[1:] or PECAS:
        PECAS[nome]()
    path = f"{OUT}/sprites.json"
    novo = json.load(open(path)) | fx32.META
    json.dump(novo, open(path, "w"), indent=1)
    print("ok")
