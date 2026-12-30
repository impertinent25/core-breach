"""As seis armas novas da loja, modeladas em 3D no Blender. Cada função desenha a arma a partir da mão:
ang é o ângulo do cabo no plano de lado (0 = para baixo, 90 = para a frente) e s é o tamanho.
d.g traz a pose: opn abre a sombrinha, curl e rlen moldam a corda, rock balança as cordas da guitarra."""
from math import sin, cos, pi, radians
import gen_dolls as gd
from gen_dolls import M
from toon3d import *
from roupas import plate, heart, BONE, BLACK, GOLD2, SILVER

VIO, VIO2, PINK2 = ("#8a4ae0", .4), ("#4c2c84", .5), ("#ff7ab8", .4)
LUA, LUA2 = ("#ffe88a", .3), ("#fff8d8", .2)
FANT, FANT2 = ("#e8f6ff", .4), ("#8adcff", .3)
ABOB, ABOB2, FOLHA, FOGO = ("#ff8c28", .4), ("#d8601a", .5), ("#5cb84a", .5), ("#fff27a", .2)


def axis(hand, ang, s, y):
    """Devolve p(u, v, w): u anda pelo cabo, v é para cima do cabo e w é na largura."""
    a = radians(ang)
    ux, uz = sin(a), -cos(a)
    return lambda u, v=0.0, w=0.0: (hand[0] + (ux * u - uz * v) * s, hand[1] + y + w * s, hand[2] + (uz * u + ux * v) * s)


def frame(hand, ang, s, y):
    """Matriz com +X no cabo, -Y para a câmera e +Z para cima do cabo."""
    return T(hand[0], hand[1] + y, hand[2]) @ R("Y", 90 - ang) @ S(s, s, s)


def pata(d, hand, ang, s=1.0, y=0.0):
    """Pata de monstro de pelúcia: peluda, almofadas rosa e três garras."""
    f = frame(hand, ang, s, y)
    def o(k, m, q): d.obj(unit(k), f @ q, M(m))
    F1, F2 = ("#7a54d8", .8), ("#b08cff", .8)
    for i in range(7):                                                        # punho peludo
        a = i / 7 * 2 * pi
        o("cone", F2, T(0, cos(a) * 4, sin(a) * 4) @ R("X", -degrees(a) + 90) @ R("Y", -62) @ S(3, 3, 8))
    o("sphere", F1, T(4.5, 0, 0) @ S(8.4, 7.6, 7.6))
    for w in (-4.6, 0, 4.6):
        o("sphere", F1, T(10.6 - abs(w) * .25, w, 1.4) @ S(4, 3.2, 3.8))
        o("cone", BONE, T(13 - abs(w) * .25, w, 2) @ R("Y", 100) @ S(2.2, 2.2, 8.4))
    o("sphere", PINK2, T(5, -1.6, -6.2) @ S(3.8, 3.4, 2.2))                    # almofada
    o("sphere", PINK2, T(4.4, -7, -1.4) @ S(2.8, 1.4, 2.6))
    for v in (-2.4, .6, 3.4):
        o("sphere", PINK2, T(9.4, -5.6, v) @ S(1.2, .9, 1.1))


def degrees(a): return a * 180 / pi


def patas_costas(d, hand, ang, s=1.0, y=0.0):
    pata(d, (hand[0], hand[1] - 5, hand[2]), ang + 10, s * 1.15, y); pata(d, (hand[0] - 3, hand[1] + 5, hand[2] + 1), ang - 16, s * 1.15, y)


