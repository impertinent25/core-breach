"""As 30 roupas da Isis, modeladas em 3D no Blender. Cada roupa é um dicionário lido por gen_dolls.isis():
cores do corpo, tipo de cabelo e funções que montam saia, peito, costas, cabeça, pernas e braços.
Os referenciais: +X é a frente, -Y é o lado da câmera, +Z é para cima.
  skirt: origem no quadril     chest/back: origem no peito (raio do tronco perto de 7)
  head: centro da cabeça (raio 17,5; o topo do cabelo fica em z = 21)
  leg: origem no tornozelo, +Z sobe pela canela     arm: origem na mão, +Z sobe pelo antebraço"""
from math import sin, cos, pi, radians
import gen_dolls as gd
from gen_dolls import M, on
from toon3d import *

BLACK, NIGHT, BONE, WHITE2 = ("#2a2038", .5), ("#3a2c52", .5), ("#f4ecd8", .5), ("#f6f2ff", .5)
GOLD2, SILVER = ("#ffc23d", .3), ("#b4c0dc", .3)
RED2, PURP, MINT = ("#d8283c", .5), ("#7a3cc0", .5), ("#7ae0b0", .5)
I = Matrix.Identity(4)


# ------------------------------------------------------------------ peças de montar
def ball(d, c, r, m, rot=None): return d.ell(c, r, M(m), rot)
def torus(d, c, r, m, rot=I): return d.obj(unit("torus"), T(*c) @ rot @ S(*r), M(m))
def star(d, c, r, m, rot=I): return d.obj(unit("star"), T(*c) @ rot @ S(r, r * .7, r), M(m))
def cone(d, c, r, h, m, rot=I): return d.obj(unit("cone"), T(*c) @ rot @ S(r, r, h), M(m))
def box(d, c, r, m, rot=I): return d.obj(unit("box"), T(*c) @ rot @ S(*r), M(m))
def tube(d, p, q, r, m): return gd.tube(d, p, q, r, M(m))


def plate(d, pts, m, at=I, th=.8):
    """Placa recortada: pts no plano (y, z), com espessura em x."""
    n = len(pts)
    cy, cz = sum(p[0] for p in pts) / n, sum(p[1] for p in pts) / n
    v = [(-th, y, z) for y, z in pts] + [(th, y, z) for y, z in pts] + [(-th * 1.6, cy, cz), (th * 1.6, cy, cz)]
    f = [(2 * n, (i + 1) % n, i) for i in range(n)] + [(2 * n + 1, n + i, n + (i + 1) % n) for i in range(n)] + [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)]
    return d.obj(mesh_from("placa", v, f, False), at, M(m))


def heart(d, c, s, m, rot=I):
    pts = [(16 * sin(t) ** 3 * s / 16, (13 * cos(t) - 5 * cos(2 * t) - 2 * cos(3 * t) - cos(4 * t)) * s / 16) for t in [i / 20 * 2 * pi for i in range(20)]]
    return plate(d, pts, m, T(*c) @ rot, 1.2)


def skirt(d, g, layers, waist=None, amp=.13, waves=9):
    """layers = [(raio, altura da barra, cor)], de baixo para cima."""
    for i, (r, z, c) in enumerate(layers):
        d.frill(6.6 - i * .3, z, 6.6, r, M((c, .8)), waves + i * 2, amp, g["phase"] + i * 1.7, g["sway"])
    if waist:
        d.ell((0, 0, 6), (7.4, 7.6, 2.6), M(waist))


def petals(d, g, n, r, z, cols, w=5.2, top=6, tip=.15):
    """Saia de pétalas, folhas ou tiras: cada uma é uma gota que desce da cintura."""
    for i in range(n):
        a = i / n * 2 * pi + .2
        sw = g["sway"] * .8
        p = [(cos(a) * (5.4 + (r - 5.4) * sin(t * pi / 2)) + sw * t * t, sin(a) * (5.6 + (r - 5.6) * sin(t * pi / 2)), top + (z - top) * t * (.55 + .45 * t)) for t in (0, .35, .7, 1)]
        d.chain(p, [w * .55, w, w * .95, w * tip], M(cols[i % len(cols)]))


def cape(d, g, m, width=13, ln=36, top=3, inner=None, flare=1.5, wave=2.2, ragged=0):
    """Capa que voa para trás com o movimento (hair)."""
    h = max(-.2, g["hair"])
    for k, (mm, dx) in enumerate(((m, 0), (inner, 1.3)) if inner else ((m, 0),)):
        rows = []
        for i in range(9):
            t = i / 8
            row = []
            for j in range(19):
                u = j / 18 * 2 - 1
                y = u * width * (.62 + (flare - .62) * t)
                x = -8.5 - 3 * t - h * 24 * t ** 1.5 + (1 - u * u) * -3 + abs(u) * 5 * (1 - t) + dx + wave * t * sin(u * 7 + g["phase"])
                z = top - ln * t * (1 - .3 * min(h, 1.2) * t) + (ragged * t * t * (1 if j % 4 < 2 else -.4) if ragged else 0)
                row.append((x, y, z))
            rows.append(row)
        d.obj(grid_mesh("capa", rows, False), I, M(mm))


def tail(d, g, m, tipm=None, r=(4, 3.4, 2.6, 1.8), ln=26, up=10, tip=None, z=2):
    """Rabo preso atrás do quadril."""
    s = g["sway"]
    n = 7
    pts = [(-6 - ln * sin(t * 1.7), -7 * sin(t * 2.4) - s * t, z - 9 * sin(t * pi * .8) + up * 2 * t * t) for t in [i / (n - 1) for i in range(n)]]
    rad = [r[0] + (r[-1] - r[0]) * (i / (n - 1)) for i in range(n)]
    d.chain(pts, rad, M(m))
    if tipm:
        d.ell(pts[-1], tip or (r[-1] * 1.7,) * 3, M(tipm))
    return pts


def hood(d, m, ears=None):
    """Capuz que cobre o cabelo e deixa o rosto livre."""
    ball(d, (-4.4, 0, 3.4), (20.4, 21.2, 20), m)
    for y in (-15.6, 15.6):
        d.chain([(5.5, y, 10), (6.5, y * 1.06, 0), (4, y * .98, -11), (0, y * .62, -18)], [5, 5.2, 5, 4.4], M(m))
    ball(d, (8.6, 0, 15), (8.4, 15.4, 5.4), m, R("Y", 16))


def hat_at(tilt=-10, side=-7, z=15, x=-3): return T(x, 0, z) @ R("Y", tilt) @ R("X", side)


def ear(d, y, m, inner, s=1.0, x=1, z=19, out=16):
    k = 1 if y > 0 else -1
    a = T(x, y, z) @ R("X", -out * k)
    d.obj(unit("cone"), a @ T(0, 0, -3) @ S(3.4 * s, 7 * s, 15 * s), M(m))
    d.obj(unit("cone"), a @ T(2.2 * s, 0, -1.6) @ S(2 * s, 4.2 * s, 10.5 * s), M(inner))


def horn(d, y, m, s=1.0, x=4, z=17):
    k = 1 if y > 0 else -1
    d.chain([(x, y, z), (x + .5, y + 3.4 * k * s, z + 5 * s), (x + 1, y + 3.4 * k * s, z + 10 * s), (x + 1.5, y + .8 * k * s, z + 14 * s)], [4 * s, 3.4 * s, 2.3 * s, .6], M(m))


def flower(d, c, s, m, mid=GOLD2, rot=I):
    at = T(*c) @ rot
    for i in range(5):
        a = i / 5 * 2 * pi
        d.obj(unit("sphere"), at @ T(0, cos(a) * s, sin(a) * s) @ S(s * .55, s * .72, s * .72), M(m))
    d.obj(unit("sphere"), at @ T(s * .5, 0, 0) @ S(s * .5, s * .55, s * .55), M(mid))


def crown_ring(d, n, r, z, fn, tilt=0):
    """Repete algo em volta da cabeça, do lado que a câmera vê."""
    for i in range(n):
        a = i / n * 360
        fn(T(-3, 0, z) @ R("Y", tilt) @ R("Z", a) @ T(r, 0, 0), i)


def wings(d, g, near, far, x=-12, flap=0.0, big=1.5):
    """near(at) e far(at) desenham a asa no plano yz; a de longe é espelhada."""
    k = 20 + 14 * sin(g["phase"] * 2) + 16 * min(max(g["hair"], -.4), 1) + flap
    near(T(x, -5, 2) @ R("Z", -k) @ S(1, -big, big))
    far(T(x, 5, 2) @ R("Z", k) @ S(1, big, big))


def boot(h, m, cuff=None, r=5.0):
    def f(d, ln):
        d.cap((0, 0, 0), (0, 0, h), r * .92, r, M(m))
        if cuff:
            torus(d, (0, 0, h), (r * 1.02, r * 1.02, r * 1.15), cuff)
    return f


def stripes(m, zs, r=4.1):
    def f(d, ln):
        for z in zs:
            torus(d, (0, 0, z), (r - .3, r - .3, 3.4), m)
    return f


def both(*fs):
    def f(d, *a):
        for q in fs:
            q(d, *a)
    return f


def shoulders(d, m, r=5.2, y=8.6, z=-1.4):
    for s in (-1, 1):
        ball(d, (0, s * y, z), (r, r, r * .92), m)


def on_chest(z, y=-1.5, x=7.6): return (x - abs(y) * .12, y, z)


# ------------------------------------------------------------------ roupas normais
def bailarina():
    def sk(d, g):
        for i, (r, z, c) in enumerate(((21.5, -3.4, "#8ac8f4"), (22.5, -.6, "#cfeaff"), (18.5, 2.6, "#ffffff"))):
            d.frill(6 + i * .8, z - 1.4, 6.4, r, M((c, .8)), 13 + i * 2, .1, g["phase"] + i * 1.3, g["sway"] * .5)
        ball(d, (0, 0, 6.4), (7.2, 7.4, 2.2), ("#4a94e8", .5))
    def ch(d, g):
        for i in range(3):
            ball(d, (6.6, -2.2 + i * 1.6, -3 - i * 3), (1.2, 1.2, 1.2), ("#ffffff", .2))
        for y in (-4.5, 4.5):
            d.chain([(5.6, y, -4), (4, y * 1.2, 1), (-3, y * 1.2, 1)], [1.3, 1.3, 1.3], M(("#4a94e8", .5)))
    def hd(d, g):
        for i, a in enumerate((-100, -62, -24, 14, 50)):
            flower(d, (-7.6 + 9.4 * cos(radians(a)), 10 * sin(radians(a)), 17.6), 2.5, (("#ff9cc8", .5), ("#fff4fa", .5))[i % 2], GOLD2, R("Z", a))
        ball(d, (15.4, -9, 9.8), (1.5, 1.5, 1.5), ("#ffffff", .2))
    def leg(d, ln):
        for z, y in ((2.5, 1), (5.2, -1), (7.6, 1)):
            torus(d, (0, 0, z), (3.6, 3.6, 2.4), ("#ff8ab8", .5), R("X", 18 * y))
    return dict(top=("#9cd4ff", .6), sleeve=gd.SKIN, collar=gd.SKIN, tights=("#ffe4ee", .6), shoe=("#ff8ab8", .4), shoe_w=None, style="coque", tie=("#4a94e8", .5), locks=False,
                skirt=sk, chest=ch, head=hd, leg=leg, arm=lambda d, l: torus(d, (0, 0, 4.4), (2.9, 2.9, 4), ("#9cd4ff", .5)))


