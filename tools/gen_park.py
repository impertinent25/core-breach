"""Cenário original da fase 1: Parque Lua Doce, à noite. Modelado e renderizado em 3D.
Uso: python3 gen_park.py [ceu fundo pista0 pista1 pista2 pista3 frente objetos]"""
import os, sys
from math import sin, cos, pi, radians
import numpy as np
from toon3d import *
from pixel import text_mask

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "stage")
W, H, FLOOR = 6400, 360, 224             # px; o chão começa em FLOOR
TILE = 1600
WHITE, GOLD, RED = ("#fff6ea", .5), ("#ffc23d", .3, .15), ("#e23b4e", .4)
PINK, TEAL, NAVY, WOOD = ("#ff8fb8", .5), ("#35b8a8", .5), ("#2c2f6e", .6), ("#a8683c", .7)
BULB = [("#ffe9a0", .3, 3.2), ("#ff8fb8", .3, 2.4), ("#8fe8ff", .3, 2.4)]


def M(t): return mat(*t)


class Set(Doll):
    """Coordenadas em px: x para a direita, y para o fundo, z para cima a partir do pé da parede."""
    def __init__(self):
        super().__init__(S(U, U, U))

    def box(self, x, y, z, w, dp, h, m):
        return self.obj(unit("box"), T(x + w / 2, y, z + h / 2) @ S(w / 2, dp / 2, h / 2), M(m))

    def slab(self, x, y, z, w, dp, h, m):
        v = [(a, b, c) for c in (0, 1) for a, b in ((0, 0), (1, 0), (1, 1), (0, 1))]
        f = [(0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)]
        return self.obj(mesh_from("s", v, f, False), T(x, y, z) @ S(w, dp, h), M(m))

    def bulbs(self, pts, r=2.6, k=0):
        for i, p in enumerate(pts):
            self.ell(p, r, M(BULB[(i + k) % 3]))

    def garland(self, x0, z0, x1, z1, y=-30, sag=16, n=11):
        P = [(x0 + (x1 - x0) * t, y, z0 + (z1 - z0) * t - sag * 4 * t * (1 - t)) for t in np.linspace(0, 1, n)]
        self.chain(P, [.7] * n, M(NAVY))
        self.bulbs([(p[0], p[1], p[2] - 3) for p in P[1:-1]], 2.7)

    def sign(self, x, y, z, s, px, m, back=None, pad=5):
        """Letreiro com a fonte do jogo, cada pixel vira um bloquinho."""
        tm = text_mask(s)
        h, w = tm.shape
        if back:
            self.box(x - pad, y + 5, z - pad - 1, w * px + pad * 2, 8, h * px + pad * 2, back)
        for j in range(h):
            i = 0
            while i < w:
                if tm[j, i]:
                    k = i
                    while k < w and tm[j, k]:
                        k += 1
                    self.slab(x + i * px, y - 1, z + (h - 1 - j) * px, (k - i) * px, 3, px, m)
                    i = k
                else:
                    i += 1
        return w * px

    def awning(self, x, y, z, w, dp, a, b, n=8):
        """Toldo listrado com barra de ondinhas."""
        s = w / n
        for i in range(n):
            m = M(a if i % 2 else b)
            v = [(x + i * s, y, z), (x + (i + 1) * s, y, z), (x + (i + 1) * s, y - dp, z - dp * .5), (x + i * s, y - dp, z - dp * .5)]
            self.obj(mesh_from("a", v, [(3, 2, 1, 0)], False), Matrix.Identity(4), m)
            self.obj(unit("cyl"), T(x + (i + .5) * s, y - dp, z - dp * .5) @ R("X", 90) @ S(s / 2, s / 2, 2), m)

    def lamp(self, x, y=-14):
        self.cap((x, y, 0), (x, y, 92), 2.6, 2, M(NAVY)); self.ell((x, y, 2), (7, 7, 4), M(NAVY))
        self.ell((x, y, 100), 9, M(("#fff0b8", .3, 4))); self.obj(unit("cone"), T(x, y, 106) @ S(9, 9, 9), M(NAVY))
        l = bpy.data.lights.new("p", "POINT"); l.energy = 90; l.color = lin("#ffd9a0"); l.shadow_soft_size = .6
        o = bpy.data.objects.new("p", l); o.location = (x * U, (y - 22) * U, 96 * U); self.col.objects.link(o)

    def tree(self, x, y, s=1.0, c="#2f7a5c"):
        self.cap((x, y, 0), (x, y, 40 * s), 5 * s, 4 * s, M(WOOD))
        for dx, dz, r in ((0, 66, 27), (-18, 52, 19), (19, 54, 20), (3, 84, 18)):
            self.ell((x + dx * s, y, dz * s), r * s, mat(c, .9))

    def bench(self, x, y=-22):
        for z in (13, 24):
            self.box(x, y + (6 if z > 20 else 0), z, 46, 9 if z < 20 else 3, 4 if z < 20 else 9, WOOD)
        for q in (5, 37):
            self.slab(x + q, y - 3, 0, 4, 8, 14, NAVY)

    def bin(self, x, y=-20):
        self.obj(unit("cyl"), T(x, y, 0) @ S(10, 10, 26), M(TEAL)); self.obj(unit("cyl"), T(x, y, 25) @ S(11.5, 11.5, 5), M(GOLD))
        self.ell((x - 2, y - 2, 32), (5, 4, 3), M(WHITE))

    def person(self, *a): pass


