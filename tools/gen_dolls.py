"""Personagens da fase 1 em 3D, renderizados como folhas de sprites.
Uso: python3 gen_dolls.py [isis flor bocejo ...]   (sem nomes, gera todos)"""
import json, os, sys
from math import sin, cos, pi, radians
from PIL import Image
from toon3d import *

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "sprites")
SKIN, SKIN_Z = ("#ffd3b4", .5, .06), ("#9fd08a", .55)
HAIR = ("#4a1c10", .45, 0, .12)
WHITE, BLACK = ("#ffffff", .25, .12), ("#1c1018", .25)
PINK, ROSE, DEEP = ("#f7a3bd", .45), ("#ffcfcf", .7), ("#e86f95", .5)
CREAM = ("#fff3e8", .7)
# Peças de roupa: a mesma cor com um número a menos ou a mais no fim. O desenho sai igual, mas a
# folha de peças (sheets32.py) sabe a qual peça cada pixel pertence, para o jogo trocar a roupa.
BOW_A, BOW_B = ("#f7a3be", .45), ("#e86f94", .5)          # laço
WAIST, SPARK = ("#e86f96", .5), ("#fffffe", .1, 1.2)      # cintura e brilhos do vestido
SLEEVE, TIGHTS = ("#fff3e9", .7), ("#fff3e7", .7)          # mangas e meia-calça
SHOE, SHOE_W = ("#e86f97", .5), ("#fffffd", .25, .12)      # sapatos
F_BOW_A, F_BOW_B, F_EAR = ("#f7a3bc", .45), ("#e86f93", .5), ("#f7a3bb", .45)   # lacinho e orelhas da Maria Flor
F_PAW, F_COLLAR, F_TAG = ("#f3f1f4", .85), ("#f7a3ba", .45), ("#ffc23e", .3, 0, .3)
RED, GOLD, WOOD = ("#e23b4e", .3, 0, .5), ("#ffc23d", .3, 0, .3), ("#c98a4b", .55)


def M(t): return mat(*t)


def pol(p, ang, l, y=0.0):
    """No plano de lado: 0 = para baixo, positivo = para a frente."""
    return (p[0] + sin(radians(ang)) * l, p[1] + y, p[2] - cos(radians(ang)) * l)


def limb(d, p, a0, a1, l0, l1, r, m0, m1=None, y=0.0):
    k = pol(p, a0, l0, y * .5)
    e = pol(k, a1, l1, y * .5)
    d.cap(p, k, r[0], r[1], M(m0))
    d.cap(k, e, r[1], r[2], M(m1 or m0))
    return e


def mark(d, kind, r, mood, mouth=0.0):
    """Anota onde ficam olhos e boca; o rosto é posto à mão depois, em pixels (ver faces.py)."""
    pts = [(d.base @ d.m @ on(az, el, *r)) for az, el in ((-27, -2), (27, -2), (3, -27))]
    d.base_faces.append((kind, mood, mouth, [(m.translation.copy(), m.to_3x3().col[0].normalized()) for m in pts]))


class at_head:
    """Desenha dentro do referencial da cabeça, inclinado por tilt."""
    def __init__(self, d, pos, tilt, turn=0.0, size=1.0):
        self.d, self.keep, self.m = d, d.m.copy(), T(*pos) @ R("Y", tilt) @ R("Z", turn - 24) @ S(size, size, size)
    def __enter__(self):
        self.d.m = self.d.m @ self.m
    def __exit__(self, *a):
        self.d.m = self.keep


def on(az, el, rx, ry, rz, push=0.0):
    """Matriz que cola algo na superfície do rosto. az > 0 vai para o lado longe da câmera."""
    a, e = radians(az), radians(el)
    n = Vector((cos(e) * cos(a), cos(e) * sin(a), sin(e)))
    p = Vector((n.x * rx, n.y * ry, n.z * rz)) + n * push
    return T(*p) @ R("Z", az) @ R("Y", -el)


def face_bit(d, az, el, r, size, material, push=0.0, spin=0.0, kind="sphere"):
    """size = (espessura, largura, altura)"""
    d.obj(unit(kind), on(az, el, *r, push) @ R("X", spin) @ S(*size), M(material))


def eyes(d, r, mood="on", az=27, el=-4, s=1.0, iris="#a8801c", look=0.0, lash=True, white=WHITE):
    for sgn in (-1, 1):
        a = az * sgn
        if mood in ("blink", "ko", "happy"):
            if mood == "ko":
                for sp in (45, -45):
                    face_bit(d, a, el, r, (.8, 5.2 * s, 1.1 * s), BLACK, .6, sp)
            else:
                k = -1 if mood == "happy" else 1
                for q in (-1, 1):
                    face_bit(d, a + q * 5.5, el - (0 if k > 0 else 2), r, (.7, 3.0 * s, .95 * s), BLACK, .6, q * 26 * k)
            continue
        h = 6.6 if mood != "sleepy" else 4.6
        face_bit(d, a, el, r, (1.3, 5.2 * s, h * s), white, 0)
        ia, ie = a + 3 * look + 2.5, el - .5
        face_bit(d, ia, ie, r, (1.1, 4.1 * s, min(5.5, h - .3) * s), (iris, .2, .15), .85)
        face_bit(d, ia, ie, r, (1.1, 2.5 * s, min(3.5, h - 1) * s), BLACK, 1.3)
        face_bit(d, ia - 4, ie + 6, r, (.8, 1.35 * s, 1.35 * s), ("#ffffff", .2, 1.5), 1.9)
        if mood == "mad":
            face_bit(d, a, el + 15, r, (1.2, 5.4 * s, 1.5 * s), BLACK, .9, 20 * sgn)
        elif lash:
            face_bit(d, a, el + 14.5, r, (1.0, 5.6 * s, 1.1 * s), BLACK, .9, -5 * sgn)
            face_bit(d, a + sgn * 13, el + 12, r, (.9, 2.4 * s, .8 * s), BLACK, .8, -38 * sgn)


# ------------------------------------------------------------------ ISIS
def mallet(d, hand, ang, s=1.0, y=0.0):
    """Marreta do jogo de força do parque."""
    a = radians(ang)
    ux, uz = sin(a), -cos(a)
    def p(u): return (hand[0] + ux * u * s, hand[1] + y, hand[2] + uz * u * s)
    d.cap(p(-13), p(22), 1.7 * s, 1.7 * s, M(WOOD))
    c = p(27)
    rot = R("Y", -ang)                                  # cabeça perpendicular ao cabo
    d.obj(unit("cyl"), T(*c) @ rot @ R("Y", 90) @ T(0, 0, -13 * s) @ S(9 * s, 9 * s, 26 * s), M(RED))
    for q in (-12, 10):
        d.obj(unit("cyl"), T(*c) @ rot @ R("Y", 90) @ T(0, 0, q * s) @ S(9.7 * s, 9.7 * s, 3.4 * s), M(GOLD))
    d.obj(unit("star"), T(*c) @ rot @ T(0, -9.2 * s, 0) @ S(5.5 * s, 3 * s, 5.5 * s), M(("#fff0a0", .3, .4)))


def tube(d, p, q, r, material):
    """Cilindro reto entre dois pontos."""
    p, q = Vector(p), Vector(q)
    rot = Vector((0, 0, 1)).rotation_difference((q - p).normalized()).to_matrix().to_4x4()
    d.obj(unit("cyl"), T(*p) @ rot @ S(r, r, (q - p).length), material)


def syringe(d, hand, ang, s=1.0, y=0.0):
    """Injeção gigante de brinquedo: ponta redonda e suco de fruta colorido dentro."""
    a = radians(ang)
    ux, uz = sin(a), -cos(a)
    def p(u): return (hand[0] + ux * u * s, hand[1] + y, hand[2] + uz * u * s)
    tube(d, p(-24), p(-4), 2.2 * s, mat("#fff3e8", .4))                      # haste do êmbolo
    tube(d, p(-27), p(-23), 8 * s, M(DEEP))
    tube(d, p(-5), p(-2), 10.5 * s, M(PINK))                                 # apoio dos dedos
    tube(d, p(-2), p(38), 7.6 * s, mat("#c8f0ff", .2))                       # corpo transparente
    for u0, u1, c in ((2, 12, "#ff5a8a"), (12, 21, "#ffc23d"), (21, 30, "#7ad85a")):
        tube(d, p(u0), p(u1), 8 * s, mat(c, .3))                             # suco em camadas
    tube(d, p(30), p(33), 8 * s, mat("#fff3e8", .4))
    for u in (6, 16, 26):                                                    # marcas de dose
        d.ell((p(u)[0], hand[1] + y - 8.2 * s, p(u)[2]), (1.2 * s, .8, 1.2 * s), mat("#ffffff", .2))
    d.cap(p(38), p(41), 7.6 * s, 4 * s, M(PINK))
    d.cap(p(41), p(52), 2.6 * s, 2.2 * s, mat("#fff3e8", .4))
    d.ell(p(54), 4.2 * s, M(GOLD))


def pencil(d, hand, ang, s=1.0, y=0.0):
    """Espada de lápis gigante: corpo amarelo sextavado, borracha na base e ponta de grafite."""
    a = radians(ang)
    ux, uz = sin(a), -cos(a)
    def p(u): return (hand[0] + ux * u * s, hand[1] + y, hand[2] + uz * u * s)
    tube(d, p(-16), p(-10), 4.6 * s, mat("#ff8fb0", .5))                     # borracha
    tube(d, p(-10), p(-6), 4.9 * s, M(GOLD))                                 # anel de metal
    tube(d, p(-6), p(40), 4.3 * s, mat("#ffc23d", .35))                      # corpo
    for u in (6, 18, 30):
        tube(d, p(u), p(u + 1.6), 4.5 * s, mat("#e89a1c", .4))
    d.obj(unit("cyl"), T(*p(-3)) @ R("Y", -ang) @ R("Y", 90) @ T(0, 0, -8 * s) @ S(2.2 * s, 2.2 * s, 16 * s), M(DEEP))   # guarda
    d.cap(p(40), p(49), 4.3 * s, 1.6 * s, mat("#f2d2a0", .5))                # madeira apontada
    d.cap(p(49), p(54), 1.6 * s, .5 * s, mat("#3a3140", .4))                 # grafite


def watergun(d, hand, ang, s=1.0, y=0.0):
    """Pistola de água de brinquedo: gordinha, com tanque transparente em cima."""
    a = radians(ang)
    ux, uz = sin(a), -cos(a)
    px, pz = -uz, ux                                                          # para cima do cano
    def p(u, v=0.0): return (hand[0] + (ux * u + px * v) * s, hand[1] + y, hand[2] + (uz * u + pz * v) * s)
    tube(d, p(-6), p(20), 5.4 * s, mat("#3dc7ff", .35))                      # corpo
    tube(d, p(20), p(30), 3.4 * s, mat("#ff8a3d", .4))                       # cano
    tube(d, p(30), p(32.5), 4.2 * s, mat("#ffe14d", .4))                     # boca
    tube(d, p(-2, -3), p(-5, -14), 3.6 * s, mat("#ff8a3d", .4))              # cabo
    d.ell(p(6, 9), (7.5 * s, 5.6 * s, 6 * s), mat("#bff3ff", .15))           # tanque
    d.ell(p(6, 7.5), (6 * s, 4.6 * s, 3.6 * s), mat("#58a8ff", .3))          # água dentro
    tube(d, p(6, 14), p(6, 17), 2.6 * s, mat("#ffe14d", .4))                 # tampa
    tube(d, p(8, -2), p(8, -8), 1.5 * s, mat("#ffe14d", .4))                 # gatilho


