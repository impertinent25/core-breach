"""Cenário do terceiro lote da fase, em 32 bits: elevador e topo da torre, o parque visto de cima, o coração da máquina
e o amanhecer no portão.
Uso: python3 fase32c.py [bosque andares torre nuvens mapa coracao maquina onda manha]   (sem nomes, gera tudo)"""
import json, os, sys
from fase32 import *

CREME, ROSA, CORAL, UVA, MENTA_ = "#fff0dc", "#f080ac", "#e8604c", "#5a2c74", "#4cbca4"
SW, SH = 480, 270                                       # uma tela inteira
WU, HU = SW * Q, SH * Q                                 # a mesma tela em medidas do modelo (640 x 360)


def screen(name, build, seed, k=(.72, .68, .8), solid=True):
    a = dm(layer32(SW, SH, build, HU / 2, seed, rust=9), k)
    if solid:
        a[..., 3] = 255
    save(a, name)


# --- andares que passam atrás do elevador ------------------------------------

def shell(s, wall, trim):
    """Parede do andar, viga que separa um andar do outro e os trilhos do elevador."""
    s.slab(-10, 60, 0, WU + 20, 8, HU, M_(wall))
    s.slab(-10, 20, 0, WU + 20, 44, 26, M_(trim)); s.slab(-10, 14, 20, WU + 20, 10, 7, material(gp.GOLD))
    for i in range(17):
        s.ell((i * 40, 12, 10), 4, material(gp.BULB[i % 3]))
    for x in (20, 604):
        s.slab(x, 4, 0, 16, 10, HU, F("ferro"))
        for z in range(12, int(HU), 45):
            s.slab(x + 3, 1, z, 10, 5, 22, F("latao"))


def floor_kitchen(s):
    """Cozinha das casquinhas: geladeira, torre de casquinhas e balcão de coberturas."""
    shell(s, "#1f5a62", "#e8dcc8")
    for i in range(11):
        for j in range(5):
            if (i + j) % 2:
                s.slab(i * 60, 57, 26 + j * 66, 58, 4, 64, M_("#2a6c72"))
    s.slab(60, 24, 26, 92, 34, 190, M_("#e8dcf0")); s.slab(66, 20, 120, 80, 6, 90, M_("#c8b8e0")); s.slab(66, 20, 32, 80, 6, 82, M_("#c8b8e0")); s.cap((138, 14, 136), (138, 14, 170), 3, 3, material(gp.GOLD))
    s.obj(unit("star"), T(104, 14, 170) @ S(16, 4, 16), material(gp.PINK))
    s.slab(176, 26, 26, 124, 32, 74, M_(CORAL)); s.slab(170, 20, 100, 136, 40, 8, M_(CREME))
    for i, c in enumerate(("#ff8fb8", "#ffc23d", "#8fe8ff", "#b48cf0")):          # potes de cobertura
        x = 192 + i * 30; s.obj(unit("cyl"), T(x, 26, 108) @ S(11, 10, 30), M_(c)); s.ell((x, 26, 140), (12, 11, 6), M_(CREME)); s.ell((x, 26, 147), 4, F("tinta"))
    for i in range(5):                                                             # torres de casquinhas
        for k in range(4 + i % 3):
            s.obj(unit("cone"), T(362 + i * 46, 34, 60 + k * 26) @ R("X", 180) @ S(17, 14, 34), M_("#dc9c54" if k % 2 else "#c8843c"))
        s.ell((362 + i * 46, 34, 70 + (4 + i % 3) * 26), (18, 14, 14), M_(("#ff8fb8", "#fff0dc", "#8ce0c0")[i % 3])); s.ell((362 + i * 46, 30, 84 + (4 + i % 3) * 26), 5, F("tinta"))
    s.slab(340, 28, 26, 224, 28, 14, gp.WOOD)
    s.sign(196, 40, 212, "COZINHA", 4.0, gp.BULB[0], gp.NAVY)
    for x in (180, 210, 240, 270):
        s.cap((x, 40, 172), (x, 40, 192), 1.6, 1.6, F("aco")); s.ell((x, 38, 164), (9, 5, 10), F("latao"))


