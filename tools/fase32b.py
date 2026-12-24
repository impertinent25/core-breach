"""Cenário do segundo lote da fase, em 32 bits: túnel dos espelhos, Achados e Perdidos e trem fantasma.
Uso: python3 fase32b.py [espelhos achados trem objetos cano]   (sem nomes, gera tudo)"""
import sys
import fase32 as f3
from fase32 import *

# Vidros das paredes do túnel, em unidades do jogo dentro da peça: [x, largura]. Iguais a CenaEspelho.GLASS.
GLASS = {"parede_e0": [(24, 70), (118, 96), (238, 70), (332, 96), (452, 70)],
         "parede_e1": [(20, 96), (140, 70), (400, 70), (490, 52)],
         "parede_e2": [(16, 150), (186, 178), (384, 150)]}
VINHO, ROXO, LILAS, VIDRO = "#7a2a5c", "#3a2a78", "#6a54b8", "#3c5a96"


def checker(w):
    """Piso xadrez encerado, com o quadriculado inclinado como o resto do chão."""
    h = H3 - F3; o = np.zeros((h, w, 4), np.uint8); yy, xx = np.mgrid[0:h, 0:w]; B = bay(h, w)
    A = np.array([hexrgb(c) for c in ("#120c30", "#1e1a4c", "#2c2c70", "#3e4694", "#5c6cba", "#92a8e0")])
    C = np.array([hexrgb(c) for c in ("#3a1040", "#5c1c58", "#803070", "#a84c88", "#cc74a4", "#f0a8c8")])
    rows = np.searchsorted([14, 32, 54, 80], yy, side="right"); sx = xx + yy * .4
    k = ((sx // 55).astype(int) + rows) % 2; g = noise(h, w, 24, 7)
    shine = np.exp(-(((sx % 165) - 60) / 26) ** 2) * .9
    v = 1.9 + (g - .5) * 1.1 + shine + (B - .5) * .8 + yy / h * .6; t = np.clip(np.round(v), 0, 5).astype(int)
    o[..., :3] = np.where((k == 0)[..., None], A[t], C[t])
    edge = (np.abs(sx % 55) < 1.3) | np.isin(yy, (14, 32, 54, 80)); o[edge, :3] = (14, 8, 34)
    o[:2, :, :3] = (14, 8, 34); o[2:8, :, :3] = np.where(((xx[2:8] // 12) % 2 == 0)[..., None], hexrgb("#ffc848"), hexrgb("#8a4a2a")); o[8:10, :, :3] = (14, 8, 34)
    o[..., 3] = 255
    return o


def carpet(w):
    """Tapete gasto do depósito, com listras e estrelinhas."""
    h = H3 - F3; o = np.zeros((h, w, 4), np.uint8); yy, xx = np.mgrid[0:h, 0:w]; B = bay(h, w)
    C = np.array([hexrgb(c) for c in ("#2a0e28", "#4a1a38", "#6e2a46", "#943c50", "#b85a5c", "#dc8a70")])
    D = np.array([hexrgb(c) for c in ("#24182c", "#46303a", "#6c4c46", "#967050", "#bc9460", "#e4c480")])
    sx = xx + yy * .4; g = noise(h, w, 5, 3); g2 = noise(h, w, 40, 8)
    v = 2.2 + (g - .5) * 1.5 + (g2 - .5) * 1.4 + (B - .5) * .7; t = np.clip(np.round(v), 0, 5).astype(int)
    band = (np.abs(yy - 24) < 5) | (np.abs(yy - 80) < 6) | ((np.abs((sx % 92) - 46) + np.abs(yy - 52) * 1.4) < 11)
    o[..., :3] = np.where(band[..., None], D[t], C[t]); o[:3, :, :3] = (20, 8, 26); o[3:9, :, :3] = D[np.clip(t[3:9] + 1, 0, 5)]; o[9:11, :, :3] = (20, 8, 26)
    o[..., 3] = 255
    return o


def put(name, build, floor, seed, k=(.92, .9, 1.0), post=None):
    a = dm(layer32(TILE, H3, build, 44, seed, rust=9), k)
    a[F3:, :, :3] = floor[..., :3]; a[F3:, :, 3] = 255
    if post:
        a = post(a)
    save(a, name)


# --- túnel dos espelhos -----------------------------------------------------

def drapes(s, x0, x1):
    s.slab(x0, 30, 0, x1 - x0, 10, 240, M_(ROXO))
    for i, x in enumerate(range(int(x0), int(x1), 22)):                # pregas da cortina
        s.cap((x + 11, 26, 0), (x + 11, 26, 230), 11, 10, M_("#46308c" if i % 2 else "#33246c"))
    for i, x in enumerate(range(int(x0), int(x1), 110)):               # babado de cima
        for k in range(9):
            t = k / 8 * pi; s.ell((x + 55 - cos(t) * 55, 8, 206 - sin(t) * 26), (11, 9, 15), M_(VINHO))
        s.ell((x, 2, 204), 8, material(gp.GOLD)); s.cap((x, 2, 200), (x, 2, 176), 4, 2.5, material(gp.GOLD))
    s.slab(x0, 4, 214, x1 - x0, 14, 40, M_("#5c1c58"))


def mirror(s, x, w):
    """Espelho de parede com moldura dourada; o vidro fica liso, porque o jogo desenha os reflexos por cima."""
    s.slab(x, 6, 4, w, 4, 172, M_(VIDRO))
    g = material(gp.GOLD)
    for q in (x - 3, x + w + 3):
        s.cap((q, 0, 2), (q, 0, 178), 6.5, 6.5, g)
        for z in (30, 88, 146):
            s.ell((q, -5, z), 5.5, F("tinta"))
    s.cap((x - 3, 0, 3), (x + w + 3, 0, 3), 6.5, 6.5, g); s.cap((x - 3, 0, 178), (x + w + 3, 0, 178), 6.5, 6.5, g)
    for t in np.linspace(0, pi, 9):
        s.ell((x + w / 2 - cos(t) * 26, -2, 182 + sin(t) * 14), 6, g)
    s.obj(unit("star"), T(x + w / 2, -9, 190) @ S(9, 3, 9), material(gp.BULB[1]))


def hall(name, dress=None):
    def b(s):
        drapes(s, -30, 1130)
        for x, w in GLASS[name]:
            mirror(s, x * UN, w * UN)
        s.garland(-60, 214, 520, 214, -12, 12, 18); s.garland(520, 214, 1160, 214, -12, 12, 20)
        if dress:
            dress(s)
    return b


def glass_shine(name):
    """Brilho inclinado e degradê nos vidros, com trama."""
    def f(a):
        yy, xx = np.mgrid[0:H3, 0:TILE]; B = bay(H3, TILE)
        C = np.array([hexrgb(c) for c in ("#1c2450", "#283a72", "#385494", "#4e74b4", "#78a0d4", "#b4d4f0")])
        for x, w in GLASS[name]:
            m = (xx >= x * 1.5 + 3) & (xx < (x + w) * 1.5 - 3) & (yy > 39) & (yy < 162)
            u = xx - x * 1.5 + yy * .8; v = 1.0 + (yy - 40) / 130 * 1.3 + (B - .5) * .9
            v = v + ((u % 118) < 26) * .9 + (((u - 34) % 118) < 7) * .9
            a[m, :3] = C[np.clip(np.round(v), 0, 5).astype(int)][m]
        return a
    return f


def mirrors():
    fl = checker(TILE)
    metal = floor32(TILE * 4)[:, :TILE]
    def sign(s):
        k = s.m.copy(); s.m = s.m @ T(548, -18, 150) @ R("Y", 3); s.box(-12, 6, -10, 232, 8, 40, gp.NAVY); s.sign(0, 0, 0, "QUEM É QUEM?", 3.0, gp.BULB[2]); s.m = k
    put("parede_e0", hall("parede_e0"), blend(metal, fl, 40, 330), 61)
    put("parede_e1", hall("parede_e1", lambda s: sign(s)), fl, 62)
    put("parede_e2", hall("parede_e2"), blend(fl, carpet(TILE), 640, 800), 63)
    for n in GLASS:
        a = np.asarray(Image.open(f"{OUT}/{n}.png")).copy(); save(glass_shine(n)(a), n)


# --- peças do túnel ---------------------------------------------------------

def standing(s, i):
    """Espelho de pé: 0 inteiro, 1 e 2 trincando, 3 moldura vazia."""
    g = material(gp.GOLD)
    if i < 3:
        s.slab(-34, 2, 12, 68, 4, 134, M_("#7fb2e4"))
        for a, b in (((-22, 118), (0, 136)), ((-26, 96), (6, 128))):
            s.cap((a[0], -1, a[1]), (b[0], -1, b[1]), 2.4, 2.4, M_("#dcf0ff"))
    if i in (1, 2):
        P = [((4, 78), (-28, 108)), ((4, 78), (28, 116)), ((4, 78), (30, 60)), ((4, 78), (-14, 30))] + ([((4, 78), (-32, 66)), ((4, 78), (12, 140)), ((-12, 92), (-10, 130)), ((18, 68), (22, 24)), ((-6, 54), (-32, 36))] if i == 2 else [])
        for a, b in P:
            s.cap((a[0], -2, a[1]), (b[0], -2, b[1]), 1.5, .9, M_("#1c2450"))
    for q in (-37, 37):
        s.cap((q, 0, 8), (q, 0, 148), 6, 6, g); s.ell((q, -2, 150), 8, F("tinta")); s.cap((q, 0, 8), (q * 1.25, -8, 0), 5, 4, g)
    s.cap((-37, 0, 10), (37, 0, 10), 6, 6, g)
    for t in np.linspace(0, pi, 13):
        s.ell((-cos(t) * 37, 0, 148 + sin(t) * 20), 6.4, g)
    s.obj(unit("star"), T(0, -6, 168) @ S(11, 3, 11), material(gp.BULB[1]))


def ornament(s, i):
    """Enfeites do túnel, que podem ser zumbi disfarçado: manequim, vaso, estátua, relógio e cabideiro."""
    g = material(gp.GOLD); w = M_("#d8cce8")
    s.obj(unit("cyl"), T(0, 0, 0) @ S(22, 18, 9), M_("#5a4a8c")); s.obj(unit("cyl"), T(0, 0, 9) @ S(18, 15, 4), g)
    if i == 0:
        s.cap((0, 0, 12), (0, 0, 40), 3, 3, g); s.obj(unit("cone"), T(0, 0, 14) @ S(25, 20, 48), M_("#c83c6c")); s.cap((0, 0, 50), (0, 0, 74), 11, 13, M_("#e05a88")); s.ell((0, 0, 90), (5, 5, 7), w); s.ell((0, 0, 102), (10, 9.5, 12), w)
        for k in range(5):
            s.ell((-16 + k * 8, -17 + abs(k - 2) * 3, 24), 4, material(gp.WHITE))
    elif i == 1:
        s.ell((0, 0, 36), (21, 18, 24), M_("#3a78c0")); s.cap((0, 0, 56), (0, 0, 66), 10, 14, M_("#3a78c0")); s.slab(-20, -17, 34, 40, 3, 5, g)
        for k, (x, z, c) in enumerate(((-14, 92, "#ff8fb8"), (2, 104, "#ffc23d"), (16, 90, "#58d0b0"))):
            s.cap((x * .4, 0, 62), (x, 0, z), 2, 2, w); s.ell((x, 0, z), (11, 6, 11), M_(c)); s.ell((x, -6, z), (6, 2, 6), w); s.ell((x, -7.5, z), (3, 2, 3), M_(c))
    elif i == 2:
        st_ = M_("#a8a4c4")
        s.ell((0, 0, 36), (18, 15, 22), st_); s.ell((0, -2, 74), (18, 15, 17), st_)
        for q in (-1, 1):
            s.ell((q * 13, 0, 90), (7, 5, 7), st_); s.cap((q * 14, -4, 48), (q * 20, -12, 32), 6, 6, st_); s.ell((q * 10, -12, 16), (8, 9, 7), st_); s.ell((q * 6, -16, 78), 2.2, M_("#4a4468"))
        s.ell((0, -16, 69), (6, 5, 5), M_("#c8c4dc"))
    elif i == 3:
        s.slab(-15, -8, 12, 30, 16, 78, gp.WOOD); s.obj(unit("cone"), T(0, 0, 90) @ S(20, 12, 18), material(gp.WOOD))
        s.ell((0, -9, 74), (12, 3, 12), g); s.ell((0, -12, 74), (9, 2, 9), w); s.cap((0, -14, 74), (0, -14, 81), 1.4, 1.4, M_("#1c1230")); s.cap((0, -14, 74), (5, -14, 72), 1.4, 1.4, M_("#1c1230"))
        s.slab(-9, -10, 20, 18, 3, 36, M_("#2a1a38")); s.cap((0, -13, 54), (4, -13, 32), 1.6, 1.6, g); s.ell((4, -14, 30), 5, g)
    else:
        s.cap((0, 0, 10), (0, 0, 104), 3.4, 3, material(gp.WOOD))
        for q in (-1, 1):
            s.cap((0, 0, 90), (q * 17, -4, 100), 2.6, 2.2, material(gp.WOOD))
        s.slab(-18, -9, 34, 34, 13, 52, M_("#4a8c5c")); s.slab(-3, -11, 34, 3, 3, 50, M_("#2c5c40")); s.cap((-16, -8, 84), (-22, -10, 48), 7, 6, M_("#4a8c5c"))
        s.obj(unit("cyl"), T(2, -2, 104) @ S(18, 14, 3), M_("#2a1d44")); s.obj(unit("cyl"), T(2, -2, 106) @ S(11, 9, 14), M_("#2a1d44")); s.obj(unit("cyl"), T(2, -2, 107) @ S(11.6, 9.6, 4), F("tinta"))


# --- achados e perdidos ------------------------------------------------------

def toy(s, x, z, k):
    c = ("#e05a88", "#3a9cc8", "#f0b83c", "#58b070", "#9a6cd0", "#e87c3c")
    a, b = M_(c[k % 6]), M_(c[(k + 2) % 6]); w = M_("#f4e8dc"); e = M_("#2a1430")
    t = k % 7
    if t == 0:                                                       # ursinho
        m = M_("#b87a48" if k % 2 else "#d8a878")
        s.ell((x, 0, z + 11), (10, 8, 11), m); s.ell((x, -2, z + 27), (10, 8.5, 9.5), m); s.ell((x, -10, z + 25), (4.5, 3, 3.5), w)
        for q in (-1, 1):
            s.ell((x + q * 8, 0, z + 35), 4, m); s.ell((x + q * 4, -10, z + 29), 1.5, e); s.ell((x + q * 8, -6, z + 4), (4, 6, 4), m)
    elif t == 1:                                                     # bola
        s.ell((x, 0, z + 12), 12, a); s.ell((x, -3, z + 12), (12, 10, 4), w)
    elif t == 2:                                                     # pato
        m = M_("#ffc23d"); s.ell((x, 0, z + 8), (12, 8, 8), m); s.ell((x + 7, -2, z + 20), 7.5, m); s.ell((x + 15, -3, z + 19), (4, 3, 2), F("tinta")); s.ell((x + 9, -9, z + 22), 1.5, e)
    elif t == 3:                                                     # guarda-chuva pendurado
        s.obj(unit("cone"), T(x, 0, z + 4) @ S(9, 8, 34), a); s.cap((x, 0, z), (x, 0, z + 48), 1.6, 1.6, material(gp.WOOD)); s.cap((x, 0, z + 48), (x + 6, 0, z + 50), 1.8, 1.8, material(gp.WOOD))
    elif t == 4:                                                     # cubos de letras
        s.slab(x - 11, -5, z, 13, 12, 13, a); s.slab(x + 3, -5, z, 13, 12, 13, b); s.slab(x - 4, -5, z + 13, 13, 12, 13, w); s.obj(unit("star"), T(x + 2.5, -7, z + 19) @ S(4.4, 1.5, 4.4), a)
    elif t == 5:                                                     # chapéu
        s.obj(unit("cyl"), T(x, 0, z) @ S(15, 11, 3), a); s.obj(unit("cyl"), T(x, 0, z + 2) @ S(9, 8, 15), a); s.obj(unit("cyl"), T(x, 0, z + 3) @ S(9.6, 8.6, 4), b)
    else:                                                            # foguete
        s.cap((x, 0, z + 9), (x, 0, z + 26), 7, 7, w); s.obj(unit("cone"), T(x, 0, z + 30) @ S(7.5, 7, 13), a); s.ell((x, -7, z + 22), 3.2, M_("#3a9cc8"))
        for q in (-1, 1):
            s.obj(unit("cone"), T(x + q * 8, 0, z) @ S(4, 3, 13), a)


def lost_wall(s):
    """Parede do depósito: papel listrado, estantes cheias, etiquetas e o cano cor-de-rosa que responde à música."""
    s.slab(-30, 34, 0, 1160, 8, 240, M_("#5c3a4c"))
    for i in range(27):
        s.slab(-20 + i * 42, 31, 0, 20, 4, 240, M_("#6e4854"))
    s.slab(-30, 24, 0, 1160, 10, 22, gp.WOOD)
    k = 0
    for x0, x1, rows in ((14, 268, (24, 76, 128)), (300, 470, (24, 76)), (670, 838, (24, 76)), (870, 1086, (24, 76, 128))):
        top = rows[-1] + 48
        s.slab(x0, 26, 0, x1 - x0, 4, top, M_("#3a2030"))
        for q in (x0 - 4, x1 - 4):
            s.slab(q, 2, 0, 8, 28, top, gp.WOOD)
        for z in rows + (top,):
            s.slab(x0 - 6, 0, z - 6, x1 - x0 + 12, 30, 6, gp.WOOD)
        for z in rows:
            for x in range(int(x0) + 20, int(x1) - 12, 34):
                if (k * 5) % 11 != 3:
                    toy(s, x, z, k * 3 + (k // 7))
                k += 1
    s.box(420, -4, 158, 316, 16, 44, gp.NAVY); s.sign(436, -16, 168, "ACHADOS E PERDIDOS", 2.62, gp.BULB[0])
    for i in range(15):
        s.ell((428 + i * 21.5, -14, 200), 3.2, material(gp.BULB[i % 3]))
    for x, c in ((340, 5), (420, 3), (720, 5), (790, 3)):
        toy(s, x, 124 if x != 420 else 116, c)
    s.garland(-40, 216, 430, 206, -14, 14, 16); s.garland(736, 206, 1150, 216, -14, 14, 14)


def lost_open(s):
    """O que sobra quando a parede cai: o rodapé quebrado do vagão."""
    s.slab(-30, 24, 0, 1160, 10, 16, gp.WOOD)
    for i, x in enumerate((-10, 110, 250, 300, 470, 610, 700, 860, 990, 1080)):
        h = (30, 18, 44, 22, 14, 26, 38, 16, 30, 40)[i]; s.obj(mesh_from("r", [(x, 26, 10), (x + 40, 26, 10), (x + 26, 26, h), (x + 10, 26, h + 12)], [(0, 1, 2, 3)], False), Matrix.Identity(4), material(gp.WOOD))


def lost():
    fl = carpet(TILE)
    put("achados_fundo", lost_wall, fl, 71, (.95, .9, .92)); a = np.asarray(Image.open(f"{OUT}/achados_fundo.png"))[:F3]; save(a, "achados_fundo")
    put("parede_a0", lost_open, fl, 72)
    strip(8, 78, 84, music_box, "caixinha", seed=5); strip(3, 30, 34, part, "peca", seed=5)
    strip(6, 66, 66, top_toy, "piao", seed=5); strip(3, 78, 60, drum, "tambor", seed=5); strip(3, 156, 132, bear, "urso", seed=5)


def music_box(s, i):
    """Caixinha de música: 0 a 3 com as peças encaixadas; 4 a 7 tocando."""
    n = min(i, 3); on = i > 3; g = material(gp.GOLD); a = (i - 4) / 4 * pi
    s.slab(-34, -14, 0, 68, 34, 34, M_("#7a3a9c")); s.slab(-37, -17, 28, 74, 40, 7, g); s.slab(-37, -17, 0, 74, 40, 6, g)
    for q in (-20, 0, 20):
        s.obj(unit("star"), T(q, -17, 17) @ S(6, 2, 6), material(gp.BULB[1] if on else gp.GOLD))
    s.slab(-33, 20, 34, 66, 5, 46, M_("#9a5abc")); s.slab(-27, 17, 38, 54, 4, 36, M_("#ffd0e4"))
    if n > 0:                                                        # manivela
        b = i * pi / 2 if on else .6; s.cap((36, -4, 18), (44, -4, 18), 3, 3, g); s.cap((44, -4, 18), (44 + 3 * cos(b), -6, 18 + 11 * sin(b)), 2.4, 2.4, g); s.ell((44 + 3 * cos(b), -9, 18 + 11 * sin(b)), 4, F("tinta"))
    if n > 1:                                                        # cilindro de pinos
        s.cap((-24, -4, 38), (24, -4, 38), 6, 6, g)
        for k in range(8):
            s.ell((-21 + k * 6, -10 + (k + i) % 3, 40 + (k * 3 + i) % 4), 1.5, M_("#5c3018"))
    if n > 2:                                                        # estrela que gira
        s.cap((0, 6, 40), (0, 6, 52), 2, 2, g); s.obj(unit("star"), T(0, 6, 64) @ R("Z", np.degrees(a)) @ S(12, 4, 12), G("ouro"))


def part(s, i):
    g = material(gp.GOLD)
    if i == 0:
        s.cap((-9, 0, 8), (5, 0, 8), 3, 3, g); s.cap((5, 0, 8), (5, 0, 26), 3, 3, g); s.ell((5, -4, 30), 6, F("tinta"))
    elif i == 1:
        s.cap((-11, 0, 18), (11, 0, 18), 7.5, 7.5, g)
        for k in range(7):
            s.ell((-10 + k * 3.4, -7, 14 + k * 5 % 9), 1.6, M_("#5c3018"))
    else:
        s.obj(unit("star"), T(0, 0, 20) @ S(14, 5, 14), G("ouro")); s.ell((0, -5, 20), 4, G("creme"))


def top_toy(s, i):
    a = i / 6 * 2 * pi; keep = s.m.copy(); s.m = s.m @ R("Y", 6 * sin(a))
    s.cap((0, 0, 3), (0, 0, 14), 2, 5, F("latao")); s.ell((0, 0, 30), (32, 26, 15), F("tinta")); s.ell((0, 0, 35), (28, 23, 14), M_("#f4d048")); s.ell((0, 0, 42), (20, 16, 10), M_("#3a9cc8"))
    for k in range(4):
        b = a / 4 * 1 + k * pi / 2 + pi; s.ell((cos(b) * 30, sin(b) * 24, 30), 4.4, material(gp.WHITE))
    s.cap((0, 0, 48), (0, 0, 66), 2.6, 2.6, F("latao")); s.ell((0, 0, 68), 5, F("tinta")); s.m = keep


def drum(s, i):
    q = (0, 5, 2)[i]; w = material(gp.WHITE); r = 34 + q
    s.obj(unit("cyl"), T(0, 0, 4) @ S(r, r * .7, 34 - q), F("tinta")); s.obj(unit("cyl"), T(0, 0, 34 - q) @ S(r + 2, r * .72, 6), material(gp.GOLD)); s.obj(unit("cyl"), T(0, 0, 2) @ S(r + 2, r * .72, 6), material(gp.GOLD)); s.obj(unit("cyl"), T(0, 0, 40 - q) @ S(r - 2, r * .66, 1.5), w)
    for k in range(7):
        a = pi + k / 6 * pi; b = pi + (k + .5) / 6 * pi
        s.cap((cos(a) * r, sin(a) * r * .7, 34 - q), (cos(b) * r, sin(b) * r * .7, 8), 1.6, 1.6, w)
    for d in (-1, 1):
        s.cap((d * 6, -4, 46 + (8 if i == 1 else 0)), (d * 28, 2, 60), 2.2, 2.2, material(gp.WOOD)); s.ell((d * 6, -4, 46 + (8 if i == 1 else 0)), 4.4, material(gp.WOOD))


def bear(s, i):
    """Urso gigante: sentado, tombando e de barriga no chão."""
    m, w, e = M_("#c48a54"), M_("#f0d8b0"), M_("#2a1430"); keep = s.m.copy()
    if i:
        s.m = s.m @ T(27 if i == 1 else 77, 0, 10 if i == 1 else 30) @ R("Y", -34 if i == 1 else -86) @ T(20, 0, 0)
    s.ell((0, 4, 50), (46, 36, 46), m); s.ell((0, -20, 46), (30, 18, 30), w); s.ell((0, -4, 116), (38, 32, 33), m)
    for q in (-1, 1):
        s.ell((q * 32, 2, 144), (13, 9, 13), m); s.ell((q * 32, -5, 144), (7, 5, 7), w); s.cap((q * 38, -8, 74), (q * 48, -26, 44), 14, 14, m); s.ell((q * 30, -34, 16), (17, 20, 17), m); s.ell((q * 30, -52, 16), (10, 4, 10), w)
        s.ell((q * 14, -33, 122), 4, e)
    s.ell((0, -34, 108), (15, 9, 12), w); s.ell((0, -43, 113), (5, 3, 4), e); s.ell((0, -30, 84), (8, 7, 7), F("tinta"))
    for q in (-1, 1):
        s.ell((q * 14, -29, 84), (12, 6, 10), F("tinta"))
    s.m = keep


# --- trem fantasma -------------------------------------------------------------

def wagon(name, w):
    """Vagão aberto do trem: assoalho de tábuas em projeção oblíqua, caveirinhas de açúcar na lateral e rodas."""
    d, h = 50, 12; pw, ph = int(w * 1.5) + 40, int((d * .95 + h) * 1.5) + 60; W, D = w * UN, d * UN

    def b(s):
        s.m = s.m @ T(20 * Q, 0, 0); keep = s.m.copy()
        for x in ((70, 170, W - 170, W - 70) if w > 200 else (70, W - 70)):                         # rodas
            s.obj(unit("cyl"), T(x, 6, -34) @ R("X", 90) @ S(24, 24, 10), F("ferro")); s.ell((x, -6, -34), (15, 4, 15), F("latao")); s.ell((x, -10, -34), 5, F("tinta"))
        s.slab(-22, 6, -26, W + 44, 10, 8, F("aco"))
        oblique(s)
        s.slab(0, 0, 0, W, D, h * UN, M_("#4a2a6c"))
        for i, y in enumerate(np.arange(0, D, 14)):                   # tábuas
            s.slab(2, y + 1, h * UN, W - 4, 12, 1.6, M_(("#8a5a7c", "#7a4c74", "#94648a", "#80507a")[i % 4]))
        s.m = keep; del s.obj
        s.slab(-3, -4, h * UN - 7, W + 6, 5, 7, F("latao"))
        for i in range(9):
            x = 48 + i * (W - 96) / 8; s.ell((x, -6, 8), (9, 4, 8), M_("#f4e8f0")); s.slab(x - 5, -8, -2, 10, 4, 5, M_("#f4e8f0"))
            for q in (-3.6, 3.6):
                s.ell((x + q, -10, 8), 2.3, M_("#2a1450"))
        for i in range(8):
            s.ell((48 + (i + .5) * (W - 96) / 8, -6, 6), 3.6, material(gp.BULB[i % 3]))
    save(dm(layer32(pw, ph, b, ph * Q / 2 - 52 * Q, 81, rust=9), (.95, .92, 1.0)), name)


def rails_floor():
    """Chão do trilho passando: brita e dormentes que emendam nas pontas."""
    w, h = 480, H3 - F3; o = np.zeros((h, w, 4), np.uint8); yy, xx = np.mgrid[0:h, 0:w]; B = bay(h, w)
    C = np.array([hexrgb(c) for c in ("#07051a", "#0f0a28", "#1a1238", "#281c4c", "#3a2a64", "#54408a")])
    g = noise(h, 40, 3, 4)[:, (xx[0] // 12) % 40]                       # borrado na direção do movimento
    v = 1.4 + (g - .5) * 1.8 + (B - .5) * .9 + yy / h; j = (xx + yy * .4) % 32; v = np.where(j < 13, v + 1.5, v)
    o[..., :3] = C[np.clip(np.round(v), 0, 5).astype(int)]
    for y in (20, 74):
        for q, c in enumerate(("#8a98c8", "#d8e4fc", "#5c6ca0", "#1a1c3c")):
            o[y + q, :, :3] = hexrgb(c)
    o[:3, :, :3] = C[0]; o[..., 3] = 255
    save(o, "trilho_chao")


def portal(s, i):
    """Boca do túnel: pilar de pedra que passa na emenda entre o túnel e o parque, para um não cortar o outro."""
    s.slab(-44, 4, 0, 88, 34, 240, M_("#1c1238"))
    for z in range(0, 240, 24):
        for q in (0, 1):
            x = -40 + q * 42 - (z // 24 % 2) * 10
            s.slab(x, -2, z + 1, 38 + (z // 24 % 2) * 6, 10, 21, M_(("#4a3478", "#5a4290", "#3e2c68")[(z // 24 + q * 2) % 3]))
    s.slab(-50, -8, 0, 100, 14, 14, M_("#6a50a4"))
    for q in range(6):
        s.ell((0, -10, 36 + q * 34), (7, 6, 8), material(gp.BULB[q % 3]))


def tunnel(k):
    """Túnel do trem fantasma: arcos de tijolo e assombrações de papelão, bem bobas."""
    def ghost(s, x, z, r, c="#dce8ff"):
        m = M_(c); e = M_("#2a1450"); s.ell((x, 20, z), (r, 6, r), m); s.slab(x - r, 16, z - r * 1.2, 2 * r, 8, r * 1.2, m)
        for q in range(4):
            s.ell((x - r + r * .25 + q * r * .5, 20, z - r * 1.2), (r * .25, 6, r * .3), m)
        for q in (-1, 1):
            s.ell((x + q * r * .36, 12, z + r * .1), (r * .15, 3, r * .22), e)
        s.ell((x, 12, z - r * .35), (r * .16, 3, r * .14), e); s.cap((x, 24, z + r), (x, 24, 230), 1.4, 1.4, F("preto"))

    def b(s):
        s.slab(-30, 40, 0, 1160, 8, 240, M_("#2a1a4c"))
        for z in range(0, 240, 16):                                  # tijolos
            for x in range(-30 + (z // 16 % 2) * 18, 1130, 36):
                s.slab(x, 37, z, 33, 4, 14, M_(("#38245c", "#322054", "#422a68", "#3a2860")[(x // 36 + z // 16 * 3) % 4]))
        for i in range(5):
            x = i * 220; s.slab(x - 4, 10, 0, 30, 28, 240, M_("#1c1238")); s.slab(x + 2, 6, 0, 18, 6, 240, M_("#4a3478")); s.ell((x + 11, 0, 150), (8, 7, 11), material(gp.BULB[(i + k) % 3]))
        if k == 0:
            ghost(s, 130, 118, 40); ghost(s, 560, 130, 30, "#ffd8ec"); s.box(690, 10, 80, 160, 8, 46, gp.NAVY); s.sign(704, 2, 92, "BUUU!", 4.8, gp.BULB[1]); ghost(s, 990, 112, 44, "#d4ffe4")
        else:
            for x, r in ((120, 44), (560, 52), (1000, 40)):              # abóboras risonhas
                m = M_("#f08838"); e = M_("#3a1430")
                for q in (-.5, 0, .5):
                    s.ell((x + q * r, 22, 60), (r * .6, 10, r * .8), m)
                s.cap((x, 20, 60 + r * .7), (x + 6, 20, 60 + r), 5, 4, M_("#58a058"))
                for q in (-1, 1):
                    s.obj(unit("cone"), T(x + q * r * .4, 8, 62) @ S(r * .2, 3, r * .34), e)
                for q in range(7):
                    s.ell((x - r * .5 + q * r / 6, 8, 44 - sin(q / 6 * pi) * 9), 4, e)
            for x in (330, 780):                                     # aranha de lacinho
                s.cap((x, 24, 130), (x, 24, 240), 1.3, 1.3, material(gp.WHITE)); s.ell((x, 18, 118), (18, 10, 16), M_("#8a5cc8"))
                for q in (-1, 1):
                    s.ell((x + q * 6, 8, 121), 4.6, material(gp.WHITE)); s.ell((x + q * 6, 4, 120), 2.2, M_("#2a1450")); s.ell((x + q * 6, 8, 137), (6, 4, 5), F("tinta"))
                    for a in range(3):
                        s.cap((x + q * 14, 18, 122 - a * 6), (x + q * 32, 18, 134 - a * 16), 2, 1.6, M_("#5c3a94"))
    a = dm(layer32(TILE, F3, b, F3 * Q / 2, 90 + k, rust=9), (.86, .84, .98)); a[..., 3] = 255
    save(a, f"tunel{k}")


def loco(s, i):
    """Locomotiva de cara, comendo os vagões: 0 dormindo, 1 acordada, 2 e 3 abrindo a boca."""
    m, d, g = M_("#6a3aa0"), M_("#3a2068"), material(gp.GOLD); op = (0, 0, 30, 62)[i]; e, w = M_("#1c0c30"), material(gp.WHITE)
    s.slab(-128, 30, 26, 150, 40, 170, d); s.cap((-120, 30, 214), (-20, 30, 214), 14, 14, F("tinta"))           # cabine
    s.slab(-112, 26, 128, 60, 6, 46, M_("#ffd878"))
    s.cap((-60, 10, 112), (50, 0, 112), 74, 76, m); s.obj(unit("cyl"), T(52, 0, 112) @ R("Y", 90) @ S(78, 60, 10), g)
    s.cap((6, 10, 180), (6, 10, 226), 15, 24, d); s.obj(unit("cyl"), T(6, 10, 226) @ S(28, 26, 8), g)          # chaminé
    s.ell((84, -10, 108 + op * .3), (34, 52, 46), m)                                                            # focinho de cima
    s.ell((80, -10, 58 - op * .35), (44, 52, 22), d)                                                            # queixo
    lo, hi = 64 - op * .5, 84 + op * .35
    if op:
        s.ell((82, -64, (lo + hi) / 2), (36, 12, (hi - lo) / 2 + 6), e); s.ell((82, -76, lo + 5), (24, 7, 7), M_("#f07898"))
    for k in range(5):                                              # dentões quadrados
        x = 54 + k * 12; up = abs(k - 2) * 2
        s.slab(x, -86, hi - 10 - up, 10, 5, 13, w)
        if op:
            s.slab(x, -86, lo - 4 + up, 10, 5, 12, w)
    for q, x in ((-1, 26), (1, 72)):                                # olhos grandes, mais gulosos do que bravos
        if i == 0:
            s.cap((x - 14, -88, 150), (x, -88, 145), 3.4, 3.4, e); s.cap((x, -88, 145), (x + 14, -88, 150), 3.4, 3.4, e)
        else:
            s.ell((x, -80, 150), (19, 8, 23), w); s.ell((x + 6, -90, 148), (8, 4, 12), e); s.ell((x + 9, -95, 153), 3, w)
            s.cap((x - 15, -92, 178 + q * 2), (x + 15, -92, 178 - q * 6), 4.4, 4.4, d)
    s.obj(unit("cone"), T(70, -10, 0) @ S(56, 40, 30), g)                                                      # limpa-trilho
    for x in (-92, -36, 20):
        s.obj(unit("cyl"), T(x, -30, 24) @ R("X", 90) @ S(27, 27, 12), F("ferro")); s.ell((x, -44, 24), (17, 4, 17), g); s.ell((x, -48, 24), 6, F("tinta"))
    s.cap((-92, -50, 24 + i * 3), (20, -50, 24 + i * 3), 5, 5, F("aco"))


def cabin_back(s, i):
    """Fundo da cabine: grade de elevador antigo."""
    for x in np.arange(-150, 151, 25):
        s.cap((x, 20, 0), (x, 20, 170), 2.6, 2.6, material(gp.GOLD))
    s.cap((-154, 20, 86), (154, 20, 86), 3, 3, material(gp.GOLD))
    for x in (-154, 154):
        s.cap((x, 10, 0), (x, 10, 176), 7, 7, F("tinta"))
    s.slab(-166, -14, 174, 332, 44, 14, M_("#5c3a94")); s.sign(-44, -24, 178, "TORRE", 3, gp.BULB[1])
    s.cap((-90, 10, 188), (0, 10, 250), 3, 3, F("latao")); s.cap((90, 10, 188), (0, 10, 250), 3, 3, F("latao")); s.cap((0, 10, 250), (0, 10, 420), 4, 4, F("latao"))


def door_panel():
    """Meia porta de elevador do tamanho da tela; a outra metade é ela espelhada."""
    def b(s):
        s.slab(0, 20, -140, 330, 8, 400, M_("#5c3a94")); s.slab(300, 10, -140, 20, 14, 400, material(gp.GOLD))
        for i in range(4):
            for j in range(4):
                s.slab(20 + i * 68, 15, -120 + j * 92, 58, 6, 82, M_("#6e48ac" if (i + j) % 2 else "#4c2e84")); s.obj(unit("star"), T(49 + i * 68, 12, -79 + j * 92) @ S(15, 4, 15), material(gp.GOLD if (i + j) % 2 else gp.PINK))
    a = dm(layer32(240, 270, b, 44, 95, rust=9), (.95, .92, 1)); a[..., 3] = 255; save(a, "porta")


def low_sign(s, i):
    s.cap((-22, 0, 88), (-22, 0, 160), 2.4, 2.4, F("latao")); s.cap((22, 0, 88), (22, 0, 160), 2.4, 2.4, F("latao"))
    s.slab(-46, -4, 34, 92, 8, 56, F("amarelo")); s.slab(-40, -7, 40, 80, 4, 44, M_("#2a1450")); s.obj(unit("star"), T(0, -10, 62) @ S(17, 3, 17), material(gp.BULB[1]))


def train():
    wagon("vagao", 400); wagon("cabine_piso", 170); rails_floor(); tunnel(0); tunnel(1); door_panel()
    strip(4, 208, 210, loco, "locomotiva", seed=7); strip(1, 264, 330, cabin_back, "cabine", seed=7); strip(1, 78, 130, low_sign, "placa", seed=7)


def pink_pipe():
    """Cano cor-de-rosa que aparece ao fundo da fase toda; o calombo que corre por ele é outra peça."""
    def b(s):
        s.cap((-40, 0, 14), (700, 0, 14), 9, 9, M_("#e8709c"))
        for x in range(40, 660, 160):
            s.slab(x, -10, 2, 14, 16, 24, F("latao"))
    save(dm(layer32(480, 24, b, 24 * Q / 2, 97, rust=9), (.8, .74, .9)), "cano")
    strip(1, 40, 30, lambda s, i: s.ell((0, 0, 20), (22, 12, 15), M_("#ff9cc0")), "calombo", seed=7)


if __name__ == "__main__":
    todo = sys.argv[1:] or ["espelhos", "achados", "trem", "objetos", "cano"]
    if "espelhos" in todo: mirrors()
    if "achados" in todo: lost()
    if "trem" in todo: train()
    if "portal" in todo or "trem" in todo: strip(1, 84, 170, portal, "portal", seed=9)
    if "vagoes" in todo: wagon("vagao", 400); wagon("cabine_piso", 170)
    if "loco" in todo: strip(4, 208, 210, loco, "locomotiva", seed=7)
    if "urso" in todo: strip(3, 156, 132, bear, "urso", seed=5)
    if "objetos" in todo: strip(4, 84, 140, standing, "espelho", seed=5); strip(5, 60, 90, ornament, "enfeite", seed=5)
    if "cano" in todo: pink_pipe()