def sombrinha(d, hand, ang, s=1.0, y=0.0):
    """Sombrinha morcego: fechada vira florete, aberta vira escudo de asas."""
    o = max(0.0, min(1.0, d.g.get("opn", 0.0)))
    f = frame(hand, ang, s, y)
    p = axis(hand, ang, s, y)
    d.cap(p(-12), p(44), 1.3 * s, 1.3 * s, M(("#e8e0f8", .3)))                  # haste
    d.chain([p(-12), p(-17, -1), p(-19, -5), p(-16, -8.4), p(-12.6, -7)], [1.9 * s] * 5, M(PINK2))   # cabo em gancho
    R1, tipx = 3.6 + 21 * o, 46.0
    back = 27 - 11 * o                                                          # quanto a barra recua da ponta
    n, rows = 32, []
    for i in range(8):
        t = i / 7
        row = []
        for j in range(n):
            a = j / n * 2 * pi
            sc = abs(sin(a * 4))                                                # oito gomos, recortados como asa de morcego
            r = R1 * (sin(t * pi / 2) if o > .3 else t ** .6) * (1 - .1 * sc * t)
            x = tipx - back * (1 - cos(t * pi / 2) if o > .3 else t) + sc * t ** 4 * (6.4 - 2 * o)
            row.append((x, cos(a) * r, sin(a) * r))
        rows.append(row)
    d.obj(grid_mesh("pano", rows), f, M(VIO))
    if o > .3:
        d.obj(grid_mesh("forro", [[(x - .9, a * .97, b * .97) for x, a, b in r] for r in rows]), f, M(VIO2))
    for j in range(8):                                                          # varetas
        a = j / 8 * 2 * pi
        q = [f @ Vector((x, cos(a) * r, sin(a) * r)) for x, r in ((tipx + .3, .4), (tipx - back * .3, R1 * .72 + .4), (tipx - back, R1 + .5))]
        d.chain([tuple(k) for k in q], [.7 * s, .8 * s, .9 * s], M(PINK2 if j % 2 else VIO2))
        if o > .3:
            d.ell(tuple(q[2]), 1.5 * s, M(GOLD2))
    for w in (-1, 1):                                                           # orelhinhas e olhos do morcego
        k = 2.6 + 4.6 * o
        d.obj(unit("cone"), f @ T(tipx - 3 - 1.5 * o, -1.5 + w * k * .55, k) @ R("Y", 20) @ R("X", -w * 16) @ S(2.4, 2.4, 8), M(VIO2))
        if o <= .3:
            d.ell(p(tipx - 11, 1.2 + w * 1.3, -4), 1 * s, M(FOGO))
        else:
            d.obj(unit("sphere"), f @ T(tipx - 2.4, -9 + 0 * w, w * 5 + 2) @ S(1.4, 2.4, 2.8), M(FOGO))
    d.cap(p(tipx), p(tipx + 6), 1.5 * s, .6 * s, M(GOLD2))


def foice(d, hand, ang, s=1.0, y=0.0):
    """Foice de lua: a lâmina é uma lua crescente que sorri."""
    p = axis(hand, ang, s, y)
    f = frame(hand, ang, s, y)
    d.cap(p(-24), p(34), 1.9 * s, 1.9 * s, M(("#5a3a9c", .5)))
    for u in (-14, -2, 10):
        d.cap(p(u), p(u + 3), 2.4 * s, 2.4 * s, M(PINK2))
    d.ell(p(-25), 3 * s, M(GOLD2))
    n = 22                                                                      # lua crescente no plano de lado, com volume
    out, inn = [], []
    for i in range(n):
        a = radians(-128 + 256 * i / (n - 1))
        out.append((cos(a) * 21, sin(a) * 21))
        b = radians(-104 + 208 * i / (n - 1))
        inn.append((cos(b) * 16.6 - 8.6, sin(b) * 17))
    v, fc = [], []
    for (ax, az), (bx, bz) in zip(out, inn):
        mx, mz = (ax + bx) / 2, (az + bz) / 2
        v += [(ax, 0, az), (mx, -2.6, mz), (bx, 0, bz), (mx, 2.6, mz)]
    for i in range(n - 1):
        for k in range(4):
            fc.append((i * 4 + k, i * 4 + (k + 1) % 4, i * 4 + 4 + (k + 1) % 4, i * 4 + 4 + k))
    m = f @ T(36, 0, 12) @ R("Y", 34)                                           # a barriga da lua fica na ponta; as pontas olham para baixo
    d.obj(mesh_from("lua", v, fc, False), m, M(LUA))
    d.obj(unit("sphere"), m @ T(14.6, -2.6, 5) @ S(1.3, .9, 1.7), M(BLACK)); d.obj(unit("sphere"), m @ T(14.6, -2.6, -3) @ S(1.3, .9, 1.7), M(BLACK))
    d.obj(unit("sphere"), m @ T(11.8, -2.6, 1) @ S(.8, .7, 2), M(("#c0502c", .4)))
    d.ell(p(34, 1), 3.6 * s, M(GOLD2))
    h = d.g.get("hair", 0)
    d.chain([p(30, -2), p(27 - h * 4, -9), p(24 - h * 8, -14)], [.7 * s] * 3, M(("#e8e0f8", .4)))     # estrelinha pendurada
    q = p(24 - h * 8, -17)
    d.obj(unit("star"), T(*q) @ S(3.8 * s, 2.4 * s, 3.8 * s), M(LUA2))