def floor_party(s):
    """Salão de festa: globo, bandeirinhas, bolo de três andares e caixas de som."""
    shell(s, "#54246c", "#f0a8c8")
    for i in range(8):
        s.slab(i * 84 - 10, 57, 26, 42, 4, HU, M_("#642e7e"))
    for r, z, c in ((62, 26, CREME), (46, 66, ROSA), (30, 104, CREME)):             # bolo
        s.obj(unit("cyl"), T(176, 40, z) @ S(r, r * .4, 40), M_(c))
        for k in range(9):
            a = pi + k / 8 * pi; s.ell((176 + cos(a) * r, 40 + sin(a) * r * .4, z + 36), 7, M_("#e05a88" if c == CREME else CREME))
    s.cap((176, 40, 144), (176, 40, 166), 3, 3, M_("#8fe8ff")); s.ell((176, 38, 172), (4, 4, 7), material(gp.BULB[0]))
    s.cap((456, 36, 260), (456, 36, HU), 1.6, 1.6, F("aco")); s.ell((456, 34, 226), 38, M_("#8ca4d8"))
    for j in range(-2, 3):
        for k in range(-3, 4):
            a, b = k * .42, j * .42
            s.slab(456 + sin(a) * cos(b) * 38 - 5, 34 - cos(a) * cos(b) * 38 - 2, 226 + sin(b) * 38 - 5, 10, 3, 10, M_("#e8f4ff" if (j + k) % 2 else "#a8bce8"))
    for x in (352, 540):
        s.slab(x, 30, 26, 56, 28, 104, M_("#2a1a48"))
        for z, r in ((56, 21), (104, 13)):
            s.obj(unit("cyl"), T(x + 28, 28, z) @ R("X", 90) @ S(r, r, 5), F("aco")); s.ell((x + 28, 21, z), (r * .5, 4, r * .5), F("tinta"))
    for q in range(2):
        P = [(40 + t * 560, 30, 318 - q * 34 - 60 * t * (1 - t) * (1 + q)) for t in np.linspace(0, 1, 15)]; s.chain(P, [1.2] * 15, M_(CREME))
        for i, p in enumerate(P[:-1]):
            s.obj(mesh_from("f", [(p[0], 28, p[2]), (p[0] + 24, 28, p[2]), (p[0] + 12, 28, p[2] - 26)], [(0, 1, 2)], False), Matrix.Identity(4), M_(("#ff8fb8", "#ffc23d", "#8fe8ff", "#8ce0a0")[(i + q) % 4]))