def astronauta():
    W, O = ("#eef2fb", .5), ("#ff8a3d", .4)
    def sk(d, g):
        ball(d, (0, 0, 1.5), (9.6, 10, 7.4), W)
        ball(d, (0, 0, 6.4), (8.4, 8.8, 2), O)
    def ch(d, g):
        ball(d, (0, 0, -6), (8.6, 9, 9), W)
        box(d, (8.2, -1, -6), (1.8, 4.6, 3.6), ("#5a6a94", .5))
        for y, c in ((-3.4, "#ff4a5e"), (-1, "#ffe14d"), (1.4, "#5ae07a")):
            ball(d, (10, y, -5.2), 1.15, (c, .3))
        star(d, (8.4, -5.6, -1.6), 2.6, ("#3a8ae8", .4), R("Z", -38))
        torus(d, (0, 0, 2.6), (7, 7, 6), O)
    def bk(d, g):
        box(d, (-11.5, 0, -6), (5.2, 9.4, 11), ("#8a98bc", .4))
        for y in (-6, 6):
            tube(d, (-12, y, -19), (-12, y, 3), 3.6, W)
            cone(d, (-12, y, -21), 3.8, 5, O)
    def hd(d, g):
        hood(d, W)
        torus(d, (5.4, 0, -.6), (17.6, 17.6, 9), ("#c4cee6", .4), R("Y", 90))
        d.obj(unit("sphere"), T(8, 0, 15.4) @ R("Y", 24) @ S(9, 16.6, 6), M(("#7ad4ff", .2)))          # viseira levantada
        ball(d, (13.8, -7, 18.4), (2.4, 4.4, 1.9), ("#fff0b0", .2))
        for y in (-20.5, 20.5):
            ball(d, (-1, y, 0), (4.6, 2.4, 4.6), O)
        d.cap((-6, -17, 12), (-10, -20, 25), .9, .9, M(("#8a98bc", .4))); ball(d, (-10, -20, 26), 2.4, ("#ff4a5e", .3))
    return dict(top=W, sleeve=W, collar=W, hand=O, tights=W, shoe=("#8a98bc", .4), shoe_w=None, foot=1.2, legr=(5.6, 5.4, 5), armr=(5, 4.8, 4.4), style="", cap=False, locks=False, fringe=False,
                skirt=sk, chest=ch, back=bk, head=hd, leg=stripes(O, (4,), 5.4), arm=lambda d, l: torus(d, (0, 0, 4.6), (4.2, 4.2, 4), O))


def cavaleira():
    ST, BL = ("#a8b8d8", .3), ("#2f6fd0", .5)
    def sk(d, g):
        skirt(d, g, ((16, -8.5, "#2458b0"), (15.5, -5.2, "#3f86e8")), None, .1, 7)
        for a in (-70, -35, 0, 35):
            d.obj(unit("box"), R("Z", a) @ T(9.4, 0, .6) @ R("Y", -34) @ S(1.4, 4.6, 6), M(ST))
        ball(d, (0, 0, 6.2), (7.8, 8, 2.2), ("#8a4a2c", .5)); ball(d, (8, 0, 6.2), (1.6, 2.6, 2.4), GOLD2)
    def ch(d, g):
        ball(d, (.8, 0, -4.6), (8.4, 8.8, 8.2), ST)
        shoulders(d, ST, 5.8, 9.4, -.6); shoulders(d, GOLD2, 2.2, 12.6, 1.2)
        heart(d, (9.4, -1.4, -3.6), 3.8, ("#ff5a8a", .4), R("Z", -8))
    def hd(d, g):
        ball(d, (-3.8, 0, 5), (19.8, 20.4, 18.4), ST)
        torus(d, (-3.6, 0, 9.4), (18.6, 19.2, 7), GOLD2, R("Y", -8))
        for y in (-1, 1):
            d.chain([(5, y * 17, 9), (7.4, y * 18, -1), (6.6, y * 16.4, -10)], [4.2, 4.2, 2.6], M(ST))
        h = g["hair"]                                               # penacho
        pts = [(2 - 25 * t - 7 * h * t, 0, 25 + 9 * sin(t * 2.6) - 13 * t * t) for t in [i / 7 for i in range(8)]]
        d.chain(pts, [2.6, 4.4, 5.6, 6, 5.8, 5, 3.6, 1.2], M(("#ff4a6e", .7)))
        d.obj(unit("sphere"), T(9.8, 0, 17) @ R("Y", 24) @ S(5, 14.6, 3.6), M(("#c8d4ee", .3)))              # viseira aberta
        for y in (-7, -2.4, 2.2):
            box(d, (14, y, 17.4), (1.2, 1, 1.6), ("#3a4468", .5))
    return dict(top=ST, sleeve=[("#5a6a94", .4), ST], collar=ST, hand=("#8a98bc", .4), tights=("#5a6a94", .5), shoe=ST, shoe_w=GOLD2, foot=1.08, style="trancas", tie=("#ff4a6e", .5), locks=False, fringe=True,
                skirt=sk, chest=ch, back=lambda d, g: cape(d, g, ("#d8284e", .7), 11, 32, 2, ("#8a1838", .7)), head=hd,
                leg=both(boot(5, ST, GOLD2, 4.7), lambda d, l: ball(d, (1.4, 0, l), (4.2, 4.2, 3.8), ST)), arm=lambda d, l: d.cap((0, 0, 2), (0, 0, 6), 3.6, 4.2, M(ST)))


def rainha():
    R1, G = ("#b8203c", .5), GOLD2
    def sk(d, g):
        skirt(d, g, ((20, -16, "#7a1230"), (18.5, -14.6, "#c4284a"),), None, .09, 8)
        d.frill(6.6, -13.2, 18.4, 19.8, M(G), 8, .09, g["phase"] + 1.7, 0) if False else None
        for i in range(16):                                             # barra dourada
            a = i / 16 * 2 * pi
            ball(d, (cos(a) * 18.4 + g["sway"], sin(a) * 18.4, -13.8 + 1.1 * cos(a * 8)), (2.9, 2.9, 1.7), G)
        d.obj(unit("box"), T(10.6, 0, -4) @ R("Y", -38) @ S(1.4, 4.4, 11), M(("#ffe9c8", .6)))                # frente clara
        ball(d, (0, 0, 6.2), (7.4, 7.6, 2.2), G); ball(d, (7.4, 0, 6), 2.1, ("#3aa6e8", .2))
    def ch(d, g):
        ball(d, (6, 0, -5), (2.4, 4, 5.6), ("#ffe9c8", .6))
        for z in (-2, -6):
            ball(d, (8.2, 0, z), 1.3, G)
        for i in range(9):                                              # gola de arminho
            a = radians(-120 + i * 30)
            ball(d, (cos(a) * 7, sin(a) * 9, 1.4), (4, 4, 3.4), ("#fbf6ff", .8))
            if i % 2:
                ball(d, (cos(a) * 9.6, sin(a) * 12, 1.8), (1.2, 1.2, 1.6), BLACK)
        shoulders(d, R1, 5.6, 9, -3)
    def hd(d, g):
        at = T(-1.6, 0, 16) @ R("Y", -6)
        d.obj(unit("cyl"), at @ S(12.6, 13, 5.6), M(G))
        ball(d, (-1.8, 0, 20), (10.4, 10.8, 6.4), R1)
        for i in range(8):
            a = i / 8 * 2 * pi
            d.obj(unit("cone"), at @ R("Z", degrees(a)) @ T(11.6, 0, 3.6) @ S(2.8, 4.4, 9), M(G))
            d.obj(unit("sphere"), at @ R("Z", degrees(a)) @ T(11.8, 0, 13) @ S(1.8, 1.8, 1.8), M(("#ff5a8a" if i % 2 else "#5ad0ff", .2)))
            d.obj(unit("sphere"), at @ R("Z", degrees(a) + 22) @ T(12.8, 0, 2.8) @ S(1.3, 1.6, 1.6), M(("#ff3a5e" if i % 2 else "#ffffff", .2)))
        for y in (-17.8, 17.8):
            ball(d, (4, y, -8), (1.6, 1.4, 2.4), G)
    return dict(top=R1, sleeve=[R1, ("#ffe9c8", .6)], collar=gd.SKIN, tights=("#ffe9c8", .6), shoe=G, shoe_w=("#ff5a8a", .3), style="longo",
                skirt=sk, chest=ch, back=lambda d, g: cape(d, g, ("#7a3cc0", .7), 13, 34, 1, ("#fbf6ff", .8), 1.7), head=hd, arm=lambda d, l: torus(d, (0, 0, 4.2), (3.2, 3.2, 4), G))


def degrees(a): return a * 180 / pi


def elfa():
    G1, G2, G3 = ("#2f8a4a", .6), ("#6ac24e", .6), ("#b8e060", .6)
    def sk(d, g):
        petals(d, g, 9, 15, -9.5, (G1, G2, G1), 5.4)
        petals(d, g, 7, 12.6, -5, (G3, G2), 4.4)
        ball(d, (0, 0, 6.2), (7.6, 7.8, 2.2), ("#8a5028", .5)); ball(d, (7.8, 0, 6.2), (1.4, 2.2, 2.2), GOLD2)
    def ch(d, g):
        for z, y in ((-2, 1), (-5, -1), (-8, 1)):
            tube(d, (7.6, -2.6 * y, z), (7.8, 2.6 * y, z - 2.6), .8, ("#ffe9a0", .5))
        for s in (-1, 1):
            d.cap((0, s * 7, 0), (0, s * 13, -3), 4.4, 1.2, M(G2))
        ball(d, (5.6, 0, 1.4), (2, 2, 2.4), ("#5ae0d0", .2))
    def hd(d, g):
        for s in (-1, 1):                                               # orelhas pontudas
            d.chain([(1, s * 17, -1), (-1, s * 22, 3), (-4, s * 28, 9)], [4, 3.2, .7], M(gd.SKIN))
        for i, a in enumerate((-110, -78, -46, -14, 18, 50)):
            q = radians(a)
            d.obj(unit("sphere"), T(-3.4 + 17.6 * cos(q), 18 * sin(q), 11.6) @ R("Z", a) @ R("Y", -24) @ R("X", 40 if i % 2 else -40) @ S(1.6, 3, 5.4), M((G2, G3)[i % 2]))
        flower(d, (7.6, -14.6, 14.4), 2.7, ("#ffffff", .4), GOLD2, R("Z", -52))
    return dict(top=G1, sleeve=[G2, gd.SKIN], collar=("#8a5028", .5), tights=("#c89a68", .6), shoe=("#8a5028", .5), shoe_w=G3, style="trancas", tie=G3, locks=True,
                skirt=sk, chest=ch, back=lambda d, g: cape(d, g, ("#1f6a4a", .7), 10, 29, 2, None, 1.5, 2, 5), head=hd, leg=boot(6, ("#8a5028", .5), G2, 4.6),
                arm=lambda d, l: d.cap((0, 0, 3), (0, 0, 7), 3.3, 3.7, M(("#8a5028", .5))))


def borboleta():
    OR, YE, DK = ("#ff8a2c", .5), ("#ffd84a", .5), ("#3a2458", .5)
    U = [(0, 4), (7, 17), (17, 25), (27, 26), (31, 19), (29, 9), (20, 1), (8, -2)]
    L_ = [(0, 0), (9, -1), (19, -3), (23, -11), (19, -20), (12, -21), (6, -13)]
    def shrink(p, k):
        n = len(p); cy, cz = sum(q[0] for q in p) / n, sum(q[1] for q in p) / n
        return [(cy + (y - cy) * k, cz + (z - cz) * k) for y, z in p]
    def wing(d):
        def f(at):
            plate(d, U, DK, at, .9); plate(d, L_, DK, at, .9)
            for x in (1.2, -1.2):
                b = at @ T(x, 0, 0)
                plate(d, shrink(U, .76), OR, b, .6); plate(d, shrink(L_, .7), YE, b, .6)
                for y, z, r in ((25, 21, 2.2), (27.5, 15, 1.7), (21, 23.5, 1.6)):
                    d.obj(unit("sphere"), b @ T(0, y, z) @ S(1.6, r, r), M(("#fff6e0", .4)))
                d.obj(unit("sphere"), b @ T(0, 16, 13) @ S(1.6, 4, 4), M(YE))
                d.obj(unit("sphere"), b @ T(0, 15, -11) @ S(1.6, 3, 3), M(("#ff5a8a", .4)))
        return f
    def sk(d, g):
        skirt(d, g, ((15.5, -8.5, "#4a7af0"), (17, -6.4, "#74b0ff"), (14.5, -3, "#ffd84a")), DK)
    def ch(d, g):
        for z in (-2, -6, -10):
            torus(d, (0, 0, z), (6.6, 6.8, 4), YE)
    def hd(d, g):
        for s in (-1, 1):
            d.chain([(6, s * 5, 19), (9, s * 8, 27), (13, s * 12, 31)], [1.3, 1.1, 1], M(DK)); ball(d, (13.6, s * 12.6, 32), 2.8, OR)
        torus(d, (-2.4, 0, 6), (18.4, 19, 8), DK, R("Y", -22))
    return dict(top=DK, sleeve=[("#74b0ff", .6), gd.SKIN], collar=DK, tights=DK, shoe=OR, shoe_w=YE, style="curto", tie=OR, locks=True,
                skirt=sk, chest=ch, back=lambda d, g: wings(d, g, wing(d), wing(d)), head=hd)