pular = None                # a corda de pular entra por armas.py
ITEMS = {"seringa": syringe, "lapis": pencil, "agua": watergun}


LOOK = {}                   # roupa em uso; vazio é o vestido rosa de sempre. Ver roupas.py.


def hair_back(d, h, style, dark, light):
    """Cabelo atrás da cabeça. O balanço h joga as pontas para trás."""
    m0, m1 = M(dark), M(light)
    if style == "longo":
        locks = ((-13, 34, 6.6), (-8, 40, 7.4), (0, 43, 8), (8, 40, 7.4), (13, 33, 6.4))
    elif style == "medio":
        locks = ((-14, 23, 7), (-8, 26, 7.6), (0, 27, 8), (8, 26, 7.6), (14, 22, 6.8))
    elif style == "curto":
        locks = ((-14, 15, 7.4), (-7, 17, 8), (0, 17, 8.4), (7, 17, 8), (14, 15, 7.4))
    else:
        locks = ()
    for j, (y, ln, rr) in enumerate(locks):
        pts, rad = [], []
        for i in range(7):
            t = i / 6
            w = sin(t * 7 + j * 1.9) * 2.6 * t
            pts.append((-9 - 5 * sin(t * 2.6) - h * 11 * t * t + w * .6, y * (1 + .12 * t) + w * .7, 8 - ln * t + abs(h) * 9 * t * t))
            rad.append(rr * (1 - .62 * t ** 2))
        d.chain(pts, rad, m0 if j % 2 else m1)
    tie = M(LOOK.get("tie", DEEP))
    if style == "marias":                                 # duas marias-chiquinhas altas
        for s in (-1, 1):
            d.ell((-3, s * 19, 9), (3.4, 3, 3.4), tie)
            pts = [(-3 - h * 9 * t * t - 3 * t, s * (20 + 9 * sin(t * 2.6)), 9 + 5 * sin(t * 3) - 27 * t * t + abs(h) * 7 * t * t) for t in [i / 6 for i in range(7)]]
            d.chain(pts, [4, 6.4, 7.4, 7.2, 6, 4.2, 1.6], m1 if s < 0 else m0)
    if style == "trancas":                                # duas tranças com gominhos
        for s in (-1, 1):
            for i in range(7):
                t = i / 6
                q = (4 - 6 * t - h * 13 * t * t, s * (18.5 + 2 * sin(t * 3)), -5 - 27 * t + abs(h) * 10 * t * t)
                d.ell(q, (5.2 - t * 1.3, 4.9 - t * 1.3, 4), m1 if i % 2 else m0)
            q = (-3 - h * 16, s * 19, -36 + abs(h) * 12)
            d.ell((q[0], q[1], q[2] + 2.4), (3.3, 3.3, 1.9), tie)
            d.ell(q, (3, 2.8, 4), m0)
    if style == "coque":                                  # coque no alto, com anel
        d.ell((-9, 0, 21.5), (9, 9.6, 8.4), m1)
        d.ell((-10.5, 2, 24), (6, 6.6, 6.6), m0)
        d.obj(unit("torus"), T(-7.6, 0, 16.5) @ R("Y", -18) @ S(8.4, 9, 8), tie)
    if style == "rabo":                                   # rabo de cavalo
        d.ell((-15, 0, 14), (3.4, 4.2, 4.2), tie)
        pts = [(-16 - 9 * sin(t * 2.4) - h * 12 * t * t, 3 * sin(t * 5), 15 + 6 * sin(t * 3) - 36 * t * t + abs(h) * 10 * t * t) for t in [i / 7 for i in range(8)]]
        d.chain(pts, [4, 7, 8.4, 8.4, 7.6, 6.2, 4.2, 1.2], m1)


def isis(d, p):
    g = dict(hip=(0, 0), lean=0, head=0, la=(18, 55), ra=(-14, 45), ll=(8, 2), rl=(-8, -12), arm=1.0, arml=1.0, face="on", tool="back",
             tool_ang=0, reach=20, rot=0, off=(0, 0), hair=0.0, sway=0.0, br=0.0, turn=0.0, phase=0.0, hurt=False, rock=0.0)
    g.update(p)
    L = LOOK
    d.g = g
    skin, dark, light = L.get("skin", SKIN), *L.get("hair", (HAIR, ("#642a16", .45, 0, .12)))
    hip = (g["hip"][0], 0, 20 + g["hip"][1])
    d.m = T(g["off"][0], 0, g["off"][1]) @ T(*hip) @ R("Y", g["rot"]) @ R("Z", g["turn"]) @ T(-hip[0], 0, -hip[2])
    chest = pol(hip, 180 - g["lean"], 16 + g["br"])
    neck = pol(chest, 180 - g["lean"], 4)
    head = pol(neck, 180 - g["lean"] - g["head"], 17)
    root = d.m.copy()
    # pernas com meia-calça e sapatinho
    for ang, y in ((g["ll"], 5), (g["rl"], -5)):
        k = g.get("legk", 1.0) if y < 0 else 1.0          # perna da frente estica no chute
        far = y > 0
        tig = L.get("tights", TIGHTS)
        thigh, shin = (tig[1] if far else tig[0], None) if isinstance(tig, list) else (tig, None)
        kn = pol((hip[0], y, hip[2]), ang[0], 9.5 * k)
        f = limb(d, (hip[0], y, hip[2]), *ang, 9.5 * k, 9 * k, L.get("legr", (4.4, 3.8, 3.4)), thigh, shin)
        fa = radians(ang[1] * .6)
        shoe = L.get("shoe", SHOE)
        big = L.get("foot", 1.0)
        d.obj(unit("sphere"), T(f[0] + 2.4 * cos(fa), y, f[2] - .4) @ R("Y", -ang[1] * .6) @ S(6.2 * big, 4.2 * big, 3.7 * big), M(shoe))
        if "leg" in L:
            d.m = root @ T(*f) @ R("Y", -ang[1])          # +Z sobe pela canela, a partir do tornozelo
            L["leg"](d, 9 * k)
            d.m = root.copy()
        if L.get("shoe_w", SHOE_W):
            d.ell((f[0] + 4.5, y, f[2] + 2.6), (1.5, 2.2, 1.2), M(L.get("shoe_w", SHOE_W)))
    # saia, na inclinação do quadril
    d.m = root @ T(*hip) @ R("Y", g["lean"] * .5)
    if "skirt" in L:
        L["skirt"](d, g)
    else:
        for i, (r1, z, c) in enumerate(((16.5, -10.5, "#f49fb4"), (18.5, -8.2, "#ffbcc4"), (17, -4.6, "#ffd3d2"))):
            d.frill(6.5 - i * .3, z, 6.4, r1, mat(c, .8), 9 + i * 2, .13, g["phase"] + i * 1.7, g["sway"])
        d.ell((0, 0, 6), (7.2, 7.4, 2.6), M(WAIST))
    d.m = root.copy()
    # tronco
    d.cap(pol(hip, 180 - g["lean"], 6), chest, 7.2, 6.8, M(L.get("top", ROSE)))
    if L:
        d.m = root @ T(*chest) @ R("Y", g["lean"])
        for k in ("chest", "back"):
            if k in L:
                L[k](d, g)
        d.m = root.copy()
    else:
        for i in range(4):
            q = pol(hip, 180 - g["lean"], 7 + i * 3.7)
            for y, dx in ((-3.4, 6.6), (1.2, 7.4)):
                d.ell((q[0] + dx - i * .15, y + (i % 2) * .8, q[2]), (2.0, 3.0, 2.1), mat("#ffa9b4" if i % 2 else "#ffc4c4", .85))
        for i in range(5):
            q = pol(hip, 180 - g["lean"], 9 + i * 2.6)
            d.ell((q[0] + 3.4 - i * .3, -6.7, q[2] + (i % 2)), .8, M(SPARK))
    d.cap((chest[0], 0, chest[2] + 1), neck, 4.6, 3.6, M(L.get("collar", CREAM)))
    # A arma escolhida vai nas costas como desenho à parte; aqui só fica anotado onde e com que ângulo.
    h = g["hair"]
    if g["tool"] == "back":
        q = d.base @ d.m
        d.anchor = (q @ Vector((chest[0] - 9, 2, chest[2] - 2)), -28 - g["lean"] - g["rot"], q.to_3x3() @ Vector((-1, 0, 0)))
    with at_head(d, (head[0], 0, head[2] + 2), g["lean"] * .5 + g["head"], 0, 1.16):
        hair_back(d, h, L.get("style", "longo"), dark, light)
        r = (17.5, 17.5, 16.8)
        d.ell((0, 0, 0), r, M(skin))
        d.ell((3.5, 0, -7), (13, 13.8, 9.5), M(skin))          # bochechas e queixo
        if L.get("cap", True):
            d.ell((-3.6, 0, 3.6), (18.6, 19.2, 17.8), M(dark))   # touca de cabelo
        # franja penteada para o lado, aberta na testa
        if L.get("fringe", True):
            for q, m in (((9.5, -6, 12.2, 8.6, 13.5, 6.0, -17), dark), ((10.8, -2.5, 13.6, 7.4, 11, 4.6, -13), light), ((9, 11.5, 10.6, 8, 7.4, 7.6, 24), dark)):
                d.ell(q[:3], q[3:6], M(m), R("X", q[6]))
        if L.get("locks", True):
            for y, s in ((-16.5, -1), (16.5, 1)):                # mechas ao lado do rosto
                d.chain([(6, y, 7), (7 - h * 2, y * 1.06, -4), (4 - h * 5, y * 1.02 + s, -15), (6 - h * 8, y * .98, -23)], [5.4, 4.6, 3.6, 1.2], M(dark))
        fr = (17.4, 17.2, 16.4)
        mark(d, "isis", fr, g["face"])
        if "head" in L:
            L["head"](d, g)
        elif not L:                                              # laço rosa
            bow = T(6.5, -14.5, 14.5) @ R("X", 40) @ R("Z", 52) @ S(1.15, 1.15, 1.15)
            for s in (-1, 1):
                d.obj(unit("sphere"), bow @ T(s * 6, 0, 1) @ R("Y", s * 24) @ S(6.4, 2.8, 5), M(BOW_A))
                d.obj(unit("sphere"), bow @ T(s * 4, 0, -5) @ R("Y", s * -30) @ S(2, 1.6, 5), M(BOW_B))
            d.obj(unit("sphere"), bow @ S(2.7, 3.2, 2.9), M(BOW_B))
    # braços
    sleeve = L.get("sleeve", SLEEVE)
    upper, lower = sleeve if isinstance(sleeve, list) else (sleeve, sleeve)
    ar = L.get("armr", (4, 3.5, 3.1))
    ls, rs = (chest[0], 7.4, chest[2] - 2), (chest[0], -7.4, chest[2] - 2)
    hands, elbows = [], []
    if "pencil_pose" in g:
        # Braços e bastão compartilham a mesma empunhadura em 3D.
        # Eixos da câmera ortográfica, compensando apenas o giro do torso.
        angle, reach, rise = g["pencil_pose"]
        yaw = 42 - g["turn"]
        right = Vector((cos(radians(yaw)), sin(radians(yaw)), 0))
        near = Vector((right.y, -right.x, 0))
        up = Vector((0, 0, 1))
        grip = Vector(chest) + right * reach + up * rise + near * 12
        axis = right * sin(radians(angle)) - up * cos(radians(angle))
        d.m = root @ T(*grip) @ R("Z", yaw)
        pencil(d, (0, 0, 0), angle, 1.03)
        # O punho escuro separa as luvas da borracha, mesmo na roupa vermelha.
        def hilt(u):
            return (sin(radians(angle))*u, 0, -cos(radians(angle))*u)
        tube(d, hilt(-12), hilt(10), 5.1, mat("#55315e", .65))
        tube(d, hilt(-13), hilt(-11), 5.4, M(GOLD))
        tube(d, hilt(10), hilt(12), 5.4, M(GOLD))
        d.m = root.copy()
        for shoulder, span in ((ls, 6.2), (rs, -5.3)):
            palm = grip + axis * span + near * 4.8
            elbow = Vector(shoulder).lerp(palm, .52) - up * (4 if span > 0 else 6)
            elbow += near * (1 if span > 0 else 5)
            d.cap(shoulder, elbow, ar[0], ar[1], M(upper))
            d.cap(elbow, palm, ar[1], ar[2], M(lower))
            hands.append(palm)
            elbows.append(elbow)
    elif g["tool"] == "two":
        a = radians(g["tool_ang"])
        hx, hz = chest[0] + sin(a) * g["reach"], chest[2] - 2 - cos(a) * g["reach"]
        ITEMS.get(g.get("item"), mallet)(d, (hx, -3, hz), g["tool_ang"], 1.12)
        for s, u in ((ls, 4), (rs, -5)):
            e = (hx + sin(a) * u, -3 + (1.5 if s is ls else -1.5), hz - cos(a) * u)
            mid = [(s[i] + e[i]) / 2 for i in range(3)]
            mid[1] += 3 if s is ls else -3
            d.cap(s, mid, ar[0], ar[1] + .1, M(upper)); d.cap(mid, e, ar[1] + .1, ar[2] - .1, M(lower)); hands.append(e); elbows.append(mid)
    elif g["tool"] == "play":                                    # guitarra atravessada na frente, tocando
        keep = d.m.copy()
        c = T(chest[0] + 10.5, -1, chest[2] - 9) @ R("Z", 62)
        d.m = d.m @ c
        ITEMS["guitarra"](d, (17, 0, 9), 298 + g["tool_ang"], .92)
        d.m = keep
        for s, q in ((ls, c @ Vector((13 + 3 * sin(g["phase"] * 2), -4, 6))), (rs, c @ Vector((-12, -8, 1 + 5 * g["rock"])))):
            e = tuple(q)
            mid = [(s[i] + e[i]) / 2 for i in range(3)]
            mid[1] += 4 if s is ls else -5
            mid[2] -= 3
            d.cap(s, mid, ar[0], ar[1], M(upper)); d.cap(mid, e, ar[1], ar[2], M(lower)); hands.append(e); elbows.append(mid)
    else:
        for s, ang, y in ((ls, g["la"], 3), (rs, g["ra"], -4)):
            k = g["arm"] if s is rs else g["arml"]
            if g["tool"] in ("duas", "one"):                     # braço erguido com arma: estica e abre para não tapar o rosto
                up = max(0.0, -cos(radians(ang[1]))) * max(0.0, -cos(radians(ang[0])))
                k *= 1 + (.62 if g["tool"] == "duas" else .4) * up
                y *= 1 + 2.6 * up
            elbows.append(pol(s, ang[0], 9 * k, y * .5))
            hands.append(limb(d, s, *ang, 9 * k, 9 * k, ar, upper, lower if lower is not upper else None, y))
        if g["tool"] == "one":                                   # na mão da frente
            ITEMS[g["item"]](d, hands[1], g["tool_ang"], 1.12, -1.5)
        elif g["tool"] == "duas":                                # uma em cada mão
            for e, ang in zip(hands, (g["la"], g["ra"])):
                ITEMS[g["item"]](d, e, ang[1], 1.05, 0)
        elif g["tool"] == "pular":
            pular(d, *hands, g["tool_ang"])
    paws = g["tool"] == "duas"
    for i, e in enumerate(hands):
        if not paws:
            size = (4.6, 4.2, 4.6) if "pencil_pose" in g else (3.7, 3.4, 3.6)
            d.ell(e, size, M(L.get("hand", skin)))
        if "arm" in L:
            v = Vector(e) - Vector(elbows[i])
            d.m = root @ T(*e) @ Vector((0, 0, 1)).rotation_difference(-v.normalized()).to_matrix().to_4x4()   # +Z sobe pelo braço
            L["arm"](d, v.length)
            d.m = root.copy()