def floor_clock(s):
    """Casa de máquinas do relógio: mostrador gigante, engrenagens e pêndulo."""
    shell(s, "#243a6e", "#c88a3c")
    for z in range(40, int(HU), 40):
        for x in range(-20 + z % 80 // 2, 660, 70):
            s.slab(x, 57, z, 66, 4, 37, M_(("#2c4680", "#28407a", "#304c88")[(x + z) // 7 % 3]))
    gear(s, 80, 250, 58, 14, 6, .2, "latao", y=44); gear(s, 142, 160, 44, 12, 5, .5, "cobre", y=40); gear(s, 560, 120, 64, 16, 6, .1, "latao", y=44); gear(s, 520, 280, 46, 12, 5, .3, "cobre", y=40)
    s.obj(unit("cyl"), T(330, 40, 196) @ R("X", 90) @ S(112, 112, 12), material(gp.GOLD)); s.obj(unit("cyl"), T(330, 28, 196) @ R("X", 90) @ S(100, 100, 4), M_(CREME))
    for h in range(12):
        a = h / 12 * 2 * pi; s.slab(330 + sin(a) * 84 - 4, 20, 196 + cos(a) * 84 - 4, 8, 3, 8, M_("#7a2a5c" if h % 3 else CORAL))
    for a, r, w in ((.6, 52, 5), (-1.0, 74, 3.6)):
        s.cap((330, 18, 196), (330 + sin(a) * r, 18, 196 + cos(a) * r), w, w * .6, M_("#2a1a48"))
    s.ell((330, 14, 196), 8, F("tinta")); s.cap((330, 30, 90), (346, 30, 50), 3, 3, F("latao")); s.ell((348, 26, 46), (17, 7, 17), material(gp.GOLD))


def floor_cotton(s):
    """Oficina do algodão-doce: tachos girando, fios cor-de-rosa e janela para a noite."""
    shell(s, "#7c3460", "#ffe0ec")
    for i in range(12):
        s.slab(i * 56 - 6, 57, 26, 8, 4, HU, M_("#8c4070"))
    s.obj(unit("cyl"), T(320, 52, 214) @ R("X", 90) @ S(86, 86, 8), material(gp.GOLD)); s.obj(unit("cyl"), T(320, 44, 214) @ R("X", 90) @ S(74, 74, 4), M_("#1a1448"))
    r = np.random.default_rng(3)
    for _ in range(16):
        a, q = r.random() * 6.28, r.random() ** .5 * 64; s.ell((320 + cos(a) * q, 38, 214 + sin(a) * q), 1.8, material(gp.BULB[0]))
    s.slab(247, 38, 211, 146, 5, 6, material(gp.GOLD)); s.slab(317, 38, 141, 6, 5, 146, material(gp.GOLD))
    for x, c in ((118, "#ff9cc8"), (214, "#a8d8ff"), (430, "#a8d8ff"), (530, "#ff9cc8")):
        s.obj(unit("cyl"), T(x, 32, 26) @ S(42, 22, 48), M_("#c8d0f0")); s.obj(unit("cyl"), T(x, 32, 70) @ S(46, 24, 8), F("latao"))
        for k in range(9):
            a = k / 9 * 2 * pi; s.ell((x + cos(a) * 26, 30 + sin(a) * 10, 92 + (k * 5) % 9), (19, 13, 17), M_(c))
        s.ell((x, 26, 116), (23, 15, 19), M_(c))
        s.cap((x, 34, 130), (x + 12, 40, HU), 1.4, 1.4, M_(c))


def floors():
    for i, f in enumerate((floor_kitchen, floor_party, floor_clock, floor_cotton)):
        screen(f"andar{i}", f, 110 + i)


# --- topo da torre e pratos da balança ----------------------------------------

def rooftop(s):
    """Mureta do topo com ameias, bandeiras e chaminés de casquinha; por trás dela só há céu."""
    s.slab(-20, 30, 0, WU + 40, 20, 62, M_("#3a5c94")); s.slab(-20, 24, 56, WU + 40, 30, 12, material(gp.GOLD))
    for i in range(14):
        for j in range(3):
            s.slab(-24 + i * 50 + j % 2 * 24, 27, 2 + j * 18, 47, 5, 16, M_(("#466cA8", "#3e6298", "#5078b4")[(i * 2 + j) % 3].lower()))
    for i in range(9):
        x = -8 + i * 78; s.slab(x, 28, 66, 40, 22, 28, M_("#466ca8")); s.slab(x - 3, 25, 92, 46, 28, 7, material(gp.GOLD)); s.obj(unit("star"), T(x + 20, 23, 79) @ S(9, 3, 9), material(gp.BULB[1 if i % 2 else 0]))
    for x, c in ((52, "#ff8fb8"), (588, "#8fe8ff")):
        s.cap((x, 40, 60), (x, 40, 226), 5, 4, F("aco")); s.ell((x, 40, 232), 9, material(gp.GOLD))
        s.obj(mesh_from("b", [(x, 38, 222), (x + 58, 36, 214), (x + 40, 38, 200), (x + 58, 36, 184), (x, 38, 178)], [(0, 1, 2, 3, 4)], False), Matrix.Identity(4), M_(c))
        s.obj(unit("star"), T(x + 20, 32, 200) @ S(11, 3, 11), material(gp.WHITE))


def tray(name, col):
    """Prato da balança: metade do piso do elevador, com xadrez de metal e lâmpadas na beirada."""
    w, d, h = 158, 50, 12; pw, ph = int(w * 1.5) + 12, int((d * .95 + h) * 1.5) + 60; W, D = w * UN, d * UN

    def b(s):
        s.m = s.m @ T(6 * Q, 0, 0); keep = s.m.copy()
        s.cap((20, 10, -2), (W / 2, 10, -42), 5, 6, F("aco")); s.cap((W - 20, 10, -2), (W / 2, 10, -42), 5, 6, F("aco")); s.ell((W / 2, 6, -44), 11, material(gp.GOLD))
        oblique(s)
        s.slab(0, 0, 0, W, D, h * UN, M_(col[0]))
        for i in range(8):
            for j in range(4):
                s.slab(i * W / 8 + 1, j * D / 4 + 1, h * UN, W / 8 - 2, D / 4 - 2, 1.6, M_(col[1 + (i + j) % 2]))
        s.slab(0, 0, h * UN, W, 5, 3, material(gp.GOLD)); s.slab(0, D - 5, h * UN, W, 5, 3, material(gp.GOLD))
        s.m = keep; del s.obj
        s.slab(-2, -4, h * UN - 7, W + 4, 5, 7, material(gp.GOLD))
        for i in range(10):
            s.ell((16 + i * (W - 32) / 9, -6, 8), 4.6, material(gp.BULB[i % 3]))
    save(dm(layer32(pw, ph, b, ph * Q / 2 - 52 * Q, 121, rust=9), (.95, .92, 1)), name)


def tower():
    screen("topo", rooftop, 130, (.9, .88, 1), False)
    tray("prato0", ("#7a2a5c", "#d85c8c", "#b84478")); tray("prato1", ("#1f5a62", "#4cbca4", "#36988c"))


# --- nuvens, bolas de bala e as quatro peças -------------------------------------

def cloud(s, i):
    """Nuvem de algodão-doce que serve de chão: 0 a 2 respirando, 3 amassada, 4 desmanchando."""
    q = (0, 1.2, 2.2, -6, 0)[i]; m, l = M_("#ff9cc8"), M_("#ffd4e6")
    if i == 4:
        for k in range(8):
            a = k / 8 * 2 * pi; s.ell((cos(a) * 58, 0, 28 + sin(a) * 20), (9 - k % 3 * 2, 8, 8 - k % 3 * 2), l if k % 2 else m)
        return
    for x, r in ((-60, 15), (-38, 21), (-12, 25), (16, 24), (42, 20), (62, 14)):
        s.ell((x, 6, 22), (r * 1.15, 18, max(r + q, 9)), m)
    for x, r in ((-44, 13), (-20, 17), (8, 18), (34, 14)):
        s.ell((x, -4, 34 + q), (r * 1.2, 14, r * .72), l)


def candy(s, i):
    """Bala redonda que rola no topo inclinado."""
    keep = s.m.copy(); s.m = s.m @ T(0, 0, 22) @ R("Y", i * 60); s.ell((0, 0, 0), 21, M_("#f4e8f8"))
    for k in range(3):
        a = k / 3 * 2 * pi; s.m = keep @ T(0, 0, 22) @ R("Y", i * 60 + k * 120); s.ell((0, -13, 11), (6, 9, 9), M_(("#e8604c", "#ffc23d", "#4cbca4")[k]))
    s.m = keep


def piece(s, i):
    """As quatro peças da máquina: engrenagem, torneira, olho de espelho e chaminé."""
    if i == 0:
        gear(s, 0, 30, 26, 10, 5, .3, "ouro", "tinta")
    elif i == 1:
        s.cap((-20, 0, 26), (12, 0, 26), 8, 8, M_(MENTA_)); s.cap((12, 0, 26), (16, 0, 10), 8, 7, M_(MENTA_)); s.cap((-4, 0, 30), (-4, 0, 44), 4, 4, F("latao")); s.cap((-16, -2, 46), (8, -2, 46), 4, 4, F("tinta")); s.slab(-26, -9, 14, 8, 18, 24, F("latao"))
    elif i == 2:
        s.obj(unit("cyl"), T(0, 0, 30) @ R("X", 90) @ S(25, 25, 7), material(gp.GOLD)); s.ell((0, -6, 30), (19, 4, 19), M_("#7fb2e4")); s.cap((-9, -10, 36), (2, -10, 45), 2.6, 2.6, M_("#eaf6ff"))
    else:
        s.obj(unit("cyl"), T(0, 0, 4) @ S(16, 14, 38), M_("#ff9cc8")); s.obj(unit("cyl"), T(0, 0, 16) @ S(17, 15, 8), M_(CREME)); s.obj(unit("cyl"), T(0, 0, 38) @ S(20, 17, 8), material(gp.GOLD)); s.ell((4, 0, 52), (8, 7, 7), M_(CREME))


def clouds_():
    strip(5, 124, 60, cloud, "nuvem", seed=5); strip(6, 40, 40, candy, "bala", seed=5)


# --- o parque visto de cima ------------------------------------------------------

EYES = ((238, 214), (402, 214))


def park(awake):
    """O parque inteiro é a máquina de sorvete: chaminé, olhos de espelho, coração de carrossel, canos e boca."""
    def b(s):
        s.slab(-10, 80, 0, WU + 20, 6, HU, M_("#1c1650"))
        r = np.random.default_rng(8)
        for _ in range(260):                                                       # copas de árvore em volta
            x, z = r.random() * 660 - 10, r.random() * 370; d = ((x - 320) / 236) ** 2 + ((z - 168) / 172) ** 2
            if d > 1.0:
                s.ell((x, 66, z), 12 + r.random() * 9, M_(("#1c5a5c", "#23686a", "#1a4c5a")[_ % 3]))
        s.obj(unit("box"), T(320, 62, 150) @ S(190, 12, 142), M_("#8c3464" if awake else "#5a2c5c"))
        s.obj(unit("box"), T(320, 52, 150) @ S(176, 10, 128), M_("#ec7aa4" if awake else "#7c4478"))
        for x in range(150, 500, 34):                                              # chapa rebitada / ruas
            s.ell((x, 40, 32), 3.4, material(gp.GOLD)); s.ell((x, 40, 268), 3.4, material(gp.GOLD))
        # chaminé: a torre
        s.slab(296, 40, 276, 48, 14, 78, M_("#466ca8")); s.slab(288, 34, 338, 64, 18, 12, material(gp.GOLD))
        for k in range(3):
            s.slab(302 + k * 14, 34, 290, 8, 4, 34, material(gp.BULB[0]) if awake else M_("#2a3a6c"))
        # olhos: espelhos
        for i, (x, z) in enumerate(EYES):
            s.obj(unit("cyl"), T(x, 34, z) @ R("X", 90) @ S(46, 46, 9), material(gp.GOLD)); s.ell((x, 24, z), (38, 5, 38), M_("#dcf0ff" if awake else "#3c5a96"))
            if awake:
                s.ell((x + (8 if i == 0 else -8), 16, z - 6), (17, 5, 20), M_("#2a1450")); s.ell((x + (14 if i == 0 else -2), 11, z + 3), 6, material(gp.WHITE))
                k = 1 if i == 0 else -1; s.cap((x - 34 * k, 12, z + 44), (x + 34 * k, 12, z + 32), 7, 7, M_("#8c3464"))
            else:
                s.cap((x - 30, 16, z - 4), (x + 30, 16, z - 4), 4, 4, M_("#1c2450"))
        # coração: o carrossel
        n = 14
        for i in range(n):
            a0, a1 = 2 * pi * i / n, 2 * pi * (i + 1) / n
            s.obj(mesh_from("t", [(320 + cos(a0) * 48, 30, 126 + sin(a0) * 48), (320 + cos(a1) * 48, 30, 126 + sin(a1) * 48), (320, 8, 126)], [(0, 2, 1), (0, 1, 2)], False), Matrix.Identity(4), M_(("#ff5c7c" if awake else "#a84468") if i % 2 else CREME))
        s.ell((320, 4, 126), 9, material(gp.GOLD))
        # canos: a calda
        C = M_("#ff9cc8" if awake else "#a85c88")
        for q in (-1, 1):
            P = [(320 + q * 50, 30, 126), (320 + q * 104, 30, 126), (320 + q * 104, 30, 74), (320 + q * 168, 30, 74), (320 + q * 168, 30, 190), (320 + q * 214, 30, 190), (320 + q * 214, 30, 330)]
            s.chain(P, [9] * 7, C)
            for p in P[1:-1]:
                s.ell(p, 12, F("latao"))
        # boca: o portão
        for k in range(9):
            t = k / 8; x = 240 + t * 160; z = 62 - (sin(t * pi) * (24 if awake else 4))
            s.ell((x, 28, z), (13, 8, 11), M_("#3a1450"))
            if awake:
                s.slab(x - 7, 14, z - 2, 14, 6, 13, material(gp.WHITE))
    return b


def map_():
    screen("mapa0", park(False), 140, (.8, .78, .95)); screen("mapa1", park(True), 140, (1, .96, 1))


# --- coração da máquina ------------------------------------------------------------

def waffle(w):
    """Chão de casquinha: losangos com calda escorrida nas beiradas."""
    h = H3 - F3; o = np.zeros((h, w, 4), np.uint8); yy, xx = np.mgrid[0:h, 0:w]; B = bay(h, w)
    C = np.array([hexrgb(c) for c in ("#3a140c", "#6a2c14", "#9c4c1c", "#c8742c", "#e8a04c", "#ffd48c")])
    u, v_ = (xx + yy * 1.6) % 44, (xx - yy * 1.6) % 44; g = noise(h, w, 5, 3)
    ridge = (u < 7) | (v_ < 7); low = ((u > 6) & (u < 11)) | ((v_ > 6) & (v_ < 11))
    v = np.where(ridge, 3.9, np.where(low, 1.4, 2.3)) + (g - .5) * 1.2 + (B - .5) * .8
    o[..., :3] = C[np.clip(np.round(v), 0, 5).astype(int)]
    drip = 9 + 5 * np.sin(np.arange(w) * .09) + 4 * np.sin(np.arange(w) * .23 + 1)
    pink = yy < drip[None]; P = np.array([hexrgb(c) for c in ("#8c2858", "#d04880", "#f47cac", "#ffc0d8")])
    o[pink, :3] = P[np.clip(np.round(1.6 + (drip[None] - yy) * .12 + (B - .5)), 0, 3).astype(int)][pink]; o[np.abs(yy - drip[None]) < 1.2, :3] = (58, 16, 40)
    o[..., 3] = 255
    return o


def heart_room(s):
    """Dentro da máquina: costelas de cobre, canos dos quatro lugares e janelas de calda borbulhando."""
    s.slab(-20, 50, 0, 1160, 8, 240, M_("#6c1c3c"))
    for i in range(15):
        x = -10 + i * 80; s.slab(x, 46, 0, 40, 5, 240, M_("#7c2444"))
    for i in range(6):                                                             # costelas
        x = 40 + i * 206
        P = [(x - 40 * sin(t * pi) * (1 if i % 2 else -1), 22, t * 236) for t in np.linspace(0, 1, 11)]; s.chain(P, [13] * 11, F("cobre"))
        for p in P[1:-1:2]:
            s.ell((p[0], 10, p[2]), 5, material(gp.GOLD))
    for z, c, r in ((206, "#f080ac", 11), (182, "#4cbca4", 8), (30, "#f080ac", 10)):
        s.cap((-40, 14, z), (1160, 14, z), r, r, M_(c))
        for x in range(60, 1120, 170):
            s.slab(x, 2, z - r - 3, 14, 22, r * 2 + 6, F("latao"))
    for x, c in ((150, "#ffb0d0"), (560, "#a8f0d8"), (970, "#ffd890")):              # escotilhas
        s.obj(unit("cyl"), T(x, 20, 108) @ R("X", 90) @ S(50, 50, 10), material(gp.GOLD)); s.ell((x, 8, 108), (41, 5, 41), M_("#4a1030")); s.ell((x, 4, 92), (36, 4, 24), M_(c))
        for k in range(5):
            s.ell((x - 22 + k * 11, 1, 112 + (k * 7) % 13), 4 + k % 2 * 2, M_(c))
        for k in range(8):
            a = k / 8 * 2 * pi; s.ell((x + cos(a) * 46, 4, 108 + sin(a) * 46), 3.4, F("aco"))
    gear(s, 356, 122, 46, 12, 5, .2, "latao", y=34); gear(s, 766, 126, 46, 12, 5, .5, "latao", y=34)


def heart():
    a = dm(layer32(TILE, H3, heart_room, 44, 150, rust=9), (.78, .7, .82)); a[F3:, :, :3] = waffle(TILE)[..., :3]; a[..., 3] = 255; save(a, "coracao")


def boss(s, i):
    """O coração da máquina: 0 fechado, 1 soprando, 2 aberto, 3 aberto e tonto, 4 barriga de espelho, 5 dormindo."""
    m, d, g = M_("#ec6c9c"), M_("#8c2c60"), material(gp.GOLD); cr, e, w = M_(CREME), M_("#2a1040"), material(gp.WHITE); dz = 0 if i != 1 else 5
    for q in (-1, 1):                                                              # canos que saem dos lados
        s.chain([(q * 80, 20, 70), (q * 124, 20, 70), (q * 124, 20, 20), (q * 146, 20, 0)], [13, 13, 13, 15], M_(MENTA_)); s.ell((q * 124, 14, 70), 17, F("latao"))
    s.obj(unit("box"), T(0, 10, 104) @ S(98, 56, 98), m); s.obj(unit("box"), T(0, 10, 14) @ S(106, 60, 17), g); s.obj(unit("box"), T(0, 10, 196) @ S(90, 52, 16), cr)
    for k in range(7):                                                             # calda escorrendo do topo
        s.cap((-78 + k * 26, -42, 196), (-78 + k * 26, -46, 176 - (k * 7) % 17), 13, 8, cr)
    s.obj(unit("cyl"), T(52, 14, 206) @ S(20, 18, 46), M_("#466ca8")); s.obj(unit("cyl"), T(52, 14, 246) @ S(25, 22, 9), g)      # chaminé
    for z, r in ((214, 36), (240, 25), (258, 13)):                                 # casquinha de sorvete na cabeça
        s.ell((-34, 8, z), (r, r * .8, r * .56), M_("#ffd0e4"))
    s.ell((-34, 4, 270), 8, F("tinta"))
    for q in (-1, 1):                                                              # olhos de espelho
        x = q * 44; s.obj(unit("cyl"), T(x, -46, 152) @ R("X", 90) @ S(30, 30, 9), g)
        if i in (3,):
            s.ell((x, -56, 152), (24, 5, 24), M_("#7fb2e4"))
            for a, b in (((-11, -11), (11, 11)), ((-11, 11), (11, -11))):
                s.cap((x + a[0], -64, 152 + a[1]), (x + b[0], -64, 152 + b[1]), 4, 4, e)
        elif i == 5:
            s.ell((x, -56, 152), (24, 5, 24), M_("#b84c80")); s.cap((x - 18, -64, 148), (x + 18, -64, 148), 3.4, 3.4, e)
        else:
            s.ell((x, -56, 152), (24, 5, 24), M_("#dcf0ff" if i != 4 else "#8cc4f0")); s.ell((x - 8, -63, 149), (10, 4, 13), e); s.ell((x - 5, -68, 155), 4, w)
            s.cap((x - 24, -66, 180 - q * 7), (x + 24, -66, 180 + q * 7), 6, 6, d)
    for k in range(7):                                                             # boca
        t = k / 6; s.ell((-36 + t * 72, -50, 112 - sin(t * pi) * (4 if i != 1 else 0)), (9, 8, 7 + dz * 2.4), e)
    if i != 1:
        for k in range(6):
            s.slab(-34 + k * 12, -62, 110, 9, 6, 9, w)
    s.obj(unit("cyl"), T(0, -44, 60) @ R("X", 90) @ S(47, 47, 9), g)                # porta da barriga
    if i in (2, 3):
        s.ell((0, -52, 60), (39, 4, 39), M_("#3a0c30")); s.m = s.m @ T(-47, -52, 60) @ R("Z", 62); s.obj(unit("cyl"), T(-42, 0, 0) @ R("X", 90) @ S(42, 42, 6), F("latao"))
    elif i == 4:
        s.ell((0, -54, 60), (40, 6, 40), M_("#7fb2e4"))
        for a, b in (((-20, 6), (6, 32)), ((-22, -14), (18, 26))):
            s.cap((a[0], -62, 60 + a[1]), (b[0], -62, 60 + b[1]), 3, 3, M_("#eaf6ff"))
    else:
        s.ell((0, -54, 60), (40, 8, 40), M_("#c84c7c")); s.obj(unit("star"), T(0, -64, 60) @ S(20, 5, 20), g)
        for k in range(8):
            a = k / 8 * 2 * pi; s.ell((cos(a) * 43, -54, 60 + sin(a) * 43), 4, F("aco"))


def core(s, i):
    """O coração batendo atrás da porta."""
    k = 1 + (0, .1, .2, .08)[i]; m = M_("#ff4c6c")
    for q in (-1, 1):
        s.ell((q * 10 * k, 0, 32 + 5 * k), (13 * k, 11, 13 * k), m)
    s.obj(unit("cone"), T(0, 0, 32 + 5 * k) @ R("X", 180) @ S(21 * k, 11, 31 * k), m); s.ell((-11 * k, -11, 32 + 11 * k), (4, 3, 5), M_("#ffd0dc"))


def machine():
    strip(6, 232, 220, boss, "maquina", seed=7)
    # Ela luta como um ator qualquer: a folha vai para a pasta dos bonecos, com as medidas ao lado.
    to = os.path.join(OUT, "..", "sprites", "coracao"); os.replace(f"{OUT}/maquina.png", to + ".png")
    A = {n: {"start": i, "n": 1, "fps": 1, "loop": True} for i, n in enumerate(("idle", "attack", "open", "stun", "mirror", "sleep"))}
    json.dump({"cols": 6, "rows": 1, "w": 232, "h": 220, "ox": 116, "oy": 210, "anims": A}, open(to + ".json", "w"))
    strip(4, 48, 48, core, "nucleo", seed=5); strip(4, 48, 50, little, "maquininha", seed=5); strip(4, 48, 48, piece, "quatro_pecas", seed=5)


def little(s, i):
    """A máquina de sorvete, agora minúscula, fugindo de perninhas."""
    a = i / 4 * 2 * pi; m, g, e = M_("#ec6c9c"), material(gp.GOLD), M_("#2a1040"); z = 12 + abs(sin(a)) * 4
    for q in (-1, 1):
        s.cap((q * 7, 0, z), (q * 7 + sin(a) * q * 9, 0, 3 + max(0, cos(a) * q) * 5), 3, 3, e); s.ell((q * 7 + sin(a) * q * 9 + 3, -1, 3 + max(0, cos(a) * q) * 5), (6, 4, 3), F("tinta"))
    s.obj(unit("box"), T(0, 0, z + 15) @ S(17, 13, 16), m); s.obj(unit("box"), T(0, 0, z + 1) @ S(19, 14, 4), g); s.ell((0, 0, z + 33), (15, 12, 7), M_(CREME)); s.ell((-1, 0, z + 41), (9, 8, 6), M_("#ffd0e4")); s.ell((0, 0, z + 48), 3.4, F("tinta"))
    for q in (-1, 1):
        s.ell((4 + q * 7, -12, z + 19), (5, 3, 6), material(gp.WHITE)); s.ell((6 + q * 7, -15, z + 18), 2.4, e)
    s.ell((5, -13, z + 8), (4, 3, 3), e)


# --- onda de sorvete e amanhecer ---------------------------------------------------

def wave_():
    """Onda gigante de sorvete, com crista enrolada, granulado e casquinhas boiando."""
    def b(s):
        W = 560 * Q; m, l = M_("#f47cac"), M_("#ffc4dc")
        for k in range(15):                                                        # corpo
            x = 100 + k * 52; h = 236 - 26 * (k % 3 == 1); s.ell((x, 30, h * .5 - 40), (64, 30, h * .62), m)
        s.slab(120, 20, -20, W, 30, 190, m)
        for t in np.linspace(0, 1, 13):                                            # crista
            a = pi * .35 + t * pi * 1.05; s.ell((128 + cos(a) * 74, 6, 196 + sin(a) * 58), 34 - t * 17, l if t > .35 else m)
        for k in range(12):
            s.ell((190 + k * 50, 0, 206 + 12 * sin(k * 1.7)), (34, 20, 19), l)
        r = np.random.default_rng(5)
        for k in range(80):
            x, z = 110 + r.random() * 620, r.random() * 190; a = r.random() * 3; s.cap((x, -12, z), (x + cos(a) * 9, -12, z + sin(a) * 9), 2.6, 2.6, M_(("#ffe27a", "#8fe8ff", "#8ce0a0", CREME)[k % 4]))
        for x, z, a in ((250, 226, 20), (470, 222, -26), (650, 228, 12)):
            s.m = T(x, -10, z) @ R("Y", 180 + a); s.obj(unit("cone"), S(17, 14, 46), M_("#dc9c54")); s.m = Matrix.Identity(4)
    a = dm(layer32(560, 270, b, 135 * Q - 40, 160, rust=9), (1, .96, 1)); save(a, "onda")


def morning():
    """O mesmo horizonte da noite, com o céu clareando, a fábrica de placa acesa e todos os canos rosa indo para lá."""
    im = np.asarray(Image.open(f"{OUT}/noite.png").convert("RGBA")).astype(float); h, w = im.shape[:2]
    yy, xx = np.mgrid[0:h, 0:w]; B = bay(h, w)
    sky = np.array([hexrgb(c) for c in ("#3a3a8c", "#5a4ca4", "#8a5cb4", "#c070b0", "#ec8c9c", "#ffb48c", "#ffd898", "#fff0c0")]).astype(float)
    t = np.clip(np.floor(yy / 150 * 7.4 + (B - .5) * .9 + .6 * np.exp(-((xx - w * .55) / 210.) ** 2)), 0, 7).astype(int)
    y0 = 176
    base = sky[t]
    diff = np.abs(im[..., :3] - np.median(im[..., :3], axis=1, keepdims=True)).sum(axis=2)
    thing = (diff > 46) | (yy > y0 - 14)
    out = np.where(thing[..., None], np.clip(im[..., :3] * np.array([1.32, 1.1, 1.02]) + np.array([34, 16, 20]), 0, 255), base)

    def b(s):
        x = 700
        s.slab(x, 30, 0, 170, 30, 118, M_("#d04c7c"))
        for i in range(0, 170, 34):
            s.slab(x + i, 27, 0, 17, 4, 118, M_("#f49cbc"))
        s.slab(x - 8, 24, 112, 186, 40, 12, material(gp.GOLD)); s.box(x + 8, 14, 80, 154, 8, 24, gp.NAVY); s.sign(x + 18, 8, 84, "FÁBRICA", 3.4, gp.BULB[0])
        s.obj(unit("cyl"), T(x + 85, 24, 48) @ R("X", 90) @ S(25, 25, 6), material(gp.GOLD)); s.ell((x + 85, 16, 48), (20, 4, 20), material(("#ffe9a0", .3, 3.2)))
        for z, r in ((136, 30), (156, 21), (171, 12)):
            s.ell((x + 128, 40, z), (r, 20, r * .7), M_("#ffb0d0"))
        s.ell((x + 128, 36, 184), 6, F("tinta"))
        for q in (18, 42):
            s.obj(unit("cyl"), T(x + q, 44, 118) @ S(8, 8, 44), M_("#b48cf0"))
        P = M_("#f080ac")
        for k, z in enumerate((2, 9, 16)):                                        # canos vindos dos dois lados
            s.chain([(-60, 12 + k * 3, z + 5 * k), (260 + k * 90, 12 + k * 3, z + 5 * k), (300 + k * 90, 12 + k * 3, z), (x + 4, 12 + k * 3, z)], [2.6] * 4, P)
            s.chain([(1340, 12 + k * 3, z + 4 * k), (1010 + k * 60, 12 + k * 3, z + 4 * k), (980 + k * 60, 12 + k * 3, z), (x + 166, 12 + k * 3, z)], [2.6] * 4, P)
    a = layer32(w, h, b, h * Q / 2 - (h - y0) * Q, 170, rust=9)
    m = a[..., 3] > 0; out[m] = a[m][:, :3] * np.array([.98, .92, .98])
    o = np.zeros((h, w, 4), np.uint8); o[..., :3] = np.clip(out, 0, 255); o[..., 3] = 255
    save(o, "amanhecer")


def forest(k):
    """Bosque de doces que o trem atravessa: galhos em caracol, pirulitos acesos e biscoitos tortos. Tudo em pé e retorcido."""
    LEAF = BARK = None                                                          # criados junto com a cena, que limpa os materiais

    def tree(s, x, h, lean, side):
        P = [(x + lean * (q / 6) ** 2, 40, h * q / 6) for q in range(7)]
        s.chain(P, [11, 10, 9, 8, 7, 6, 5], BARK)
        tx, tz = P[-1][0], P[-1][2]
        for r, n, d in ((26, 13, side), (17, 11, -side)):                     # galhos que se enrolam
            L = [(tx + d * (r * (1 - q / n * .75) * sin(q * .62) + q * 1.2), 38, tz + r * (1 - q / n * .75) * (1 - cos(q * .62)) - 4) for q in range(n)]
            s.chain(L, [5 - 3 * q / n for q in range(n)], BARK)
        s.chain([(P[3][0], 38, P[3][2]), (P[3][0] - side * 26, 36, P[3][2] + 18), (P[3][0] - side * 40, 36, P[3][2] + 10)], [5, 4, 2.4], BARK)

    def lolly(s, x, h, r, c):
        s.cap((x, 14, 0), (x, 14, h), 2.6, 2.6, material(gp.WHITE))
        s.obj(unit("cyl"), T(x, 12, h + r) @ R("X", 90) @ S(r, r, 7), M_(c))
        s.chain([(x + cos(q * .7) * r * q / 16, 7, h + r + sin(q * .7) * r * q / 16) for q in range(15)], [2.2] * 15, material(("#fff0b8", .4, 2.6)))

    def cookie(s, x, w, h, a, sad=False):
        keep = s.m.copy(); s.m = s.m @ T(x, 10, 0) @ R("Y", a)
        s.slab(-w / 2, 0, 0, w, 10, h, M_("#c88a4c")); s.obj(unit("cyl"), T(0, 5, h) @ R("X", 90) @ S(w / 2, w / 2, 10), M_("#c88a4c"))
        for q in (-1, 1):
            s.ell((q * w * .2, -9, h), (4.4, 3, 6), M_("#3a1430"))
        for q in range(5):
            s.ell(((q - 2) * w * .1, -9, h * .72 - (1 - ((q - 2) / 2) ** 2) * 4), 2.6, M_("#3a1430"))
        s.m = keep

    def b(s):
        nonlocal LEAF, BARK
        LEAF, BARK = M_("#1f6f78"), M_("#3a2450")
        for i in range(9):                                                      # morros de calda ao fundo
            s.ell((i * 150 - 30, 80, 4), (110, 20, 44 + (i * 37 + k * 19) % 34), M_(("#1c4a5c", "#235a66")[i % 2]))
        for i in range(24):
            s.ell((i * 50, 30, 2), (34, 12, 13 + i * 7 % 9), LEAF)
        if k == 0:
            tree(s, 90, 150, 40, 1); tree(s, 480, 120, -34, -1); tree(s, 830, 165, 30, 1)
            lolly(s, 270, 74, 24, "#e8604c"); lolly(s, 316, 48, 17, "#4cbca4"); lolly(s, 640, 88, 28, "#f0a030"); lolly(s, 1010, 60, 21, "#e8604c")
            cookie(s, 390, 40, 34, -7); cookie(s, 720, 46, 40, 6); cookie(s, 935, 38, 28, -4)
        else:
            tree(s, 210, 170, -36, -1); tree(s, 620, 140, 40, 1); tree(s, 980, 125, -26, -1)
            lolly(s, 60, 60, 20, "#4cbca4"); lolly(s, 400, 92, 30, "#e8604c"); lolly(s, 456, 56, 19, "#f0a030"); lolly(s, 830, 70, 25, "#4cbca4")
            cookie(s, 310, 44, 36, 8); cookie(s, 720, 38, 30, -6); cookie(s, 1070, 44, 38, 5)
        for x in range(-20, 1160, 92):                                          # cerquinha de bengala doce
            s.chain([(x, 2, 0), (x, 2, 26), (x + 5, 2, 34), (x + 13, 2, 34), (x + 17, 2, 27)], [2.8] * 5, material(gp.WHITE) if x // 92 % 2 else M_("#d8405c"))
    a = dm(layer32(TILE, H3, b, 44, 210 + k, rust=9), (.9, .92, .98)); a[F3:] = 0
    save(a, f"bosque{k}")


JOBS = {"bosque": lambda: (forest(0), forest(1)), "andares": floors, "torre": tower, "nuvens": clouds_, "mapa": map_, "coracao": heart, "maquina": machine, "onda": wave_, "manha": morning}
if __name__ == "__main__":
    for n in sys.argv[1:] or JOBS:
        JOBS[n]()
