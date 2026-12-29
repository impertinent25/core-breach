"""Poses extremas dos dez golpes da série da Isis: preparo, contato e assentamento, com um quadro de borrão entre os dois primeiros e a volta do cabelo.
Blender em background, sem alterar os módulos do boneco:
blender -b --factory-startup -t 4 -P tools/golpes_v077.py -- assets/golpes_v077 [classica bailarina ...]
Sem nomes, desenha as 31 roupas e pula o PNG que já existe na pasta. Com nomes, redesenha só esses.
"""
import json, struct, sys, tempfile, time, types, zlib
from math import cos, radians, sin
from pathlib import Path
import bpy
import numpy as np
from mathutils import Vector
sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
try:
    import PIL
except ImportError:
    sys.modules["PIL"] = types.SimpleNamespace(Image=None)
import sheets32 as sh, pixfin, roupas
from px32 import Q, U, gd
from toon3d import R, S, T, mesh_from

W, H, OX, OY, COLS = 144, 124, 72, 106, 6
IDLE = sh.an.ISIS

# apoio: perna presa no chão, no lugar em que ela fica na pose parada. legl: perna de trás esticada. capa: graus que a peça das costas desgira, para não furar o chão com o tronco deitado. soco/pe: aumento da mão ou do sapato que acerta.
# arco: (centro x, centro y, raio x, raio y, grau inicial, grau final, largura), em pixels a partir da âncora, y para baixo.
GOLPES = {
    "m1": (dict(apoio="rl"), [
        dict(lean=-10, turn=12, la=(70, 112), arml=1.3, ra=(-94, -84), arm=2.5, ll=(30, -20), rl=(6, -44), hair=-.6, sway=4, sq=.05, soco="ra"),
        dict(lean=4, turn=34, ra=(40, 80), la=(20, 30), ll=(50, -22), rl=(-26, -52), hair=1.5, sway=-3, sq=.05, arco=(8, -22, 45, 9, 196, 332, 14), braco=True),
        dict(lean=12, head=-6, turn=50, ra=(92, 90), arm=3.4, la=(-72, -40), arml=1.5, ll=(80, -32), rl=(-54, -70), hair=2.3, sway=-7, sq=.1, soco="ra"),
        dict(lean=16, turn=30, ra=(40, 82), arm=1.8, la=(84, 122), arml=1.5, ll=(52, -26), rl=(-36, -62), hair=-1.6, sway=9, sq=.05),
        dict(lean=6, turn=22, ra=(20, 84), arm=1.3, la=(60, 118), arml=1.3, ll=(34, -20), rl=(-18, -50), hair=.7, sway=-4)]),
    "m2": (dict(apoio="ll"), [                              # chute alto de frente, tronco em pé
        dict(lean=-8, turn=26, rl=(122, -14), legk=2.6, ll=(18, -10), la=(120, 150), arml=1.5, ra=(-50, 30), arm=1.6, hair=-.6, sway=4),
        dict(lean=-4, turn=28, rl=(60, 40), ll=(0, -20), la=(60, 110), arml=1.4, ra=(-60, -20), arm=1.4, hair=1.3, sway=3, arco=(2, -30, 44, 24, 236, 372, 16)),
        dict(lean=-14, head=6, turn=32, rl=(116, 114), legk=2.7, ll=(-10, -12), la=(-50, -10), arml=1.5, ra=(-96, -80), arm=1.8, hair=1.3, sway=7, pe="rl"),
        dict(lean=20, turn=26, rl=(76, 4), legk=1.3, ll=(10, -34), la=(-80, -40), arml=1.7, ra=(70, 110), arm=1.6, hair=-1.5, sway=-8, sq=.06),
        dict(lean=14, turn=14, rl=(30, -30), legk=1.2, ll=(24, -40), la=(-40, 0), arml=1.3, ra=(-40, 0), arm=1.4, hair=.6, sway=4, sq=.06)]),
    "m6": (dict(apoio="ll"), [                              # gancho: agacha fundo e sobe com o corpo todo
        dict(lean=44, turn=20, ra=(-84, -70), arm=1.7, la=(70, 130), arml=1.3, ll=(84, -60), rl=(30, -80), hair=-.7, sway=4, sq=.14, soco="ra"),
        dict(lean=10, turn=34, ra=(40, 80), la=(-20, 20), ll=(40, -30), rl=(-10, -50), hair=-1.2, sway=-4, sq=.02, arco=(10, -40, 30, 34, 238, 392, 17), braco=True),
        dict(lean=-16, head=-6, turn=46, ra=(132, 142), arm=3.0, la=(-40, -70), arml=1.6, ll=(4, -4), rl=(-30, -70), legk=1.2, hair=-1.3, sway=8, sq=-.12, soco="ra"),
        dict(lean=-22, turn=46, ra=(108, 134), arm=1.9, la=(-70, -100), arml=1.5, ll=(14, -14), rl=(-14, -46), hair=1.4, sway=-8, sq=-.04),
        dict(lean=0, turn=40, ra=(80, 140), arm=1.5, la=(-20, 40), arml=1.3, ll=(20, -20), rl=(-14, -40), hair=-.7, sway=4)]),
    "m7": (dict(apoio="ll"), [                              # varredura: gira de costas agachada e a perna passa no chão
        dict(lean=34, turn=120, la=(80, 60), arml=1.6, ra=(-60, -40), arm=1.6, ll=(96, -72), rl=(70, -90), hair=-.6, sway=5, sq=.16),
        dict(lean=10, turn=50, rl=(50, 40), ll=(100, -76), la=(-40, -20), arml=1.5, ra=(-30, 40), hair=1.6, sway=5, sq=.12, arco=(4, -5, 52, 7, 176, 336, 13)),
        dict(lean=-52, head=30, turn=24, capa=60, rl=(84, 84), legk=2.7, ll=(112, -74), la=(-70, -40), arml=1.4, ra=(-52, -24), arm=1.35, hair=1.2, sway=9, sq=.12, pe="rl"),
        dict(lean=30, turn=-24, rl=(66, 60), legk=1.9, ll=(100, -70), la=(60, 30), arml=1.8, ra=(20, 0), arm=1.6, hair=-1.5, sway=-9, sq=.12),
        dict(lean=34, turn=10, rl=(20, -60), legk=1.2, ll=(70, -60), la=(40, 30), arml=1.5, ra=(-40, -10), arm=1.4, hair=.7, sway=4, sq=.1)]),
    "m3": (dict(apoio="ll"), [                              # giro inteiro: acerta de costas, com o calcanhar, olhando por cima do ombro
        dict(lean=-6, turn=100, rl=(30, -50), legk=1.3, ll=(-4, -10), la=(110, 120), arml=1.8, ra=(-100, -110), arm=1.9, hair=-.6, sway=6, sq=-.04),
        dict(lean=14, turn=170, rl=(30, -70), ll=(4, -14), la=(84, 70), ra=(-84, -40), arm=1.3, hair=1.6, sway=8, arco=(0, -30, 52, 14, 150, 352, 16)),
        dict(lean=48, head=-26, turn=256, rl=(-98, -96), legk=3.2, ll=(10, -4), la=(70, 110), arml=1.6, ra=(50, 90), arm=1.5, hair=-1.2, sway=-9, pe="rl"),
        dict(lean=16, turn=326, rl=(10, -60), legk=1.5, ll=(20, -30), la=(100, 90), arml=1.7, ra=(-90, -70), arm=1.8, hair=1.8, sway=-10, sq=.06),
        dict(lean=12, turn=378, rl=(-30, -70), legk=1.2, ll=(26, -30), la=(70, 110), arml=1.4, ra=(-60, -20), arm=1.4, hair=.8, sway=5, sq=.05)]),
    "crescente": (dict(apoio="ll"), [                       # perna na vertical, de baixo até acima da cabeça
        dict(lean=40, turn=22, rl=(-66, -92), legk=2.0, ll=(46, -56), la=(88, 106), arml=1.6, ra=(-104, -90), arm=1.9, hair=-.8, sway=5, sq=.12),
        dict(lean=-6, turn=30, rl=(40, 10), ll=(14, -30), la=(-40, 0), arml=1.5, ra=(-60, -30), arm=1.5, hair=1.4, sway=4, arco=(0, -42, 42, 44, 240, 408, 16)),
        dict(lean=-46, head=20, turn=34, rl=(154, 162), legk=2.7, ll=(-6, -8), la=(-84, -60), arml=1.8, ra=(-40, -20), arm=1.5, hair=.9, sway=8, sq=-.12, pe="rl"),
        dict(lean=-20, turn=22, rl=(120, 100), legk=1.8, ll=(-4, -20), la=(-110, -90), arml=1.7, ra=(-84, -54), arm=1.8, hair=-1.3, sway=-9, sq=-.05),
        dict(lean=8, turn=22, rl=(60, -30), legk=1.3, ll=(30, -50), la=(70, 118), arml=1.4, ra=(-50, -10), arm=1.5, hair=.7, sway=4, sq=.04)]),
    "tesoura": (dict(), [                                   # salto aberto: uma perna para cada lado, tronco em pé
        dict(lean=34, turn=20, rot=14, hip=(-2, 8), rl=(118, -40), legk=1.3, ll=(110, -50), la=(60, 120), arml=1.3, ra=(50, 110), arm=1.4, hair=-.6, sway=4, sq=.06),
        dict(lean=4, turn=28, hip=(0, 14), rl=(100, 60), legk=1.3, ll=(-50, -70), la=(-60, -90), arml=1.4, ra=(60, 100), arm=1.3, hair=1.2, sway=4, arco=(2, -26, 48, 40, 74, -8, 16)),
        dict(lean=-4, head=-4, turn=38, hip=(-4, 16), rl=(93, 90), legk=2.6, ll=(-93, -90), legl=2.3, la=(-120, -130), arml=2.1, ra=(110, 60), arm=1.2, hair=1.0, sway=2, sq=-.08, pe="rl"),
        dict(lean=16, turn=26, hip=(2, 9), rl=(60, 10), legk=1.5, ll=(-40, -80), legl=1.3, la=(-90, -70), arml=1.6, ra=(-70, -40), arm=1.5, hair=-1.4, sway=-9),
        dict(lean=10, turn=18, hip=(2, 6), rl=(40, -40), legk=1.3, ll=(10, -50), la=(40, 90), arml=1.5, ra=(-50, -20), arm=1.5, hair=.7, sway=4)]),
    "voadora": (dict(), [                                   # mergulho: sobe encolhida e desce em diagonal com o pé na frente
        dict(lean=20, turn=10, hip=(-10, 20), rl=(120, -20), legk=1.4, ll=(118, -60), la=(140, 165), arml=1.7, ra=(-110, -130), arm=2.0, hair=.8, sway=3, sq=-.04),
        dict(lean=-6, turn=24, hip=(-2, 18), rl=(60, 40), ll=(70, -60), la=(-100, -120), arml=1.6, ra=(-100, -120), arm=1.6, hair=1.2, sway=4, arco=(-6, -52, 50, 44, 196, 330, 15)),
        dict(lean=-34, head=12, turn=32, hip=(-3, 15), rl=(62, 60), legk=2.75, ll=(104, -66), la=(-120, -134), arml=1.9, ra=(-96, -112), arm=2.0, hair=1.5, sway=9, pe="rl"),
        dict(lean=24, turn=20, hip=(4, 2), rl=(60, 6), legk=1.6, ll=(70, -70), la=(60, 40), arml=1.6, ra=(-96, -80), arm=1.8, hair=-1.5, sway=-9, sq=.1),
        dict(lean=16, turn=18, hip=(4, 2), rl=(20, -50), legk=1.3, ll=(50, -60), la=(70, 110), arml=1.5, ra=(-60, -30), arm=1.4, hair=.8, sway=5, sq=.05)]),
    "joelho61": (dict(), [                                  # agarra no alto e puxa contra o joelho
        dict(lean=-14, turn=22, hip=(-7, 3), rl=(-50, -110), legk=1.7, ll=(-10, -40), la=(118, 118), ra=(112, 112), arm=2.3, arml=2.3, hair=.6, sway=4),
        dict(lean=6, turn=26, hip=(2, 6), rl=(40, -60), legk=1.2, ll=(-20, -50), la=(60, 40), ra=(40, 20), arm=1.6, arml=1.6, hair=1.0, sway=4, arco=(10, -30, 22, 24, 226, 384, 18), coxa=True),
        dict(lean=14, head=-14, turn=36, hip=(8, 12), rl=(116, -34), legk=3.3, ll=(-26, -34), la=(-20, -50), ra=(-50, -80), arm=2.0, arml=1.6, hair=1.6, sway=9, joelho=True),
        dict(lean=-6, turn=18, hip=(6, 9), rl=(60, -40), legk=1.5, ll=(-16, -70), la=(60, 130), ra=(40, 120), arm=1.7, arml=1.7, hair=-1.5, sway=-9),
        dict(lean=-24, turn=18, hip=(6, 7), rl=(28, -70), legk=1.3, ll=(-20, -84), la=(134, 158), ra=(124, 150), arm=2.5, arml=2.5, hair=.8, sway=4, sq=-.05)]),
    "queda61": (dict(), [
        dict(lean=-36, head=8, turn=22, hip=(0, 7), rl=(-24, -104), legk=1.4, ll=(8, -86), la=(140, 164), ra=(130, 156), arm=2.7, arml=2.8, hair=.6, sway=5, sq=-.1, soco="la ra"),
        dict(lean=18, turn=24, hip=(4, 4), rl=(-44, -100), legk=1.4, ll=(-20, -90), la=(66, 62), ra=(62, 58), arm=2.5, arml=2.5, hair=1.6, sway=-5, arco=(4, -30, 44, 48, 118, -20, 18), braco=True),
        dict(lean=60, head=-18, turn=30, hip=(10, 2), rl=(-60, -96), legk=1.5, ll=(-76, -112), la=(68, 58), ra=(60, 52), arm=2.3, arml=2.2, hair=2.6, sway=-9, soco="la ra"),
        dict(lean=44, turn=16, hip=(5, -7), rl=(-20, -82), legk=1.3, ll=(62, -50), la=(48, 38), arml=1.6, ra=(-88, -70), arm=1.8, hair=-1.8, sway=10, sq=.12),
        dict(lean=26, turn=16, hip=(3, -5), rl=(-14, -70), legk=1.2, ll=(44, -40), la=(44, 60), arml=1.4, ra=(-50, -30), arm=1.5, hair=.8, sway=-5, sq=.06)]),
}
# Acertos de uma roupa só: {roupa: {quadro: campos}}. vento: brisa própria da peça das costas.
# Agachada de costas, a capa parada atravessava os braços; na unicórnio a cauda tocava a borda da célula.
CAPA = {15: dict(capa=0, vento=.3)}
AJUSTES = dict({n: CAPA for n in ("heroina", "rainha", "elfa", "vampirinha", "ceifadora")}, cavaleira={**CAPA, 20: dict(capa=0, vento=.25)}, unicornio={17: dict(phase=3.3)})
# Último tom das duas capas vermelhas: o automático é rosa e, com a luz de cima, tomava a capa inteira.
for k, luz in (("#f03048", "#ff5058"), ("#d8284e", "#f04a68")):
    sh.CH[k] = (*sh.auto(k)[:3], luz)
