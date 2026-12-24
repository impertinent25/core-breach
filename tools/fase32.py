"""Cenário da fase nova em 32 bits: portão, feira, trilho ao ar livre, poço da calda, voo do balão e as peças de subir.
As passagens entre um lugar e outro são montadas numa peça só, com as coisas trocando aos poucos ao longo do x.
Uso: python3 fase32.py [noite paredes poco plataformas objetos final]   (sem nomes, gera tudo)"""
import os, sys
import px32
from px32 import *
import stage32 as st
import gen_park as gp
import px_park as pk
from recolor import shift
from toon3d import grid_mesh

OUT = st.OUT
TILE, DU = st.TILE, st.DU                 # 825 px = 550 unidades do jogo = 1100 medidas do modelo
UN = 2.0                                  # medidas do modelo por unidade do jogo


def material(t):
    """Aceita os nomes de px_backstage e as cores com acabamento de gen_park."""
    if isinstance(t, bpy.types.Material):
        return t
    if isinstance(t, tuple) and isinstance(t[-1], bool):
        return pixfin.flat_mat(t)
    if isinstance(t, tuple):
        return pixfin.flat_mat((t[0], len(t) > 2 and t[2] > .9))
    return F(t)


gp.M = material


def save(im, name):
    Image.fromarray(np.asarray(im, np.uint8)).save(f"{OUT}/{name}.png")
    print(name, im.shape[1], im.shape[0], flush=True)


def at(s, x, f, *a):
    keep = s.m.copy(); s.m = s.m @ T(x, 0, 0); f(s, *a); s.m = keep


# --- chãos ---------------------------------------------------------------