def leg_cycle(i, n, amp=34, lift=52):
    t = i / n * 2 * pi
    def leg(s, k): return (amp * s, amp * s - max(0, k) * lift)
    return leg(sin(t), cos(t)), leg(-sin(t), -cos(t)), t


def isis_anims():
    W = []
    for i in range(8):
        r, l, t = leg_cycle(i, 8)
        W.append(dict(lean=10, hip=(0, -abs(cos(t)) * 2.6 + 1), rl=r, ll=l, ra=(-38 * sin(t), -38 * sin(t) + 60), la=(38 * sin(t), 38 * sin(t) + 60),
                      hair=.55 + .25 * abs(cos(t)), sway=-3, phase=t))
    A = {}
    A["idle"] = (7, True, [dict(la=(35, 100), ra=(-6, 92), br=b, face=f, hair=h, phase=h) for b, f, h in ((0, "on", 0), (.6, "on", .05), (1.2, "on", .1), (1.4, "on", .12), (.8, "blink", .08), (.3, "on", .03))])
    A["walk"] = (14, True, W)
    A["jab"] = (20, False, [
        dict(lean=0, la=(40, 110), ra=(-60, 70), hip=(-2, 0), face="mad"),
        dict(lean=18, hip=(6, -1), la=(-30, 60), ra=(86, 90), arm=1.45, ll=(30, 6), rl=(-28, -38), face="mad", hair=.7, turn=16, sway=-3),
        dict(lean=15, hip=(6, -1), la=(-30, 60), ra=(84, 92), arm=1.35, ll=(30, 6), rl=(-28, -38), face="mad", hair=.35, turn=12, sway=-1),
        dict(lean=8, la=(10, 80), ra=(40, 110), ll=(15, 0), rl=(-12, -16), face="mad", hair=.1)])
    A["kick"] = (20, False, [
        dict(lean=-6, hip=(2, 1), la=(-30, 40), ra=(50, 110), ll=(-4, -8), rl=(60, -30), face="mad"),
        dict(lean=-20, hip=(8, 2), la=(-60, -20), ra=(30, 100), ll=(-14, -12), rl=(98, 94), face="mad", hair=.5, sway=4, turn=10),
        dict(lean=-18, hip=(8, 2), la=(-60, -20), ra=(30, 100), ll=(-14, -12), rl=(94, 90), face="mad", hair=.3, sway=2, turn=8),
        dict(lean=-4, hip=(3, 0), la=(-20, 40), ra=(20, 90), ll=(-4, -8), rl=(50, 5), face="mad")])
    A["slam"] = (17, False, [
        dict(tool="two", tool_ang=222, lean=-14, hip=(-4, -1), ll=(22, -10), rl=(-20, -34), reach=15, face="mad", hair=-.1),
        dict(tool="two", tool_ang=192, lean=-10, hip=(0, 7), ll=(34, -26), rl=(-10, -56), reach=19, face="yell", hair=-.2, sway=-4),
        dict(tool="two", tool_ang=78, lean=24, hip=(10, -2), ll=(42, 2), rl=(-36, -48), reach=22, face="yell", hair=1.1, sway=-6),
        dict(tool="two", tool_ang=50, lean=30, hip=(12, -5), ll=(52, -4), rl=(-44, -58), reach=20, face="yell", hair=.5, sway=2),
        dict(tool="two", tool_ang=54, lean=24, hip=(10, -4), ll=(46, -2), rl=(-38, -50), reach=19, face="mad", hair=.1),
        dict(tool="two", tool_ang=125, lean=6, hip=(3, 0), ll=(16, 0), rl=(-12, -14), reach=15)])
    A["jump"] = (10, False, [
        dict(lean=8, la=(130, 160), ra=(-50, -10), ll=(56, -44), rl=(6, -48), hair=.2, sway=-2, face="yell"),
        dict(lean=4, la=(90, 130), ra=(-90, -60), ll=(34, -24), rl=(-8, -44), hair=1.2, phase=1)])
    A["airkick"] = (16, False, [
        dict(lean=-8, la=(-40, 20), ra=(40, 110), ll=(64, -44), rl=(40, -40), face="mad", hair=.6),
        dict(lean=-24, la=(-70, -30), ra=(20, 100), ll=(44, -64), rl=(74, 72), face="yell", hair=1.1, sway=-4, turn=10),
        dict(lean=-24, la=(-70, -30), ra=(20, 100), ll=(44, -64), rl=(72, 70), face="yell", hair=1.0, sway=-4, turn=10)])
    A["spin"] = (18, False, [dict(tool="two", tool_ang=90, reach=20, lean=4, hip=(0, 2 + (i % 2)), ll=(26, -4), rl=(-26, -36), face="yell", turn=i * 90 + (20 if i % 2 else 0), hair=1.0, phase=i) for i in range(8)])
    A["hurt"] = (12, False, [
        dict(lean=-24, head=-10, la=(70, 30), ra=(40, 0), ll=(18, 0), rl=(-12, -22), face="ko", hip=(-5, 0), hair=-.5, sway=4),
        dict(lean=-14, head=-4, la=(45, 45), ra=(15, 25), ll=(14, 0), rl=(-10, -16), face="ko", hip=(-3, 0), hair=-.1)])
    A["fly"] = (8, False, [
        dict(rot=-45, la=(110, 140), ra=(90, 70), ll=(44, 0), rl=(20, -34), face="ko", hair=-.3, off=(0, 8)),
        dict(rot=-72, la=(130, 150), ra=(110, 90), ll=(34, 10), rl=(10, -24), face="ko", hair=.3, off=(0, 2))])
    A["down"] = (6, False, [dict(rot=-86, off=(6, -4), la=(150, 160), ra=(60, 40), ll=(10, 4), rl=(34, -24), face="ko", hurt=True)])
    A["wake"] = (8, False, [
        dict(hip=(0, -9), lean=36, ll=(84, -34), rl=(-10, -88), la=(30, 10), ra=(20, 10), face="blink", hurt=True),
        dict(hip=(0, -4), lean=16, ll=(56, -20), rl=(-6, -56), la=(20, 30), ra=(10, 20), hurt=True)])
    A["win"] = (7, True, [dict(la=(20, 60), ra=(120, 168), face="happy", hip=(0, z), ll=l, rl=r2, hair=h, tool="none") for z, l, r2, h in
                ((0, (8, 2), (-8, -12), .1), (6, (30, -30), (-10, -50), -.1), (9, (34, -34), (-10, -56), .4), (4, (20, -10), (-10, -30), .6))])
    A["hug"] = (5, True, [dict(la=(50, 118), ra=(46, 122), face="happy", br=b, tool="none", hair=.05 * b) for b in (0, .8)])
    return A


# ------------------------------------------------------------- MARIA FLOR
FUR, FUR2 = ("#8d92a6", .85), ("#f3f1f5", .85)