def booth(s, x, w, name, a, b, fill):
    """Barraquinha com balcão, toldo, letreiro e prateleira."""
    s.slab(x, 6, 0, w, 40, 112, ("#5a3a6e", .8)); s.slab(x + 6, 4, 44, w - 12, 4, 50, ("#2a1d44", .8))
    s.box(x - 4, -10, 0, w + 8, 26, 42, a); s.box(x - 7, -12, 40, w + 14, 32, 6, WOOD)
    for i in range(int(w // 22)):
        s.obj(unit("star"), T(x + 14 + i * 22, -24, 21) @ S(7, 2, 7), M(GOLD))
    for q in (x - 2, x + w - 3):
        s.slab(q, -20, 44, 5, 5, 62, WHITE)
    fill(x + 8, w - 16)
    s.awning(x - 8, 6, 126, w + 16, 40, a, b, int(w // 16) // 2 * 2 + 1)
    tw = text_mask(name).shape[1] * 2
    s.sign(x + w / 2 - tw / 2, -8, 134, name, 2, BULB[0], NAVY)


def carousel(s, x):
    s.obj(unit("cyl"), T(x, 40, 0) @ S(122, 60, 14), M(PINK)); s.obj(unit("cyl"), T(x, 40, 12) @ S(116, 56, 5), M(GOLD))
    s.obj(unit("cyl"), T(x, 44, 14) @ S(34, 24, 100), M(("#ffd9ec", .5)))
    for i in range(5):
        s.box(x - 26 + i * 11.5, 18, 40, 8, 4, 50, GOLD if i % 2 else TEAL)
    for i in range(7):
        a = pi + i / 6 * pi
        px, py = x + cos(a) * 98, 40 + sin(a) * 44
        z = 34 + 9 * sin(i * 2.1)
        s.cap((px, py, 16), (px, py, 122), 1.7, 1.7, M(GOLD))
        c = (("#fff1f6", .5), ("#a9dcff", .5), ("#ffd98a", .5), ("#d9b8ff", .5))[i % 4]
        f = -1 if i % 2 else 1
        s.cap((px - 11 * f, py, z + 6), (px + 9 * f, py, z + 7), 8, 7.4, M(c)); s.cap((px + 11 * f, py, z + 10), (px + 18 * f, py, z + 24), 5.4, 4.6, M(c))
        s.cap((px + 18 * f, py, z + 25), (px + 26 * f, py, z + 20), 5, 3.8, M(c)); s.cap((px - 18 * f, py, z + 10), (px - 25 * f, py, z), 3.4, 1.6, M(PINK))
        for k in range(3):
            s.ell((px + (11 + k * 2.6) * f, py, z + 17 + k * 6), 3.6, M(PINK))
        s.ell((px - 1, py, z + 13), (6.4, 8, 3.4), M(RED)); s.ell((px + 21 * f, py - 4.4, z + 25), 1.2, mat("#1c1018"))
        for q, dx in ((-9, 7), (8, 8)):
            s.cap((px + q * f, py - 3, z + 2), (px + (q + dx * .6) * f, py - 3, z - 9), 2.8, 2.2, M(c))
    n = 18
    for i in range(n):
        a0, a1 = 2 * pi * i / n, 2 * pi * (i + 1) / n
        v = [(x + cos(a0) * 128, 40 + sin(a0) * 62, 124), (x + cos(a1) * 128, 40 + sin(a1) * 62, 124), (x, 40, 186)]
        s.obj(mesh_from("t", v, [(0, 1, 2)], False), Matrix.Identity(4), M(PINK if i % 2 else WHITE))
        w = [(v[0][0], v[0][1], 124), (v[1][0], v[1][1], 124), (v[1][0], v[1][1], 110), (v[0][0], v[0][1], 110)]
        s.obj(mesh_from("t", w, [(3, 2, 1, 0)], False), Matrix.Identity(4), M(WHITE if i % 2 else TEAL))
        s.ell((v[0][0], v[0][1], 110), 3.4, M(BULB[i % 3]))
    s.ell((x, 40, 190), 7, M(GOLD)); s.obj(unit("star"), T(x, 34, 204) @ S(12, 4, 12), M(BULB[0]))


def scoop_house(s, x):
    """Sorveteria com a máquina maluca: a origem da confusão."""
    s.slab(x, 10, 0, 330, 50, 150, ("#ffd0dc", .7)); s.slab(x - 8, 4, 146, 346, 58, 14, WHITE)
    for i in range(24):
        s.ell((x - 4 + i * 14.7, 2, 146), (8, 6, 9 + 7 * abs(sin(i * 1.7))), M(PINK))
    s.sign(x + 196, -4, 172, "SORVETERIA", 3, BULB[0], ("#8a2f5e", .6), 8)
    s.slab(x + 16, 6, 38, 84, 8, 78, ("#8fe8ff", .2, .5)); s.slab(x + 246, 6, 0, 62, 8, 104, ("#5c2a55", .6)); s.ell((x + 256, 2, 52), 3, M(GOLD))
    s.awning(x + 8, 6, 128, 100, 30, PINK, WHITE, 7)
    mx = x + 176
    s.box(mx - 48, -14, 0, 96, 48, 96, ("#dfe6f5", .25, 0, .5)); s.box(mx - 40, -40, 52, 80, 8, 34, NAVY)
    for k in (-1, 1):                                            # a máquina tem uma carinha doida
        s.ell((mx + k * 18, -46, 70), (9, 3, 10 if k > 0 else 8), M(WHITE)); s.ell((mx + k * 18 + 2, -49, 69), 3.6, M(RED))
    s.chain([(mx - 20 + i * 5, -46, 56 + (i % 2) * 5) for i in range(9)], [1.4] * 9, M(BULB[0]))
    s.obj(unit("cone"), T(mx, -14, 118) @ R("X", 180) @ S(34, 24, 30), M(WOOD))
    for z, r, c in ((122, 36, PINK), (146, 28, ("#fff0c8", .5)), (166, 20, TEAL)):
        s.ell((mx, -14, z), (r, r * .8, r * .55), M(c))
        for i in range(9):
            a = pi + i / 8 * pi; s.ell((mx + cos(a) * r * .9, -14 + sin(a) * r * .7, z - r * .28 - (i % 3) * 3), r * .22, M(c))
    s.ell((mx, -14, 184), 9, M(RED))
    for k in (-1, 1):
        s.chain([(mx + k * 46, -20, 70), (mx + k * 62, -30, 60), (mx + k * 66, -36, 28), (mx + k * 60, -40, 4)], [7, 6.4, 6, 5.6], mat("#ff6f9c", .3, .1))
        s.ell((mx + k * 58, -46, 1), (22, 14, 3), M(PINK))


def park(s, x0, x1):
    """Peças da parede ao longo da pista; só monta o que cruza o trecho."""
    P = []
    def put(x, w, f): P.append((x, x + w, f))
    def shelf(kind):
        def f(x, w):
            for i in range(int(w // 20)):
                q = x + 10 + i * 20
                if kind == "patos":
                    s.ell((q, -12, 53), (7, 5, 5), mat("#ffd23f", .4)); s.ell((q + 5, -13, 60), 4.4, mat("#ffd23f", .4)); s.obj(unit("cone"), T(q + 8, -14, 60) @ R("Y", 90) @ S(1.8, 1.8, 5), M(RED))
                elif kind == "latas":
                    for k in range(3 - i % 3):
                        s.obj(unit("cyl"), T(q, -6, 46 + k * 13) @ S(6, 6, 12), M((RED, TEAL, GOLD)[(i + k) % 3]))
                elif kind == "pelucia":
                    c = ("#ffb0cc", "#a9dcff", "#c9f0a8", "#ffd98a")[i % 4]
                    s.ell((q, -4, 54), (8, 6, 8), mat(c, .9)); s.ell((q, -7, 66), 7, mat(c, .9))
                    for e in (-5, 5):
                        s.ell((q + e, -6, 73), 3, mat(c, .9)); s.ell((q + e * .5, -13.4, 67), 1.1, mat("#1c1018"))
                else:
                    s.obj(unit("cyl"), T(q, -8, 46) @ S(5.6, 5.6, 14), M(WHITE)); s.slab(q - 2, -14.5, 46, 4, 2, 13, RED)
                    for k in range(4):
                        s.ell((q - 4 + k * 2.6, -8, 62 + k % 2 * 2), 3, mat("#fff1c0", .8))
        return f
    def gate():
        for q in (60, 330):
            s.box(q, 10, 0, 44, 44, 160, PINK); s.box(q - 5, 10, 156, 54, 52, 12, GOLD); s.obj(unit("cone"), T(q + 22, 10, 166) @ S(28, 26, 38), M(TEAL)); s.ell((q + 22, 10, 206), 5, M(BULB[0]))
            for k in range(6):
                s.ell((q + 22, -14, 18 + k * 25), 4, M(BULB[k % 3]))
        for t in np.linspace(0, pi, 21):
            s.ell((217 - cos(t) * 112, 4, 138 + sin(t) * 44), 4, M(BULB[int(t * 9) % 3]))
        s.box(96, 14, 126, 242, 16, 50, NAVY); s.sign(127, 2, 132, "PARQUE LUA DOCE", 2.1, BULB[0])
        s.obj(unit("torus"), T(217, 6, 200) @ R("X", 90) @ S(14, 14, 14), M(GOLD))
        for i in range(9):
            s.slab(110 + i * 25, 30, 0, 5, 5, 92, NAVY)
        s.slab(106, 30, 88, 220, 5, 5, NAVY)
    def mirror_house():
        x = 3190
        s.slab(x, 8, 0, 420, 50, 158, ("#5a3f9e", .6))
        for i in range(7):
            s.slab(x + i * 60, 4, 0, 30, 6, 158, ("#7a5cc4", .6))
        for i, q in enumerate((40, 128, 292, 372)):
            s.ell((x + q, 2, 74), (28, 5, 48 - 8 * (i % 2)), M(GOLD)); s.ell((x + q, -2, 74), (23, 5, 43 - 8 * (i % 2)), mat("#d6ecff", .04, .12, 0, 0, .9))
        s.slab(x + 184, 2, 0, 62, 6, 98, ("#1c1230", .9)); s.obj(unit("cyl"), T(x + 215, 5, 98) @ R("X", 90) @ S(31, 31, 5), mat("#1c1230", .9))
        for k in (-1, 1):
            s.ell((x + 215 + k * 16, -2, 118), (8, 4, 10), M(WHITE)); s.ell((x + 215 + k * 13, -6, 117), 3.4, mat("#1c1018"))
        for i in range(8):
            s.obj(unit("cone"), T(x + 188 + i * 7.7, -4, 99) @ R("X", 180) @ S(3.4, 3, 9), M(WHITE))
        s.sign(x + 66, -6, 170, "CASA DOS ESPELHOS", 3, BULB[2], NAVY, 8)
        s.bulbs([(x + 6 + i * 24, -4, 160) for i in range(18)], 3.4)
    def striker():
        x = 2080
        s.box(x - 26, 4, 0, 52, 22, 14, RED); s.slab(x - 12, 6, 12, 24, 10, 180, NAVY)
        for i in range(9):
            s.slab(x - 8, 2, 20 + i * 18, 16, 4, 12, (("#5cc9a7", .4, .5), ("#ffd23f", .4, .5), ("#ff5a6a", .4, .6))[i // 3])
        s.ell((x, 0, 204), 15, M(GOLD)); s.obj(unit("star"), T(x, -16, 204) @ S(8, 3, 8), M(RED))
        s.sign(x + 34, 0, 112, "FORÇA", 2, BULB[1], NAVY)
        s.box(x + 34, -10, 0, 40, 24, 20, GOLD); s.ell((x + 54, -10, 21), (15, 10, 4), M(RED))
    def hedge(a, b):
        for q in range(a, b, 26):
            s.ell((q, 22, 16 + (q * 7 % 9)), (19, 12, 22), mat("#2f7a5c" if q % 4 else "#3a8f66", .9))
        for q in range(a, b, 34):
            s.slab(q, 4, 0, 5, 4, 34, WHITE); s.obj(unit("cone"), T(q + 2.5, 6, 34) @ S(3.4, 3, 8), M(WHITE))
        s.slab(a, 5, 22, b - a, 3, 5, WHITE)
    put(0, 480, gate)
    put(-40, 90, lambda: hedge(-40, 50))
    for a, b in ((390, 520), (900, 1020), (1400, 1560), (1950, 2040), (2170, 2360), (2900, 3180), (3620, 3780), (4180, 4320), (4720, 5000), (5330, 5910), (6260, 6440)):
        put(a - 20, b - a + 40, lambda a=a, b=b: hedge(a, b))
    for x, w, n, a, b, k in ((530, 150, "PIPOCA", RED, WHITE, "pipoca"), (730, 150, "PESCARIA", TEAL, WHITE, "patos"), (1590, 160, "ACERTE A LATA", ("#7a5cc4", .5), WHITE, "latas"), (1780, 150, "PELÚCIAS", PINK, WHITE, "pelucia"),
                              (2380, 150, "DOCES", GOLD, WHITE, "pelucia"), (2700, 170, "PIPOCA DOCE", PINK, WHITE, "pipoca"), (3800, 160, "PESCARIA", TEAL, WHITE, "patos"), (4000, 160, "ARGOLAS", RED, WHITE, "latas"), (5010, 150, "PELÚCIAS", ("#7a5cc4", .5), WHITE, "pelucia"), (5180, 140, "PIPOCA", RED, WHITE, "pipoca")):
        put(x - 10, w + 20, lambda x=x, w=w, n=n, a=a, b=b, k=k: booth(s, x, w, n, a, b, shelf(k)))
    put(1070, 270, lambda: carousel(s, 1205)); put(4370, 270, lambda: carousel(s, 4520)); put(3180, 440, mirror_house); put(2040, 130, striker)
    put(5900, 370, lambda: scoop_house(s, 5925))
    for i, x in enumerate((502, 706, 1042, 1372, 1575, 1765, 2005, 2366, 2600, 2890, 3172, 3630, 3981, 4176, 4350, 4702, 4992, 5345, 5560, 5880, 6290)):
        put(x - 260, 560, lambda x=x: s.lamp(x))
    L = (502, 706, 1042, 1372, 1575, 1765, 2005, 2366, 2600, 2890, 3172, 3630, 3981, 4176, 4350, 4702, 4992, 5345, 5560, 5880, 6290, 6560)
    for a, b in zip(L, L[1:]):
        put(a - 10, b - a + 20, lambda a=a, b=b: s.garland(a, 104, b, 104, -14, 14, max(6, (b - a) // 24)))
    for x in (420, 940, 1480, 2230, 2960, 3080, 3660, 4230, 4800, 5420, 5760, 6330):
        put(x - 40, 80, lambda x=x: s.tree(x, 34, 1.0 + x % 3 * .1))
    for x in (440, 1450, 2250, 2990, 3690, 4860, 5620):
        put(x, 50, lambda x=x: s.bench(x))
    for x in (690, 1370, 2560, 3150, 4190, 4940, 5840):
        put(x - 12, 24, lambda x=x: s.bin(x))
    for a, b, f in P:
        if b > x0 - 60 and a < x1 + 60:
            f()


def ground(s, x0, x1):
    """Calçada de pedras em curva, com poças de sorvete. O plano é inclinado para a câmera ver o chão."""
    d = H - FLOOR
    rng = np.random.default_rng(5)
    cols = [("#6a5f96", .8), ("#74689f", .8), ("#625890", .8), ("#7d70aa", .8)]
    tilt = R("X", 0)
    def strip(yy0, yy1, x, w, m, lift=0.0):
        # yy em px de tela abaixo do pé da parede; o plano desce em z e vem para a frente
        k = 1.1
        v = [(x + yy0 * .3, -yy0 * k - 2 - lift, -yy0 + lift * .4), (x + w + yy0 * .3, -yy0 * k - 2 - lift, -yy0 + lift * .4), (x + w + yy1 * .3, -yy1 * k - 2 - lift, -yy1 + lift * .4), (x + yy1 * .3, -yy1 * k - 2 - lift, -yy1 + lift * .4)]
        s.obj(mesh_from("g", v, [(3, 2, 1, 0)], False), Matrix.Identity(4), M(m))
    strip(-6, d + 6, x0 - 120, x1 - x0 + 200, ("#4a4176", .9))
    strip(0, 7, x0 - 60, x1 - x0 + 120, ("#a99ad0", .7), .6)
    y, r = 9, 0
    while y < d + 4:
        h = 9 + r * 2.6
        w = 30 + r * 5
        off = (r % 2) * w / 2
        i = int((x0 - 90) // w)
        while i * w + off < x1 + 40:
            strip(y + .8, y + h - .8, i * w + off + .9, w - 1.8, cols[(i * 7 + r * 5 + (i * i) % 3) % 4], .5)
            i += 1
        y += h; r += 1
    for _ in range(110):                                       # confetes e pipocas caídas
        x, yy = rng.uniform(0, W), rng.uniform(12, d - 4)
        if x0 - 10 < x < x1 + 10:
            s.ell((x, -yy * 1.1 - 4, -yy + 2), (3, 3, 1.8), M((WHITE, GOLD, PINK, TEAL)[int(rng.integers(4))]))
        else:
            rng.integers(4)
    for x, yy, r, c in ((1330, 60, 34, PINK), (2600, 90, 40, TEAL), (3480, 50, 30, PINK), (4700, 100, 44, ("#fff0c8", .5)), (5300, 70, 50, PINK), (5760, 40, 60, PINK), (5940, 100, 40, TEAL), (6120, 60, 34, ("#fff0c8", .5))):
        if x0 - 80 < x < x1 + 80:
            for dx, dy, q in ((0, 0, 1), (.8, .2, .55), (-.75, -.15, .6), (.2, -.4, .5)):
                s.obj(unit("sphere"), T(x + dx * r, -(yy + dy * r) * 1.1 - 3, -(yy + dy * r)) @ R("X", 42) @ S(r * q, r * q * .5, 2.2), mat(c[0], .2, .08, .6))


def night(w, h, samples):
    studio(w, h, samples, sun=1.55, fill=.5, rim=False, energy_tint="#c9c4ff")
    n = next(n for n in bpy.context.scene.world.node_tree.nodes if n.type == "BACKGROUND")
    n.inputs[0].default_value = (*lin("#8f86e0"), 1)


def tile(i, samples=26):
    reset(); night(TILE, H, samples)
    x0 = i * TILE
    s = Set(); park(s, x0, x0 + TILE); ground(s, x0, x0 + TILE)
    camera((x0 + TILE / 2) * U, (FLOOR - H / 2) * U, TILE * U)
    render(f"/tmp/pista{i}.png").save(f"{OUT}/pista{i}.png")


def sky():
    w, h = 1280, 260
    yy, xx = np.mgrid[0:h, 0:w]
    stops = np.array([[24, 18, 66], [52, 32, 104], [118, 58, 142], [226, 118, 160]], float)
    t = np.clip(yy / h, 0, 1) ** 1.15 * 3
    k = np.minimum(t.astype(int), 2); f = (t - k)[..., None]
    a = stops[k] * (1 - f) + stops[k + 1] * f
    rng = np.random.default_rng(2)
    for _ in range(260):
        x, y = int(rng.integers(w - 2)), int(rng.integers(int(h * .7)))
        b = rng.uniform(.4, 1); a[y, x] = a[y, x] * (1 - b) + 255 * b
        if rng.random() < .16:
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                a[max(y + dy, 0), x + dx] = a[max(y + dy, 0), x + dx] * .5 + 120
    d = np.hypot(xx - 980, yy - 62)
    a += (np.clip(1 - d / 130, 0, 1) ** 2 * 90)[..., None] * np.array([1, .85, .7])
    a[d < 36] = (255, 236, 190); a[np.hypot(xx - 966, yy - 54) < 30] = a[np.hypot(xx - 966, yy - 54) < 30] * .25 + np.array([255, 246, 220]) * .75
    for cx, cy, r in ((200, 150, 26), (236, 142, 34), (276, 152, 24), (640, 120, 20), (668, 114, 28), (700, 122, 20), (1130, 168, 30), (1170, 160, 36), (1210, 170, 24)):
        m = (np.hypot(xx - cx, (yy - cy) * 1.5) < r) & (yy < cy + r * .32)
        a[m] = a[m] * .72 + np.array([170, 110, 180]) * .28
    Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).save(f"{OUT}/ceu.png")


def far():
    """Roda-gigante, montanha-russa e tendas ao fundo, com paralaxe lenta."""
    w, h = 2400, 240
    reset(); studio(w, h, 20, sun=.9, fill=.55, rim=False, energy_tint="#b8a8ff")
    s = Set()
    A, B = ("#4b3a8c", .8), ("#5c479e", .8)
    def wheel(x, z, r):
        for y in (0, 14):
            for q in (r, r * .82):
                s.chain([(x + cos(a) * q, y, z + sin(a) * q) for a in np.linspace(0, 2 * pi, 49)], [2.6] * 49, M(B))
            for i in range(8):
                a = i * pi / 4; s.cap((x, y, z), (x + cos(a) * r, y, z + sin(a) * r), 1.6, 1.6, M(B))
        for k in (-1, 1):
            s.cap((x, -4, z), (x + k * r * .55, -4, -4), 4, 5, M(A))
        for i in range(16):
            a = i * pi / 8; s.ell((x + cos(a) * r, -8, z + sin(a) * r), 3, M(BULB[i % 3]))
            if i % 2 == 0:
                q = (x + cos(a) * r, 6, z + sin(a) * r - 10); s.ell(q, (10, 8, 9), mat(("#e8789c", "#6cc4d8", "#e8b060", "#a880d8")[i // 2 % 4], .6, .12))
        s.ell((x, -10, z), 8, M(BULB[0]))
    wheel(330, 112, 88); wheel(1700, 98, 72)
    def coaster(x0, n):
        P = [(x0 + i * 16, 20, 60 + 46 * sin(i * .42) + 24 * sin(i * .19 + 1)) for i in range(n)]
        for dy in (0, 10):
            s.chain([(p[0], p[1] + dy, p[2]) for p in P], [2.2] * n, mat("#d8688f", .5, .08))
        for i, p in enumerate(P):
            if i % 2 == 0:
                s.cap((p[0], 24, -4), p, 1.6, 1.6, M(A))
            if i % 3 == 0:
                s.ell((p[0], 14, p[2] + 4), 1.8, M(BULB[i % 3]))
        for i in range(4):
            p = P[n // 2 + i]; s.ell((p[0], 18, p[2] + 9), (8, 7, 6), M(GOLD))
    coaster(560, 46); coaster(1950, 24)
    def tent(x, r, c):
        s.obj(unit("cyl"), T(x, 20, -4) @ S(r, r * .5, 44), M(B))
        for i in range(14):
            a0, a1 = 2 * pi * i / 14, 2 * pi * (i + 1) / 14
            v = [(x + cos(a0) * r * 1.1, 20 + sin(a0) * r * .55, 40), (x + cos(a1) * r * 1.1, 20 + sin(a1) * r * .55, 40), (x, 20, 40 + r * .8)]
            s.obj(mesh_from("t", v, [(0, 1, 2)], False), Matrix.Identity(4), mat(c if i % 2 else "#a08cd0", .7))
        s.ell((x, 20, 42 + r * .8), 3.4, M(BULB[0]))
    for x, r, c in ((90, 62, "#a84a86"), (490, 50, "#3f7fa0"), (1360, 72, "#a84a86"), (1500, 46, "#3f7fa0"), (1900, 56, "#a84a86"), (2340, 48, "#3f7fa0")):
        tent(x, r, c)
    for x in range(-10, w + 20, 34):
        s.ell((x, 4, -2 + x * 13 % 11), (28, 12, 18), mat("#2c2a66", .9))
    camera(w / 2 * U, (h / 2 - 10) * U, w * U)
    render("/tmp/fundo.png").save(f"{OUT}/fundo.png")


def front():
    """Objetos escuros bem perto da câmera."""
    w, h = 3000, 110
    reset(); studio(w, h, 10, sun=.5, fill=.12, rim=False, energy_tint="#b8a8ff")
    s = Set()
    for i, x in enumerate(range(160, w, 520)):
        if i % 3 == 0:
            for k in range(6):
                s.ell((x + k * 22, 0, 4 + (k * 5 % 3) * 7), (21, 12, 24), mat("#2a4a5c", .9))
            for k in range(3):
                s.ell((x + 16 + k * 38, -12, 24 + k % 2 * 8), 6, M(PINK))
        elif i % 3 == 1:
            for q in (0, 120):
                s.cap((x + q, 0, 0), (x + q, 0, 58), 5, 5, mat("#7a5a2c", .4)); s.ell((x + q, 0, 66), 9, mat("#a8803a", .3))
            s.chain([(x + 120 * t, 0, 52 - 26 * 4 * t * (1 - t)) for t in np.linspace(0, 1, 12)], [4] * 12, mat("#8a2f4e", .7))
        else:
            for k, c in enumerate(("#8a3a5c", "#3a6a8a", "#8a7a3a")):
                s.ell((x + k * 26, 0, 76 + k % 2 * 14), (13, 10, 16), mat(c, .3)); s.cap((x + k * 26, 0, 58 + k % 2 * 14), (x + 26, 0, 0), .8, .8, mat("#555070"))
    camera(w / 2 * U, h / 2 * U, w * U)
    render("/tmp/frente.png").save(f"{OUT}/frente.png")


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    jobs = sys.argv[1:] or ["ceu", "fundo", "frente"] + [f"pista{i}" for i in range(W // TILE)]
    for j in jobs:
        if j == "ceu": sky()
        elif j == "fundo": far()
        elif j == "frente": front()
        else: tile(int(j[-1]), 8 if os.environ.get("RAPIDO") else 26)
        print(j, flush=True)