def sereia():
    T1, T2, CO = ("#1fa8a8", .4), ("#5ae0c8", .4), ("#ff7a8a", .5)
    def sk(d, g):
        d.cap((0, 0, 5), (0, 0, -3), 7.4, 9.4, M(T1))
        for j, z in enumerate((3, -.6, -4.2)):                          # escamas
            for i in range(11):
                a = (i + (j % 2) * .5) / 11 * 2 * pi
                r = 7.6 + j * 1.1
                d.obj(unit("sphere"), T(cos(a) * r, sin(a) * r, z) @ R("Z", degrees(a)) @ S(1.3, 2.7, 2.7), M(T2 if (i + j) % 2 else T1))
        d.frill(9, -11, -4, 17.5, M(("#a0f0e0", .5)), 7, .2, g["phase"], g["sway"])
        ball(d, (0, 0, 6.6), (7.4, 7.6, 1.8), GOLD2)
        s = g["sway"]                                                   # cauda com nadadeira
        pts = [(-8 - 20 * t, -4 * sin(t * 3) - s * t, -3 - 7 * sin(t * 2.6) + 14 * t * t) for t in (0, .25, .5, .75, 1)]
        d.chain(pts, [5.6, 5, 4.2, 3.2, 2.2], M(T1))
        q = pts[-1]
        for k in (-1, 1):
            d.chain([q, (q[0] - 7, q[1] + k * 5, q[2] + 6), (q[0] - 10, q[1] + k * 11, q[2] + 13)], [2, 4.4, .8], M(T2))
    def ch(d, g):
        for j, z in enumerate((-1.4, -5, -8.6)):                         # blusa de escamas
            for i in range(9):
                a = radians(-110 + (i + (j % 2) * .5) * 25)
                d.obj(unit("sphere"), T(cos(a) * 6.6, sin(a) * 7, z) @ R("Z", degrees(a)) @ S(1.4, 2.6, 2.6), M(T2 if (i + j) % 2 else T1))
        for k in (-2.2, 0, 2.2):                                         # concha no peito
            ball(d, (8.4 - abs(k) * .2, -1 + k, -4 - abs(k) * .3), (1.2, 1.4, 3), (CO, ("#ffb0a8", .4))[k == 0])
        shoulders(d, T2, 4.8, 8, -2)
        for i in range(6):
            a = radians(-75 + i * 28); ball(d, (cos(a) * 6.6, sin(a) * 7, 1.2), 1.4, ("#ffffff", .2))
    def hd(d, g):
        for i, (y, h_) in enumerate(((-9, 5), (-4.6, 8), (0, 10), (4.6, 8), (9, 5))):                          # coroa de concha
            d.cap((7.4 - abs(y) * .3, y * .7, 16), (8.6 - abs(y) * .3, y * 1.15, 18 + h_), 2, 2.8, M((CO, ("#ffb0a8", .4))[i % 2]))
        star(d, (6, -17, 8), 5, ("#ffc23d", .4), R("Z", -40) @ R("Y", 14))
        for s in (-1, 1):
            for k in (-1, 0, 1):
                d.cap((0, s * 17.5, -1), (-3, s * 24, 1 + k * 5), 1.8, .8, M(T2))
    return dict(top=T1, sleeve=[T2, gd.SKIN], collar=gd.SKIN, tights=T1, shoe=T2, shoe_w=CO, hair=(("#1f8a9c", .5), ("#38c0c0", .5)), style="longo", foot=1.05,
                skirt=sk, chest=ch, head=hd, leg=lambda d, l: [d.cap((-1, s * 3, 4), (-6, s * 5, 8), 2.2, .7, M(T2)) for s in (-1, 1)],
                arm=lambda d, l: (torus(d, (0, 0, 4), (3, 3, 4), CO), d.cap((-2, 0, 6), (-7, 0, 10), 2, .6, M(T2))))


def heroina():
    BL, RE, YE = ("#2c5ce0", .5), ("#e8283e", .5), ("#ffd23f", .4)
    def sk(d, g):
        skirt(d, g, ((14.5, -7, "#b81830"), (14.5, -4.4, "#f04058")), None, .12, 8)
        ball(d, (0, 0, 6.2), (7.6, 7.8, 2.4), YE); ball(d, (8, 0, 6.2), (1.4, 2.6, 2.6), RE)
    def ch(d, g):
        ball(d, (6, -.4, -5), (1.8, 5.6, 5.4), YE)
        star(d, (8, -.6, -5), 4.6, RE, R("Z", 90))
        shoulders(d, BL, 5, 8, -2)
    def hd(d, g):
        for s in (-1, 1):                                               # máscara em volta dos olhos
            d.obj(unit("sphere"), on(27 * s, -1, 17.4, 17.2, 16.4) @ S(1.1, 7.4, 6.8), M(RE))
            d.cap((14, s * 11, 3), (9, s * 17.4, 8), 2.6, 1, M(RE))
        d.obj(unit("sphere"), on(0, 1, 17.4, 17.2, 16.4) @ S(1, 5, 3.4), M(RE))
        star(d, (9.4, -13.4, 14.8), 4.8, YE, R("Z", -50) @ R("X", -18))
    return dict(top=BL, sleeve=[BL, BL], collar=RE, hand=RE, tights=BL, shoe=RE, shoe_w=YE, foot=1.08, style="rabo", tie=YE,
                skirt=sk, chest=ch, back=lambda d, g: cape(d, g, ("#f03048", .7), 13, 40, 3, ("#a01430", .7), 1.7, 3), head=hd, leg=boot(6.5, RE, YE, 4.7),
                arm=lambda d, l: d.cap((0, 0, 1.5), (0, 0, 5.6), 3.6, 4, M(RE)))


def pirata():
    CO, BR = ("#9c2440", .6), ("#6a3c24", .5)
    def sk(d, g):
        skirt(d, g, ((15, -8, "#3a2c52"), (15.4, -5.4, "#5c4680")), None, .12, 8)
        ball(d, (0, 0, 6), (7.8, 8, 2.8), RED2)
        d.chain([(5, -7.4, 5), (6, -10, -1), (4, -11, -7)], [2.2, 2.4, 1], M(RED2)); d.chain([(3, -7.6, 5), (2, -10.6, -1), (-1, -11.6, -5)], [2, 2, .9], M(RED2))
        ball(d, (8.4, 0, 6), (1.3, 3, 2.8), GOLD2)
    def ch(d, g):
        for z in (-1.5, -5, -8.5):
            torus(d, (0, 0, z), (6.4, 6.6, 5), ("#f6f2ff", .6))
        for s in (-1, 1):                                               # casaco aberto
            d.chain([(3.6, s * 6.4, 1), (4, s * 7.4, -6), (2, s * 9.4, -15)], [4, 4.2, 5.4], M(CO))
            for z in (-2, -6):
                ball(d, (8, s * 6.4, z), 1.1, GOLD2)
        shoulders(d, GOLD2, 4, 10, 1); shoulders(d, CO, 5.2, 8.6, -2)
        d.chain([(-5, -6, -4), (-6, -6, -14), (-9, -4, -24)], [6, 6.4, 5], M(CO)); d.chain([(-5, 6, -4), (-6, 6, -14), (-9, 4, -24)], [6, 6.4, 5], M(CO))
    def hd(d, g):
        at = T(-3, 0, 15.6) @ R("Y", -10) @ R("X", -6)
        def o(k, m, *q): d.obj(unit(k), at @ q[0], M(m))
        o("sphere", ("#3a2c52", .6), T(0, 0, 4) @ S(16, 16.4, 11))
        rows = []                                                       # aba levantada em três pontas
        for t in range(5):
            row = []
            for i in range(48):
                a = i / 48 * 2 * pi
                r = 17 + t * 1.9 + (2.4 + t * .8) * max(0, cos(3 * a)) 
                row.append((cos(a) * r * .96, sin(a) * r, -1 + t * 2.7 * (1 - .5 * max(0, cos(3 * a)))))
            rows.append(row)
        d.obj(grid_mesh("aba", rows), at, M(("#3a2c52", .6)))
        for i in range(30):
            a = i / 30 * 2 * pi; r = 24.6 + 5.6 * max(0, cos(3 * a))
            o("sphere", GOLD2, T(cos(a) * r * .96, sin(a) * r, 9.6 * (1 - .5 * max(0, cos(3 * a)))) @ S(2.7, 2.7, 1.3))
        b = at @ R("Z", -44) @ T(23.6, 0, 6.4) @ R("Y", 18)                    # caveirinha de laço
        d.obj(unit("sphere"), b @ S(1.8, 4.6, 4.2), M(BONE)); d.obj(unit("box"), b @ T(.4, 0, -3.6) @ S(1.4, 2.6, 1.8), M(BONE))
        for y in (-1.9, 1.9):
            d.obj(unit("sphere"), b @ T(1.8, y, .2) @ S(.8, 1.2, 1.4), M(BLACK))
        d.chain([(-14, -12, 22), (-22, -16, 27), (-31, -18, 25), (-37, -18, 19)], [2, 4.2, 4, 1], M(("#ff5a6e", .7)))   # pena
    return dict(top=("#d8283c", .6), sleeve=[CO, CO], collar=("#f6f2ff", .6), tights=("#f6f2ff", .6), shoe=BR, shoe_w=GOLD2, foot=1.08, style="medio",
                skirt=sk, chest=ch, head=hd, leg=boot(6.5, BR, ("#a8683c", .5), 4.8), arm=lambda d, l: torus(d, (0, 0, 3.6), (3.8, 3.8, 6), ("#f6f2ff", .7)))


def fada():
    P1, P2, LG = ("#ff9ccc", .6), ("#ffd0e8", .6), ("#8ad86a", .6)
    def wing(d):
        def f(at):
            for a, ln, w in ((28, 32, 8), (-16, 25, 7)):
                n = 18
                pts = [(ln * (1 - cos(t)) / 2, w * sin(t) * (.55 + .45 * (1 - cos(t)) / 2)) for t in [i / n * 2 * pi for i in range(n)]]
                b = at @ R("X", a)
                plate(d, pts, ("#a8f0e8", .3), b, .6)
                plate(d, [(y * .74 + 5, z * .62) for y, z in pts], ("#e4fffa", .3), b @ T(.8, 0, 0), .4)
                d.obj(unit("sphere"), b @ T(1, ln * .8, 0) @ S(1, 2.2, 2.2), M(("#ffd84a", .3)))
        return f
    def sk(d, g):
        petals(d, g, 9, 16.5, -8, (P1, P2, P1), 6)
        petals(d, g, 8, 11, 0, (LG, ("#5cb84a", .6)), 3.4, 7)
    def ch(d, g):
        petals(d, dict(g, sway=0), 8, 8.4, -4, (LG,), 2.6, 2)
        ball(d, (7.4, 0, -7), 1.5, ("#ffd84a", .3))
    def hd(d, g):
        for i, a in enumerate((-125, -92, -59, -26, 7, 40)):
            q = radians(a)
            flower(d, (-3.4 + 16.4 * cos(q), 17 * sin(q), 13.4), 3.2, (P1, ("#ffffff", .5), ("#c89cff", .5))[i % 3], GOLD2, R("Z", a) @ R("Y", -34))
        for s in (-1, 1):
            d.chain([(1, s * 17, -1), (-1, s * 21, 1), (-3, s * 25, 5)], [3.6, 2.8, .7], M(gd.SKIN))
    return dict(top=P1, sleeve=gd.SKIN, collar=gd.SKIN, tights=gd.SKIN, shoe=LG, shoe_w=P1, style="coque", tie=LG, skirt=sk, chest=ch, back=lambda d, g: wings(d, g, wing(d), wing(d)), head=hd,
                leg=lambda d, l: [ball(d, (3 * cos(i * 1.57), 3 * sin(i * 1.57), 3), (1.6, 1.6, 2.6), LG) for i in range(4)], arm=lambda d, l: flower(d, (1, -3, 4), 1.6, P1))