def flor(d, p):
    """Lobinha de pelúcia: cinza, focinho e barriga claros, costura e lacinho."""
    g = dict(z=0.0, fl=0, bl=0, tail=30, head=0, face="on", rot=0, off=(0, 0), ears=0, sit=0)
    g.update(p)
    b = 13 + g["z"]
    d.m = T(g["off"][0], 0, g["off"][1]) @ T(0, 0, b) @ R("Y", g["rot"]) @ T(0, 0, -b)
    for x, a, y in ((6, g["fl"], 4), (6, -g["fl"], -4), (-7, g["bl"], 4.4), (-7, -g["bl"], -4.4)):
        f = limb(d, (x, y, b - 2 - (4 if x < 0 and g["sit"] else 0)), a, a * .6, 4.6, 4.2, (3.6, 3.2, 3.1), FUR)
        d.ell((f[0] + 1, y, f[2] - .6), (3.7, 3.3, 2.7), M(F_PAW))
    d.cap((-7, 0, b - (4 if g["sit"] else 0)), (6, 0, b + 2), 7.4, 7.4, M(FUR))
    d.ell((3, 0, b - 2), (9, 6.4, 6), M(FUR2))
    a = radians(g["tail"])
    tb = (-13, 0, b + 2)
    d.chain([tb, (tb[0] - 6 * cos(a), 0, tb[2] + 6 * sin(a)), (tb[0] - 14 * cos(a * 1.3), 0, tb[2] + 14 * sin(a * 1.3))], [3, 5, 3], M(FUR))
    d.ell((tb[0] - 16 * cos(a * 1.3), 0, tb[2] + 16 * sin(a * 1.3)), 3.3, M(FUR2))
    with at_head(d, (11, 0, b + 13), g["head"]):
        r = (11.5, 12.5, 11)
        d.ell((0, 0, 0), r, M(FUR))
        for s in (-1, 1):
            d.obj(unit("cone"), T(-2, 7.5 * s, 6) @ R("X", -16 * s) @ R("Y", -g["ears"]) @ S(4.4, 5, 13), M(FUR))
            d.obj(unit("cone"), T(-.2, 7.5 * s, 7) @ R("X", -16 * s) @ R("Y", 5 - g["ears"]) @ S(3, 3.2, 9), M(F_EAR))
            d.ell((5, 6.6 * s, -4), (6, 5.6, 5.4), M(FUR2))
        d.ell((9.5, 0, -3.5), (6.4, 5.4, 4.6), M(FUR2))
        d.ell((15.2, 0, -1.6), (2, 2.6, 1.9), M(BLACK))
        mark(d, g.get("kind", "flor"), r, g["face"])
        if g["face"] == "howl":
            d.ell((12, 0, -8), (3.4, 3, 3.4), mat("#a83a50", .5))
        elif g["face"] == "bite":
            d.ell((11, 0, -8), (4.2, 3.4, 2.4), mat("#a83a50", .5))
        d.ell((-3, -7, 11), (3.6, 3, 2.4), M(F_BOW_B)); d.ell((3, -7, 11.6), (3.6, 3, 2.4), M(F_BOW_B)); d.ell((0, -8, 11.4), 1.8, M(F_BOW_A))
    d.obj(unit("torus"), T(8, 0, b + 5) @ R("Y", 35) @ S(7, 7, 5), M(F_COLLAR))
    d.ell((14, -1, b + 2), 2.2, M(F_TAG))


def loba(d, p):
    """Maria Flor gigante, com a Isis montada nas costas. p = {"w": pose da loba, "i": pose da Isis}."""
    base, w, K = d.base, p["w"], 2.9
    d.base = base @ S(K, K, K)
    flor(d, dict(w, kind="loba"))
    # A Isis vai sentada no lombo e acompanha a inclinação da loba.
    b = 13 + w.get("z", 0)
    seat = T(w["off"][0], 0, w["off"][1]) @ T(0, 0, b) @ R("Y", w["rot"]) @ T(-8.5, 0, 10.6 - 4 * w.get("sit", 0))
    at = seat.translation * K
    d.base = base @ T(at.x, 0, at.z) @ R("Y", w["rot"] * .7) @ T(0, 0, -9)
    d.m = Matrix.Identity(4)
    isis(d, p["i"])
    d.base = base


def flor_anims():
    run = []
    for i in range(6):
        t = i / 6 * 2 * pi
        run.append(dict(z=2.6 * abs(sin(t)), fl=42 * sin(t), bl=-42 * sin(t), tail=24 + 14 * sin(t * 2), head=-4 * cos(t), ears=14))
    return {"idle": (7, True, [dict(z=z, tail=t, head=h) for z, t, h in ((0, 20, 0), (.3, 45, 0), (.5, 60, -3), (.3, 45, -3))]),
            "walk": (15, True, run),
            "bite": (14, False, [dict(rot=8, z=2, fl=60, bl=-50, face="bite", ears=20, off=(4, 6)), dict(rot=-6, z=4, fl=70, bl=-60, face="bite", ears=24, off=(8, 8), tail=10), dict(z=1, fl=20, bl=-10, off=(4, 0))]),
            "howl": (8, True, [dict(sit=1, head=-34, face="howl", tail=10), dict(sit=1, head=-40, face="howl", tail=30, z=.6)]),
            "happy": (9, True, [dict(z=0, tail=20, head=-6), dict(z=5, tail=60, fl=20, bl=-20, head=-10), dict(z=8, tail=70, fl=30, bl=-30, head=-10), dict(z=3, tail=40, head=-4)])}


# ---------------------------------------------------------------- ZUMBIS
def zombie(d, p, st):
    """Corpo comum dos zumbis: cabeçudo, sonolento, com remendos. st muda roupa e silhueta."""
    g = dict(hip=(0, 0), lean=6, head=0, la=(70, 84), ra=(60, 78), ll=(8, 2), rl=(-8, -12), face="sleepy", rot=0, off=(0, 0), mouth=.4, br=0.0, turn=0.0, swing=0.0, prop=0.0)
    g.update(p)
    ok = g.get("cured", False)
    skin = SKIN if ok else st.get("skin", SKIN_Z)
    ll, tw, th, hr = st["leg"], st["w"], st["h"], st["hr"]
    hip = (g["hip"][0], 0, ll * 2 + 2 + g["hip"][1])
    d.m = T(g["off"][0], 0, g["off"][1]) @ T(*hip) @ R("Y", g["rot"]) @ R("Z", g["turn"]) @ T(-hip[0], 0, -hip[2])
    chest = pol(hip, 180 - g["lean"], th + g["br"])
    head = pol(chest, 180 - g["lean"] - g["head"], hr * .92)
    for ang, y in ((g["ll"], tw * .55), (g["rl"], -tw * .55)):
        f = limb(d, (hip[0], y, hip[2]), *ang, ll, ll, st["lr"], st["pants"], skin if "shin" in st else st["pants"])
        d.obj(unit("sphere"), T(f[0] + 2, y, f[2] - .2) @ R("Y", -ang[1] * .6) @ S(6.4, 4.4, 3.6), M(st["shoe"]))
        if "wheels" in st:
            for q in (-2, 6):
                d.ell((f[0] + q, y, f[2] - 4), (2, 2.4, 2), M(GOLD))
    if "cloud" in st:
        for i in range(9):
            q = i * 2.39996
            d.ell((cos(q) * (6 + i % 3 * 5), sin(q) * (5 + i % 3 * 4), 3.5 + (i % 2) * 2.4), 7.5 - (i % 3), mat("#ffc6e6" if i % 3 else "#ff9fd0", .95))
    d.cap(hip, chest, tw, tw * .92, M(st["shirt"]))
    if "stripe" in st:
        for k in (.15, .5, .85):
            q = pol(hip, 180 - g["lean"], th * k)
            d.obj(unit("cyl"), T(q[0], 0, q[2] - 1.2) @ S(tw * 1.03, tw * 1.03, 2.6), M(st["stripe"]))
    if "apron" in st:
        q = pol(hip, 180 - g["lean"], th * .35)
        d.ell((q[0] + tw * .3, 0, q[2]), (tw * .84, tw * .8, th * .72), M(st["apron"]))
    for s in (1, -1):
        sh = (chest[0], s * tw * .92, chest[2] - 1)
        ang = g["la"] if s > 0 else g["ra"]
        al = st["arm"]
        k = pol(sh, ang[0], al, s * 1.5)
        e = pol(k, ang[1], al, -s * 1.5)
        d.cap(sh, k, st["ar"] * 1.15, st["ar"], M(st["shirt"])); d.cap(k, e, st["ar"] * .86, st["ar"] * .8, M(skin))
        d.ell(e, st["ar"] * 1.15, M(skin))
        if s < 0 and "hold" in st:
            st["hold"](d, e, g)
    with at_head(d, head, g["lean"] * .4 + g["head"], g["swing"]):
        r = (hr, hr * 1.04, hr * .94)
        d.ell((0, 0, 0), r, M(skin))
        d.ell((hr * .22, 0, -hr * .42), (hr * .78, hr * .84, hr * .58), M(skin))
        for s in (-1, 1):
            d.ell((-1, s * hr, -2), (3, 2.4, 4), M(skin))
        f = g["face"]
        mark(d, "curado" if ok else "zumbi", r, f, g["mouth"])
        if f == "ko" and not ok:
            d.ell((2, -4, hr * .98), (4.6, 4.6, 5), mat("#f08a9a", .5))
        st["hat"](d, hr, ok, g)


def hair_tuft(c):
    def f(d, hr, ok, g):
        for i, (x, y, k) in enumerate(((-2, -6, -26), (0, 0, -4), (-2, 6, 24), (-7, -2, -50), (-6, 5, -34))):
            d.obj(unit("cone"), T(x, y, hr * .74) @ R("Y", k * .7) @ R("X", y * -4) @ S(5, 5, 12), M(c))
        d.ell((-hr * .3, 0, hr * .3), (hr * .86, hr * 1.0, hr * .76), M(c))
    return f


def bucket(d, hr, ok, g):
    """Balde de pipoca na cabeça."""
    d.obj(unit("cyl"), T(-1, 0, hr * .62) @ R("Y", -8) @ S(11, 11, 15), M(WHITE))
    for i in range(7):
        a = i / 7 * 2 * pi + .2
        d.obj(unit("box"), T(-1, 0, hr * .62) @ R("Y", -8) @ T(cos(a) * 10.4, sin(a) * 10.4, 7.5) @ R("Z", a * 180 / pi) @ S(1.4, 2.4, 7.2), M(RED))
    for i in range(11):
        a = i * 2.4
        d.ell((-3 + cos(a) * 1.1 * (i % 6 + 2), sin(a) * 1.1 * (i % 6 + 2), hr * .62 + 15.5 + (i % 3) * 1.6), 3.1, mat("#fff1c0" if i % 3 else "#ffe08a", .8))


def helmet(d, hr, ok, g):
    d.ell((-1.5, 0, hr * .28), (hr * 1.06, hr * 1.12, hr * .86), M(("#3aa6d8", .25, 0, .6)))
    d.obj(unit("cyl"), T(0, 0, hr * .2) @ S(hr * 1.1, hr * 1.15, 3), M(GOLD))
    for k in range(4):
        d.obj(unit("cone"), T(-5 + k * 4 - 3, 0, hr * 1.06 - abs(k - 1.5)) @ R("Y", -20) @ S(2.6, 1.8, 7), M(("#ff7a3c", .5)))