POSES = ("preparo", "borrao", "contato", "assenta", "volta")
# Quadro de cada passo, com o contato nos mesmos from..to de player.gd e chutes.gd (24 qps).
# Os quatro golpes de um só passo de preparo não têm o borrão aqui: Player.sync_view o põe no fim desse passo.
PASSO = {k: [0, 2, 2, 3, 4, 4] for k in ("m1", "m2", "m6", "m7")}
PASSO.update({k: [0, 1, 2, 2, 3, 4] for k in ("crescente", "tesoura", "voadora", "joelho61", "queda61")}, m3=[0, 1, 2, 2, 3, 4, 4])
MEMBRO = dict(m1="ra", m6="ra", queda61="ra", joelho61="joelho")          # o resto acerta com o pé da frente


def fk(p):
    """Pés, mãos, joelho da frente e cabeça na tela, em pixels a partir da âncora. Mesma conta de gen_dolls.isis."""
    p = dict(IDLE, **p)
    hip = Vector((p["hip"][0], 0, 20 + p["hip"][1]))
    k = p["sq"]
    m = R("Z", -42) @ S(1 + k * .55, 1 + k * .55, 1 - k) @ T(p["off"][0], 0, p["off"][1]) @ T(*hip) @ R("Y", p["rot"]) @ R("Z", p["turn"]) @ T(-hip.x, 0, -hip.z)
    chest = gd.pol(hip, 180 - p["lean"], 16)
    neck = gd.pol(chest, 180 - p["lean"], 4)
    pts = {"cabeca": gd.pol(neck, 180 - p["lean"] - p["head"], 17)}
    for q, y, e in (("ll", 5, p.get("legl", 1)), ("rl", -5, p["legk"])):
        kn = gd.pol((hip.x, y, hip.z), p[q][0], 9.5 * e)
        pts[q] = gd.pol(kn, p[q][1], 9 * e)
        if q == "rl":
            pts["joelho"] = kn
    for q, y, dy, e in (("la", 7.4, 3, p["arml"]), ("ra", -7.4, -4, p["arm"])):
        pts[q] = gd.pol(gd.pol((chest[0], y, chest[2] - 2), p[q][0], 9 * e, dy * .5), p[q][1], 9 * e, dy * .5)
    return {q: ((m @ Vector(v)).x / Q, -(m @ Vector(v)).z / Q) for q, v in pts.items()}