def joaninha():
    RE, BK = ("#e82c3c", .4), BLACK
    def shell(d, g):
        k = 10 + 12 * min(max(g["hair"], 0), 1)
        for s in (-1, 1):
            at = T(-7, s * 1.5, -7) @ R("Z", s * k) @ R("X", s * 6)
            d.obj(unit("sphere"), at @ T(-3, s * 6.6, 0) @ S(6.4, 9, 14.5), M(RE))
            for y, z, r in ((8, 6, 2.6), (12, -2, 2.4), (6, -6, 2.6), (12.4, 4.6, 1.6)):
                n = Vector((0, (y - 6.6) / 9, z / 14.5)); x = -6.4 * max(.05, 1 - n.y ** 2 - n.z ** 2) ** .5
                d.obj(unit("sphere"), at @ T(-3 + x, s * y, z) @ S(1.6, r, r), M(BK))
    def sk(d, g):
        skirt(d, g, ((16.5, -9, "#2a2038"), (17.5, -7, "#e82c3c")), BK)
        for i in range(8):
            a = i / 8 * 2 * pi + .3; ball(d, (cos(a) * 14 + g["sway"] * .5, sin(a) * 14, -3.4), (2.3, 2.3, 2), BK)
    def ch(d, g):
        for z, y in ((-2.6, -2.2), (-5, 2.4), (-8, -1.4)):
            ball(d, (6.8, y, z), (1.3, 1.8, 1.8), BK)
    def hd(d, g):
        hood(d, RE)
        for x, y, z in ((-6, -19.6, 10), (4, -13, 19), (-10, -9, 20), (6, 3, 21), (-7, -20.6, -3), (-14, -14, 8)):
            n = Vector(((x + 4.4) / 20.4, y / 21.2, (z - 3.4) / 20)).normalized()
            q = (-4.4 + n.x * 20.4, n.y * 21.2, 3.4 + n.z * 20)
            d.obj(unit("sphere"), T(*q) @ Vector((0, 0, 1)).rotation_difference(n).to_matrix().to_4x4() @ S(3.4, 3.4, 1), M(BK))
        for s in (-1, 1):
            ball(d, (13.6, s * 7.6, 16.6), (3, 3.4, 2.6), BK); ball(d, (9.4, s * 19.4, 2), (3, 2.4, 3.4), BK)
            d.chain([(3, s * 6, 21), (6, s * 9, 28), (10, s * 12, 31)], [1.4, 1.2, 1.1], M(BK)); ball(d, (10.6, s * 12.4, 32), 2.9, BK)
    return dict(top=RE, sleeve=BK, collar=BK, hand=gd.SKIN, tights=BK, shoe=RE, shoe_w=None, style="", cap=False, locks=False, fringe=False, skirt=sk, chest=ch, back=shell, head=hd)


def bombeira():
    YE, NV, RF = ("#f0b030", .6), ("#34405e", .6), ("#e8f0d0", .3)
    def sk(d, g):
        d.frill(7.4, -8.5, 6.6, 12.6, M(YE), 6, .05, 0, g["sway"])
        d.frill(11.6, -6.4, -3.6, 12.6, M(RF), 6, .05, 0, g["sway"] * .8)
        ball(d, (0, 0, 6.2), (8.2, 8.4, 2.2), RED2); ball(d, (8.6, 0, 6.2), (1.3, 2.6, 2.4), SILVER)
    def ch(d, g):
        ball(d, (0, 0, -5), (8, 8.4, 8.4), YE)
        torus(d, (0, 0, -7), (7, 7.4, 7), RF)
        tube(d, (8, -.6, 0), (8.2, -.6, -10), 1, NV)
        for z in (-1.6, -5):
            ball(d, (9, -.6, z), 1.2, SILVER)
        torus(d, (0, 0, 1.8), (6, 6.2, 6.4), NV)
        shoulders(d, YE, 5.2, 8.4, -2)
    def bk(d, g):
        tube(d, (-11, 0, -16), (-11, 0, 1), 5, RED2); ball(d, (-11, 0, 1.4), (5, 5, 3.6), RED2); tube(d, (-11, 0, 3), (-11, 0, 6), 1.8, SILVER)
        torus(d, (-11, 0, -5), (4.9, 4.9, 4), ("#ffe14d", .4))
    def hd(d, g):
        at = T(-3, 0, 9) @ R("Y", -8)
        d.obj(unit("sphere"), at @ T(0, 0, 1) @ S(19.8, 20, 16.4), M(RED2))
        rows = [[(cos(a) * r * (1.16 if cos(a) < -.2 else 1), sin(a) * r, z - (3 if cos(a) < -.2 else 0) * (r - 18) / 8) for a in [i / 40 * 2 * pi for i in range(40)]] for r, z in ((18, 4), (23.5, 2.6), (26, 1.2), (25.4, .2), (18, 1.4))]
        d.obj(grid_mesh("aba", rows), at, M(("#f04050", .4)))
        d.chain([tuple(at @ Vector((18.6 * sin(t), 0, 1 + 17.4 * cos(t)))) for t in [-1.35 + i * .3 for i in range(9)]], [2, 2.4, 2.6, 2.6, 2.6, 2.6, 2.6, 2.4, 2], M(("#a81428", .4)))
        d.obj(unit("sphere"), at @ R("Z", -8) @ T(18.6, 0, 9.4) @ R("Y", -22) @ S(1.8, 6, 6.6), M(GOLD2))
        d.obj(unit("star"), at @ R("Z", -8) @ T(20.6, 0, 9.6) @ R("Y", -22) @ R("Z", 90) @ S(4, 2, 4), M(("#fff6d0", .3)))
    return dict(top=YE, sleeve=[YE, YE], collar=NV, hand=("#5a4a3c", .6), tights=NV, shoe=BLACK, shoe_w=("#ffe14d", .4), foot=1.15, legr=(4.8, 4.4, 4.2), armr=(4.6, 4.2, 3.8), style="trancas", tie=RED2,
                skirt=sk, chest=ch, back=bk, head=hd, leg=both(boot(5, BLACK, None, 5), stripes(RF, (8,), 4.8)), arm=stripes(RF, (5,), 4.3))


RAINBOW = (("#ff5a78", .5), ("#ffa03c", .5), ("#ffe050", .5), ("#6ad86a", .5), ("#4ab4ff", .5), ("#a878ff", .5))


def unicornio():
    W = ("#fbf4ff", .6)
    def sk(d, g):
        for i, (r, z) in enumerate(((18.5, -9), (18, -6.6), (17, -4.2), (15.4, -1.6), (13, 1))):
            d.frill(6.4, z, 6.6, r, M(RAINBOW[4 - i]), 11, .11, g["phase"] + i * .5, g["sway"])
        ball(d, (0, 0, 6.2), (7.4, 7.6, 2.2), W)
        for i in range(5):                                              # rabo de arco-íris
            y = (i - 2) * 2.2
            d.chain([(-6, y * .5, 4), (-15, y, 6 - i * .8), (-22, y * 1.3 - 2, -1 - i), (-24, y * 1.5 - 3, -9 - i)], [2, 3, 3, 1], M(RAINBOW[i]))
    def ch(d, g):
        ball(d, (4.6, 0, -4), (3.6, 5.4, 6), ("#ffd8ec", .7)); heart(d, (8.6, -.6, -4), 3, RAINBOW[0])
    def hd(d, g):
        hood(d, W)
        h = g["hair"]
        for i in range(7):                                              # crina
            a = radians(62 + i * 24)
            q = (-4.4 + 20.6 * cos(a), -1.5, 3.4 + 20 * sin(a))
            d.cap(q, (q[0] - 5 - h * 5, -7 - (i % 2) * 3, q[2] + 1 - i * 1.4), 5.4, 3, M(RAINBOW[i % 6]))
        pts = [(9 + 9 * t, 0, 19 + 15 * t) for t in (0, .25, .5, .75, 1)]
        d.chain(pts, [3.8, 3.2, 2.5, 1.7, .6], M(GOLD2))
        for t in (.2, .45, .7):
            torus(d, (9 + 9 * t, 0, 19 + 15 * t), (3.3 - 2.5 * t, 3.3 - 2.5 * t, 3), ("#fff0a8", .3), R("Y", 31))
        for s in (-1, 1):
            ear(d, s * 11, W, ("#ff9cc8", .5), .8, -1, 19, 18)
    return dict(top=W, sleeve=W, collar=W, hand=("#ff9cc8", .5), tights=("#ffd8ec", .6), shoe=("#ff7ab4", .4), shoe_w=GOLD2, style="", cap=False, locks=True, skirt=sk, chest=ch, head=hd,
                leg=lambda d, l: [ball(d, (3.4 * cos(i * 1.26), 3.4 * sin(i * 1.26), 3), (2, 2, 2.6), W) for i in range(5)])


def doutora():
    W, TE = ("#f4f8ff", .5), ("#38b8b8", .5)
    def sk(d, g):
        skirt(d, g, ((13.5, -7, "#2a9898"),), None, .1, 7)
        for s in (-1, 1):                                               # abas do jaleco
            d.chain([(4, s * 7.6, 6), (5 + g["sway"] * .4, s * 10.6, -2), (4 + g["sway"] * .8, s * 12, -9)], [3.6, 4.6, 4.8], M(W))
        d.chain([(-6, 0, 5), (-10 + g["sway"] * .5, 0, -2), (-12 + g["sway"], 0, -9)], [6, 8.4, 8.6], M(W))
        box(d, (9, -11.6, -2.6), (1.6, 3, 3), ("#ff8ab4", .5)) 
    def ch(d, g):
        for s in (-1, 1):
            d.chain([(2.4, s * 5.4, 1), (4, s * 6.4, -6), (4, s * 7, -11)], [4.2, 4.4, 4], M(W))
        d.chain([(3.4, -5.4, 2.6), (8.4, -3.6, -3), (9, 0, -6), (8.6, 3.4, -3), (3.4, 5.4, 2.6)], [1.1] * 5, M(("#ff5a8a", .4)))
        tube(d, (9, 0, -6), (9.2, 0, -9), 1, ("#ff5a8a", .4)); ball(d, (9.6, 0, -10.4), (1.6, 2.6, 2.6), SILVER)
        shoulders(d, W, 5, 8.2, -2)
    def hd(d, g):
        at = T(1, 0, 17.4) @ R("Y", 12)
        d.obj(unit("box"), at @ T(0, 0, 3) @ S(9.4, 14, 5.4), M(W)); d.obj(unit("box"), at @ T(1.6, 0, .4) @ S(9.6, 15, 2.8), M(("#a8e8ec", .5)))     # touquinha
        heart(d, tuple(at @ Vector((10.6, -.6, 4.4))), 4, ("#ff5a8a", .4), R("Y", 8))
    return dict(top=TE, sleeve=W, collar=TE, tights=("#ffffff", .5), shoe=("#ff7aa8", .4), shoe_w=W, style="rabo", tie=("#ff5a8a", .5), skirt=sk, chest=ch, head=hd)