def cotton(d, hr, ok, g):
    """Cabeleira de algodão-doce."""
    for i in range(16):
        a, e = i * 2.39996, .15 + (i / 16) * 1.25
        x, y, z = cos(a) * cos(e), sin(a) * cos(e), sin(e)
        if x > .55 and z < .55:
            x = .25
        d.ell((x * hr * .86 - 3, y * hr, z * hr * 1.0 + 3), hr * .46, mat("#ff9fd0" if i % 3 else "#ffc6e6", .95))
    d.obj(unit("cone"), T(-1, 0, hr * 1.35) @ R("Y", -14) @ S(6, 6, 12), mat("#ffb4dc", .95))


def candy_club(d, e, g):
    a = g["prop"]
    m = T(*e) @ R("Y", -a)
    d.obj(unit("cyl"), m @ T(0, 0, -34) @ S(1.8, 1.8, 42), M(WHITE))
    for i in range(9):
        q = i * 2.4
        d.obj(unit("sphere"), m @ T(cos(q) * 6.5, sin(q) * 6.5, -36 - (i % 3) * 6) @ S(8.6, 8.6, 8.6), mat("#8fd6ff" if i % 2 else "#b9e8ff", .95))


BOCEJO = dict(leg=8, w=8.6, h=16, hr=16, lr=(4, 3.6, 3.4), arm=9, ar=3.5, pants=("#4a5f9c", .7), shin=("#9fd08a", .6), shoe=("#7a3d50", .5), shirt=("#f3efe4", .7), stripe=("#e8804a", .7), hat=bucket)
RODINHA = dict(leg=8.5, w=6.8, h=14, hr=14.5, lr=(3.6, 3.2, 3), arm=9, ar=3, pants=("#7a4aa0", .6), shoe=("#ff5a7a", .35), shirt=("#ffd23f", .6), stripe=("#3aa6d8", .6), wheels=1, hat=helmet)
ALGODAO = dict(leg=9, w=17, h=24, hr=17.5, lr=(6.6, 6, 5.4), arm=14, ar=5.4, pants=("#3f6f7a", .7), shoe=("#4a2c3c", .5), shirt=("#ff7fa8", .7), apron=("#fff3e8", .8), hat=cotton, hold=candy_club)


# ----- zumbis das áreas novas: mesmo esqueleto, outra silhueta -----
def cone_hat(d, hr, ok, g):
    """Sorvete que caiu de ponta-cabeça na cabeça: bola derretendo e casquinha apontando para cima."""
    c = mat("#bfeee0", .5, 0, .3)
    d.ell((-1, 0, hr * .62), (hr * .98, hr * 1.04, hr * .62), c)
    for i in range(8):
        a = i / 8 * 2 * pi + .3
        d.ell((-1 + cos(a) * hr * .9, sin(a) * hr * .95, hr * .34 - (i % 3) * 2.2), (3.6, 3.6, 4.6 + (i % 3) * 1.6), c)
    d.obj(unit("cone"), T(-2, 0, hr * .9) @ R("Y", -16) @ S(8.6, 8.6, 21), mat("#d99a52", .7))
    for k in (.2, .45, .7):
        d.obj(unit("torus"), T(-2, 0, hr * .9) @ R("Y", -16) @ T(0, 0, 21 * k) @ S(8.8 * (1 - k), 8.8 * (1 - k), 3), mat("#a86a2e", .7))


def lolly_hat(d, hr, ok, g):
    """Pirulito espiral gigante espetado atrás da cabeça, de frente para a câmera."""
    m = T(-3, 0, hr * .5) @ R("Y", -10)
    d.obj(unit("cyl"), m @ T(0, 0, 0) @ S(1.3, 1.3, 14), M(WHITE))
    c = m @ T(0, 0, 22) @ R("Z", 42) @ R("X", 90)
    d.obj(unit("cyl"), c @ T(0, 0, -1.6) @ S(11.5, 11.5, 3.2), M(("#ff4a5e", .3, 0, .5)))
    for i in range(26):
        t = i / 26
        a, r = t * 4.6 * pi, 1.5 + t * 9.2
        d.obj(unit("sphere"), c @ T(cos(a) * r, sin(a) * r, 0) @ S(1.7, 1.7, 2.3), M(WHITE))


def gum_hat(d, hr, ok, g):
    """Chiclete grudado no cabelo e uma bola de chiclete soprada para cima."""
    c = mat("#ff7ac8", .35, 0, .5)
    for x, y, z, r in ((-2, 0, .86, .62), (-6, -7, .6, .46), (-5, 7, .62, .48), (3, -4, .8, .36), (2, 6, .78, .34)):
        d.ell((x, y, hr * z), hr * r, c)
    d.cap((-3, 0, hr * 1.2), (-6, 0, hr * 1.62), 2.6, 1.8, c)
    d.ell((-8, 0, hr * 2.25), (hr * .7, hr * .7, hr * .68), mat("#ffa6dc", .2, 0, .6))
    d.ell((-4, -4, hr * 2.5), (2.6, 2.6, 3.4), M(WHITE))


def gumball(d, e, g):
    """Marreta do Chicletão: uma bala gigante colorida num palito."""
    a = g["prop"] + 42           # a bala fica à frente do corpo, sem tampar o rosto
    m = T(*e) @ R("Y", -a)
    d.obj(unit("cyl"), m @ T(0, 0, -30) @ S(2, 2, 38), M(WHITE))
    d.obj(unit("sphere"), m @ T(0, 0, -40) @ S(13, 13, 13), mat("#5ad0c0", .3, 0, .5))
    for i in range(6):
        q = i / 6 * 2 * pi
        d.obj(unit("sphere"), m @ T(cos(q) * 10.6, sin(q) * 10.6, -40 + (i % 2) * 5 - 2.5) @ S(4, 4, 4), M(("#ffd23f", .4) if i % 2 else ("#ff5a7a", .4)))


GELADO = dict(leg=6, w=11.5, h=15, hr=15.5, lr=(4.6, 4.2, 3.8), arm=8, ar=4, skin=("#9fd4ee", .6), pants=("#2f6f8a", .7), shoe=("#f3efe4", .5), shirt=("#3aa6d8", .7), apron=("#eaf7ff", .8), hat=cone_hat)
PIRULITO = dict(leg=10.5, w=5.6, h=13, hr=12, lr=(3, 2.7, 2.5), arm=10, ar=2.6, pants=("#f3efe4", .6), shoe=("#c21f3c", .35), shirt=("#ff4a5e", .6), stripe=("#ffffff", .6), wheels=1, hat=lolly_hat)
CHICLETE = dict(leg=8.5, w=20, h=22, hr=17, lr=(7.4, 6.8, 6), arm=14, ar=6, pants=("#5a3d8a", .7), shoe=("#2c2140", .5), shirt=("#8a5ad0", .7), stripe=("#ffd23f", .7), hat=gum_hat, hold=gumball)


def pipoca(d, p):
    """Pipoca viva: flocos estourados saindo de um saquinho listrado, com perninhas."""
    g = dict(sq=0.0, z=0.0, leg=0, face="on", rot=0, off=(0, 0), mouth=.5, lean=0)
    g.update(p)
    b = 15 + g["z"]
    d.m = T(g["off"][0], 0, g["off"][1]) @ T(0, 0, b) @ R("Y", g["rot"] + g["lean"]) @ T(0, 0, -b)
    for s, y in ((g["leg"], 4), (-g["leg"], -4)):
        f = limb(d, (0, y, b - 9), s, s * .4, 3.4, 3.2, (2, 1.8, 1.8), WHITE); d.ell((f[0] + 1.4, y, f[2]), (3.8, 2.8, 2.2), M(RED))
    k = g["sq"]
    w, h = 1 + k * .5, 1 - k
    d.obj(unit("cyl"), T(0, 0, b - 12 * h) @ S(9.4 * w, 9.4 * w, 12 * h), M(WHITE))
    for i in range(8):
        a = i / 8 * 2 * pi + .2
        d.obj(unit("box"), T(cos(a) * 9 * w, sin(a) * 9 * w, b - 6 * h) @ R("Z", a * 180 / pi) @ S(1.2, 2.1, 5.6 * h), M(RED))
    c0, c1 = mat("#fff4cf", .8), mat("#ffe08a", .8)
    d.ell((0, 0, b + 3 * h), (11.5 * w, 11.5 * w, 9.5 * h), c0)
    for i in range(12):
        a = i * 2.39996
        e = .1 + (i / 12) * 1.2
        d.ell((cos(a) * cos(e) * 11 * w - 1, sin(a) * cos(e) * 11 * w, b + (3 + sin(e) * 11) * h), 4.2 + (i % 3) * .7, c1 if i % 4 == 0 else c0)
    with at_head(d, (0, 0, b + 2 * h), 0):
        mark(d, "bolinha", (11.5 * w, 11.5 * w, 9.5 * h), g["face"], g["mouth"])


# ----- os quatro capangas do Sorvetão: mesmo esqueleto dos grandes, cada um com chapéu e ferramenta -----
def gear_hat(d, hr, ok, g):
    """Dona Manivela: coque com uma engrenagem dourada e uma chave de corda nas costas."""
    d.ell((-hr * .3, 0, hr * .3), (hr * .9, hr * 1.02, hr * .8), M(("#c8c2d8", .7)))
    d.ell((-3, 0, hr * 1.05), hr * .42, M(("#c8c2d8", .7)))
    c = T(-3, 0, hr * 1.05) @ R("Z", 42) @ R("X", 90)
    d.obj(unit("cyl"), c @ T(0, 0, -1.5) @ S(hr * .62, hr * .62, 3), M(GOLD))
    for i in range(8):
        a = i / 8 * 2 * pi
        d.obj(unit("box"), c @ T(cos(a) * hr * .66, sin(a) * hr * .66, 0) @ R("Z", a * 180 / pi) @ S(2.6, 2, 1.6), M(GOLD))
    k = T(-hr * 1.25, 0, -hr * 1.1) @ R("Z", 42) @ R("X", 90)
    d.obj(unit("cyl"), T(-hr * .7, 0, -hr * 1.1) @ R("Y", -90) @ S(1.6, 1.6, hr * .6), M(GOLD))
    for s in (-1, 1):
        d.obj(unit("torus"), k @ T(s * 5.2, 0, 0) @ S(4.6, 4.6, 5), M(GOLD))


def wrench(d, e, g):
    a = g["prop"] + 42
    m = T(*e) @ R("Y", -a)
    d.obj(unit("cyl"), m @ T(0, 0, -34) @ S(2.4, 2.4, 42), M(("#8a93a8", .3, .6)))
    d.obj(unit("box"), m @ T(0, 0, -38) @ S(8, 3, 6), M(("#8a93a8", .3, .6)))
    for s in (-1, 1):
        d.obj(unit("box"), m @ T(s * 6, 0, -46) @ S(2.4, 3, 5), M(("#8a93a8", .3, .6)))


def captain_hat(d, hr, ok, g):
    """Capitão Canudo: chapéu de dois bicos com um copinho de enfeite."""
    c = M(("#1f3f6a", .6))
    d.ell((-1, 0, hr * .72), (hr * .7, hr * 1.5, hr * .42), c)
    d.ell((-1, 0, hr * 1.0), (hr * .5, hr * .9, hr * .5), c)
    d.obj(unit("cyl"), T(hr * .42, 0, hr * .72) @ S(4, 4, 6), M(WHITE))
    d.obj(unit("cyl"), T(hr * .42, 0, hr * .72 + 6) @ R("Y", 20) @ S(1, 1, 8), M(RED))
    d.obj(unit("torus"), T(-1, 0, hr * .58) @ S(hr * .95, hr * 1.02, 4), M(GOLD))