def cobble(w, x0=0):
    """Calçamento do parque à noite."""
    h = H3 - F3; o = np.zeros((h, w, 4), np.uint8); yy, xx = np.mgrid[0:h, 0:w]; B = bay(h, w)
    C = np.array([hexrgb(c) for c in ("#0c0820", "#1a1038", "#2a1a54", "#3a266e", "#4e3688", "#6a4ea6", "#9076c8")])
    e, k, ox, oy = pk.cells(h, w + x0, 15, 21, .55); e, k, ox, oy = (q[:, x0:] for q in (e, k, ox, oy))
    g = noise(h, w + x0, 30, 5)[:, x0:]
    v = 3.0 + (k * 7 % 5 - 2) * .34 - oy / 9 - ox / 26 + (g - .5) * 1.8 + (B - .5) * .9
    t = np.clip(np.round(v), 1, 6).astype(int); t[e < 1.5] = 0
    o[..., :3] = C[t]
    o[:3, :, :3] = C[1]; o[3:9, :, :3] = np.where(((xx[3:9] // 20) % 2 == 0)[..., None], hexrgb("#c8b0dc"), hexrgb("#a83a6c")); o[9:11, :, :3] = C[0]
    o[..., 3] = 255
    return o


def track(w, x0=0):
    """Trilho do carrossel: tábuas, três vias e parafusos."""
    h = H3 - F3; o = np.zeros((h, w, 4), np.uint8); yy, xx = np.mgrid[0:h, 0:w]; xx = xx + x0; B = bay(h, w)
    C = np.array([hexrgb(c) for c in ("#12081e", "#2a1230", "#46203a", "#643044", "#86464a", "#a86654", "#cc9068")])
    M_ = np.array([hexrgb(c) for c in ("#0a0a20", "#26305c", "#4c62a0", "#8aa8dc", "#dcecff")])
    sx = xx + yy * .4; j = sx % 33; k = (sx // 33).astype(int); g = noise(h, w, 9, 13)
    v = 3 + (k * 5 % 4 - 1.5) * .45 + (g - .5) * 1.6 + (B - .5) * .8 + np.where((yy + k * 3) % 7 == 0, -.6, 0)
    t = np.clip(np.round(v), 1, 5).astype(int); t = np.where(j < 1.2, 6, t); t = np.where(j > 30.5, 0, t)
    o[..., :3] = C[t]
    for y in (14, 40, 70):                                          # vias
        for q, c in ((0, 3), (1, 4), (2, 2), (3, 1), (4, 0)):
            o[y + q, :, :3] = M_[c]
        b = (sx[y + 1] % 33 > 14) & (sx[y + 1] % 33 < 19)
        o[y - 1:y + 5, b, :3] = M_[2]; o[y - 1, b, :3] = M_[4]; o[y + 4, b, :3] = M_[0]
    o[:2, :, :3] = C[0]; o[2:8, :, :3] = np.where(((xx[2:8] // 24) % 2 == 0)[..., None], hexrgb("#ffc848"), hexrgb("#b43058")); o[8:10, :, :3] = C[0]
    o[..., 3] = 255
    return o


def blend(a, b, x0, x1):
    """Troca o piso a pelo b ao longo do x, em manchas com trama: a passagem fica espalhada, sem linha reta."""
    h, w = a.shape[:2]; xx = np.arange(w)[None].repeat(h, 0)
    k = (xx - x0) / max(x1 - x0, 1) + (noise(h, w, 26, 9) - .5) * .8 + (bay(h, w) - .5) * .25
    return np.where((k > .5)[..., None], b, a)


# --- peças ---------------------------------------------------------------

def beams(s, x0, x1, gap=None):
    """Viga do teto dos bastidores entre x0 e x1; gap(x) diz se falta um pedaço ali."""
    ok = gap or (lambda x: True)
    for x in np.arange(x0, x1, 46):
        if not ok(x):
            continue
        s.slab(x, 0, 186, 47, 30, 60, F("ferro")); s.box(x, -10, 178, 47, 16, 12, F("aco"))
        s.cap((x, -6, 190), (x + 23, -6, 220), 3.4, 3.4, F("aco")); s.cap((x + 23, -6, 220), (x + 46, -6, 190), 3.4, 3.4, F("aco"))
        s.ell((x + 11, -18, 184), 2.4, F("latao")); s.ell((x + 34, -18, 184), 2.4, F("latao"))


def column(s, x, m="aco", h=190):
    s.slab(x, -4, 0, 38, 14, h, F(m)); s.slab(x + 9, -7, 0, 20, 4, h, F("ferro"))
    for z in range(8, int(h), 20):
        s.ell((x + 4, -6, z), 2.2, F("latao")); s.ell((x + 34, -6, z + 4), 2.2, F("latao"))
    s.box(x - 8, -6, -2, 54, 24, 16, F("ferro"))


def panels(s, x0, x1, skip=4):
    for i, x in enumerate(np.arange(x0, x1, 53)):
        if i % skip == skip - 1:
            continue
        k = (i * 7) % 5; keep = s.m.copy(); s.m = s.m @ T(x, 0, 0) @ R("Y", (-3, 2, 0, 4, -1)[k]); h = (40, 48, 36, 44, 34)[k]
        s.slab(0, 6, -4, 48, 5, h, F(("aco", "tinta", "ferro", "aco", "verde")[k])); s.slab(3, 4, h - 10, 42, 3, 3, F("preto"))
        s.m = keep


def pipe(s, P, r, m="cobre"):
    s.chain(P, [r] * len(P), F(m))
    for a, b in zip(P, P[1:]):
        a, b = np.array(a), np.array(b); ln = np.linalg.norm(b - a); hor = abs(b[0] - a[0]) > abs(b[2] - a[2])
        for t in np.arange(20, ln - 8, 78):
            q = a + (b - a) * t / ln
            s.box(q[0] - (4 if hor else r + 3), q[1] - 1, q[2] - (r + 3 if hor else 4), 8 if hor else 2 * r + 6, 2 * r + 4, 2 * r + 6 if hor else 8, F("aco"))
    for p in P[1:-1]:
        s.ell(p, r * 1.25, F(m))


def hedge(s, a, b):
    for q in range(int(a), int(b), 26):
        s.ell((q, 22, 16 + (q * 7 % 9)), (19, 12, 22), M_("#2f7a5c" if q % 4 else "#3a8f66"))
    for q in range(int(a), int(b), 34):
        s.slab(q, 4, 0, 5, 4, 34, gp.WHITE); s.obj(unit("cone"), T(q + 2.5, 6, 34) @ S(3.4, 3, 8), material(gp.WHITE))
    s.slab(a, 5, 22, b - a, 3, 5, gp.WHITE)


def M_(c): return material((c, .9))


def lamp(s, x):
    s.cap((x, -14, 0), (x, -14, 118), 3, 2.4, material(gp.NAVY)); s.ell((x, -14, 2), (8, 7, 5), material(gp.NAVY))
    s.ell((x, -14, 128), 10, material(("#fff0b8", .3, 4))); s.obj(unit("cone"), T(x, -14, 135) @ S(11, 11, 10), material(gp.NAVY))


def gate(s):
    """Portão do parque: duas torres, arco de lâmpadas e o letreiro meio caído."""
    for q in (70, 400):
        s.box(q, 10, 0, 50, 44, 172, gp.PINK); s.box(q - 6, 10, 168, 62, 52, 13, gp.GOLD)
        s.obj(unit("cone"), T(q + 25, 10, 180) @ S(32, 28, 40), material(gp.TEAL)); s.ell((q + 25, 10, 220), 5, material(gp.BULB[0]))
        for k in range(6):
            s.ell((q + 25, -14, 20 + k * 27), 4, material(gp.BULB[k % 3]))
    for t in np.linspace(0, pi, 25):
        s.ell((260 - cos(t) * 140, 4, 150 + sin(t) * 40), 4, material(gp.BULB[int(t * 9) % 3]))
    keep = s.m.copy(); s.m = s.m @ T(260, 0, 150) @ R("Y", 4) @ T(-260, 0, -150)
    s.box(126, 14, 134, 270, 16, 44, gp.NAVY); s.sign(136, 2, 142, "PARQUE LUA DOCE", 2.75, gp.BULB[0]); s.m = keep
    for i in range(10):                                            # grade entortada: alguém passou por aqui
        if i in (4, 5):
            continue
        a = (0, 0, 3, 9, 0, 0, -10, -4, 0, 0)[i]; keep = s.m.copy(); s.m = s.m @ T(132 + i * 28, 30, 0) @ R("Y", a); s.slab(0, 0, 0, 6, 5, 100, gp.NAVY); s.m = keep
    s.slab(126, 30, 92, 104, 5, 6, gp.NAVY); s.slab(300, 30, 92, 104, 5, 6, gp.NAVY)


def shelf(s, kind):
    def f(x, w):
        for i in range(int(w // 20)):
            q = x + 10 + i * 20
            if kind == "patos":
                s.ell((q, -12, 53), (7, 5, 5), M_("#ffc23d")); s.ell((q + 5, -13, 60), 4.4, M_("#ffc23d"))
            elif kind == "bilhete":
                s.slab(q - 6, -8, 48, 13, 3, 20, gp.WHITE if i % 2 else gp.GOLD)
            else:
                s.obj(unit("cyl"), T(q, -8, 46) @ S(5.6, 5.6, 14), material(gp.WHITE)); s.slab(q - 2, -14.5, 46, 4, 2, 13, gp.RED)
                for k in range(4):
                    s.ell((q - 4 + k * 2.6, -8, 62 + k % 2 * 2), 3, M_("#fff6ea"))
    return f


def tent_top(s, x, r, z, c, y=60):
    """Ponta de tenda vista de cima do trilho."""
    n = 14
    for i in range(n):
        a0, a1 = pi + pi * i / n, pi + pi * (i + 1) / n
        v = [(x + cos(a0) * r, y + sin(a0) * r * .4, z), (x + cos(a1) * r, y + sin(a1) * r * .4, z), (x, y, z + r * .75)]
        s.obj(mesh_from("t", v, [(0, 1, 2)], False), Matrix.Identity(4), material(c if i % 2 else gp.WHITE))
    s.ell((x, y, z + r * .77), 5, material(gp.BULB[0]))


def rail_posts(s, x0, x1, k0=0):
    """Guarda-corpo do trilho com varal de lâmpadas."""
    L = list(np.arange(x0, x1, 138))
    for i, x in enumerate(L):
        s.cap((x, -8, 0), (x, -8, 92), 4, 3, F("aco")); s.ell((x, -8, 96), 7, material(gp.BULB[(i + k0) % 3])); s.box(x - 7, -8, -2, 14, 16, 10, F("ferro"))
    for z in (24, 44):
        s.cap((x0, -4, z), (x1, -4, z), 2.4, 2.4, F("tinta" if z == 24 else "latao"))
    for a, b in zip(L, L[1:]):
        s.garland(a, 92, b, 92, -12, 18, 9)


def swing_ride(s, x):
    """Roda de cadeirinhas ao fundo, com luzes."""
    s.cap((x, 50, 0), (x, 50, 150), 9, 7, material(gp.NAVY)); tent_top(s, x, 84, 140, "#35b8a8", 50)
    for i in range(7):
        a = pi + pi * i / 6; px, py = x + cos(a) * 80, 50 + sin(a) * 30
        s.cap((px, py, 140), (px + cos(a) * 20, py, 84), 1.4, 1.4, material(gp.GOLD)); s.box(px + cos(a) * 20 - 8, py, 74, 16, 10, 12, (gp.PINK, gp.RED, gp.GOLD)[i % 3])


# --- paredes, peça a peça --------------------------------------------------

def wall_gate(s):
    hedge(s, -20, 70); gate(s); hedge(s, 456, 560); lamp(s, 540)
    gp.booth(s, 610, 190, "BILHETES", gp.PINK, gp.WHITE, shelf(s, "bilhete"))
    hedge(s, 830, 1120); lamp(s, 900); s.garland(540, 116, 900, 116, -14, 14, 15); s.garland(900, 116, 1240, 116, -14, 16, 14)


def wall_fair(s):
    s.garland(-200, 116, 140, 116, -14, 16, 14); hedge(s, -10, 90); lamp(s, 140)
    gp.booth(s, 190, 170, "PIPOCA", gp.RED, gp.WHITE, shelf(s, "pipoca")); lamp(s, 410)
    s.garland(140, 116, 410, 116, -14, 14, 11); s.garland(410, 116, 640, 150, -14, 12, 9)
    gp.booth(s, 450, 170, "PESCARIA", gp.TEAL, gp.WHITE, shelf(s, "patos"))
    # a partir daqui a estrutura do carrossel vai aparecendo: primeiro uma viga, depois a coluna, depois o teto inteiro
    beams(s, 560, 1140, lambda x: x > 800 or int(x // 46) % 3 == 0)
    column(s, 680, "tinta"); column(s, 1010, "aco")
    keep = s.m.copy(); s.m = s.m @ T(760, -30, 118) @ R("Y", 6); s.box(-8, 4, -8, 214, 8, 30, F("amarelo")); s.sign(0, 0, -3, "SÓ EQUIPE", 3.6, ("preto", False)); s.m = keep
    for q in (770, 940):
        s.cap((q, -28, 146), (q + 4, -28, 190), 1.6, 1.6, F("preto"))
    pipe(s, [(870, -14, 240), (870, -14, 160), (1140, -14, 160)], 9)
    panels(s, 730, 1120)


def wall_exit(s):
    # o teto acaba em pedaços e o trilho sai para a noite
    beams(s, -20, 700, lambda x: x < 330 or int(x // 46) % 3 == 1)
    column(s, 60, "aco"); column(s, 330, "tinta"); column(s, 560, "aco", 120)
    pipe(s, [(-40, -14, 160), (230, -14, 160), (230, -14, 100)], 9)
    panels(s, 110, 520)
    for i in range(5):                                             # chapa rasgada
        a = 610 + i * 14; s.obj(mesh_from("r", [(a, -8, 178), (a + 14, -8, 178), (a + 20, -12, 146 - i % 2 * 18), (a + 6, -12, 150 - i % 3 * 10)], [(3, 2, 1, 0)], False), Matrix.Identity(4), F("aco"))
    rail_posts(s, 640, 1240); tent_top(s, 900, 90, 30, "#e23b4e")


def wall_track(k):
    def f(s):
        rail_posts(s, -62, 1240, k)
        if k == 0:
            tent_top(s, 190, 100, 26, "#ff8fb8"); swing_ride(s, 560); tent_top(s, 900, 76, 20, "#ffc23d")
        elif k == 1:
            s.cap((250, 40, 0), (250, 40, 130), 5, 5, material(gp.NAVY)); s.cap((640, 40, 0), (640, 40, 130), 5, 5, material(gp.NAVY))
            s.box(214, 30, 104, 470, 14, 62, gp.NAVY); s.sign(238, 18, 118, "SORRIA SEMPRE", 5.4, gp.BULB[1])
            for i in range(17):
                s.ell((222 + i * 28, 18, 162), 3.4, material(gp.BULB[i % 3]))
            tent_top(s, 900, 110, 24, "#7a5cc4")
        else:
            for i in range(5):
                x = 120 + i * 200; s.cap((x, 40, 0), (x, 40, 40 + i % 3 * 16), 6, 5, material(gp.WOOD))
                for dx, dz, r in ((0, 66, 40), (-26, 50, 28), (28, 52, 30)):
                    s.ell((x + dx, 40, dz + i % 3 * 16), r, M_("#2f7a5c" if i % 2 else "#3a8f66"))
            tent_top(s, 620, 86, 60, "#35b8a8", 80)
    return f


def wall_mint(s):
    # a fábrica de calda chega aos poucos: canos no ar, colunas, depois teto e parede
    rail_posts(s, -62, 420)
    pipe(s, [(120, -10, 240), (120, -10, 176), (520, -10, 176), (520, -10, 240)], 8, "verde")
    pipe(s, [(330, -14, 150), (700, -14, 150), (700, -14, 120), (1140, -14, 120)], 10, "cobre")
    beams(s, 380, 1140, lambda x: x > 700 or int(x // 46) % 3 == 0)
    column(s, 470, "tinta", 130); column(s, 760, "aco"); column(s, 1030, "tinta"); panels(s, 560, 1120)
    keep = s.m.copy(); s.m = s.m @ T(820, -34, 60) @ R("Y", -4); s.box(-8, 4, -8, 190, 8, 34, F("tinta")); s.sign(0, 0, -3, "CALDA DE MENTA", 2.1, ("creme", False)); s.m = keep


def wall_roofs(k):
    def f(s):
        if k == 0:
            for x, r, z, c in ((120, 120, 40, "#e23b4e"), (400, 90, 70, "#35b8a8"), (690, 130, 34, "#ff8fb8"), (980, 90, 60, "#ffc23d")):
                s.obj(unit("cyl"), T(x, 60, 0) @ S(r * .92, r * .4, z), M_("#5a3a6e")); tent_top(s, x, r, z, c)
            hedge(s, -20, 1120); lamp(s, 270); lamp(s, 820); s.garland(270, 116, 820, 116, -14, 26, 22)
        else:
            hedge(s, -20, 330); lamp(s, 200)
            s.slab(360, 8, 0, 560, 50, 158, ("#5a3f9e", .6))          # fachada da casa dos espelhos
            for i in range(10):
                s.slab(360 + i * 60, 4, 0, 30, 6, 158, ("#7a5cc4", .6))
            for i, q in enumerate((430, 530, 780, 868)):
                s.ell((q, 2, 78), (30, 5, 50 - 8 * (i % 2)), material(gp.GOLD)); s.ell((q, -2, 78), (24, 5, 44 - 8 * (i % 2)), M_("#d6ecff"))
            s.slab(604, 2, 0, 96, 6, 112, ("#1c1230", .9))
            s.sign(400, -6, 168, "CASA DOS ESPELHOS", 4.3, gp.BULB[2], gp.NAVY, 8)
            beams(s, 860, 1140, lambda x: x > 940); column(s, 940, "aco"); panels(s, 990, 1120)
    return f


def carousel_back(s):
    pass


def menta(im, a, b):
    """Passa a peça para as cores da sala de menta entre a e b (em px)."""
    m = np.asarray(shift(Image.fromarray(im), .36, .9, 1.02)); o = blend(im, m, a, b); o[..., 3] = im[..., 3]; return o


def walls(only=None):
    metal = floor32(TILE * 4)
    co, tr = cobble(TILE * 2), track(TILE)
    m0 = metal[:, :TILE]
    todo = {
        "parede_p0": (wall_gate, lambda: co[:, :TILE], None),
        "parede_p1": (wall_fair, lambda: blend(co[:, TILE:], metal[:, TILE * 3:], 330, 640), None),
        "parede_t0": (wall_exit, lambda: blend(metal[:, TILE * 2:TILE * 3], tr, 250, 560), None),
        "parede_t1": (wall_track(0), lambda: tr, None), "parede_t2": (wall_track(1), lambda: tr, None), "parede_t3": (wall_track(2), lambda: tr, None),
        "parede_t4": (wall_mint, lambda: blend(tr, m0, 330, 620), lambda im: menta(im, 380, 760)),
        "parede_v0": (wall_roofs(0), lambda: co[:, :TILE], None),
        "parede_v1": (wall_roofs(1), lambda: blend(co[:, TILE:], m0, 480, 760), None),
    }
    for i, (name, (build, fl, post)) in enumerate(todo.items()):
        if only and name not in only:
            continue
        a = dm(layer32(TILE, H3, build, 44, 21 + i, rust=.72), (.9, .88, .97))
        f = np.asarray(fl()); a[F3:, :, :3] = f[..., :3]; a[F3:, :, 3] = 255
        save(post(a) if post else a, name)


# --- céu do parque à noite --------------------------------------------------

def night():
    w, h = 960, H3
    sk = np.asarray(pk.sky(w, 200)).copy()
    a = np.zeros((h, w, 3), np.uint8); a[:200] = sk; a[200:] = sk[-1]
    # escurece um pouco para as personagens ficarem na frente
    a = (a * np.array((.62, .58, .74))).astype(np.uint8)
    f = np.asarray(pk.far())[:, :w]; y0 = 178 - f.shape[0]
    m = f[..., 3] > 0; a[y0:178][m] = (f[..., :3] * np.array((.8, .74, .9)))[m]
    a[178:] = (18, 10, 44)
    save(np.dstack([a, np.full((h, w), 255, np.uint8)]), "noite")


# --- poço da calda -----------------------------------------------------------

SHAFT = 945                               # altura da parede do poço, em px


def shaft_wall(s):
    top = 940
    for i, x in enumerate(range(120, 980, 86)):                      # chapas do fundo, com a borda de cima arrancada
        for j, z in enumerate(range(0, 1000, 92)):
            if z > top - 80 - (i * 37 % 90):
                continue
            s.slab(x, 24, z, 84, 5, 90, F(("ferro", "aco", "ferro", "preto")[(i * 3 + j) % 4]))
            for q in (6, 78):
                s.ell((x + q, 21, z + 8), 2.2, F("latao")); s.ell((x + q, 21, z + 82), 2.2, F("latao"))
    for z in (190, 420, 650):                                        # passarelas e vigas
        s.box(110, 6, z, 880, 14, 13, F("aco"))
        for x in range(112, 980, 46):
            s.cap((x, 8, z - 26), (x + 23, 8, z), 2.6, 2.6, F("aco")); s.cap((x + 23, 8, z), (x + 46, 8, z - 26), 2.6, 2.6, F("aco"))
    for x, m in ((96, "tinta"), (966, "tinta")):
        s.slab(x, -4, 0, 44, 20, 900, F(m)); s.slab(x + 10, -7, 0, 24, 4, 900, F("ferro"))
        for z in range(10, 900, 24):
            s.ell((x + 5, -6, z), 2.4, F("latao")); s.ell((x + 39, -6, z + 6), 2.4, F("latao"))
    pipe(s, [(300, 6, -20), (300, 6, 300), (430, 6, 300), (430, 6, 560), (250, 6, 560), (250, 6, 940)], 13, "verde")
    pipe(s, [(800, 4, -20), (800, 4, 480), (640, 4, 480), (640, 4, 760), (840, 4, 760), (840, 4, 960)], 10, "cobre")
    for x, z, r in ((560, 110, 52), (660, 330, 40), (330, 440, 44), (560, 600, 56), (380, 720, 40)):     # visores com calda dentro
        s.obj(unit("cyl"), T(x, 16, z) @ R("X", 90) @ S(r, r, 12), F("latao")); s.ell((x, 6, z), (r * .82, 6, r * .82), F("calda"))
        for k in range(8):
            a = k * pi / 4; s.ell((x + cos(a) * r * .92, 2, z + sin(a) * r * .92), 3, F("aco"))
        s.ell((x - r * .3, -2, z + r * .35), (r * .22, 2, r * .12), G("creme"))
    for x, z in ((470, 250), (720, 600), (300, 660)):                   # mostradores
        s.ell((x, 4, z), (20, 5, 20), F("latao")); s.ell((x, 0, z), (15, 5, 15), G("creme")); s.cap((x, -6, z), (x + 8, -6, z + 9), 1.6, 1.6, G("pupila"))
    for z in range(0, 880, 22):                                      # escada de serviço
        s.cap((890, 2, z), (926, 2, z), 2, 2, F("latao"))
    s.cap((890, 2, 0), (890, 2, 890), 2.4, 2.4, F("latao")); s.cap((926, 2, 0), (926, 2, 890), 2.4, 2.4, F("latao"))
    beams(s, -20, 90); column(s, 20, "aco")
    for x, z in ((500, 470), (740, 220), (560, 850), (330, 180)):
        s.ell((x, -4, z), 5, G("ouro"))


def shaft():
    cz = (SHAFT - (H3 - F3)) * Q - SHAFT * Q / 2                     # o pé da parede fica na mesma linha das outras
    a = dm(layer32(TILE, SHAFT, shaft_wall, cz, 77, rust=.7), (.66, .64, .78))
    m = np.asarray(shift(Image.fromarray(a), .36, .9, 1.02)); o = m.copy(); o[..., 3] = a[..., 3]
    fl = np.asarray(shift(Image.fromarray(floor32(TILE * 2)[:, TILE:]), .36, .9, 1.02))
    o[SHAFT - (H3 - F3):, :, :3] = fl[..., :3]; o[SHAFT - (H3 - F3):, :, 3] = 255
    save(o, "poco")


# --- peças de subir -----------------------------------------------------------
# Projeção oblíqua: o fundo da peça sobe na tela, igual à profundidade do chão do jogo.
SHEAR = Matrix(((1, 0, 0, 0), (0, 1, 0, 0), (0, .95, 1, 0), (0, 0, 0, 1)))


def oblique(s):
    """Liga a projeção oblíqua: os objetos do Blender não guardam inclinação, então ela vai direto na malha."""
    def obj(me, m, mtl):
        me = me.copy(); me.transform(s.m @ m)
        o = bpy.data.objects.new("o", me); s.col.objects.link(o)
        if not me.materials:
            me.materials.append(None)
        o.material_slots[0].link = "OBJECT"; o.material_slots[0].material = mtl; o.matrix_world = s.base
        return o
    s.obj = obj; s.m = s.m @ SHEAR


# nome: (largura, profundidade, altura da frente, sobra em cima, cores) em unidades do jogo
PLATS = {
    "caixote": (40, 16, 26, 2, None), "balcao": (84, 18, 34, 4, None), "tablado": (120, 26, 20, 4, None), "engrenagem": (62, 22, 9, 4, None),
    "andaime": (110, 20, 36, 4, None), "tampa": (74, 30, 9, 4, None), "pudim": (60, 22, 26, 4, None), "piso": (262, 50, 12, 2, "menta"), "piso2": (72, 50, 12, 2, "menta"),
}
# Folga embaixo do pé da peça, em px da arte (o jogo usa o mesmo número dividido por 1,5): cabe o que fica pendurado.
BELOW = {"tampa": 54, "engrenagem": 36}
# Folga de cada lado, também em px da arte: o pudim é mais largo no pé do que em cima.
SIDE = {"pudim": 18}
# Trilhos das peças que se mexem: (eixo, quanto vai para cada lado). O jogo procura guia_<eixo><medida>.
RAILS = (("x", 7), ("x", 14), ("y", 5), ("y", 22))


def outline(x, y, w, d, r, n=7):
    """Contorno de retângulo de cantos redondos, no sentido anti-horário, visto de cima."""
    pts = []
    for cx, cy, a0 in ((x + w - r, y + r, -pi / 2), (x + w - r, y + d - r, 0), (x + r, y + d - r, pi / 2), (x + r, y + r, pi)):
        for t in np.linspace(a0, a0 + pi / 2, n):
            pts.append((cx + cos(t) * r, cy + sin(t) * r))
    return pts


def loft(s, rings, m, flute=0.0):
    """Sólido que passa por contornos empilhados: [(contorno, z), ...] de baixo para cima. Dá tampa, funil e pudim."""
    rows = []
    for k, (o, z) in enumerate(rings):
        cx, cy = np.mean([p[0] for p in o]), np.mean([p[1] for p in o])
        if flute and 0 < k < len(rings) - 1:
            o = [(cx + (px - cx) * (1 + flute * cos(i * 2 * pi / len(o) * 13)), cy + (py - cy) * (1 + flute * cos(i * 2 * pi / len(o) * 13))) for i, (px, py) in enumerate(o)]
        if k == 0:
            rows.append([(cx + (px - cx) * .01, cy + (py - cy) * .01, z) for px, py in o])
        rows.append([(px, py, z) for px, py in o])
        if k == len(rings) - 1:
            rows.append([(cx + (px - cx) * .01, cy + (py - cy) * .01, z) for px, py in o])
    return s.obj(grid_mesh("loft", rows), Matrix.Identity(4), F(m))


def cog(s, x, z, r, teeth, spokes, a, y, th):
    """Roda dentada de frente para a câmera (a mesma de px_backstage.gear, sem depender da cena de lá)."""
    tr = r * .10 + 3
    for i in range(48):
        a0, a1 = 2 * pi * i / 48, 2 * pi * (i + 1) / 48; ro, ri = r - tr, r * .74
        v = [(x + cos(q) * o, yy, z + sin(q) * o) for yy in (y - th / 2, y + th / 2) for o, q in ((ri, a0), (ro, a0), (ro, a1), (ri, a1))]
        s.obj(mesh_from("g", v, [(0, 1, 2, 3), (7, 6, 5, 4), (1, 5, 6, 2), (0, 3, 7, 4)], False), Matrix.Identity(4), F("latao"))
    for i in range(teeth):
        q = a + 2 * pi * i / teeth; w = pi * r / teeth * .52
        s.obj(unit("box"), T(x, y, z) @ R("Y", -np.degrees(q)) @ T(r - tr * .7, 0, 0) @ S(tr * 1.15, th / 2, w), F("latao"))
    for i in range(spokes):
        q = a + 2 * pi * i / spokes
        s.obj(unit("box"), T(x, y, z) @ R("Y", -np.degrees(q)) @ T(r * .44, 1, 0) @ S(r * .36, th * .35, r * .085), F("latao"))
    s.obj(unit("cyl"), T(x, y - th * .8, z) @ R("X", -90) @ S(r * .24, r * .24, th * 1.3), F("aco"))


def prism(s, x, y, z, w, d, h, r, m):
    """Chapa de cantos redondos, com um chanfro pequeno para a borda de cima pegar luz."""
    e = min(1.2, h * .2)
    return loft(s, [(outline(x + e, y + e, w - 2 * e, d - 2 * e, r), z), (outline(x, y, w, d, r), z + e), (outline(x, y, w, d, r), z + h - e), (outline(x + e, y + e, w - 2 * e, d - 2 * e, r), z + h)], m)


def plat_build(kind, w, d, h):
    W, D, HH = w * UN, d * UN, h * UN

    def hazard(s, y0=-2, x0=0.0, x1=None):
        x1 = W if x1 is None else x1
        n = int((x1 - x0) // 14)
        for i in range(n):
            s.slab(x0 + i * (x1 - x0) / n, y0, HH - 9, (x1 - x0) / n, 3, 8, F("amarelo" if i % 2 else "preto"))

    def f(s):
        oblique(s)
        if kind == "caixote":
            s.slab(0, 0, 0, W, D, HH, gp.WOOD)
            for z in (0, HH - 9):
                s.slab(-2, -3, z, W + 4, 4, 9, F("latao"))
            for x in (0, W - 9):
                s.slab(x, -3, 0, 9, 4, HH, F("latao"))
            s.cap((8, -3, 8), (W - 8, -3, HH - 8), 4, 4, F("latao"))
            for x in np.arange(12, W, 17):
                s.slab(x, 2, HH, 1.6, D - 4, 1, F("preto"))
            s.obj(unit("star"), T(W / 2, -6, HH / 2) @ S(11, 3, 11), material(gp.BULB[1]))
        elif kind == "balcao":
            s.slab(0, 0, 0, W, D, HH, gp.PINK); s.slab(-4, -4, HH - 7, W + 8, D + 6, 8, gp.WOOD)
            for i in range(8):
                s.obj(unit("star"), T(12 + i * (W - 24) / 7, -4, HH * .42) @ S(7, 2, 7), material(gp.GOLD))
            s.slab(0, -2, 0, W, 4, 8, gp.NAVY)
        elif kind == "tablado":
            s.slab(0, 0, 0, W, D, HH, F("tinta")); s.slab(-3, -3, HH - 6, W + 6, D + 4, 7, F("latao"))
            for i in range(14):
                s.ell((8 + i * (W - 16) / 13, -5, HH - 14), 3.4, material(gp.BULB[i % 3]))
            for x in np.arange(18, W, 26):
                s.slab(x, 0, HH + 1, 2, D, 1, F("ferro"))
        elif kind == "engrenagem":
            # Mesa de aço de cantos redondos, com piso de chapa e rebites; embaixo, o pinhão que anda no trilho.
            r = D * .36
            prism(s, 0, 0, 0, W, D, HH, r, "aco"); prism(s, -2, -2, HH - 6, W + 4, D + 4, 6, r + 2, "latao")
            prism(s, 5, 5, HH, W - 10, D - 10, 1.6, r - 4, "aco"); hazard(s, -3.5, r, W - r)
            for x in np.arange(18, W - 12, 15):
                for y in (D * .32, D * .68):
                    s.ell((x, y, HH + 1.6), 1.9, F("latao"))
            cog(s, W / 2, -30, 25, 10, 4, .31, D / 2, 10)
            s.slab(W / 2 - 16, D / 2 + 6, -30, 32, 4, 30, F("ferro"))
        elif kind == "andaime":
            s.slab(-2, -2, HH - 10, W + 4, D + 2, 10, F("aco")); hazard(s, -4)
            for x in (4, W / 2 - 4, W - 12):
                s.slab(x, 0, 0, 8, 6, HH - 10, F("tinta"))
            for a, b in ((8, W / 2), (W / 2, W - 8)):
                s.cap((a, 2, 4), (b, 2, HH - 12), 2.4, 2.4, F("latao")); s.cap((b, 2, 4), (a, 2, HH - 12), 2.4, 2.4, F("latao"))
        elif kind == "tampa":
            # Boca de um funil de calda: tampa redonda de aro dourado em cima, corpo que afina embaixo e um bico que pinga.
            r = D * .42
            tip = outline(W * .39, 6, W * .22, 16, 7)
            loft(s, [(tip, -52), (outline(W * .3, 4, W * .4, 24, 10), -44), (outline(6, 3, W - 12, D - 6, r - 3), -3), (outline(5, 2, W - 10, D - 4, r - 2), 0)], "aco")
            loft(s, [(outline(W * .2, 2, W * .6, D * .72, 11), -27), (outline(W * .17, 1, W * .66, D * .78, 12), -22)], "latao")
            s.ell((W / 2, 14, -64), (7, 7, 13), F("ferro"), kind="cyl"); s.ell((W / 2, 14, -67), (4.4, 4.4, 5), F("verde"))
            prism(s, 0, 0, 0, W, D, HH, r, "verde"); prism(s, -3, -3, HH - 7, W + 6, D + 6, 7, r + 3, "latao")
            prism(s, 6, 6, HH, W - 12, D - 12, 1.8, r - 5, "verde")
            for y in (D * .34, D * .58):
                s.slab(22, y, HH + 1.8, W - 44, 3.4, 1.2, F("aco"))
            for px, py in outline(2, 2, W - 4, D - 4, r - 1, 3)[::1]:
                s.ell((px, py, HH + .6), 1.7, F("ouro"))
        elif kind == "pudim":
            # Pudim de menta no prato: corpo canelado cor de creme, calda verde em cima escorrendo pela borda.
            r = D * .44
            prism(s, -20, -8, 0, W + 40, D + 14, 4, r + 7, "latao")
            loft(s, [(outline(-15, -5, W + 30, D + 9, r + 4, 16), 3), (outline(-15, -5, W + 30, D + 9, r + 4, 16), 8), (outline(-9, -3, W + 18, D + 5, r + 2, 16), HH * .5), (outline(0, 0, W, D, r, 16), HH - 5)], "creme", flute=.045)
            prism(s, 0, 0, HH - 6, W, D, 6, r, "verde")
            rim = outline(0, 0, W, D, r)
            for i, k in enumerate((1, 4, 8, 11, 15, 18, 22, 25, 27, 0)):
                px, py = rim[k % len(rim)]
                ln = (15, 26, 11, 20, 30, 13, 22, 16, 12, 19)[i]
                s.cap((px, py, HH - 3), (px, py, HH - 3 - ln), 3.6, 3.0, F("verde")); s.ell((px, py, HH - 3 - ln), 3.8, F("verde"))
        else:
            s.slab(0, 0, 0, W, D, HH, F("aco")); hazard(s)
            for i, x in enumerate(np.arange(0, W, 58)):
                s.slab(x + 1, 1, HH, 55, D * .48, 1.4, F("ferro" if i % 3 else "tinta")); s.slab(x + 12, D * .52, HH, 55, D * .47, 1.4, F("ferro" if i % 2 else "aco"))
                for y in (6, D - 8):
                    s.ell((x + 8, y, HH + 1), 2.2, F("latao"))
    return f


def platforms(only=()):
    """Cada peça sai com 6 px de folga dos lados; o jogo ancora pelo canto de baixo da frente."""
    for name, (w, d, h, over, tone) in PLATS.items():
        if only and name not in only:
            continue
        low = BELOW.get(name, 18)                                   # px embaixo, para o que fica pendurado
        side = SIDE.get(name, 6)
        pw, ph = int(w * 1.5) + 2 * side, int(round((d * .95 + h + over) * 1.5)) + 6 + low
        b = plat_build(name, w, d, h)

        def moved(s, b=b, side=side):
            s.m = s.m @ T(side * Q, 0, 0); b(s)
        cz = ph * Q / 2 - low * Q
        a = layer32(pw, ph, moved, cz, 5 + len(name), rust=.74 if name not in ("tampa", "pudim") else .9, jump=.3)
        a = dm(a, (.94, .92, 1.0))
        if tone == "menta":
            m = np.asarray(shift(Image.fromarray(a), .36, .9, 1.04)).copy(); m[..., 3] = a[..., 3]; a = m
        if name == "tampa":
            a = wall_shadow(a, 8)
        if name == "pudim":
            a = floor_shadow(a, ph - low + 3, 7)
        save(a, "plat_" + name)
    if not only:
        basket()
    if not only or "guias" in only:
        rails()


def wall_shadow(a, drop):
    """Sombra da peça na parede logo atrás: a mesma silhueta, mais embaixo, escura e meio transparente."""
    a = a.copy(); k = a[..., 3] > 0; sh = np.zeros_like(k); sh[drop:] = k[:-drop]; sh &= ~k
    a[sh] = (26, 10, 34, 112)
    return a


def floor_shadow(a, y, ry):
    """Sombra de contato no chão, em volta do pé da peça."""
    a = a.copy(); h, w = a.shape[:2]; yy, xx = np.mgrid[0:h, 0:w]
    sh = (((xx - w / 2) / (w / 2 - 1)) ** 2 + ((yy - y) / ry) ** 2 < 1) & (a[..., 3] == 0)
    a[sh] = (26, 10, 34, 104)
    return a


def rails():
    """Trilho de dentes em que anda o pinhão das mesas que se mexem, com uma flange de parafusos em cada ponta."""
    for axis, amp in RAILS:
        ln = (2 * amp + 44) * UN

        def b(s, axis=axis, ln=ln):
            oblique(s)
            if axis == "x":
                s.slab(0, 0, 0, ln, 6, 8, F("ferro"))
                for x in np.arange(3, ln - 6, 9.4):
                    s.slab(x, 0, 8, 5, 6, 4.4, F("latao"))
                for x in (0, ln - 14):
                    s.slab(x - 2, -2, -5, 18, 4, 18, F("aco")); s.ell((x + 7, -4, 4), 2.6, F("ouro"))
            else:
                s.slab(0, 0, 0, 8, 6, ln, F("ferro"))
                for z in np.arange(3, ln - 6, 9.4):
                    s.slab(-4.4, 0, z, 4.4, 6, 5, F("latao"))
                for z in (0, ln - 14):
                    s.slab(-7, -2, z - 2, 20, 4, 18, F("aco")); s.ell((4, -4, z + 7), 2.6, F("ouro"))
        if axis == "x":
            pw, ph = int(ln / UN * 1.5) + 12, 36

            def moved(s, b=b):
                s.m = s.m @ T(6 * Q, 0, 0); b(s)
            a = layer32(pw, ph, moved, ph * Q / 2 - 12 * Q, 11 + amp, rust=.8, jump=.3)
        else:
            pw, ph = 42, int(ln / UN * 1.5) + 12

            def moved(s, b=b):
                s.m = s.m @ T(18 * Q, 0, 0); b(s)
            a = layer32(pw, ph, moved, ph * Q / 2 - 6 * Q, 11 + amp, rust=.8, jump=.3)
        save(wall_shadow(dm(a, (.94, .92, 1.0)), 5), f"guia_{axis}{amp}")


def basket():
    """Cesto do balão: uma imagem com o balão e o fundo do cesto, e outra só com a mureta da frente."""
    W, D = 210 * UN, 44 * UN
    ph, foot = 420, 40

    def ropes(s, y):
        for x in (4, W - 4):
            s.cap((x, y, y * .95 + 34), (W / 2 + (x - W / 2) * .5, D / 2, 330), 1.8, 1.8, F("creme"))

    def near(s):
        """As duas cordas da frente ficam numa imagem à parte: quem está no cesto passa por trás delas."""
        s.m = s.m @ T(20 * Q, 0, 0); ropes(s, 0)

    def back(s):
        s.m = s.m @ T(20 * Q, 0, 0)
        keep = s.m.copy(); oblique(s)
        s.slab(0, 0, -14, W, D, 14, gp.WOOD)
        for x in np.arange(0, W, 24):
            s.slab(x, 0, 0, 2, D, 1, F("preto"))
        for k in range(3):
            s.slab(-2, D, k * 13, W + 4, 5, 11, F("latao" if k % 2 else "ouro"))
        s.cap((0, D, 40), (W, D, 40), 4, 4, F("tinta"))
        s.m = keep; del s.obj
        ropes(s, D)
        s.obj(unit("cyl"), T(W / 2, 60, 316) @ S(76, 40, 22), F("tinta"))
        n = 10
        for i in range(n):
            a0, a1 = pi + pi * i / n, pi + pi * (i + 1) / n
            c = gp.PINK if i % 2 else gp.WHITE
            rows = [(.36, 330), (.62, 372), (.86, 420), (1.0, 480), (1.02, 540)]
            for (r0, z0), (r1, z1) in zip(rows, rows[1:]):
                v = [(W / 2 + cos(a) * 210 * r, 90 + sin(a) * 60 * r, z) for a, r, z in ((a0, r0, z0), (a1, r0, z0), (a1, r1, z1), (a0, r1, z1))]
                s.obj(mesh_from("b", v, [(0, 1, 2, 3)], False), Matrix.Identity(4), material(c))
        for i in range(12):
            s.ell((W / 2 - 74 + i * 13.4, 18, 326), 3.4, material(gp.BULB[i % 3]))

    def front(s):
        s.m = s.m @ T(20 * Q, 0, 0)
        for k in range(3):
            s.slab(-3, -4, -18 + k * 13, W + 6, 6, 11, F("latao" if k % 2 else "ouro"))
        for x in np.arange(6, W, 28):
            s.slab(x, -7, -18, 7, 4, 37, F("latao"))
        s.cap((-4, -4, 24), (W + 4, -4, 24), 5, 5, F("tinta"))
        for i in range(9):
            s.ell((14 + i * (W - 28) / 8, -10, 24), 3.6, material(gp.BULB[i % 3]))
    pw = int(210 * 1.5) + 40
    cz = ph * Q / 2 - foot * Q
    save(dm(layer32(pw, ph, back, cz, 31, rust=9), (.95, .92, 1.0)), "cesto")
    save(dm(layer32(pw, ph, near, cz, 33, rust=9), (.95, .92, 1.0)), "cesto_cordas")
    save(dm(layer32(pw, ph, front, cz, 32, rust=9), (.95, .92, 1.0))[ph - 100:], "cesto_frente")


# --- objetos: moeda, estrela, alavanca, válvula, lanterna, cavalo de montar, carrossel que rola -------

def strip(n, cw, ch, build, name, cz=None, seed=3, k=(1, 1, 1), jump=.12, rough=.6):
    """Folha de n quadros lado a lado. build(s, i) desenha com x = 0 no meio do quadro."""
    def b(s):
        base = s.m.copy()
        for i in range(n):
            s.m = base @ T((i + .5) * cw * Q, 0, 0); build(s, i)
    im = dm(layer32(cw * n, ch, b, ch * Q / 2 if cz is None else cz, seed, rust=9, rough=rough, jump=jump), k)
    save(im, name)


def coin(s, i):
    a = i / 8 * 2 * pi; w = abs(cos(a)); keep = s.m.copy(); s.m = s.m @ T(0, 0, 13) @ R("Z", np.degrees(a))
    s.obj(unit("cyl"), R("X", 90) @ S(10, 10, 3.6), F("ouro"))
    s.obj(unit("star"), T(0, -4, 0) @ S(5.4, 1.4, 5.4), G("creme")); s.obj(unit("star"), T(0, 4, 0) @ S(5.4, 1.4, 5.4), G("creme")); s.m = keep


def star(s, i):
    a = sin(i / 6 * 2 * pi); s.obj(unit("star"), T(0, 0, 22) @ R("Y", a * 12) @ S(13 + a, 5, 13 + a), G("ouro")); s.ell((0, -5, 22), 4.5, G("creme"))
    for q in range(4):
        b = i / 6 * pi / 2 + q * pi / 2; s.ell((cos(b) * 18, 0, 22 + sin(b) * 18), 1.7 + (q + i) % 2 * .6, G("creme"))


def lever(s, i):
    s.box(0 - 16, 0, 0, 32, 22, 16, F("ferro")); s.box(-13, 0, 14, 26, 18, 8, F("latao"))
    a = (-38, -10, 20, 44)[i]; p = (sin(np.radians(a)) * 36, 0, 20 + cos(np.radians(a)) * 36)
    s.cap((0, -4, 20), p, 3, 2.6, F("aco")); s.ell(p, 7, F("tinta") if i < 3 else F("verde")); s.ell((0, -13, 8), 4, G("pupila") if i < 3 else G("ceu1"))


def valve(s, i):
    s.obj(unit("cyl"), T(0, 6, 0) @ S(9, 9, 22), F("cobre")); s.box(-12, 6, 0, 24, 20, 7, F("latao")); s.box(-12, 6, 20, 24, 18, 7, F("latao"))
    keep = s.m.copy(); s.m = s.m @ T(0, -8, 38) @ R("Y", i * 22.5)
    P = [(cos(a) * 17, 0, sin(a) * 17) for a in np.linspace(0, 2 * pi, 19)]; s.chain(P, [3] * 19, F("tinta"))
    for q in range(4):
        a = q * pi / 2; s.cap((0, 0, 0), (cos(a) * 16, 0, sin(a) * 16), 2.2, 2.2, F("tinta"))
    s.ell((0, -3, 0), 5, F("latao")); s.m = keep


def lantern(s, i):
    s.cap((0, 0, 0), (0, 0, 62), 2.6, 2.2, F("ferro")); s.box(-10, 0, 0, 20, 14, 5, F("ferro")); s.cap((0, 0, 62), (13, 0, 62), 2.2, 2.2, F("ferro"))
    x = 13; s.box(x - 8, 0, 34, 16, 14, 4, F("latao")); s.obj(unit("cone"), T(x, 0, 57) @ S(10, 9, 8), F("latao"))
    s.ell((x, 0, 46), (6.6, 6, 8), G("ouro") if i else F("preto"))
    if i:
        s.obj(unit("star"), T(x, -7, 46) @ S(4 + (i == 2), 1.4, 4 + (i == 2)), G("creme"))
    for q in (-7, 7):
        s.cap((x + q, -3, 36), (x + q, -3, 55), 1.1, 1.1, F("latao"))


def steed(m, mane):
    """Cavalinho do carrossel solto do poste, em galope."""
    def f(s, i):
        t = i / 6 * 2 * pi; up = 3 * sin(t); c = F(m); keep = s.m.copy(); s.m = s.m @ T(0, 0, 44 + up) @ R("Y", 5 * cos(t))
        for (x, ph, y) in ((-19, 0, 6), (17, pi * .85, 6), (-15, .7, -6), (20, pi * .85 + .7, -6)):
            a, b = 34 * sin(t + ph), 34 * sin(t + ph) - max(0, cos(t + ph)) * 46
            k = (x + sin(np.radians(a)) * 15, y, -9 - cos(np.radians(a)) * 15); e = (k[0] + sin(np.radians(b)) * 14, y, k[2] - cos(np.radians(b)) * 14)
            s.cap((x, y, -6), k, 5.4, 4.2, c); s.cap(k, e, 4, 3.2, c); s.ell((e[0], y, e[2] - 1), (5, 4, 3.6), F("ouro"))
        s.cap((-20, 0, 0), (17, 0, 2), 15, 14, c); s.ell((-1, 0, 13), (15, 14, 5), F("tinta")); s.ell((0, -14, 1), (7, 3, 7), F("amarelo")); s.obj(unit("star"), T(0, -17, 1) @ S(5, 1.5, 5), G("creme"))
        s.cap((19, 0, 7), (32, 0, 34), 10, 8, c); s.cap((33, 0, 38), (51, 0, 29), 9, 6.4, c)
        for y in (-4, 4):
            s.obj(unit("cone"), T(29, y, 44) @ S(3.4, 3, 10), c)
        for k in range(5):
            s.ell((26 - k * 4, 0, 44 - k * 9), (6.4, 6, 6.6), F(mane))
        s.ell((39, -8, 39), (4.4, 2.5, 4.8), G("olho")); s.ell((40.5, -10.4, 38.6), 2.2, F("preto")); s.ell((53, -4, 30), 1.4, F("preto"))
        s.cap((37, -8, 31), (24, -13, 14), 1.5, 1.5, F("ouro"))
        s.chain([(-32, 0, 4), (-43, 0, 10 + 2 * up), (-52, 0, 2 + 2 * up), (-54, 0, -10 + 3 * up)], [6, 6.4, 5, 2.4], F(mane)); s.m = keep
    return f


def runaway(s, i):
    """O carrossel tombado, rolando de lado atrás da Isis."""
    n, r = 14, 128; a0 = -i / 8 * 2 * pi / 7; keep = s.m.copy(); s.m = s.m @ T(0, 0, r + 8)
    for k in range(n):
        a, b = a0 + 2 * pi * k / n, a0 + 2 * pi * (k + 1) / n
        v = [(0, -34, 0), (cos(a) * r, 0, sin(a) * r), (cos(b) * r, 0, sin(b) * r)]
        s.obj(mesh_from("t", v, [(0, 1, 2)], False), Matrix.Identity(4), material(gp.PINK if k % 2 else gp.WHITE))
    P = [(cos(a) * r, 0, sin(a) * r) for a in np.linspace(0, 2 * pi, 57)]; s.chain(P, [8] * 57, F("ouro"))
    for k in range(7):
        a = a0 + 2 * pi * k / 7; s.ell((cos(a) * r, -9, sin(a) * r), 7, material(gp.BULB[0])); s.ell((cos(a + .45) * r * .98, -9, sin(a + .45) * r * .98), 5, material(gp.BULB[1]))
    s.ell((0, -34, 0), 26, F("tinta"))
    for q in (-1, 1):                                              # carranca, sempre em pé
        s.ell((q * 10 + 3, -58, 5), (6, 3, 8), G("olho")); s.ell((q * 10 + 5, -61, 4), 3, G("pupila"))
    s.cap((-14, -60, 17), (-2, -62, 12), 2.4, 2.4, F("preto")); s.cap((8, -62, 12), (20, -60, 17), 2.4, 2.4, F("preto")); s.slab(-10, -60, -13, 26, 3, 5, G("olho")); s.m = keep


def hole():
    """Falha no trilho: tábuas quebradas e escuro embaixo."""
    w, h = 96, H3 - F3 - 10; a = np.zeros((h, w, 4), np.uint8); yy, xx = np.mgrid[0:h, 0:w]; r = np.random.default_rng(5)
    j = np.repeat(r.integers(0, 9, h // 6 + 1), 6)[:h]; sx = xx + yy * .4 - 20; j = j[:, None]; m = (sx > j - 4) & (sx < 62 + j[::-1])
    a[m] = (10, 6, 26, 255); B = bay(h, w); g = m & (yy < 14 + B * 10); a[g] = (26, 14, 50, 255)
    e = m & ~np.roll(m, 1, 1) | m & ~np.roll(m, -1, 1); a[e] = (232, 160, 104, 255); a[np.roll(e, 1, 1) & m & ~e] = (110, 58, 66, 255)
    for x, y in ((40, 34), (58, 60), (34, 74)):
        a[y:y + 2, x:x + 3] = (90, 70, 150, 255)
    save(a, "falha")


# --- fábrica do Sorvetão, na cena final --------------------------------------

WIN = (376, 148, 42)                      # janela redonda: centro e raio, em px


def factory(s):
    """O prédio de noite: casquinha no telhado, canudos como chaminés e todos os canos correndo para a janela acesa."""
    px = lambda x, y: (x / .75, (270 - y) / .75)
    s.slab(px(262, 0)[0], 30, 30, 340, 40, 246, material(gp.PURPLE) if hasattr(gp, "PURPLE") else F("tinta"))
    for i in range(8):                                             # listras da fachada
        s.slab(354 + i * 42, 26, 30, 20, 6, 236, material(gp.PINK if i % 2 else gp.NAVY))
    s.slab(340, 20, 268, 360, 14, 16, F("ouro"))
    for q in range(346, 700, 22):
        s.ell((q, 12, 268), 6, material(("#fff0f6", .5)))
        s.cap((q, 12, 268), (q, 12, 256 - (q * 7 % 17)), 5, 4, material(("#ff9ec4", .5)))
    x, z = px(440, 0)[0], 290
    for r, h, c in ((40, -2, "#ff9ec4"), (28, 26, "#fff0d8")):
        s.ell((x, 30, z + h), (r, r, r * .72), material((c, .6)))
    s.ell((x, 24, z + 48), 7, material(("#e23b4e", .3)))
    for q, h in ((356, 40), (384, 62)):                            # chaminés listradas
        for k in range(h // 9):
            s.cap((q, 34, 280 + k * 9), (q, 34, 288 + k * 9), 8, 8, material(gp.WHITE if k % 2 else gp.RED))
    X, Z = px(WIN[0], WIN[1])
    pipe(s, [(300, 6, 22), (300, 6, 70), (430, 6, 70), (430, 6, Z - 20), (X - 66, 6, Z - 20)], 7, "calda")
    pipe(s, [(-20, 4, 34), (330, 4, 34), (330, 4, 110), (X - 50, 4, 110), (X - 50, 4, Z - 46)], 6, "calda")
    pipe(s, [(660, 6, 30), (660, 6, Z), (X + 66, 6, Z)], 7, "calda")
    R_ = WIN[2] / .75
    P = [(X + cos(a) * (R_ + 5), 0, Z + sin(a) * (R_ + 5)) for a in np.linspace(0, 2 * pi, 49)]
    s.chain(P, [7] * 49, F("ouro")); s.ell((X, 8, Z), (R_ + 3, 3, R_ + 3), material(("#1c1230", .9)))
    for k in range(12):
        a = k * pi / 6; s.ell((X + cos(a) * (R_ + 5), -8, Z + sin(a) * (R_ + 5)), 3.4, material(gp.BULB[k % 3]))
    s.sign(376, -8, 226, "FÁBRICA DO SORVETÃO", 2.05, gp.BULB[1], gp.NAVY, 8)
    hedge(s, -20, 300)


def window(frames=12):
    """Janela acesa com a mamãe acenando dentro de uma bolha de sorvete, calma. Uma fileira de quadros."""
    import sheets32 as sh, gen_dolls as gd
    r = WIN[2]; n = 2 * r + 2; yy, xx = np.mgrid[0:n, 0:n]; dd = np.hypot(xx - r - .5, yy - r - .5); B = bay(n, n)
    poses = gd.mamae_anims()["aceno"][2]
    m, _ = sh.strip("mamae", poses, 110, 150, 50, 140, False)
    out = np.zeros((n, n * frames, 4), np.uint8)
    warm = np.array([hexrgb(c) for c in ("#7a3a6a", "#a8527a", "#d87a86", "#f2aa8a", "#ffd49a")])
    for i in range(frames):
        t = np.clip(np.round(4.3 - dd / r * 3.4 + (B - .5) * .9), 0, 4).astype(int)
        a = np.dstack([warm[t], np.full((n, n), 255)]).astype(np.uint8)
        man = m[:, i * 110:(i + 1) * 110]
        bob = int(round(1.5 * sin(i / frames * 2 * pi)))
        y0, x0 = 44 + bob, 50 - r                                   # corta a folha para o rosto ficar no meio da janela
        c = man[y0:y0 + n, x0:x0 + n]; k = c[..., 3] > 0; a[:c.shape[0], :c.shape[1]][k] = c[k]
        ring = (dd > r - 5) & (dd < r - 3.4)                        # bolha: aro claro e dois brilhos
        a[ring & ((xx + yy) % 2 == 0)] = (255, 226, 240, 255)
        for bx, by, br in ((r - 27, r - 27, 5), (r - 34, r - 16, 2.5)):
            a[np.hypot(xx - bx, yy - by) < br] = (255, 246, 250, 255)
        a[dd > r] = 0
        out[:, i * n:(i + 1) * n] = a
    save(out, "fabrica_janela")


def final():
    ni = np.asarray(Image.open(f"{OUT}/noite.png").convert("RGBA"))[:, 200:680].copy(); ni[52:] = ni[:-52].copy()
    ni[:52] = ni[52, 0]; r = np.random.default_rng(8)            # céu liso acima da linha antiga, com algumas estrelas
    for y, x in zip(r.integers(2, 50, 16), r.integers(2, 478, 16)): ni[y, x, :3] = (150, 130, 200)
    a = dm(layer32(480, H3, factory, 180, 31, rust=.8), (.86, .82, .95)); k = a[..., 3] > 0; ni[k] = a[k]
    co = cobble(480); ni[270 - 40:, :, :3] = co[:40, :, :3]
    save(ni, "fabrica"); window()


def things():
    strip(8, 24, 24, coin, "moeda"); strip(6, 40, 36, star, "estrela"); strip(4, 48, 54, lever, "alavanca"); strip(4, 48, 54, valve, "valvula")
    strip(3, 40, 60, lantern, "lanterna")
    strip(6, 108, 84, steed("creme", "calda"), "corcel", seed=4); strip(6, 108, 84, steed("ceu1", "ouro"), "corcel2", seed=4)
    strip(8, 230, 216, runaway, "rolando", seed=6, jump=.3); hole()


if __name__ == "__main__":
    todo = [a for a in sys.argv[1:]] or ["noite", "paredes", "poco", "plataformas", "objetos", "final"]
    if "noite" in todo: night()
    if "paredes" in todo: walls()
    w_ = [a for a in todo if a.startswith("parede_")]
    if w_: walls(w_)
    if "poco" in todo: shaft()
    if "plataformas" in todo: platforms()
    p_ = [a[5:] for a in todo if a.startswith("plat_")]
    if p_: platforms(p_)
    if "objetos" in todo: things()
    if "final" in todo: final()