def poses():
    """Lista de quadros, já com o pé de apoio parado, e a ficha de cada golpe."""
    base, out, ficha = fk({}), [], {}
    for nome, (g, ks) in GOLPES.items():
        ficha[nome] = dict(start=len(out), n=len(ks))
        for i, k in enumerate(ks):
            p = dict(IDLE, face="yell" if i == 2 else "mad", **k)
            pe = g.get("apoio")
            if pe:                                          # desloca o corpo inteiro, nunca o pé
                a, b = fk(p)[pe], base[pe]
                p["off"] = ((b[0] - a[0]) * Q / cos(radians(42)) / (1 + p["sq"] * .55), (a[1] - b[1]) * Q / (1 - p["sq"]))
            out.append(p)
    return out, ficha


def escura(cor):
    """A mesma cor em sombra, marcada na mesma peça de roupa: dá o segundo tom do borrão."""
    c = "#%02x%02x%02x" % tuple(int(int(cor[0][i:i + 2], 16) * f) for i, f in ((1, .72), (3, .62), (5, .78)))
    if cor[0] in sh.TAG:
        sh.TAG[c] = (c, sh.TAG[cor[0]][1])
    return (c, *cor[1:])


def borrao(d, p):
    """Fita em arco com três faixas de cor chapada, afinando para trás."""
    cx, cy, rx, ry, a0, a1, larg = p["arco"]
    L, o = gd.LOOK, d.base.translation
    if p.get("braco"):
        s = L.get("sleeve", gd.SLEEVE)
        s = s if isinstance(s, list) else (s, s)
        cores = escura(s[1]), s[1], L.get("hand", L.get("skin", gd.SKIN))
    else:
        t = L.get("tights", gd.TIGHTS)
        t = t if isinstance(t, list) else (t, t)
        cores = escura(t[0]), t[0], t[0] if p.get("coxa") else L.get("shoe", gd.SHOE)
    if "cor" in p:                                          # risco da arma
        cores = [(c, .4) for c in p["cor"]]
        cores = escura(cores[0]), *cores
    n = 28
    for j, cor in enumerate((*cores, cores[2])):            # a faixa de fora é a mão ou o sapato e começa mais tarde; a última é a ponta inteira
        v, ini = [], .8 if j == 3 else 0
        for i in range(n + 1):
            t = ini + (1 - ini) * i / n
            a = radians(a0 + (a1 - a0) * t)
            w = larg * max(0, t - min(j, 2) * .12) ** .7 * (1 - max(0, (t - .86) / .14) ** 2) ** .5     # ponta redonda, da largura da fita
            for u in (0, 1) if j == 3 else (j / 3, (j + 1) / 3):
                q = w * (u - .5)
                v.append((o.x + (cx + (rx + q) * cos(a)) * Q * U, (-34 - j) * U, o.z - (cy - (ry + q) * sin(a)) * Q * U))
        f = [(2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2) for i in range(n)]
        d.obj(mesh_from("borrao", v, f, False), (d.base @ d.m).inverted(), gd.M(cor))