def straw(d, e, g):
    """Canudo listrado gigante, apontado para a frente como um canhão."""
    a = g["prop"] - 80
    m = T(*e) @ R("Y", -a)
    d.obj(unit("cyl"), m @ T(0, 0, -30) @ S(4.2, 4.2, 56), M(WHITE))
    for k in range(7):
        d.obj(unit("cyl"), m @ T(0, 0, -30 + k * 8) @ S(4.5, 4.5, 3.4), M(RED))
    d.obj(unit("cyl"), m @ T(0, 0, -33) @ S(5.4, 5.4, 4), M(("#8fe8c8", .4)))


def mirror_hat(d, hr, ok, g):
    """Madame Reflexo: turbante roxo com um caco de espelho no meio e uma pluma."""
    c = M(("#6a2f9a", .6))
    d.ell((-hr * .2, 0, hr * .5), (hr * 1.02, hr * 1.1, hr * .78), c)
    d.ell((-2, 0, hr * 1.1), (hr * .6, hr * .7, hr * .5), c)
    d.obj(unit("box"), T(hr * .7, 0, hr * .62) @ R("Y", 20) @ S(1.6, 4.6, 5.6), M(("#bfe6ff", .1, .6, .8)))
    d.cap((-4, 0, hr * 1.4), (-12, 0, hr * 2.2), 2.6, .8, M(("#ff7ac8", .8)))


def hand_mirror(d, e, g):
    a = g["prop"] + 42
    m = T(*e) @ R("Y", -a)
    d.obj(unit("cyl"), m @ T(0, 0, -22) @ S(2, 2, 26), M(GOLD))
    c = m @ T(0, 0, -36) @ R("Z", 42) @ R("X", 90)
    d.obj(unit("cyl"), c @ T(0, 0, -2) @ S(15, 15, 4), M(GOLD))
    d.obj(unit("cyl"), c @ T(0, 0, -2.6) @ S(12.4, 12.4, 5.2), M(("#bfe6ff", .1, .6, .8)))
    d.obj(unit("box"), c @ T(-4, 3, 0) @ R("Z", 40) @ S(1.4, 6, 3), M(WHITE))


def top_hat(d, hr, ok, g):
    """Barão Algodão: cartola com faixa rosa e bigode de algodão-doce."""
    c = M(("#2c2140", .5))
    d.obj(unit("cyl"), T(-2, 0, hr * .7) @ R("Y", -8) @ S(hr * 1.25, hr * 1.25, 2.4), c)
    d.obj(unit("cyl"), T(-2, 0, hr * .7) @ R("Y", -8) @ S(hr * .78, hr * .78, hr * 1.25), c)
    d.obj(unit("cyl"), T(-2, 0, hr * .7 + 3) @ R("Y", -8) @ S(hr * .8, hr * .8, 4), M(("#ff7fa8", .6)))
    for s in (-1, 1):
        for k in range(3):
            d.ell((hr * .86, s * (4 + k * 4), -hr * .34 - k * 1.4), 3.6 - k * .5, mat("#ffc6e6", .95))


def cotton_cane(d, e, g):
    a = g["prop"] + 42
    m = T(*e) @ R("Y", -a)
    d.obj(unit("cyl"), m @ T(0, 0, -30) @ S(1.8, 1.8, 40), M(GOLD))
    for i in range(10):
        q = i * 2.4
        d.obj(unit("sphere"), m @ T(cos(q) * 7, sin(q) * 7, -38 - (i % 3) * 5) @ S(8, 8, 8), mat("#ff9fd0" if i % 2 else "#ffc6e6", .95))


MANIVELA = dict(leg=8, w=15, h=24, hr=16.5, lr=(5.6, 5, 4.6), arm=14, ar=5, pants=("#5a3d2c", .7), shoe=("#2c2140", .5), shirt=("#b8502c", .7), apron=("#ffe9c8", .8), hat=gear_hat, hold=wrench)
CANUDO = dict(leg=9, w=17, h=25, hr=17, lr=(6.4, 5.8, 5.2), arm=14, ar=5.6, pants=("#f3efe4", .7), shoe=("#1f3f6a", .5), shirt=("#2f6fb0", .7), stripe=("#ffd23f", .7), hat=captain_hat, hold=straw)
REFLEXO = dict(leg=11, w=12.5, h=26, hr=16, lr=(4.6, 4.2, 3.8), arm=15, ar=4.4, pants=("#3d2c6a", .7), shoe=("#bfe6ff", .3), shirt=("#8a4ad0", .6), apron=("#d8c8ff", .5), hat=mirror_hat, hold=hand_mirror)
BARAO = dict(leg=7, w=19, h=23, hr=17, lr=(6.6, 6, 5.4), arm=14, ar=5.6, pants=("#2c2140", .7), shoe=("#2c2140", .5), shirt=("#ffffff", .7), stripe=("#ff7fa8", .7), cloud=1, hat=top_hat, hold=cotton_cane)


def morcegoma(d, p):
    """Morcego de goma: bola roxa de jujuba com asinhas, orelhas e perninhas penduradas. Voa."""
    g = dict(sq=0.0, z=0.0, leg=0, face="on", rot=0, off=(0, 0), mouth=.5, lean=0)
    g.update(p)
    b = 15 + g["z"]
    d.m = T(g["off"][0], 0, g["off"][1]) @ T(0, 0, b) @ R("Y", g["rot"] + g["lean"]) @ T(0, 0, -b)
    k = g["sq"]
    r = (12 * (1 + k * .5), 12 * (1 + k * .5), 11.5 * (1 - k))
    c = mat("#9a5ae0", .35, 0, .5)
    for y in (4, -4):
        d.cap((0, y, b - 8), (-2, y, b - 14), 1.6, 1.2, M(("#5a2f9a", .5)))
        d.ell((-1, y, b - 15), (2.6, 2, 1.6), M(("#5a2f9a", .5)))
    w = g["leg"] * .9
    for s in (1, -1):
        m = T(-3, s * r[1] * .8, b + 3) @ R("X", -s * (18 + w))
        for j, (ln, wd) in enumerate(((13, 6), (10, 5), (7, 4))):
            d.obj(unit("sphere"), m @ T(-j * 2.4, s * (5 + j * 5), 2 - j * 1.4) @ S(wd, ln * .6, 1.6), M(("#5a2f9a", .5)))
        d.obj(unit("cone"), T(-1, s * 6, b + r[2] * .7) @ R("X", -s * 16) @ S(4, 3.2, 9), c)
    d.ell((0, 0, b), r, c)
    d.ell((2, 0, b - 2), (r[0] * .8, r[1] * .8, r[2] * .7), mat("#c89aff", .35, 0, .5))
    with at_head(d, (0, 0, b), 0):
        mark(d, "bolinha", r, g["face"], g["mouth"])


def zombie_anims(run=False, big=False):
    n, W = 6, []
    for i in range(n):
        r, l, t = leg_cycle(i, n, 40 if run else 22, 50 if run else 26)
        W.append(dict(rl=r, ll=l, lean=16 if run else 8, hip=(0, -abs(cos(t)) * 2 + .5), swing=8 * sin(t), head=4 * sin(t), la=(74 + 8 * sin(t), 86), ra=(62 - 8 * sin(t), 80), mouth=.4 + .3 * abs(sin(t)),
                      prop=170 + 8 * sin(t)) if not big else dict(rl=r, ll=l, lean=5, hip=(0, -abs(cos(t)) * 2), swing=5 * sin(t), la=(20 * sin(t), 30 + 10 * sin(t)), ra=(30, 100), prop=170 + 6 * sin(t)))
    arms = dict(la=(14, 34), ra=(30, 100), prop=170) if big else dict(la=(66, 84), ra=(54, 76))
    A = {"idle": (5, True, [dict(arms, br=b, head=h, swing=s, mouth=m) for b, h, s, m in ((0, 0, 0, .3), (.8, 3, 5, .5), (1.4, 5, 6, .9), (.8, 3, 2, .6))]),
         "walk": (14 if run else 8, True, W)}
    if big:
        A["windup"] = (8, True, [dict(lean=-14, la=(-30, 30), ra=(190, 200), prop=212 + k, face="mad", mouth=.8, hip=(-4, 0), ll=(18, 4), rl=(-14, -24), br=k * .2) for k in (0, 6)])
        A["attack"] = (14, False, [dict(lean=12, ra=(130, 118), la=(-20, 20), prop=112, face="mad", mouth=1, ll=(26, 4), rl=(-22, -34), hip=(4, -1)),
                                   dict(lean=30, ra=(74, 66), la=(-40, 0), prop=56, face="mad", mouth=1, ll=(38, 2), rl=(-30, -46), hip=(9, -4)),
                                   dict(lean=28, ra=(72, 64), la=(-36, 0), prop=58, face="mad", mouth=.8, ll=(38, 2), rl=(-30, -46), hip=(9, -4)),
                                   dict(lean=10, ra=(50, 90), la=(0, 20), prop=130, mouth=.4, hip=(3, 0))])
    else:
        A["windup"] = (10, True, [dict(lean=-16, la=(120 + k, 150), ra=(110 + k, 140), face="mad", mouth=1, hip=(-4, -1), ll=(20, 4), rl=(-14, -26)) for k in (0, 10)])
        A["attack"] = (15, False, [dict(lean=26, la=(96, 92), ra=(84, 88), face="mad", mouth=1, hip=(8, 1), ll=(40, 6), rl=(-34, -48)),
                                   dict(lean=36, la=(78, 60), ra=(66, 50), face="mad", mouth=.2, hip=(12, -2), ll=(46, 0), rl=(-40, -54)),
                                   dict(lean=30, la=(74, 60), ra=(62, 50), mouth=.3, hip=(10, -2), ll=(40, 0), rl=(-34, -46)),
                                   dict(lean=12, hip=(4, 0), mouth=.4)])
    A["hurt"] = (10, False, [dict(lean=-26, head=-12, la=(100, 130), ra=(90, 120), face="ko", mouth=1, hip=(-4, 0), ll=(18, 2), rl=(-10, -22), swing=-20, prop=200), dict(lean=-12, la=(60, 90), ra=(50, 80), face="ko", mouth=.7, swing=-10, prop=180)])
    A["fly"] = (9, True, [dict(rot=-50, la=(140, 160), ra=(120, 150), face="ko", mouth=1, ll=(40, 10), rl=(10, -30), prop=230, off=(0, 6)), dict(rot=-80, la=(150, 165), ra=(130, 155), face="ko", mouth=1, ll=(20, 0), rl=(40, 0), prop=240, off=(0, 4))])
    A["down"] = (4, False, [dict(rot=-88, lean=0, off=(4, -6 if not big else -2), la=(150, 170), ra=(120, 150), face="ko", mouth=.8, ll=(8, 0), rl=(24, -10), prop=260)])
    A["wake"] = (6, False, [dict(hip=(0, -6), lean=26, ll=(60, -30), rl=(-10, -70), la=(30, 20), ra=(20, 20), face="ko", mouth=.5, prop=150)])
    A["cured"] = (8, True, [dict(cured=True, face="happy", lean=0, hip=(0, z), la=(150, 176), ra=(a + 14, 178), mouth=1, ll=l, rl=r, prop=190) for z, a, l, r in ((0, 130, (8, 2), (-8, -12)), (5, 150, (26, -26), (-10, -40)), (8, 165, (30, -30), (-10, -48)), (3, 145, (16, -8), (-10, -26)))])
    return A