def dinossaura():
    G, Y, OR = ("#4cb85c", .6), ("#f4e08a", .6), ("#ff8a3c", .5)
    def sk(d, g):
        ball(d, (0, 0, 1.6), (10.4, 10.8, 8.4), G); ball(d, (4.2, 0, 2.4), (7.6, 7.6, 7.6), Y)
        pts = tail(d, g, G, None, (6.6, 1.6), 30, 5, None, 0)
        for i in (1, 2, 3, 4, 5):
            cone(d, (pts[i][0], pts[i][1], pts[i][2] + 4.6 - i * .6), 2.8 - i * .2, 5.4 - i * .5, OR)
    def ch(d, g):
        ball(d, (0, 0, -5), (8, 8.4, 9), G); ball(d, (3, 0, -6), (6.4, 6.4, 8.6), Y)
        for z in (-3, -7):
            torus(d, (3.2, 0, z), (5.8, 5.6, 2.4), ("#d8b84a", .6))
    def bk(d, g):
        for z in (0, -8):
            cone(d, (-7, 0, z), 3.6, 7, OR, R("Y", -80))
    def hd(d, g):
        hood(d, G)
        for i in range(5):                                              # espinhos
            a = radians(66 + i * 30)
            cone(d, (-4.4 + 19 * cos(a), 0, 3.4 + 18.6 * sin(a)), 4.6, 9.6, OR, R("Y", 90 - 66 - i * 30))
        for y in (-10, 10):                                             # olhos do capuz
            ball(d, (6, y, 20), (5, 5, 5.4), G); ball(d, (9.6, y * 1.06, 21), (2.4, 3.2, 3.4), ("#fffbe8", .3)); ball(d, (11.4, y * 1.08, 21), (1.2, 1.7, 2), BLACK)
        for i in range(7):                                              # dentinhos na borda
            y = -11.4 + i * 3.8
            cone(d, (15 - abs(y) * .26, y, 13.6), 1.9, 4.4, ("#ffffff", .4), R("X", 180) @ R("Y", 10))
        for s in (-4, 4):
            ball(d, (16, s, 17.4), (1, 1, .9), ("#2f7a40", .5))
    return dict(top=G, sleeve=G, collar=G, hand=G, tights=G, shoe=G, shoe_w=Y, foot=1.25, legr=(5.4, 5, 4.6), armr=(4.6, 4.2, 3.8), style="", cap=False, locks=False, fringe=False, skirt=sk, chest=ch, back=bk, head=hd)


# ------------------------------------------------------------------ roupas sombrias e fofinhas
def zumbizinha():
    Z = ("#a4cf8c", .6)
    def sk(d, g):
        petals(d, g, 11, 16, -9, (("#7a4a9c", .7), ("#5c3478", .7), ("#9464b4", .7)), 5, 6, .5)
        ball(d, (0, 0, 6), (7.4, 7.6, 2.4), ("#e85a8a", .5))
        box(d, (12, -6, -2), (1.4, 3, 3), ("#ffb04a", .6), R("Z", -28) @ R("Y", -30))
    def ch(d, g):
        ball(d, (6.8, -2.6, -4), (1.4, 3.2, 3.2), ("#e85a8a", .6))
        for y in (-4.4, -2.6, -.8):
            tube(d, (8.3, y, -2.6), (8.3, y, -5.6), .5, BLACK)
        shoulders(d, ("#9464b4", .7), 5, 8, -2)
    def hd(d, g):
        for s in (-1, 1):                                               # laço rasgado
            d.obj(unit("sphere"), T(4, -14, 16) @ R("X", 40) @ R("Z", 52) @ T(s * 6.4, 0, 1) @ R("Y", s * 24) @ S(6.8, 2.8, 5), M(("#e85a8a", .5)))
        ball(d, (4, -14, 16), 3, ("#a82c5c", .5))
        for q in ((8, 8, 19, 30), (-4, 10, 21, 10), (-14, -8, 20, -30)):                                       # fios em pé
            d.chain([(q[0] - 4, q[1], q[2] - 3), (q[0], q[1] + 1, q[2] + 4), (q[0] + 5 * sin(radians(q[3])), q[1] + 2, q[2] + 10)], [2.6, 1.8, .5], M(("#5a7a3c", .6)))
        tube(d, (10.6, 4, 13.8), (13.6, 10, 9), .7, ("#6a2c4c", .5))                                            # costura na testa
        for t in (0, .33, .66, 1):
            q = (10.8 + 3 * t, 4 + 6 * t, 14 - 4.6 * t); tube(d, (q[0], q[1] - 1.6, q[2] - 1.4), (q[0] + .4, q[1] + 1.6, q[2] + 1.4), .6, ("#6a2c4c", .5))
    return dict(skin=Z, hair=(("#3c5a34", .5), ("#5a7a3c", .5)), top=("#7a4a9c", .7), sleeve=[("#9464b4", .7), Z], collar=("#5c3478", .7), tights=[("#e85a8a", .6), ("#f4ecd8", .6)], shoe=("#5c3478", .5), shoe_w=("#e85a8a", .5),
                style="medio", skirt=sk, chest=ch, head=hd, leg=stripes(BLACK, (3.4, 6.6), 3.9), arm=lambda d, l: torus(d, (0, 0, 4), (3, 3, 5), BONE), eyes={"j": "#d8ff5a", "b": "#5a8a1c", "c": "#d87a9c", "q": "#e89ab0", "s": "#7aa864", "o": "#86b46c"})


def vampirinha():
    RE = ("#c8183c", .5)
    def sk(d, g):
        skirt(d, g, ((17.5, -10, "#2a2038"), (18.5, -7.6, "#8a1030"), (16.5, -4, "#d02850")), BLACK)
    def ch(d, g):
        d.chain([(6.6, 0, .6), (8.6, 0, -3), (8, 0, -7)], [2.8, 3, 1.4], M(("#f6f2ff", .6))); ball(d, (8.6, 0, .4), 2.1, ("#ff3a5e", .2))
        shoulders(d, BLACK, 4.8, 8, -2)
    def bk(d, g):
        cape(d, g, BLACK, 14, 38, 3, ("#c01838", .7), 1.7, 3, 4)
        for s in (-1, 1):                                               # gola alta
            plate(d, [(2, -4), (13, -3), (18, 6), (19, 17), (10, 12), (3, 8)], BLACK, T(-7, 0, 0) @ R("Z", s * 26) @ S(1, s, 1), 1)
            plate(d, [(3, -3), (12, -2), (16.4, 6), (17, 14), (10, 10), (4, 7)], ("#d02850", .6), T(-5.6, 0, 0) @ R("Z", s * 26) @ S(1, s, 1), .8)
    def hd(d, g):
        for y, k in ((-14.6, 1),):                                       # presilha de morcego
            at = T(7.6, y, 13.6) @ R("Z", -56) @ R("Y", -30) @ S(1.2, 1.2, 1.2)
            d.obj(unit("sphere"), at @ S(2.4, 3, 3), M(("#7a3cc0", .5)))
            for s in (-1, 1):
                plate(d, [(0, 2), (5, 6), (10, 4), (9, -2), (6.6, 0), (4.6, -3), (2.6, -.6)], ("#7a3cc0", .5), at @ S(1, s, 1), .9)
                d.obj(unit("cone"), at @ T(0, s * 1.8, 2) @ S(1, 1.2, 3.2), M(("#7a3cc0", .5)))
    return dict(skin=("#f0dcea", .5), hair=(("#2c2440", .4), ("#4a3a6c", .4)), top=BLACK, sleeve=BLACK, collar=("#f6f2ff", .6), tights=("#8a1030", .6), shoe=BLACK, shoe_w=RE, style="longo",
                skirt=sk, chest=ch, back=bk, head=hd, arm=lambda d, l: torus(d, (0, 0, 3.4), (3.2, 3.2, 6), RE), eyes={"j": "#ff5a6a", "b": "#b01838", "s": "#d8a8b8", "o": "#c88aa0"}, fang=True)


def abobora():
    OR, OD, GR = ("#f08024", .5), ("#c85a14", .5), ("#4c9a3c", .5)
    def sk(d, g):
        for i in range(12):                                             # saia balão em gomos
            a = i / 12 * 2 * pi
            d.obj(unit("sphere"), T(cos(a) * 8 + g["sway"] * .4, sin(a) * 8, -1) @ R("Z", degrees(a)) @ S(6.4, 4.6, 8.6), M(OR if i % 2 else OD))
        for y in (-5, 5):                                               # carinha da abóbora
            plate(d, [(-3, -2), (3, -2), (0, 3)], ("#fff07a", .3), R("Z", -14) @ T(14.8, y, 1.4) @ R("Z", y * 3), 1)
        plate(d, [(-6, 1), (-2.6, -.6), (0, .8), (2.6, -.6), (6, 1), (3.6, -3.4), (-3.6, -3.4)], ("#fff07a", .3), R("Z", -14) @ T(15, 0, -4), 1)
        petals(d, dict(g, sway=0), 8, 10, 1, (GR,), 2.8, 7.4)
    def ch(d, g):
        ball(d, (6.8, 0, 0), (2.2, 5, 2.6), ("#7a3cc0", .5)); ball(d, (8.4, 0, 0), 1.7, GOLD2)
    def hd(d, g):
        at = T(-3.6, 0, 13.4) @ R("Y", -12) @ R("X", -8)
        PU = ("#6a34a8", .6)
        rows = [[(cos(a) * r, sin(a) * r, z + 1.6 * sin(a * 3 + 1) * (r / 28) ** 2) for a in [i / 44 * 2 * pi for i in range(44)]] for r, z in ((16, 1), (24, .6), (29, 0), (28.6, -1.2), (16, -.6))]
        d.obj(grid_mesh("aba", rows), at, M(PU))
        rows = [[(cos(a) * r - x, sin(a) * r, z) for a in [i / 28 * 2 * pi for i in range(28)]] for r, z, x in ((17.4, 0, 0), (15, 6, .4), (10.6, 14, 2), (6.4, 21, 6), (3, 25, 12), (.5, 25, 17))]
        d.obj(grid_mesh("copa", rows), at, M(PU))
        d.obj(unit("cyl"), at @ T(0, 0, 1) @ S(17.8, 17.8, 5), M(OR))
        d.obj(unit("box"), at @ R("Z", -20) @ T(17.4, 0, 3.6) @ S(1.6, 4, 3.6), M(GOLD2)); d.obj(unit("box"), at @ R("Z", -20) @ T(18.6, 0, 3.6) @ S(1.2, 2, 1.8), M(PU))
        q = at @ T(-17, 0, 24)
        for i in range(5):
            a = i / 5 * 2 * pi; d.obj(unit("sphere"), q @ T(0, cos(a) * 1.8, sin(a) * 1.8 - 1) @ S(3, 2.4, 3), M(OR if i % 2 else OD))
    return dict(hair=(("#8a3a1c", .5), ("#c05a24", .5)), top=("#6a34a8", .6), sleeve=[("#6a34a8", .6), ("#f08024", .6)], collar=("#6a34a8", .6), tights=("#2a2038", .5), shoe=("#6a34a8", .5), shoe_w=GOLD2, style="trancas", tie=GR,
                skirt=sk, chest=ch, head=hd, leg=stripes(OR, (2.5, 5.5, 8.5), 4), eyes={"j": "#ffb03a", "b": "#c05a14"})