_isis = gd.DOLLS["isis"][0]


def boneco(d, p):
    fim = []
    limb = gd.limb

    def anota(d, o, a0, a1, l0, l1, *a, **k):
        e = p.get("legl", 1) if not fim else 1              # o primeiro membro é a perna de trás, que o boneco não estica
        fim.append(limb(d, o, a0, a1, l0 * e, l1 * e, *a, **k))
        return fim[-1]
    L = gd.LOOK

    def costas(d, g):
        m = d.m.copy()
        d.m = m @ R("Y", p["capa"])
        L["back"](d, dict(g, hair=p.get("vento", g["hair"])))
        d.m = m
    gd.limb = anota
    if "capa" in p and "back" in L:
        gd.LOOK = dict(L, back=costas)
    try:
        _isis(d, p)
    finally:
        gd.limb, gd.LOOK = limb, L
    onde = dict(zip(("ll", "rl", "la", "ra"), fim))
    # a última matriz do boneco é a raiz do corpo
    for q in p.get("soco", "").split():                     # punho maior: lê no tamanho do jogo
        if abs(p[q][0] - p[q][1]) < 12:                     # braço esticado ganha corpo: fino, some no tamanho do jogo
            o = gd.pol((p["hip"][0], 0, 20 + p["hip"][1]), 180 - p["lean"], 16)
            m = L.get("sleeve", gd.SLEEVE)
            d.cap((o[0], 7.4 if q == "la" else -7.4, o[2] - 2), onde[q], 5, 4.2, gd.M(m[1] if isinstance(m, list) else m))
        d.ell(onde[q], (7.4, 6.6, 7), gd.M(L.get("hand", L.get("skin", gd.SKIN))))
    if p.get("pe"):
        f, a = onde["rl"], p["rl"][1]
        d.obj(gd.unit("sphere"), T(f[0] + 1.5, f[1], f[2]) @ R("Y", -a) @ S(9.4, 6, 5.6), gd.M(L.get("shoe", gd.SHOE)))
    if p.get("joelho"):
        t = L.get("tights", gd.TIGHTS)
        k = gd.pol((p["hip"][0], -5, 20 + p["hip"][1]), p["rl"][0], 9.5 * p["legk"])
        d.ell(k, (6.4, 5.6, 6.4), gd.M(t[0] if isinstance(t, list) else t))
    if "arco" in p:
        borrao(d, p)