# -------------------------------------------------------------- BOLINHA
def bolinha(d, p):
    """Bola de sorvete viva com perninhas de casquinha."""
    g = dict(sq=0.0, z=0.0, leg=0, face="on", rot=0, off=(0, 0), mouth=.5, color="#ff9cc0", lean=0)
    g.update(p)
    b = 15 + g["z"]
    d.m = T(g["off"][0], 0, g["off"][1]) @ T(0, 0, b) @ R("Y", g["rot"] + g["lean"]) @ T(0, 0, -b)
    for s, y in ((g["leg"], 4), (-g["leg"], -4)):
        f = limb(d, (0, y, b - 8), s, s * .4, 3.6, 3.4, (2.2, 2, 2), WOOD); d.ell((f[0] + 1.4, y, f[2]), (3.8, 2.8, 2.2), M(("#8a4a2c", .5)))
    k = g["sq"]
    r = (13 * (1 + k * .5), 13 * (1 + k * .5), 12 * (1 - k))
    c = mat(g["color"], .5, 0, .3)
    d.ell((0, 0, b), r, c)
    for i in range(9):
        a = i / 9 * 2 * pi
        d.ell((cos(a) * r[0] * .8, sin(a) * r[1] * .8, b - r[2] * .55 + sin(i * 2.6)), (4.4, 4.4, 3.4), c)
    d.ell((-1, 0, b + r[2] * .72), (8.6, 8.6, 4.4), mat("#6b3424", .3, 0, .6))
    for i in range(5):
        a = i / 5 * 2 * pi + .5
        d.ell((-1 + cos(a) * 7.4, sin(a) * 7.4, b + r[2] * .5), (2.2, 2.2, 3.6), mat("#6b3424", .3, 0, .6))
    d.ell((-1, 0, b + r[2] + 4), 3.6, M(RED)); d.cap((-1, 0, b + r[2] + 7), (-4, 0, b + r[2] + 12), .7, .5, mat("#4a7a3a", .6))
    fr = (r[0], r[1], r[2])
    with at_head(d, (0, 0, b), 0):
        mark(d, "bolinha", fr, g["face"], g["mouth"])


def bolinha_anims():
    W = [dict(leg=38 * sin(i / 6 * 2 * pi), z=3 * abs(sin(i / 6 * 2 * pi)), sq=.12 * cos(i / 6 * 4 * pi), lean=6) for i in range(6)]
    return {"idle": (7, True, [dict(sq=s) for s in (0, .06, .12, .06)]), "walk": (13, True, W),
            "windup": (10, True, [dict(sq=.26, face="mad", mouth=.2, lean=-10), dict(sq=.3, face="mad", mouth=.2, lean=-12)]),
            "attack": (14, False, [dict(sq=-.18, z=7, face="mad", mouth=1, lean=30, leg=40, off=(6, 0)), dict(sq=-.1, z=8, face="mad", mouth=1, lean=36, leg=40, off=(10, 0)), dict(sq=.2, off=(8, 0), mouth=.6), dict(sq=.05, off=(3, 0))]),
            "hurt": (10, False, [dict(sq=-.14, face="ko", mouth=1, lean=-26), dict(sq=.1, face="ko", lean=-10)]),
            "fly": (11, True, [dict(rot=-60, face="ko", mouth=1, leg=40, off=(0, 4)), dict(rot=-150, face="ko", mouth=1, leg=-40, off=(0, 4)), dict(rot=-250, face="ko", mouth=1, leg=20, off=(0, 4))]),
            "down": (4, False, [dict(sq=.52, face="ko", z=-6, leg=70)]), "wake": (6, False, [dict(sq=.25, face="blink", z=-2)])}


# -------------------------------------------------------------- SORVETÃO
def sorvetao(d, p):
    """Sorveteiro gigante: cabeça de três bolas numa casquinha, bigode de chantili, pegador enorme."""
    g = dict(hip=(0, 0), lean=0, head=0, la=(30, 60), ra=(20, 60), ll=(8, 2), rl=(-8, -10), face="on", mouth=.4, br=0.0, tool=20, spew=0.0, rot=0, off=(0, 0), melt=0.0, wob=0.0)
    g.update(p)
    hip = (g["hip"][0], 0, 34 + g["hip"][1])
    d.m = T(g["off"][0], 0, g["off"][1]) @ T(*hip) @ R("Y", g["rot"]) @ T(-hip[0], 0, -hip[2])
    for ang, y in ((g["ll"], 17), (g["rl"], -17)):
        f = limb(d, (hip[0], y, hip[2]), *ang, 14, 13, (11, 10, 9), ("#5c86c8", .7))
        d.obj(unit("sphere"), T(f[0] + 5, y, f[2] - 1) @ S(14, 9.5, 6.6), M(("#6b3040", .35, 0, .3)))
    belly = pol(hip, 180 - g["lean"], 20)
    chest = pol(hip, 180 - g["lean"], 40 + g["br"])
    d.ell(belly, (31, 31, 30 + g["br"]), mat("#fff6ee", .7))
    d.cap(belly, chest, 28, 21, mat("#fff6ee", .7))
    for i in range(7):                                      # listras do uniforme
        a = -130 + i * 38
        d.obj(unit("sphere"), T(*belly) @ R("Z", a) @ T(23.4, 0, 0) @ R("Y", 0) @ S(8.2, 3.4, 21.5), M(("#ff8fae", .7)))
    d.obj(unit("sphere"), T(belly[0] + 13, -4, belly[2] - 6) @ S(20.5, 21, 22), mat("#8fe0cc", .75))       # avental
    d.ell((belly[0] + 30, -14, belly[2] - 3), (4.6, 8.4, 6.4), mat("#6cc4b0", .75))
    for q in range(3):
        d.obj(unit("cone"), T(belly[0] + 34, -17 + q * 4, belly[2] + 1) @ S(1.7, 1.7, 9), M(WOOD))
    d.ell((chest[0] + 15, 0, chest[2] + 4), (6, 5, 5), M(RED))
    for s in (-1, 1):
        d.ell((chest[0] + 14, s * 9, chest[2] + 4), (4.6, 8, 6.6), M(RED))
    # braço de trás
    def arm(s, ang):
        sh = (chest[0], s * 20, chest[2] - 5)
        k = pol(sh, ang[0], 21, s * 5); e = pol(k, ang[1], 20, -s * 6)
        d.cap(sh, k, 9.6, 8.4, mat("#fff6ee", .7)); d.cap(k, e, 7, 6.6, M(SKIN_Z)); d.ell(e, 9, M(SKIN_Z))
        return e
    arm(1, g["la"])
    with at_head(d, pol(chest, 180 - g["lean"] - g["head"], 22), g["lean"] * .4 + g["head"]):
        r = (23, 24, 21)
        d.ell((0, 0, 0), r, M(SKIN_Z)); d.ell((5, 0, -8), (19, 21, 14), M(SKIN_Z))
        f = g["face"]
        mark(d, "sorvetao", r, f, g["mouth"])
        d.ell((25, 0, -3), (5.6, 6, 5), mat("#ef7f93", .5))
        for s in (-1, 1):                                   # bigode de chantili
            for q in range(4):
                d.ell((23 - q * 2.6, s * (4 + q * 5), -9 + q * q * .55), (4.6, 4.6 - q * .5, 4.4 - q * .7), mat("#fffaf0", .7))
        m = g["mouth"]
        d.ell((21, 0, -15 - m), (4, 7, 1.6 + 4.6 * m), mat("#5c2140", .5))
        w = g["wob"]
        d.obj(unit("cyl"), T(-2, 0, 13) @ S(26, 27, 6), M(WOOD))
        for x, z, rr, c in ((-2, 24, 19, "#ff9cc0"), (-3 + w, 42, 16.5, "#fff0c8"), (-4 + w * 2.2, 58, 13.5, "#8fe0cc")):
            z -= g["melt"] * (z - 14) * .35
            d.ell((x, 0, z), (rr * (1 + g["melt"] * .2), rr * (1 + g["melt"] * .2), rr * .9 * (1 - g["melt"] * .3)), mat(c, .45, 0, .35))
            for i in range(10):
                a = i / 10 * 2 * pi
                d.ell((x + cos(a) * rr * .86, sin(a) * rr * .86, z - rr * .42 - (i % 3) * 1.6 * (1 + g["melt"] * 3)), (rr * .27, rr * .27, rr * .24 * (1 + g["melt"])), mat(c, .45, 0, .35))
        top = (-4 + w * 2.6, 0, 73 - g["melt"] * 20)
        d.ell(top, 6, M(RED)); d.cap((top[0], 0, top[2] + 5), (top[0] - 5, 0, top[2] + 13), 1, .7, mat("#4a7a3a", .6))
        for i in range(12):
            a = i * 2.4
            x, z, rr = ((-2, 24, 19), (-3 + w, 42, 16.5), (-4 + w * 2.2, 58, 13.5))[i % 3]
            z -= g["melt"] * (z - 14) * .35
            d.obj(unit("sphere"), T(x + cos(a) * rr * .84, sin(a) * rr * .84, z + rr * .44 * (1 - g["melt"] * .3)) @ R("Z", i * 50) @ R("Y", 60) @ S(1.2, 1.2, 3), mat(("#ffd23f", "#e23b4e", "#3aa6d8")[i % 3], .4, .2))
    e = arm(-1, g["ra"])
    m = T(*e) @ R("Y", -g["tool"])                         # pegador gigante
    d.obj(unit("cyl"), m @ T(0, -2, -32) @ S(3.4, 3.4, 42), mat("#ffd9e4", .35, 0, .5))
    d.obj(unit("cyl"), m @ T(0, -2, -10) @ S(4.4, 4.4, 14), M(RED))
    d.obj(unit("sphere"), m @ T(0, -2, -44) @ S(16, 15, 14), mat("#c9d4e6", .22, 0, .4, 0, .75))
    if g.get("load", True):
        d.obj(unit("sphere"), m @ T(5, -4, -47) @ S(14, 14, 13), mat("#ff9cc0", .45, 0, .35))