def fantasma(d, q, v, s):
    """Fantasminha da ponta da corda. v é a direção em que ele voa."""
    v = v.normalized()
    e = Vector(q) + v * 5 * s
    d.ell(tuple(e), (7.2 * s, 6.6 * s, 7.2 * s), M(FANT))
    for k in (-1, 0, 1):                                                        # barrinha ondulada para trás
        n = Vector((-v.z, 0, v.x))
        a = e - v * 3 * s + n * k * 4 * s
        d.cap(tuple(a), tuple(a - v * (6.4 - abs(k)) * s + n * k * 1.4 * s), 3 * s, 1 * s, M(FANT2 if k else FANT))
    for dx in (-2.4, 2.8):
        d.ell((e.x + dx * s + .8, e.y - 6.4 * s, e.z + 1.2 * s), (1.4 * s, .9 * s, 2 * s), M(BLACK))
    d.ell((e.x + .9 * s, e.y - 6.6 * s, e.z - 2.4 * s), (1.5 * s, .8 * s, 1.2 * s), M(("#ff7ab8", .4)))
    for dx in (-4.6, 5.2):
        d.ell((e.x + dx * s, e.y - 5.2 * s, e.z - 1.2 * s), (1.3 * s, .8 * s, .8 * s), M(PINK2))


def corda(d, hand, ang, s=1.0, y=0.0):
    """Corda de pular com um fantasminha na ponta."""
    g = d.g
    p = axis(hand, ang, s, y)
    d.cap(p(-7), p(7), 2.7 * s, 2.3 * s, M(PINK2)); d.cap(p(-8), p(-6), 3.2 * s, 3.2 * s, M(GOLD2)); d.cap(p(6), p(8), 2.8 * s, 2.8 * s, M(GOLD2))
    ln, curl, wav = 66 * g.get("rlen", 1.0), g.get("curl", 0.0), g.get("wav", 3.0)
    n = 13
    q = Vector(p(8)); pts = [q.copy()]
    for i in range(n):
        t = i / (n - 1)
        a = radians(ang + curl * t + wav * 6 * sin(t * 7 + g.get("phase", 0)) * (1 - t * .5))
        q = q + Vector((sin(a), 0, -cos(a))) * ln / n
        q.z = max(q.z, 4)
        pts.append(q.copy())
    for i in range(n):
        d.cap(tuple(pts[i]), tuple(pts[i + 1]), 1.7, 1.7, M(FANT2 if i % 2 else VIO))
    fantasma(d, pts[-1], pts[-1] - pts[-2] if (pts[-1] - pts[-2]).length > .1 else Vector((1, 0, 0)), 1.05)


def pular(d, e1, e2, ang):
    """A corda inteira girando em volta dela, presa nas duas mãos."""
    a, b = Vector(e1), Vector(e2)
    k = radians(ang)
    v = Vector((sin(k), 0, -cos(k)))
    pts = []
    for i in range(15):
        t = i / 14
        q = a.lerp(b, t) + v * 47 * sin(t * pi) ** .7 + Vector((0, (t - .5) * 26 * sin(t * pi), 0))
        q.z = max(q.z, 1.6)
        pts.append(q)
    for i in range(14):
        d.cap(tuple(pts[i]), tuple(pts[i + 1]), 1.8, 1.8, M(FANT2 if i % 2 else VIO))
    for q, w in ((a, pts[1] - a), (b, pts[13] - b)):
        w = w.normalized(); d.cap(tuple(q - w * 5), tuple(q + w * 6), 2.7, 2.3, M(PINK2))
    fantasma(d, pts[7], Vector((v.z, 0, -v.x)), .9)


def corda_costas(d, hand, ang, s=1.0, y=0.0):
    p = axis(hand, ang, s, y)
    for r, w in ((10, -2), (8.6, 0), (10.6, 2)):
        c = [p(10 + cos(t) * r * 1.15, sin(t) * r, w) for t in [i / 14 * 2 * pi for i in range(15)]]
        for i in range(14):
            d.cap(c[i], c[i + 1], 1.6 * s, 1.6 * s, M(FANT2 if i % 2 else VIO))
    d.cap(p(-8, 4), p(4, 6), 2.6 * s, 2.3 * s, M(PINK2))
    fantasma(d, p(18, -2, -4), Vector((sin(radians(ang)), 0, -cos(radians(ang)))), s)