def mumia():
    B, B2, CY = ("#efe4c4", .8), ("#cdb98c", .8), ("#4af0e0", .3)
    def wraps(d, zs, r, seed=0, w=3.4):
        for i, z in enumerate(zs):
            torus(d, (0, 0, z), (r, r * 1.04, w), (B, B2)[(i + seed) % 2], R("X", (14, -10, 7)[i % 3]) @ R("Y", (-8, 10, 4)[i % 3]))
    def sk(d, g):
        for i, (r, z, c) in enumerate(((14, -7.5, "#cdb98c"), (14.4, -5, "#efe4c4"), (12.6, -1.6, "#cdb98c"))):
            d.frill(6.6, z, 6.6, r, M((c, .8)), 6 + i, .1, g["phase"] + i, g["sway"])
        wraps(d, (6, 3.4), 7.2)
        h = g["hair"]
        d.chain([(-7, -4, 5), (-14 - h * 4, -7, 1), (-20 - h * 9, -6, -4 + h * 6), (-25 - h * 12, -9, -3 + h * 9)], [1.8, 2.2, 2.2, 1.6], M(B))
    def ch(d, g):
        wraps(d, (0, -3.4, -6.8, -10), 6.8, 1, 4)
        ball(d, (8.4, -1, -4), (1.6, 3.6, 2.8), GOLD2); ball(d, (9.6, -1, -4), (1.2, 1.8, 1.8), CY)
        for s in (-1, 1):
            d.cap((8.2, -1 + s * 3, -4), (7, -1 + s * 7, -1.4), 1.4, .6, M(GOLD2))
    def hd(d, g):
        ball(d, (-4, 0, 3.6), (19.8, 20.4, 19), B)
        for i, (z, t, x) in enumerate(((14.5, 14, -3), (10, -12, -3.6), (5, 8, -4), (-1, -9, -6), (-7, 6, -8), (18.5, -6, -4))):
            r = 19.6 * max(.2, 1 - ((z - 3.6) / 20) ** 2) ** .5
            torus(d, (x, 0, z), (r, r * 1.04, 9), (B2, B)[i % 2], R("X", t) @ R("Y", -10 if z > 0 else 26))
        h = g["hair"]
        for y, z, k in ((-6, 6, 1), (8, 1, .8)):
            d.chain([(-20, y, z), (-27 - h * 6, y - 2, z - 6), (-31 - h * 13, y + 1, z - 15 + h * 9), (-37 - h * 14, y - 2, z - 19 + h * 14)], [2.4, 3, 2.8, 1.6], M(B))
        ball(d, (13.6, 0, 11.4), (2, 3.6, 3.2), GOLD2); ball(d, (15.2, 0, 11.4), (1.4, 1.9, 1.9), CY)
    return dict(skin=("#d8c8a0", .6), hair=(("#4a3a6c", .5), ("#6a549a", .5)), top=B, sleeve=B, collar=B2, hand=B, tights=B, shoe=B2, shoe_w=B, style="", cap=False, locks=False, fringe=True, skirt=sk, chest=ch, head=hd,
                leg=lambda d, l: wraps(d, (2, 5, 8), 3.6), arm=lambda d, l: wraps(d, (3, 6), 3), eyes={"j": "#6afff0", "b": "#1c9a98", "s": "#a8946a", "o": "#b8a47a"})


def noiva():
    F1, F2, F3 = ("#dff0ff", .5), ("#a8ccf0", .5), ("#7a9cd8", .5)
    def sk(d, g):
        for i, (r, z, c) in enumerate(((21, -16.5, "#6a88c8"), (20, -14, "#a8ccf0"), (17, -9, "#dff0ff"), (13.4, -3.4, "#a8ccf0"))):
            d.frill(6.6, z, 6.6, r, M((c, .5)), 10 - i, .15, g["phase"] + i * 1.3, g["sway"] * 1.4)
        ball(d, (0, 0, 6.4), (7.2, 7.4, 2), F3)
        flower(d, (7.2, -3.4, 6.4), 2.2, ("#5a7ae8", .5), F1, R("Z", -20))
    def ch(d, g):
        for i in range(7):
            a = radians(-80 + i * 27); ball(d, (cos(a) * 6.8, sin(a) * 7.4, -.4), (2.2, 2.2, 1.9), F2)
        heart(d, (7.6, -1, -5), 2.8, ("#5a7ae8", .4))
        shoulders(d, F1, 5, 8, -2)
    def bk(d, g): pass
    def hd(d, g):
        keep = d.m.copy()
        d.m = d.m @ T(-6, 0, 16)
        cape(d, dict(g, hair=g["hair"] * 1.1 + .1), F1, 17, 56, 3, F2, 1.35, 3, 5)                                # véu
        d.m = keep
        ball(d, (-5, 0, 8), (18.6, 19.6, 15), F1)
        for i, a in enumerate((-108, -78, -48, -18, 12, 42)):
            q = radians(a); flower(d, (-3.6 + 17.4 * cos(q), 18 * sin(q), 12.4), 3, (("#5a7ae8", .5), ("#a878ff", .5))[i % 2], F1, R("Z", a) @ R("Y", -30))
    return dict(skin=("#cfe4f8", .5), hair=(("#8aa8d8", .5), ("#bcd8f4", .5)), top=F1, sleeve=[F1, ("#cfe4f8", .5)], collar=("#cfe4f8", .5), tights=F2, shoe=F3, shoe_w=F1, style="medio", skirt=sk, chest=ch, back=bk, head=hd,
                arm=lambda d, l: torus(d, (0, 0, 4), (3, 3, 6), F1), eyes={"j": "#7ad8ff", "b": "#2c6ad0", "c": "#a8a0f0", "q": "#b8b4f8", "s": "#94b4dc", "o": "#a0bce4", "l": "#2c2c5c"})


def frankenstina():
    G = ("#8fd0b0", .6)
    def sk(d, g):
        petals(d, g, 10, 16, -9, (("#5a4a8c", .7), ("#8c3c5c", .7), ("#3c6a7c", .7), ("#b0843c", .7)), 5.6, 6, .8)
        ball(d, (0, 0, 6), (7.6, 7.8, 2.4), BLACK); ball(d, (7.8, 0, 6), (1.3, 2.4, 2.4), SILVER)
    def ch(d, g):
        ball(d, (6, 2.6, -4), (2, 3.6, 4), ("#8c3c5c", .7))
        for z in (-1, -4, -7):
            tube(d, (7.8, -2.4, z), (8.2, 1.2, z), .55, BONE)
        tube(d, (8, -.6, 1), (8, -.6, -9), .6, BONE)
        shoulders(d, ("#3c6a7c", .7), 5, 8.2, -2)
        for s in (-1, 1):                                               # parafusos do pescoço
            tube(d, (0, s * 4, 4), (0, s * 9.4, 4), 1.4, SILVER); ball(d, (0, s * 9.8, 4), (2.6, 1.4, 2.6), SILVER)
    def hd(d, g):
        K, W = ("#2c2440", .4), ("#e8f0ff", .4)
        h = g["hair"]                                                   # cabelo de noiva: torre com raios brancos
        for i, (z, r) in enumerate(((14, 18), (21, 16.4), (28, 14.6), (34, 11.4))):
            ball(d, (-6 - i * 1.6 - h * i * 1.2, 0, z), (r, r * 1.02, 8.6), K)
        for s in (-1, 1):
            q = [(9 - i * 4 - h * i, s * (14.4 - i * .4) + (2.4 if i % 2 else -1.4) * s, 9 + i * 6.4) for i in range(5)]
            d.chain(q, [2.2, 2.6, 2.6, 2.4, 1], M(W))
        tube(d, (11.4, 5, 13.4), (16, 6.6, 6), .7, ("#3c6a5c", .5))
        for t in (.1, .5, .9):
            q = (11.4 + 4.6 * t, 5 + 1.6 * t, 13.6 - 7.4 * t); tube(d, (q[0], q[1] - 2, q[2]), (q[0], q[1] + 2, q[2] + .6), .6, ("#3c6a5c", .5))
    return dict(skin=G, hair=(("#2c2440", .4), ("#4a3a6c", .4)), top=("#5a4a8c", .7), sleeve=[("#3c6a7c", .7), G], collar=G, tights=[("#8c3c5c", .6), ("#5a4a8c", .6)], shoe=BLACK, shoe_w=SILVER, foot=1.15, style="curto", skirt=sk, chest=ch, head=hd,
                leg=boot(4, BLACK, SILVER, 4.6), arm=stripes(("#3c6a5c", .5), (4,), 2.9), eyes={"j": "#ffe05a", "b": "#b8781c", "s": "#5c9c80", "o": "#68a88c"})


def esqueletinha():
    K = ("#2a2440", .5)
    def sk(d, g):
        skirt(d, g, ((17.5, -9, "#2a2440"), (18, -6.6, "#ff5aa0"), (16, -3.4, "#2a2440")), None)
        d.obj(unit("sphere"), T(6.8, 0, 6) @ S(2, 4.4, 2.8), M(BONE))
    def ch(d, g):
        tube(d, (7.4, 0, 1), (7.4, 0, -11), 1.1, BONE)
        for i, z in enumerate((-1, -4.2, -7.4)):                          # costelas
            w = 6 - i * .7
            for s in (-1, 1):
                d.chain([(7.8, 0, z), (7, s * w * .6, z + .4), (4.4, s * w * 1.12, z - .6)], [1.2, 1.15, .9], M(BONE))
        shoulders(d, BONE, 3, 9.4, .4)
    def hd(d, g):
        at = T(-3.4, 0, 6)
        ball(d, (-4, 0, 6.4), (19.6, 20, 17.6), BONE)                       # touca de caveira
        for y in (-9, 6.4):
            n = Vector((.74, y / 22, .56)).normalized()
            q = (-4 + n.x * 19.4, n.y * 20, 6.4 + n.z * 17.4)
            rr = Vector((0, 0, 1)).rotation_difference(n).to_matrix().to_4x4()
            d.obj(unit("sphere"), T(*q) @ rr @ S(4.6, 4.6, 1.2), M(K)); d.obj(unit("sphere"), T(*q) @ rr @ T(0, 0, .8) @ S(1.7, 1.7, 1), M(("#ff5aa0", .4)))
        for i in range(6):
            y = -10 + i * 4
            box(d, (14.4 - abs(y) * .22, y, 11.8), (1.3, 1.6, 1.8), BONE)
        for a, c, z in ((-78, "#ff5aa0", 15), (-104, "#5ad0ff", 13), (-128, "#ffb03a", 12)):
            q = radians(a); flower(d, (-3.4 + 16.6 * cos(q), 17.4 * sin(q), z), 3.3, (c, .5), GOLD2, R("Z", a) @ R("Y", -34))
    bone = lambda d, l: (d.cap((2.6, -1.4, 1.6), (2.6, -1.4, l - 1.4), 1, 1, M(BONE)), ball(d, (2.4, -1.4, l), (2.6, 2.8, 2), BONE), ball(d, (2.6, -1.4, 1.4), (1.8, 2, 1.4), BONE))
    return dict(hair=(("#c83c84", .5), ("#ff6cb0", .5)), top=K, sleeve=K, collar=K, hand=BONE, tights=K, shoe=K, shoe_w=("#ff5aa0", .4), style="marias", tie=("#ff5aa0", .5), fringe=False, skirt=sk, chest=ch, head=hd, leg=bone,
                arm=lambda d, l: d.cap((1.8, -2, 2), (1.8, -2, l - 1), .9, .9, M(BONE)))