def sorvetao_anims():
    A = {"idle": (5, True, [dict(br=b, wob=w, mouth=.3 + b * .08) for b, w in ((0, 0), (1.4, .8), (2.4, 0), (1.4, -.8))]),
         "walk": (8, True, [dict(rl=leg_cycle(i, 6, 20, 20)[0], ll=leg_cycle(i, 6, 20, 20)[1], hip=(0, -2.4 * abs(cos(i / 6 * 2 * pi))), wob=2.2 * sin(i / 6 * 2 * pi), la=(30 + 16 * sin(i / 6 * 2 * pi), 60), tool=20 + 8 * sin(i / 6 * 2 * pi)) for i in range(6)]),
         "windup": (8, True, [dict(lean=-12, ra=(170, 196), tool=214 + k, la=(-20, 40), face="mad", mouth=.8, wob=-3, hip=(-5, 0), ll=(16, 4), rl=(-14, -22)) for k in (0, 6)]),
         "attack": (13, False, [dict(lean=12, ra=(126, 118), tool=120, la=(-30, 10), face="mad", mouth=1, wob=3, hip=(4, 0), ll=(20, 4), rl=(-18, -28)),
                                dict(lean=26, ra=(74, 64), tool=52, la=(-44, 0), face="mad", mouth=1, wob=6, hip=(10, -4), ll=(32, 2), rl=(-26, -40)),
                                dict(lean=24, ra=(72, 62), tool=54, la=(-40, 0), face="mad", mouth=.9, wob=3, hip=(10, -4), ll=(32, 2), rl=(-26, -40)),
                                dict(lean=8, ra=(44, 70), tool=36, wob=-2, hip=(4, 0))]),
         "scan_up": (8, True, [dict(lean=-10, head=-10, mouth=.1, face="mad", la=(60, 130), ra=(40, 80), br=4 + k, wob=k) for k in (0, 2)]),
         "scan": (12, True, [dict(lean=14, head=6, mouth=1.7 + k * .2, face="mad", la=(-30, 10), ra=(-20, 30), wob=3 + k, ll=(18, 2), rl=(-16, -26), hip=(3, 0)) for k in (0, 1)]),
         "print": (8, True, [dict(ra=(60, 90), tool=80, face="mad", hip=(0, 0), wob=2), dict(ra=(100, 130), tool=130, face="mad", hip=(0, -3), wob=-2, mouth=1), dict(ra=(40, 60), tool=40, face="mad", hip=(0, 0), wob=3, mouth=.6)]),
         "hurt": (10, False, [dict(lean=-10, face="ko", mouth=1, wob=-5), dict(lean=-5, face="ko", mouth=.6, wob=-2)]),
         "stun": (6, True, [dict(lean=8, head=8, face="ko", mouth=1, melt=.35, wob=w, la=(130, 200), ra=(6, 6), tool=0, hip=(0, -5), ll=(20, -4), rl=(-14, -26)) for w in (-3, 3)]),
         "down": (4, False, [dict(lean=-8, rot=-6, hip=(0, -20), ll=(80, 86), rl=(74, 84), la=(20, 10), ra=(10, 40), tool=80, face="ko", mouth=.8, melt=.9, load=False)])}
    return A


# ------------------------------------------------------------------ MAMÃE
M_DRESS, M_FLOWER, M_CORE = ("#2b2233", .8), ("#f08fb4", .7), ("#ffd0de", .7)
M_BERET, M_BAND, M_SHOE = ("#1d1a26", .8), ("#3a3448", .5), ("#241c2c", .5)
M_HAIR, M_HAIR2 = ("#2f1713", .45, 0, .12), ("#3f2019", .45, 0, .12)


def mamae(d, p):
    """Adulta: pernas e tronco mais compridos que os da Isis, cabeça menor. Boina, cabelo liso e vestido florido."""
    g = dict(lean=0, head=0, la=(14, 30), ra=(-10, 24), ll=(5, 1), rl=(-6, -7), face="on", br=0.0, hair=0.0)
    g.update(p)
    hip = (0, 0, 38)
    chest = pol(hip, 180 - g["lean"], 20 + g["br"])
    neck = pol(chest, 180 - g["lean"], 6)
    head = pol(neck, 180 - g["lean"] - g["head"], 14)
    for ang, y in ((g["ll"], 4.6), (g["rl"], -4.6)):
        f = limb(d, (hip[0], y, hip[2]), *ang, 18.5, 17.5, (4.6, 3.7, 2.8), SKIN)
        d.obj(unit("sphere"), T(f[0] + 2.6, y, f[2] - .6) @ S(6.4, 3.6, 3.2), M(M_SHOE))
    keep = d.m.copy()
    d.m = d.m @ T(*hip)
    d.frill(6.4, -13.5, 5.5, 13.2, mat(*M_DRESS), 8, .08, .4, 0)
    d.ell((0, 0, 5.5), (6.6, 7.0, 3), M(M_BAND))
    d.m = keep
    d.cap(pol(hip, 180 - g["lean"], 5), pol(hip, 180 - g["lean"], 11), 6, 6, M(M_DRESS))
    d.cap(pol(hip, 180 - g["lean"], 11), (chest[0], 0, chest[2] - 2), 6.4, 6.8, M(M_DRESS))
    d.cap((chest[0], 0, chest[2]), neck, 3.8, 3.0, M(SKIN))
    d.ell((chest[0] + .6, 0, chest[2] + 1.6), (5.2, 8, 3), M(SKIN))
    for y in (-4.6, 4.6):                                    # alças
        d.cap((chest[0] + 5.2, y * .9, chest[2] - 2), (chest[0] + 1, y, chest[2] + 4.4), 1.3, 1.3, M(M_DRESS))
    # flores: (ângulo em volta do corpo, altura acima do quadril, distância)
    for a, z, r in ((-75, 13, 6.9), (-30, 16.5, 6.9), (5, 11.5, 6.9), (-55, 8.5, 6.9), (-85, -1, 8.8), (-48, -5, 10.4), (-10, 0, 8.9),
                    (-68, -9.5, 12.2), (-28, -10.5, 12.6), (12, -7, 11.2), (-105, -6, 10.8)):
        q = (cos(radians(a)) * r, sin(radians(a)) * r, hip[2] + z)
        d.ell(q, 2.0, M(M_FLOWER))
        d.ell((q[0] * 1.1, q[1] * 1.1, q[2] + .3), 1.0, M(M_CORE))
    for ang, y in ((g["la"], 7.6), (g["ra"], -7.6)):
        e = limb(d, (chest[0], y, chest[2] - .5), *ang, 12, 11, (3.4, 2.9, 2.4), SKIN, None, 3 if y > 0 else -3)
        d.ell(e, (3, 2.8, 3.1), M(SKIN))
    h = g["hair"]
    with at_head(d, (head[0], 0, head[2] + 1), g["lean"] * .5 + g["head"], 0, .94):
        for j, (y, ln, rr) in enumerate(((-13, 48, 5.4), (-7.5, 53, 6.6), (0, 55, 7.2), (7.5, 53, 6.6), (13, 47, 5.2))):
            pts = [(-9 - 3 * sin(t * 2.4) - h * 10 * t * t, y * (1 - .1 * t), 8 - ln * t) for t in [i / 6 for i in range(7)]]
            d.chain(pts, [rr * (1 - .45 * (i / 6) ** 3) for i in range(7)], M(M_HAIR if j % 2 else M_HAIR2))
        d.ell((0, 0, 0), (16.6, 16.4, 16.6), M(SKIN))
        d.ell((3.8, 0, -8), (11.4, 11.6, 9.6), M(SKIN))
        d.ell((-3.8, 0, 3.4), (17.8, 18.2, 17.2), M(M_HAIR))
        for y in (-15.6, 15.6):                              # mechas retas que passam do ombro
            d.chain([(7, y * .9, 9), (7.5 - h * 2, y * 1.03, -4), (6 - h * 5, y, -19), (4.5 - h * 8, y * .92, -33)], [4.6, 4.4, 3.9, 1.6], M(M_HAIR2 if y < 0 else M_HAIR))
        d.ell((10.5, -7.5, 11.4), (6.4, 8.6, 4.2), M(M_HAIR), R("X", -30))
        d.ell((10.5, 8.5, 11.2), (6.2, 7.4, 4.2), M(M_HAIR2), R("X", 32))
        mark(d, "isis", (16.5, 16.2, 16.2), g["face"])
        b = T(-1.5, 0, 15.5) @ R("X", -9) @ R("Y", -6)       # boina caída para o lado
        d.obj(unit("sphere"), b @ S(18.2, 18.6, 3.4), M(M_BAND))
        d.obj(unit("sphere"), b @ T(-2, 3, 4.2) @ S(20.5, 21.5, 6.6), M(M_BERET))
        d.obj(unit("sphere"), b @ T(-2, 3, 11) @ S(1.3, 1.3, 2.2), M(M_BERET))


def mamae_anims():
    """Aceno calmo: um braço no peito e o outro balançando no alto."""
    A = []
    for i in range(12):
        t = i / 12 * 2 * pi
        A.append(dict(br=.6 + .6 * sin(t), la=(118 + 4 * sin(t), 158 + 20 * sin(t * 2)), ra=(16, 112), head=2 * sin(t),
                      hair=.05 + .04 * sin(t - 1), face="blink" if i == 9 else ("happy" if i > 9 or i < 3 else "on")))
    return {"aceno": (7, True, A)}


DOLLS = {
    "mamae": (mamae, mamae_anims, 128, 176, 62, 160, 22),
    "isis": (isis, isis_anims, 160, 140, 68, 124, 22), "flor": (flor, flor_anims, 84, 76, 42, 64, 22),
    "loba": (loba, None, 292, 232, 132, 204, 22),
    "bocejo": (lambda d, p: zombie(d, p, BOCEJO), lambda: zombie_anims(), 132, 112, 62, 98, 22),
    "rodinha": (lambda d, p: zombie(d, p, RODINHA), lambda: zombie_anims(run=True), 124, 104, 58, 90, 22),
    "algodao": (lambda d, p: zombie(d, p, ALGODAO), lambda: zombie_anims(big=True), 224, 184, 92, 158, 22),
    "gelado": (lambda d, p: zombie(d, p, GELADO), lambda: zombie_anims(), 132, 112, 62, 98, 22),
    "pirulito": (lambda d, p: zombie(d, p, PIRULITO), lambda: zombie_anims(run=True), 124, 120, 58, 106, 22),
    "chiclete": (lambda d, p: zombie(d, p, CHICLETE), lambda: zombie_anims(big=True), 224, 200, 92, 174, 22),
    "pipoca": (pipoca, bolinha_anims, 80, 76, 38, 62, 22),
    "manivela": (lambda d, p: zombie(d, p, MANIVELA), lambda: zombie_anims(big=True), 224, 200, 92, 174, 22),
    "canudo": (lambda d, p: zombie(d, p, CANUDO), lambda: zombie_anims(big=True), 224, 200, 92, 174, 22),
    "reflexo": (lambda d, p: zombie(d, p, REFLEXO), lambda: zombie_anims(big=True), 224, 200, 92, 174, 22),
    "barao": (lambda d, p: zombie(d, p, BARAO), lambda: zombie_anims(big=True), 224, 200, 92, 174, 22),
    "morcegoma": (morcegoma, bolinha_anims, 80, 76, 38, 62, 22),
    "bolinha": (bolinha, bolinha_anims, 80, 76, 38, 62, 22), "sorvetao": (sorvetao, sorvetao_anims, 312, 276, 134, 240, 22),
}


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    quick = "--rapido" in sys.argv
    sample = "--amostra" in sys.argv              # só um quadro de cada, para olhar o modelo
    names = [a for a in sys.argv[1:] if a in DOLLS] or [k for k in DOLLS if DOLLS[k][1]]
    for n in names:
        build, anims, w, h, ox, oy, smp = DOLLS[n]
        A = anims()
        if sample:
            pick = [k for k in ("idle", "attack", "slam", "stun", "howl", "cured", "win") if k in A][:4]
            A = {k: (1, False, [A[k][2][min(1, len(A[k][2]) - 1) if k != "slam" else 2]]) for k in pick}
            sheet(A, build, w, h, ox, oy, samples=12, tmp=f"/tmp/{n}_raw.png")[0].save(f"/tmp/{n}_am.png")
            continue
        im, meta = sheet(A, build, w, h, ox, oy, samples=8 if quick else smp, tmp=f"/tmp/{n}_raw.png")
        im.save(f"{OUT}/{n}.png")
        json.dump(meta, open(f"{OUT}/{n}.json", "w"), indent=1)
        print(n, im.size, flush=True)