def varinha(d, hand, ang, s=1.0, y=0.0):
    """Varinha de abóbora, com a carinha acesa."""
    p = axis(hand, ang, s, y)
    f = frame(hand, ang, s, y)
    d.chain([p(-11), p(0, 1), p(9, -1), p(18)], [1.5 * s, 1.9 * s, 1.7 * s, 1.6 * s], M(("#7a4a2c", .5)))
    d.ell(p(-12), 2.4 * s, M(VIO))
    for i, (u, v) in enumerate(((12, 2.6), (15, -2.8))):
        d.cap(p(u), p(u + 4, v * 1.7), 1.7 * s, .5 * s, M(FOLHA))
    c = f @ T(27, 0, 0)
    for i in range(8):
        a = i / 8 * 2 * pi
        d.obj(unit("sphere"), c @ T(0, cos(a) * 4.6, sin(a) * 4.6) @ R("X", 0) @ S(7.4, 5.4, 5.4), M(ABOB if i % 2 else ABOB2))
    for u, v in ((3, 2.6), (3, -2.6)):                                          # olhos e sorriso acesos
        d.obj(unit("cone"), c @ T(u - 1.4, -8.6, v) @ R("Y", 90) @ S(1.9, 1.7, 3.2), M(FOGO))
    d.obj(unit("sphere"), c @ T(-3, -8.8, 0) @ S(1.4, 1.5, 4), M(FOGO))
    d.cap(tuple(c @ Vector((7, 0, 0))), tuple(c @ Vector((11, 0, 2.4))), 1.7 * s, 1.1 * s, M(FOLHA))
    d.obj(unit("star"), c @ T(15.4, 0, 1) @ R("Y", 90) @ S(5, 3, 5), M(LUA2))


def guitarra(d, hand, ang, s=1.0, y=0.0):
    """Guitarra de osso: corpo de caveirinha roxa e braço de osso. O corpo bate; a mão fica no braço."""
    f = frame(hand, ang, s, y)
    p = axis(hand, ang, s, y)
    d.cap(p(-20), p(26), 2.1 * s, 2.3 * s, M(BONE))                             # braço
    for u in range(-16, 22, 6):
        d.cap(p(u, 2, -1.2), p(u, -2, -1.2), .9 * s, .9 * s, M(("#c8b48c", .5)))
    for v in (-2.6, 2.6):                                                       # ponta de osso: cabeça da guitarra
        d.ell(p(-23, v), (4 * s, 3 * s, 4 * s), M(BONE))
    for v in (-5.4, 5.4):
        d.ell(p(-22, v), 1.4 * s, M(GOLD2))
    body = f @ T(35, 0, 0)
    d.obj(unit("sphere"), body @ T(3, 0, 0) @ S(11.5, 5, 13), M(VIO))            # corpo
    d.obj(unit("sphere"), body @ T(-5, 0, 7) @ S(8, 4.4, 6), M(VIO)); d.obj(unit("sphere"), body @ T(-5, 0, -7) @ S(8, 4.4, 6), M(VIO))
    for v in (1, -1):                                                           # chifrinhos
        q = [tuple(body @ Vector(k)) for k in ((-8, 0, v * 9), (-14, 0, v * 12.4), (-18.6, 0, v * 11.4))]
        d.chain(q, [3.8 * s, 2.6 * s, .7 * s], M(PINK2))
    d.obj(unit("sphere"), body @ T(3.4, -3.4, 0) @ S(7.4, 3.2, 8.4), M(BONE))     # caveirinha na frente
    d.obj(unit("box"), body @ T(9.4, -3.4, 0) @ S(3.4, 2.6, 4.6), M(BONE))
    for v in (-3.4, 3.4):
        d.obj(unit("sphere"), body @ T(3, -6.2, v) @ S(2.4, 1.2, 2.2), M(BLACK)); d.obj(unit("sphere"), body @ T(2.6, -7, v + .4) @ S(.9, .8, .9), M(PINK2))
    for v in (-1.7, 1.7):
        d.obj(unit("box"), body @ T(11.4, -5.8, v) @ S(1.8, .7, .6), M(BLACK))
    w = d.g.get("rock", 0.0)
    for v in (-1, 1):
        q = [tuple(body @ Vector((u, -5.6 - .3 * abs(sin(i)), v * 1.2 + w * sin(i * 2.2)))) for i, u in enumerate((-36, -26, -16, -6))]
        d.chain(q, [.45 * s] * 4, M(GOLD2))


gd.ITEMS.update(pata=pata, sombrinha=sombrinha, foice=foice, corda=corda, varinha=varinha, guitarra=guitarra)
gd.pular = pular
# Na ordem da folha: como cada arma aparece presa nas costas. (função, tamanho, recuo no cabo)
COSTAS = [("martelo", gd.mallet, .72), ("patas", patas_costas, .8), ("sombrinha", sombrinha, .8), ("foice", foice, .74), ("corda", corda_costas, .84), ("varinha", varinha, .9), ("guitarra", guitarra, .8)]