def diabinha():
    R1, R2 = ("#e02c3c", .5), ("#8c1430", .5)
    def sk(d, g):
        petals(d, g, 11, 16, -9.5, (("#ff7a2c", .5), R1, ("#c01c38", .5)), 5, 6, .1)
        ball(d, (0, 0, 6), (7.4, 7.6, 2.3), BLACK)
        pts = tail(d, g, R1, None, (2.2, 1.6), 24, 16, None, 2)
        q = pts[-1]
        plate(d, [(-6, 0), (0, 9), (6, 0), (0, 2)], R1, T(q[0] - 1, q[1], q[2]) @ R("Z", -48) @ R("X", 24), 1.6)
    def ch(d, g):
        heart(d, (7.6, -.8, -4.6), 3.8, ("#ffb03a", .4)); shoulders(d, R1, 5, 8, -2)
        torus(d, (0, 0, 2.2), (4.8, 5, 6), BLACK); star(d, (6.4, 0, 1.4), 2.2, GOLD2, R("Z", 90))
    def wing(d):
        def f(at):
            plate(d, [(0, 2), (6, 11), (15, 18), (24, 17), (22, 8), (18, 11), (15, 2), (11, 6), (8, -3), (4, 0)], R2, at, .9)
            for y, z in ((24, 17), (15, 2), (8, -3)):
                d.obj(unit("sphere"), at @ T(0, (y + 5) / 2, (z + 11) / 2) @ S(.1, .1, .1), M(R1))
            e = [at @ Vector(q) for q in ((0, 0, 2), (0, 7, 12), (0, 16, 19), (0, 25, 17))]
            d.chain([tuple(q) for q in e], [1.6, 1.5, 1.3, .7], M(R1))
        return f
    def hd(d, g):
        for s in (-1, 1):
            horn(d, s * 9.4, ("#ffcf5a", .3), 1.15, 5, 16.4)
            torus(d, (5, s * 9.6, 17), (4.2, 4.2, 4), R2)
        torus(d, (-2.4, 0, 8), (18.6, 19.2, 7), BLACK, R("Y", -20))
    return dict(hair=(("#5c1424", .5), ("#9c2434", .5)), top=R1, sleeve=[R1, gd.SKIN], collar=gd.SKIN, tights=BLACK, shoe=R1, shoe_w=GOLD2, style="curto", tie=BLACK, skirt=sk, chest=ch, back=lambda d, g: wings(d, g, wing(d), wing(d)), head=hd,
                arm=lambda d, l: torus(d, (0, 0, 4), (3, 3, 6), BLACK), eyes={"j": "#ffc23a", "b": "#d0481c"}, fang=True)


def lobisomem():
    F, F2, IN = ("#7a6c94", .8), ("#a496bc", .8), ("#ff9cb4", .6)
    def fluff(d, n, r, z, s, m, x=0):
        for i in range(n):
            a = i / n * 2 * pi; d.cap((cos(a) * r * .7 + x, sin(a) * r * .7, z), (cos(a) * (r + s * .4) + x, sin(a) * (r + s * .4), z - s), s * .7, .6, M(m))
    def sk(d, g):
        petals(d, g, 9, 14.6, -7.6, (("#c03c3c", .7), ("#8c2430", .7)), 5.6, 6, .8)
        for z in (2, -3):
            torus(d, (0, 0, z), (8.6 - z * .6, 8.8 - z * .6, 3), ("#3a2c52", .6))
        s = g["sway"]
        pts = [(-6 - 17 * sin(t * 1.9), -5 * sin(t * 2) - s * t, 3 - 4 * sin(t * 3) + 15 * t * t) for t in [i / 5 for i in range(6)]]
        d.chain(pts, [3.4, 5.6, 7, 7, 5.4, 3], M(F)); ball(d, (pts[-1][0] - 1, pts[-1][1], pts[-1][2] + 2), (4, 4, 5), F2)
    def ch(d, g):
        for i in range(8):                                              # pelo no peito
            a = radians(-105 + i * 30); d.cap((cos(a) * 5, sin(a) * 6, 2), (cos(a) * 10, sin(a) * 11, -4.4), 3.6, .7, M(F2 if i % 2 else F))
        shoulders(d, F, 4.8, 8.4, -2)
    def hd(d, g):
        hood(d, F)
        for s in (-1, 1):
            ear(d, s * 12, F, IN, 1.25, -1, 18, 20)
            for k in range(3):
                d.cap((2, s * 18, -2 - k * 5), (0, s * (26 - k * 2), -6 - k * 5), 3.4, .6, M(F2))
        for y in (-5, 0, 5):
            d.cap((9, y, 17), (16, y * 1.4, 12.6), 3.4, .7, M(F2))
        ball(d, (17, 0, 17.6), (2.4, 3, 2), BLACK)
    paw = lambda d, l: fluff(d, 7, 3.6, 5, 4, F2)
    return dict(top=("#c03c3c", .7), sleeve=[("#c03c3c", .7), F], collar=F, hand=F2, tights=F, shoe=F2, shoe_w=BLACK, foot=1.25, style="", cap=False, locks=False, fringe=False, skirt=sk, chest=ch, head=hd, leg=paw, arm=paw, eyes={"j": "#ffd84a", "b": "#b87a1c"}, fang=True)


def vodu():
    BU, YA = ("#d8b07c", .8), ("#e03c5c", .7)
    def sk(d, g):
        skirt(d, g, ((15, -8.5, "#6a3c8c"), (15.4, -6, "#8c5cb4")), ("#4a2c64", .6), .12, 8)
        box(d, (11.4, 3, -1), (1.4, 3.4, 3.4), ("#ffb03a", .7), R("Z", 14) @ R("Y", -36))
        for y in (-7, -3.6):
            box(d, (11, y, -1), (1.3, 1.4, 1.4), ("#5ad0a0", .6), R("Z", -20))
    def ch(d, g):
        heart(d, (7.6, -1.4, -4.6), 4.4, ("#e03c5c", .5))
        tube(d, (8.2, -1, -4), (15, -7, 3), .7, SILVER); ball(d, (15.6, -7.6, 3.6), 2.3, ("#4ab4ff", .3))              # alfinetes
        tube(d, (7.6, .6, -6), (14.6, 5, -9), .6, SILVER); ball(d, (15, 5.4, -9.2), 1.9, ("#ffe14d", .3))
        for z in (0, -9.6):
            for y in (-3, 0, 3):
                tube(d, (7.2, y - .8, z - .8), (7.4, y + .8, z + .8), .5, ("#6a3c2c", .6))
    def hd(d, g):
        for s in (-1, 1):                                               # marias de lã
            for k in range(5):
                a = k * 1.26
                h = g["hair"]
                d.chain([(-2, s * 18, 10), (-2 + 6 * cos(a) - h * 4, s * (25 + 3 * sin(a)), 6 + 5 * sin(a)), (-3 + 8 * cos(a) - h * 9, s * (26 + 4 * sin(a)), -8)], [2.6, 3, 1.8], M(YA if k % 2 else ("#a82448", .7)))
            ball(d, (-1, s * 18.6, 10), (3.6, 3, 3.6), ("#5ad0a0", .5))
        for k in range(7):                                              # franja de lã
            y = -12 + k * 4
            d.chain([(-2, y * .7, 21), (9 - abs(y) * .2, y, 18.4), (15.4 - abs(y) * .3, y * 1.04, 10.4)], [2.8, 2.9, 2.2], M(YA if k % 2 else ("#a82448", .7)))
        tube(d, (1, -9, 20), (0, -14, 33), .8, SILVER); ball(d, (0, -14.4, 34), 3, ("#ffe14d", .3))
    return dict(skin=BU, hair=(("#a82448", .7), ("#e03c5c", .7)), top=("#8c5cb4", .7), sleeve=[("#8c5cb4", .7), BU], collar=BU, tights=[BU, ("#c89a64", .8)], shoe=("#4a2c64", .6), shoe_w=("#5ad0a0", .4), style="", locks=False, fringe=False,
                skirt=sk, chest=ch, head=hd, leg=stripes(("#6a3c2c", .6), (6,), 3.7), arm=stripes(("#6a3c2c", .6), (5,), 3), eyes={"s": "#a87848", "o": "#b08450"}, button=True)


def gata():
    K, PK, PU = ("#332a4a", .5), ("#ff7ab0", .5), ("#7a3cc0", .5)
    def sk(d, g):
        skirt(d, g, ((18, -9.6, "#332a4a"), (19, -7.4, "#6a2ca8"), (17, -4.2, "#a864f0")), PK)
        s = g["sway"]
        pts = [(-6 - 15 * sin(t * 2), -6 * sin(t * 2.4) - s * t, 2 - 5 * sin(t * 3) + 30 * t * t - 7 * t ** 6) for t in [i / 7 for i in range(8)]]
        d.chain(pts, [2.6, 2.8, 2.8, 2.8, 2.8, 2.8, 2.7, 2.4], M(K)); ball(d, pts[-1], 3.2, PK)
    def ch(d, g):
        torus(d, (0, 0, 2), (5.4, 5.6, 7), PK); ball(d, (7, 0, .2), 2.9, GOLD2); ball(d, (9.2, 0, -.8), (.8, 1.8, .7), BLACK)
        for y in (-3.2, 0, 3.2):
            ball(d, (6.6, y, -5), (1.2, 1.3, 1.3), ("#c89cff", .4))
        shoulders(d, PU, 5, 8, -2)
    def hd(d, g):
        hood(d, K)
        for s in (-1, 1):
            ear(d, s * 11.6, K, PK, 1.3, 0, 18.4, 14)
            for k in (-1, 0, 1):
                d.cap((9, s * 17.6, 1 + k * 1.4), (10, s * 26, 2 + k * 4), .7, .5, M(("#f6f2ff", .4)))
        plate(d, [(4 * cos(t), 4 * sin(t)) for t in [i / 9 * 5 + 1 for i in range(10)]], GOLD2, T(13.6, -4, 17.4) @ R("Z", -18) @ R("Y", -34), 1)
    return dict(top=PU, sleeve=K, collar=K, hand=K, tights=K, shoe=K, shoe_w=PK, foot=1.1, style="", cap=False, locks=True, skirt=sk, chest=ch, head=hd, arm=lambda d, l: torus(d, (0, 0, 4), (3.2, 3.2, 5), PK),
                eyes={"j": "#7aff9a", "b": "#1c9a5c"}, fang=True)


def medusa():
    S1, S2 = ("#3c9c5c", .5), ("#7ad05a", .5)
    W = ("#f4ecff", .6)
    def sk(d, g):
        skirt(d, g, ((18.5, -15, "#b8a0e0"), (17, -12.6, "#f4ecff")), GOLD2, .12, 8)
        d.chain([(5, -7, 5), (9, -10, -3), (8 + g["sway"], -13, -11)], [2, 3, 2.6], M(("#7a3cc0", .5)))
        for i in range(10):
            a = i / 10 * 2 * pi; ball(d, (cos(a) * 15.6 + g["sway"] * .8, sin(a) * 15.6, -10.6), (1.8, 1.8, 1.6), GOLD2)
    def ch(d, g):
        d.chain([(5, 6.6, 1.4), (7.6, 1, -4), (5, -6.4, -9)], [2.6, 3, 2.6], M(("#7a3cc0", .5)))
        ball(d, (4, 6.6, 1.6), 2.6, GOLD2)
        for i in range(5):
            a = radians(-60 + i * 30); ball(d, (cos(a) * 6, sin(a) * 6.6, 2.4), (1.5, 1.5, 2), GOLD2)
    def hd(d, g):
        h = g["hair"]; ph = g["phase"]
        base = [(-15, 14, 34), (-10, 40, 30), (-2, 62, 26), (2, 100, 24), (4, 128, 24), (-4, 152, 28), (-14, 172, 34)]
        for i, (x, a, ln) in enumerate(base + [(-14, 60, 27), (-14, 118, 27), (6, 80, 20)]):
            q = radians(a); dy, dz = cos(q), sin(q)
            pts = []
            for k in range(7):
                t = k / 6
                w = 3.6 * sin(t * 6 + i * 1.7 + ph) * t
                pts.append((x * (1 - .3 * t) - h * 9 * t * t + w * .4, -dy * (15 + ln * .7 * t) + w * dz, 3 + dz * (13 + ln * .62 * t) + w * dy - 6 * t * t * (1 if a < 40 or a > 140 else 0)))
            m = S1 if i % 2 else S2
            d.chain(pts, [4.4, 4.2, 3.8, 3.4, 3, 2.8, 3], M(m))
            e = Vector(pts[-1]); v = (e - Vector(pts[-2])).normalized()
            ball(d, tuple(e + v * 1.4), (3.7, 3.7, 3.3), m)
            ball(d, (e.x + 2.8, e.y - 2, e.z + 1.6), 1.15, ("#ffe14d", .2)); ball(d, tuple(e + v * 5), (.9, .9, .9), ("#ff4a6e", .3))
        torus(d, (-2.6, 0, 9), (18.4, 19, 8), GOLD2, R("Y", -18)); ball(d, (15.4, 0, 13), (1.8, 2.6, 2.6), ("#e03c8c", .2))
    return dict(skin=("#c4e0b0", .6), hair=(S1, S2), top=W, sleeve=("#c4e0b0", .6), collar=("#c4e0b0", .6), tights=("#c4e0b0", .6), shoe=GOLD2, shoe_w=("#e03c8c", .3), style="", skirt=sk, chest=ch, head=hd,
                leg=stripes(GOLD2, (3, 6), 3.6), arm=lambda d, l: (torus(d, (0, 0, 4), (3, 3, 5), GOLD2)), eyes={"j": "#ffe14d", "b": "#c08a1c", "s": "#86a86c", "o": "#94b47a"})