gd.DOLLS["isis"] = (boneco, *gd.DOLLS["isis"][1:])


def png(path, a):
    def bloco(tag, d):
        return struct.pack(">I", len(d)) + tag + d + struct.pack(">I", zlib.crc32(tag + d))
    h, w = a.shape[:2]
    raw = b"".join(b"\0" + r.tobytes() for r in a.astype(np.uint8))
    path.write_bytes(b"\x89PNG\r\n\x1a\n" + bloco(b"IHDR", struct.pack(">2I5B", w, h, 8, 6, 0, 0, 0)) + bloco(b"IDAT", zlib.compress(raw, 9)) + bloco(b"IEND", b""))


def folha(fita):
    """Fita de quadros -> grade de COLS colunas."""
    n = fita.shape[1] // W
    out = np.zeros((-(-n // COLS) * H, COLS * W, 4), np.uint8)
    for i in range(n):
        y, x = i // COLS * H, i % COLS * W
        out[y:y + H, x:x + W] = fita[:, i * W:(i + 1) * W]
    return out


def main(pasta, *nomes):
    pasta = Path(pasta).resolve()
    pasta.mkdir(parents=True, exist_ok=True)
    todas = ["classica", *sorted(roupas.ROUPAS)]
    if set(nomes) - set(todas):
        raise ValueError("Roupa desconhecida: " + ", ".join(set(nomes) - set(todas)))
    quadros, ficha = poses()
    with tempfile.TemporaryDirectory() as tmp:
        def passes(*a):
            r = bpy.context.scene.render
            r.threads_mode, r.threads = "FIXED", 4
            bpy.context.scene.cycles.device = "CPU"
            return pixfin.passes(*a, tmp=tmp + "/pass")
        sh.passes = passes
        for nome in nomes or [n for n in todas if not (pasta / (n + ".png")).exists()]:
            t0 = time.monotonic()
            roupas.vestir(None if nome == "classica" else nome)
            sh.ANCHORS.clear()
            q = [dict(p, **AJUSTES.get(nome, {}).get(i, {})) for i, p in enumerate(quadros)]
            cor, peca = sh.strip("isis", q, W, H, OX, OY, False)
            for i in range(len(quadros)):
                a = cor[:, i * W:(i + 1) * W, 3] > 0
                if a[0].any() or a[-1].any() or a[:, 0].any() or a[:, -1].any():
                    print("AVISO: quadro", i, "encosta na borda da célula em", nome, flush=True)
            png(pasta / (nome + ".png"), folha(cor))
            if nome == "classica":
                mask = np.zeros((*peca.shape, 4), np.uint8)
                mask[..., 0], mask[..., 3] = peca * 40, 255
                png(pasta / "pecas.png", folha(mask))
                anims = {k: dict(f, n=len(PASSO[k]), fps=24, loop=False, seq=[f["start"] + i for i in PASSO[k]],
                                 quadros=dict(zip(POSES, range(f["start"], f["start"] + f["n"]))),
                                 ponto=[round(v) for v in fk(quadros[f["start"] + 2])[MEMBRO.get(k, "rl")]]) for k, f in ficha.items()}
                info = dict(cols=COLS, rows=-(-len(quadros) // COLS), w=W, h=H, ox=OX, oy=OY, anims=anims, costas=sh.ANCHORS[:])
                (pasta / "golpes.json").write_text(json.dumps(info, ensure_ascii=False), encoding="utf8")
            print("FIM", nome, round(time.monotonic() - t0, 2), "s", len(quadros), "quadros", flush=True)
    roupas.vestir(None)


if __name__ == "__main__":
    main(*sys.argv[sys.argv.index("--") + 1:])