def aranha():
    K, V = ("#2e2444", .5), ("#8a48d0", .5)
    def sk(d, g):
        skirt(d, g, ((20, -13.5, "#2e2444"), (19, -11, "#5a2c94"), (15, -5, "#2e2444")), V, .11, 8)
        for i in range(8):                                              # fios de teia
            a = i / 8 * 2 * pi + .2
            d.chain([(cos(a) * r + g["sway"] * k, sin(a) * r, z) for r, z, k in ((7.6, 4.6, 0), (13.6, -2, .3), (17.4, -8, .8))], [.7, .7, .7], M(("#e8dcff", .5)))
        for r, z in ((14, -2.6), (17.6, -8)):
            torus(d, (g["sway"] * .4, 0, z), (r, r, 2.4), ("#e8dcff", .5))
    def ch(d, g):
        d.obj(unit("sphere"), T(8, 0, -5) @ S(1.5, 2.8, 3.6), M(("#e02c5c", .3))); ball(d, (8.2, 0, -1.4), (1.4, 1.8, 1.6), ("#e02c5c", .3))
        for s in (-1, 1):
            for k in (-1, 0, 1):
                d.chain([(8, s * 1.6, -4 + k), (8, s * 4.6, -3 + k * 3), (6.8, s * 6, -5 + k * 3.6)], [.6, .6, .5], M(("#e02c5c", .3)))
        shoulders(d, V, 5, 8, -2)
    def bk(d, g):
        w = 3 * sin(g["phase"] * 2) + 5 * min(max(g["hair"], 0), 1)
        for s in (-1, 1):
            for i, (a, ln, dn) in enumerate(((62, 34, 26), (38, 36, 30), (14, 33, 30), (-10, 27, 20))):
                q = radians(a + w)
                k1 = (-14 - i, s * (3 + ln * cos(q)), -4 + ln * sin(q))
                k2 = (-12 - i, s * (3 + ln * cos(q) + 13), -4 + ln * sin(q) - dn * .75)
                d.cap((-9, s * 3, -4), k1, 2.8, 2.4, M(V)); ball(d, k1, 3.3, ("#c08cff", .5)); d.cap(k1, k2, 2.3, .7, M(V))
    def hd(d, g):
        torus(d, (-2.6, 0, 11), (17.4, 18, 7), SILVER, R("Y", -14))
        for y, h_ in ((-9, 6), (-4.6, 9), (0, 13), (4.6, 9), (9, 6)):
            d.cap((13.6 - abs(y) * .4, y, 14.4), (12.6 - abs(y) * .4, y * 1.1, 15.4 + h_), 1.5, .5, M(SILVER))
        ball(d, (14.6, 0, 17), (2, 2.8, 3), ("#e02c5c", .2))
    return dict(skin=("#ecd8f0", .5), hair=(("#a89cd0", .5), ("#d8d0f4", .5)), top=K, sleeve=[V, K], collar=("#ecd8f0", .5), hand=("#ecd8f0", .5), tights=K, shoe=V, shoe_w=("#e02c5c", .3), style="longo", skirt=sk, chest=ch, back=bk, head=hd,
                eyes={"j": "#e07aff", "b": "#7a2cc0", "s": "#c8a0cc", "o": "#c090c0"})


def polvo():
    P, P2, TE = ("#3c5cc8", .4), ("#6a94f4", .4), ("#4af0d8", .3)
    def tent(d, pts, rad, side):
        d.chain(pts, rad, M(P))
        for i in range(1, len(pts) - 1):
            ball(d, (pts[i][0] + side[0] * rad[i] * .8, pts[i][1] + side[1] * rad[i] * .8, pts[i][2] + side[2] * rad[i]), rad[i] * .44, ("#ffb0d8", .4))
    def sk(d, g):
        for i in range(8):
            a = i / 8 * 2 * pi + .35
            c_, s_ = cos(a), sin(a)
            w = 2.4 * sin(g["phase"] + i * 1.6)
            pts = [(c_ * r + g["sway"] * k + s_ * w * k, s_ * r - c_ * w * k, z) for r, z, k in ((6, 6, 0), (11, 1, .2), (14, -5, .5), (17.4, -9.6, .8), (21.4, -9.4, 1), (22.4, -5.4, 1.1))]
            tent(d, pts, [3.8, 4, 3.6, 3, 2.2, 1.3], (c_ * .8, s_ * .8, .1))
        ball(d, (0, 0, 6.4), (7.2, 7.4, 2), TE)
    def ch(d, g):
        for i in range(6):
            a = radians(-80 + i * 32); ball(d, (cos(a) * 6.8, sin(a) * 7.4, 0), (2.2, 2.2, 2), P2)
        star(d, (7.8, -.6, -5.6), 3.2, TE, R("Z", 90))
    def hd(d, g):
        h = g["hair"]
        ball(d, (-6 - h * 2, 0, 15), (19.6, 19.8, 17.4), P)                   # cabeça do polvo como touca
        ball(d, (-3.4, 0, 4), (19.4, 20, 16.6), P)
        for y, z in ((-8, 21), (8, 21)):
            n = Vector((.82, y / 20, .42)).normalized(); q = (-6 + n.x * 19.4 - h * 2, n.y * 19.6, 15 + n.z * 17)
            ball(d, q, (3.4, 4.4, 4.8), ("#fffbe8", .3)); ball(d, (q[0] + 2.6, q[1] - .4, q[2]), (1.6, 2.2, 2.8), BLACK); ball(d, (q[0] + 3.8, q[1] - 1.2, q[2] + 1.4), .9, ("#ffffff", .2))
        for x, y, z in ((-9, -18, 20), (-2, -17.4, 25), (-14, -13, 27), (-3, -4, 31.6)):
            ball(d, (x - h * 2, y, z), (2.4, 2, 2.4), P2)
        for s in (-1, 1):
            for k, x in enumerate((4, -6)):
                pts = [(x + (1 - t) * 2 - h * 9 * t, s * (18.6 + 5 * sin(t * 2.4)), 2 - 25 * t - k * 3 + 6 * max(0, t - .75) * 4) for t in (0, .25, .5, .75, 1)]
                tent(d, pts, [4.4, 4, 3.4, 2.6, 1.5], (.3, s * .9, 0))
    return dict(hair=(("#2c3c8c", .4), ("#4a64c0", .4)), top=P2, sleeve=[P2, P], collar=P, hand=gd.SKIN, tights=("#2c3c8c", .5), shoe=TE, shoe_w=("#ffb0d8", .4), style="", cap=False, locks=False, skirt=sk, chest=ch, head=hd,
                arm=lambda d, l: [ball(d, (2.6, -1.4, 3 + k * 3), 1.1, ("#ffb0d8", .4)) for k in range(2)], eyes={"j": "#5afff0", "b": "#1c8ac0"})


def ceifadora():
    K, K2, PK, W = ("#352c50", .6), ("#5a4a80", .6), ("#ff6ca8", .5), ("#fff4f8", .5)
    def sk(d, g):
        d.frill(6.8, -13.5, 6.6, 17.4, M(K), 9, .16, g["phase"], g["sway"])
        for i, (r, z, c) in enumerate(((14.6, -4, "#ff6ca8"), (13, -1.4, "#fff4f8"))):
            d.frill(6.8, z, 6.8, r, M((c, .6)), 10, .12, g["phase"] + i, g["sway"] * .6)
        ball(d, (0, 0, 6.4), (7.6, 7.8, 2), PK)
        for i, (y, c) in enumerate(((-9, "#5ad8ff"), (-3, "#ffe14d"), (3, "#7ae06a"))):                          # balas penduradas
            a = R("Z", y * 5) @ T(11.4, 0, 1.6 - (i % 2) * 2)
            d.obj(unit("sphere"), a @ S(2.4, 2.8, 2.4), M((c, .3)))
            for s in (-1, 1):
                d.obj(unit("cone"), a @ T(0, s * 5.4, 0) @ R("X", 90 * s) @ S(1.2, 2, 3), M((c, .3)))
    def ch(d, g):
        heart(d, (7.8, 0, -.4), 3.2, PK)
        for z in (-5, -8.6):
            ball(d, (7.2, 0, z), 1.3, W)
        shoulders(d, K, 5.4, 8.4, -2)
    def hd(d, g):
        hood(d, K)
        d.chain([(-14, 0, 17), (-22, 0, 20), (-30, 1, 16), (-34, 1, 8)], [10, 7, 4.4, 1.4], M(K))                   # ponta do capuz
        ball(d, (-34, 1, 6), 3.4, PK)
        for i in range(9):                                              # borda de bengala doce
            a = radians(-12 + i * 25.5)
            ball(d, (9.6 - 2.4 * abs(cos(a)), -17.4 * cos(a), 1.6 + 15.4 * sin(a)), (3.4, 3.8, 3.8), (W, PK)[i % 2])
        at = T(3.6, -16.6, 17.6) @ R("Z", -58) @ R("Y", -22)                                                 # máscara de caveira de lado
        d.obj(unit("sphere"), at @ S(2.6, 6.8, 6.2), M(W)); d.obj(unit("box"), at @ T(.6, 0, -5.4) @ S(2, 4, 2.6), M(W))
        for y in (-2.8, 2.8):
            d.obj(unit("sphere"), at @ T(2.4, y, .4) @ S(1.1, 1.9, 2.2), M(K))
        heart(d, tuple(at @ Vector((2.8, 0, 3.8))), 1.5, PK, R("Z", -58))
    return dict(hair=(("#d870a8", .5), ("#ffb0d0", .5)), top=K2, sleeve=[K, K], collar=K, tights=W, shoe=K, shoe_w=PK, style="", cap=False, locks=True, fringe=False, skirt=sk, chest=ch, back=lambda d, g: cape(d, g, K, 14, 40, 2, K2, 1.6, 3, 7), head=hd,
                armr=(4.4, 4.6, 5), leg=stripes(PK, (2.4, 5.4, 8.4), 3.9), eyes={"j": "#ffb0e0", "b": "#c0408c"})


# Ordem da loja. id: (nome na tela, função)
NORMAIS = [("bailarina", bailarina), ("astronauta", astronauta), ("cavaleira", cavaleira), ("rainha", rainha), ("elfa", elfa), ("borboleta", borboleta), ("sereia", sereia), ("heroina", heroina),
           ("pirata", pirata), ("fada", fada), ("joaninha", joaninha), ("bombeira", bombeira), ("unicornio", unicornio), ("doutora", doutora), ("dinossaura", dinossaura)]
SOMBRIAS = [("zumbizinha", zumbizinha), ("vampirinha", vampirinha), ("abobora", abobora), ("mumia", mumia), ("noiva", noiva), ("frankenstina", frankenstina), ("esqueletinha", esqueletinha), ("diabinha", diabinha),
            ("lobisomem", lobisomem), ("vodu", vodu), ("gata", gata), ("medusa", medusa), ("aranha", aranha), ("polvo", polvo), ("ceifadora", ceifadora)]
ROUPAS = dict(NORMAIS + SOMBRIAS)


def vestir(nome):
    """Troca a roupa do boneco. None volta ao vestido rosa."""
    gd.LOOK.clear()
    if nome:
        gd.LOOK.update(ROUPAS[nome]())
