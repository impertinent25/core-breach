"""Poses extremas dos golpes com arma da Isis, da Maria Flor e da loba montada.
blender -b --factory-startup -t 4 -P tools/golpes_extra_v077.py -- assets/golpes_extra_v077 [martelo ... flor loba] [roupas=bailarina,gata | roupas=todas]
Sem "roupas=" desenha a clássica. Com "roupas=" grava PASTA/ROUPA/NOME.png, só a cor: ficha e máscara são as da clássica. "roupas=todas" pula o que já existe.
Cada golpe guarda três poses-chave (preparo, contato, assenta); o borrão e a volta saem delas, e a volta já anda para o preparo do golpe seguinte.
O ritmo não mora aqui: o jogo monta a ordem dos quadros a partir de from..to (scripts/golpes_extra.gd).
"""
import json, struct, sys, tempfile, time, zlib
from math import cos, radians, sin
from pathlib import Path
sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
import golpes_v077 as g
import bpy
import numpy as np
from mathutils import Vector
sh, gd, Q, U = g.sh, g.gd, g.Q, g.U
from toon3d import R, S, T

DOIS = dict(opn=0.0, rlen=1.0, curl=0.0, wav=2.0, rock=0.0, tool_ang=120, reach=15)
# "plano" troca o risco de cima para baixo por um risco deitado em volta dela.
GESTOS = {
    "porrete": ("rl", 0, dict(lean=-20, turn=-8, tool_ang=238, reach=17, ll=(34, -24), rl=(-6, -40), sq=-.06),
                dict(lean=20, turn=22, tool_ang=76, reach=27, ll=(56, -4), rl=(-30, -62), sq=.02),
                dict(lean=34, turn=26, tool_ang=50, reach=23, ll=(66, -20), rl=(-40, -70), sq=.12)),
    "gancho": ("ll", 0, dict(lean=42, turn=14, tool_ang=-60, reach=15, ll=(84, -58), rl=(28, -80), sq=.15),
               dict(lean=-18, turn=36, tool_ang=152, reach=27, ll=(4, -4), rl=(-34, -74), sq=-.12),
               dict(lean=-26, turn=44, tool_ang=192, reach=20, ll=(16, -14), rl=(-16, -48), sq=-.05)),
    "rasteira": (None, 1, dict(lean=26, turn=-58, hip=(0, -8), tool_ang=100, reach=15, ll=(84, -62), rl=(40, -86), sq=.12),
                 dict(lean=-34, head=22, turn=30, hip=(-4, -13), tool_ang=82, reach=28, ll=(100, 82), rl=(66, 16)),      # escorrega sentada
                 dict(lean=-18, head=10, turn=64, hip=(-2, -12), tool_ang=88, reach=22, ll=(92, 40), rl=(60, -20), sq=.05)),
    "giro": ("ll", 1, dict(lean=6, turn=140, tool_ang=96, reach=15, ll=(20, -20), rl=(10, -50)),
             dict(lean=-14, turn=10, tool_ang=98, reach=29, ll=(6, -6), rl=(-64, -104), sq=-.05),
             dict(lean=-6, turn=-44, tool_ang=104, reach=22, ll=(14, -14), rl=(24, -60), sq=.03)),
    "costas": ("ll", 1, dict(lean=16, turn=58, tool_ang=112, reach=13, ll=(48, -44), rl=(10, -56), sq=.1),
               dict(lean=-24, turn=208, tool_ang=262, reach=27, ll=(-30, -40), rl=(22, -4), sq=.04),
               dict(lean=-10, turn=246, tool_ang=268, reach=20, ll=(-12, -26), rl=(20, -10), sq=.07)),
    "estocada": ("rl", 1, dict(lean=-18, turn=-34, tool_ang=94, reach=5, ll=(6, -30), rl=(-26, -56), sq=.06),
                 dict(lean=28, turn=28, tool_ang=91, reach=31, ll=(84, -16), rl=(-66, -76), sq=.1),
                 dict(lean=18, turn=18, tool_ang=98, reach=20, ll=(66, -20), rl=(-50, -70), sq=.08)),
    "apontar": ("ll", 0, dict(lean=10, turn=-20, tool_ang=214, reach=14, ll=(24, -24), rl=(4, -40), sq=.06),
                dict(lean=-12, turn=30, tool_ang=116, reach=27, ll=(-4, -6), rl=(98, -14), sq=-.04),
                dict(lean=-4, turn=22, tool_ang=134, reach=21, ll=(6, -12), rl=(58, -30))),
    "acorde": ("ll", 1, dict(tool="play", tool_ang=0, lean=14, turn=-24, rock=-1, ll=(30, -34), rl=(-10, -50), sq=.1),
               dict(tool="play", tool_ang=10, lean=-26, turn=34, rock=1.2, ll=(-4, -8), rl=(96, -20), sq=-.05),
               dict(tool="play", tool_ang=4, lean=-12, turn=20, rock=-.8, ll=(12, -16), rl=(40, -36), sq=.05)),
    "lua": (None, 0, dict(lean=34, turn=10, tool_ang=10, reach=17, ll=(86, -50), rl=(60, -76), sq=.08),
            dict(lean=-26, turn=24, rot=-10, tool_ang=176, reach=27, ll=(70, 20), rl=(-10, -66), sq=-.1),
            dict(lean=-34, turn=30, rot=-14, tool_ang=218, reach=20, ll=(60, -20), rl=(14, -60), sq=-.02)),
    "piao": (None, 1, dict(lean=8, turn=-110, tool_ang=92, reach=17, ll=(70, -60), rl=(56, -80), sq=.06),
             dict(lean=0, head=-42, turn=30, rot=72, off=(-8, 10), tool_ang=168, reach=27, ll=(6, -8), rl=(-10, -24), sq=-.08),  # deitada no ar, arma na frente
             dict(lean=4, turn=84, rot=22, off=(-2, 3), tool_ang=112, reach=22, ll=(60, -50), rl=(30, -70))),
    "cruz": (None, 0, dict(lean=-22, turn=30, tool_ang=224, reach=18, ll=(50, -30), rl=(30, -70), sq=-.04),
             dict(lean=4, turn=34, tool_ang=130, reach=29, ll=(94, 70), rl=(-74, -50), sq=-.06),
             dict(lean=26, turn=24, tool_ang=58, reach=23, ll=(76, 20), rl=(-48, -66), sq=.02)),
    "mergulho": (None, 0, dict(lean=-16, turn=10, rot=-12, tool_ang=200, reach=18, ll=(80, -40), rl=(60, -70), sq=.06),
                 dict(lean=8, turn=24, rot=52, tool_ang=94, reach=30, ll=(-8, -30), rl=(-34, -50), sq=-.08),
                 dict(lean=14, turn=24, rot=34, tool_ang=76, reach=24, ll=(26, -36), rl=(-20, -70), sq=.02)),
    "final": ("rl", 0, dict(lean=-32, turn=-6, tool_ang=252, reach=20, ll=(46, -40), rl=(16, -44), sq=-.12),
              dict(lean=54, turn=16, tool_ang=60, reach=28, ll=(88, -36), rl=(-58, -88), sq=.2),
              dict(lean=60, turn=18, tool_ang=48, reach=24, ll=(90, -44), rl=(-54, -90), sq=.24)),
}
# O que muda na mesma família de gesto, para duas armas não fazerem a mesma dança.
ARMAS = {
    "martelo": ("porrete giro gancho costas rasteira lua cruz piao mergulho final", {}),
    "sombrinha": ("estocada gancho giro rasteira costas lua piao cruz mergulho final", {2: dict(opn=1), 4: dict(opn=.8), 5: dict(opn=1), 6: dict(opn=1), 9: dict(opn=1)}),
    "foice": ("giro porrete gancho apontar piao costas_ar cruz lua mergulho final", {}),
    "corda": ("estocada rasteira costas porrete giro lua mergulho cruz piao final", {0: dict(rlen=1.05), 3: dict(curl=-40), 5: dict(curl=-50, rlen=.8), 6: dict(rlen=.62), 7: dict(curl=30), 9: dict(rlen=.9)}),
    "varinha": ("apontar gancho rasteira estocada giro lua cruz piao mergulho final", {}),
    "guitarra": ("costas porrete rasteira acorde gancho piao lua mergulho cruz final", {}),
    "patas": ("", {}),
}
GESTOS["costas_ar"] = (None, 1, *(dict(k, ll=a, rl=b) for k, a, b in zip(GESTOS["costas"][2:], ((70, -60), (40, -70), (56, -66)), ((50, -80), (-50, -100), (20, -80)))))
# Patas: cada braço tem a sua linha.
PATAS = [
    ("rl", 0, dict(lean=-18, turn=16, ra=(168, 190), la=(50, 110), ll=(34, -24), rl=(-6, -40)), dict(lean=32, turn=34, ra=(78, 56), arm=2.0, la=(-70, -30), arml=1.4, ll=(74, -14), rl=(-52, -70), sq=.1), dict(lean=38, turn=40, ra=(30, 6), arm=1.7, la=(-60, -20), arml=1.3, ll=(74, -24), rl=(-50, -74), sq=.13)),
    ("ll", 0, dict(lean=42, turn=30, la=(-60, -40), arml=1.4, ra=(60, 120), ll=(84, -58), rl=(28, -80), sq=.15), dict(lean=-16, turn=-30, la=(138, 152), arml=2.0, ra=(-60, -30), arm=1.4, ll=(4, -4), rl=(-34, -74), sq=-.12), dict(lean=-22, turn=-40, la=(166, 200), arml=1.5, ra=(-40, 0), arm=1.3, ll=(14, -14), rl=(-16, -48), sq=-.04)),
    ("rl", 1, dict(lean=-22, turn=10, la=(-70, -30), arml=1.3, ra=(-90, -50), arm=1.4, ll=(6, -30), rl=(-26, -56), sq=.05), dict(lean=36, turn=8, la=(94, 88), arml=1.9, ra=(84, 80), arm=1.9, ll=(86, -16), rl=(-66, -76), sq=.1), dict(lean=24, turn=10, la=(60, 100), arml=1.4, ra=(50, 90), arm=1.4, ll=(66, -20), rl=(-50, -70), sq=.08)),
    ("ll", 1, dict(lean=10, turn=130, la=(60, 110), ra=(50, 110), ll=(20, -20), rl=(10, -50)), dict(lean=-16, turn=26, ra=(122, 128), arm=2.0, la=(-110, -120), arml=1.6, ll=(-4, -6), rl=(100, -10), sq=-.05), dict(lean=-8, turn=50, ra=(140, 170), arm=1.5, la=(-80, -90), arml=1.4, ll=(8, -14), rl=(50, -40))),
    ("ll", 1, dict(lean=26, turn=-50, ra=(-60, -20), arm=1.4, la=(40, 90), ll=(84, -62), rl=(40, -86), sq=.15), dict(lean=52, turn=30, ra=(66, 74), arm=2.0, la=(-104, -120), arml=1.6, ll=(86, -62), rl=(-76, -84), sq=.16), dict(lean=36, turn=70, ra=(80, 100), arm=1.5, la=(-70, -80), arml=1.3, ll=(84, -60), rl=(-50, -84), sq=.12)),
    (None, 0, dict(lean=36, turn=20, la=(-20, 20), ra=(-40, 0), arm=1.3, ll=(86, -50), rl=(60, -76), sq=.08), dict(lean=-24, turn=26, rot=-8, la=(150, 166), arml=1.7, ra=(140, 158), arm=1.9, ll=(70, 20), rl=(-10, -66), sq=-.1), dict(lean=-30, turn=30, rot=-12, la=(170, 200), arml=1.3, ra=(160, 196), arm=1.4, ll=(60, -20), rl=(14, -60))),
    (None, 1, dict(lean=6, turn=-90, la=(60, 100), ra=(60, 100), ll=(70, -60), rl=(56, -80), sq=.06), dict(lean=0, turn=6, ra=(92, 92), arm=1.9, la=(-92, -92), arml=1.9, ll=(88, -70), rl=(74, -92)), dict(lean=0, turn=80, ra=(94, 94), arm=1.7, la=(-92, -92), arml=1.7, ll=(76, -66), rl=(60, -86))),
    (None, 0, dict(lean=-16, turn=10, rot=-12, la=(150, 180), ra=(160, 190), ll=(80, -40), rl=(60, -70), sq=.06), dict(lean=6, turn=20, rot=54, la=(104, 100), arml=1.6, ra=(92, 88), arm=1.9, ll=(-8, -30), rl=(-34, -50), sq=-.08), dict(lean=14, turn=24, rot=34, la=(80, 90), ra=(60, 60), arm=1.5, ll=(26, -36), rl=(-20, -70))),
    (None, 0, dict(lean=-20, turn=40, ra=(-120, -150), arm=1.4, la=(80, 120), ll=(50, -30), rl=(30, -70)), dict(lean=14, turn=36, ra=(104, 112), arm=2.0, la=(-120, -130), arml=1.7, ll=(94, 70), rl=(-74, -50)), dict(lean=24, turn=26, ra=(60, 40), arm=1.6, la=(-80, -60), arml=1.4, ll=(76, 20), rl=(-48, -66))),
    ("rl", 0, dict(lean=-34, turn=0, la=(170, 200), arml=1.3, ra=(172, 206), arm=1.4, ll=(46, -40), rl=(16, -44), sq=-.12), dict(lean=54, turn=14, la=(64, 44), arml=1.8, ra=(56, 36), arm=2.0, ll=(88, -36), rl=(-58, -88), sq=.2), dict(lean=60, turn=16, la=(40, 20), arml=1.5, ra=(34, 14), arm=1.6, ll=(90, -44), rl=(-54, -90), sq=.24)),
]
# Comprimento da arma a partir da mão e as duas cores do risco.
LONGE = dict(martelo=30, sombrinha=50, foice=50, corda=74, varinha=38, guitarra=46, patas=14)
CORES = dict(martelo=("#e03a3a", "#ffcf5a"), sombrinha=("#8a4ae0", "#ff7ab8"), foice=("#ffe88a", "#fff8d8"), corda=("#8adcff", "#e8f6ff"),
             varinha=("#ff8c28", "#fff27a"), guitarra=("#8a4ae0", "#fff0d0"), patas=("#7a54d8", "#b08cff"))
RITMO = [dict(hair=-.6, sway=4), dict(hair=1.3, sway=-3), dict(hair=1.7, sway=-7), dict(hair=-1.4, sway=8), dict(hair=.6, sway=-4)]


def mistura(a, b, t):
    """Pose entre duas: número e par andam juntos; nome (arma, rosto) vem da mais próxima."""
    def m(x, y):
        if isinstance(x, tuple):
            return tuple(m(u, v) for u, v in zip(x, y))
        return x + (y - x) * t if isinstance(x, (int, float)) and not isinstance(x, bool) else (x if t < .5 else y)
    return {k: m(a.get(k, b.get(k)), b.get(k, a.get(k))) for k in {**a, **b}}


def cinco(chaves, base, ciclo=True):
    """(apoio, plano, preparo, contato, assenta) de cada golpe -> cinco quadros por golpe. Sem ciclo, a volta anda para a pose parada."""
    out = []
    ks = [[dict(base, **k) for k in c[2:]] for c in chaves]
    for i, (c, (a, b, s)) in enumerate(zip(chaves, ks)):
        prox = ks[(i + 1) % len(ks)][0] if ciclo else base
        q = [a, dict(mistura(a, b, .62), risco=(a, b, c[1])), dict(b), dict(s), mistura(s, prox, .45)]
        out += [dict(k, apoio=c[0]) for k in q]
    return out


def uma_mao(p):
    """Varinha e corda ficam só na mão da frente; o outro braço faz o contrapeso."""
    a = p["tool_ang"]
    return dict(tool="one", ra=(a - 10, a + 8), arm=max(1, p["reach"] / 14), la=(-a * .55 - 20, -a * .45), arml=1.35)


def ponta(p, longe):
    """Ponta da arma na tela, em pixels a partir da âncora. Mesma conta de golpes_v077.fk."""
    hip, k = Vector((p["hip"][0], 0, 20 + p["hip"][1])), p["sq"]
    m = R("Z", -42) @ S(1 + k * .55, 1 + k * .55, 1 - k) @ T(p["off"][0], 0, p["off"][1]) @ T(*hip) @ R("Y", p["rot"]) @ R("Z", p["turn"]) @ T(-hip.x, 0, -hip.z)
    v = m @ Vector(gd.pol(gd.pol(hip, 180 - p["lean"], 16), p["tool_ang"], longe))
    return v.x / Q, -v.z / Q


def sem_furar(p, longe, folga):
    """Ergue a arma até ela parar no chão, girando para o lado em que já estava."""
    lado = 3 if sin(radians(p["tool_ang"])) >= 0 else -3
    for _ in range(40):
        if ponta(p, longe)[1] <= folga:
            break
        p["tool_ang"] += lado


def arma(nome):
    if nome == "patas":
        qs = cinco(PATAS, dict(g.IDLE, tool="duas", item="pata"))
    else:
        ordem, muda = ARMAS[nome]
        base = dict(g.IDLE, **DOIS, tool="two", item=nome)
        qs = cinco([(c[0], c[1], *(dict(k, **muda.get(i, {})) for k in c[2:])) for i, c in enumerate(GESTOS[n] for n in ordem.split())], base)
    chao = g.fk({})
    for i, p in enumerate(qs):
        p.update(RITMO[i % 5], face="yell" if i % 5 == 2 else "mad", arma=nome)
        if p.get("tool") == "play" and i % 5 >= 2:
            p["face"] = "happy"
        if p["apoio"]:
            x, y = g.fk(p)[p["apoio"]], chao[p["apoio"]]
            p["off"] = ((y[0] - x[0]) * Q / cos(radians(42)) / (1 + p["sq"] * .55), (x[1] - y[1]) * Q / (1 - p["sq"]))
        if p["tool"] == "two" and nome != "corda":          # a corda dobra sozinha no chão
            sem_furar(p, p["reach"] + LONGE[nome] * 1.12, 0 if nome == "foice" or p["opn"] > .3 else 6)
        if nome in ("varinha", "corda"):
            qs[i] = dict(p, **uma_mao(p))
    return qs


PONTAS = []


def boneco(d, p):
    g.boneco(d, p)
    m = d.base @ d.m
    o = d.base.translation
    peito = gd.pol((p["hip"][0], 0, 20 + p["hip"][1]), 180 - p["lean"], 16)
    def tela(v):
        q = m @ Vector(v)
        return (q.x - o.x) / (Q * U), -(q.z - o.z) / (Q * U)
    longe = LONGE[p["arma"]] * p.get("rlen", 1) * 1.12
    if p["tool"] == "duas":
        ang, longe = p["ra"][1], longe + 17 * p["arm"]
    else:
        ang, longe = p["tool_ang"], longe + p["reach"]
    PONTAS.append([round(v) for v in tela(gd.pol(peito, ang, longe))])
    if "risco" not in p:
        return
    a, b, plano = p["risco"]
    x, y = tela(peito)
    r = longe / Q
    if plano:
        arco = (x, y + 2, r * .88, 9, 196, 330, 13)
    else:
        k = "ra" if p["tool"] == "duas" else "tool_ang"
        de, ate = (q[k][1] if k == "ra" else q[k] for q in (a, b))
        de = max(min(de, ate + 165), ate - 165)
        arco = (x, y, r * .86, r * .86, de - 90 - a["rot"], ate - 90 - b["rot"], 15)
    g.borrao(d, dict(p, arco=arco, cor=CORES[p["arma"]]))


# ------------------------------------------------------------------ Maria Flor
# pts: patas da frente (longe, perto) e de trás. ef, eb: quanto elas esticam. dx, dz: pescoço. A ordem é a de scripts/golpes_extra.gd.
FLOR = [
    ("mordida", 0, dict(z=-2, rot=6, dx=-3, dz=-4, head=10, pts=(-20, -32, 24, 34), ears=-12, tail=60, sq=.16),
     dict(rot=-2, off=(10, 2), dx=9, dz=-4, head=-6, pts=(66, 46, -66, -50), ef=1.3, eb=1.3, ears=24, tail=8, sq=-.1),
     dict(off=(9, 0), dx=5, dz=-9, head=28, pts=(34, 18, -30, -18), tail=50, sq=.1)),
    ("corrida", 1, dict(z=-3, rot=10, dx=-3, dz=-6, head=18, pts=(-30, -44, 36, 50), ears=-20, tail=30, sq=.14),
     dict(z=-3, rot=5, off=(8, 0), dx=8, dz=-13, head=34, pts=(84, 72, -84, -72), ef=1.4, eb=1.4, ears=-34, tail=2, sq=-.04),
     dict(z=2, rot=-12, off=(6, 2), dx=2, head=-8, pts=(-30, -44, 60, 44), ears=20, tail=60, sq=.04)),
    ("giro", 1, dict(turn=-50, z=-2, head=6, pts=(20, -20, 20, -20), tail=70, sq=.12),
     dict(turn=214, z=2, head=8, pts=(40, -30, 50, -10), tail=0, ears=20, eb=1.3, sq=-.03),
     dict(turn=290, z=0, head=4, pts=(30, -24, 30, -24), tail=14, ears=10, sq=.08)),
    ("estrela", 0, dict(z=-3, rot=8, dx=-2, dz=-5, head=12, pts=(-10, -26, 40, 52), ears=-16, tail=70, sq=.18),
     dict(rot=-40, z=7, off=(6, 4), dx=2, dz=2, head=26, pts=(122, 96, 14, -10), ef=1.7, eb=1.4, ears=18, tail=-20, sq=-.12),
     dict(rot=16, z=0, off=(10, 0), head=8, pts=(50, 34, -50, -36), ef=1.2, ears=26, tail=70, sq=.14)),
    ("lua", 0, dict(z=-3, rot=14, dx=2, dz=-10, head=30, pts=(-14, -30, 30, 44), ears=-24, tail=40, sq=.18),
     dict(rot=-66, z=12, off=(4, 6), dx=4, dz=4, head=-14, pts=(70, 40, 40, 10), ef=1.2, eb=1.5, ears=24, tail=30, sq=-.1),
     dict(rot=-24, z=8, off=(4, 4), head=-4, pts=(80, 60, -10, -30), ears=30, tail=70)),
    ("aurora", 1, dict(sit=1, z=-1, dx=2, dz=-8, head=26, pts=(4, -4, 30, 40), ears=-14, tail=10, sq=.14),
     dict(sit=1, z=2, dz=5, head=-48, face="howl", pts=(10, -4, 30, 40), ears=34, tail=84, sq=-.12),
     dict(sit=1, z=0, dz=1, head=-34, face="howl", pts=(4, -4, 30, 40), ears=20, tail=60, sq=.04)),
    ("volta", 1, dict(z=-3, rot=30, dz=-6, head=24, pts=(20, 4, 20, 30), ears=-10, tail=60, sq=.12),
     dict(rot=98, z=1, off=(4, 7), face="happy", head=24, pts=(64, 50, 50, 64), tail=80, ears=14),
     dict(rot=-58, z=1, off=(6, 5), face="happy", head=20, pts=(56, 44, 44, 56), tail=70, ears=10)),
    ("ar", 0, dict(rot=14, dx=-2, dz=-4, head=14, pts=(-10, -20, 40, 50), ears=-10, tail=70),
     dict(rot=-24, z=3, off=(6, 3), dx=9, dz=5, head=-16, pts=(24, 4, -60, -40), eb=1.4, ears=20, tail=20, sq=-.12),
     dict(rot=6, off=(6, 1), dx=4, dz=-4, head=18, pts=(44, 30, -30, -14), tail=60, sq=.05)),
    ("cometa", 1, dict(turn=-40, rot=8, head=10, pts=(20, 10, 20, 30), tail=50),
     dict(turn=226, z=4, rot=26, head=-8, face="happy", pts=(104, 60, -100, -58), ef=1.4, eb=1.4, tail=6, ears=30, sq=-.06),
     dict(turn=300, z=3, rot=10, face="happy", pts=(90, 40, -90, -40), ef=1.3, eb=1.3, tail=20, ears=24)),
    ("mergulho", 0, dict(rot=-20, z=4, head=-6, pts=(40, 20, 30, 10), tail=20),
     dict(rot=58, z=8, off=(2, 6), dx=5, dz=-2, head=-12, pts=(76, 62, -84, -70), ef=1.5, eb=1.5, ears=36, tail=4, sq=-.12),
     dict(rot=50, z=8, off=(2, 6), dx=4, head=-16, pts=(84, 70, -72, -58), ef=1.4, eb=1.4, ears=44, tail=20, sq=-.08)),
    ("pouso", 1, dict(z=-2, rot=12, head=10, pts=(30, 14, -10, -30), tail=60, sq=.14),
     dict(z=-6, dz=-7, dx=3, head=6, pts=(82, 70, -82, -70), ef=1.3, eb=1.3, ears=-40, tail=0, sq=.3),
     dict(z=3, rot=-6, head=-10, face="happy", pts=(24, 8, -20, -6), ears=26, tail=76, sq=-.12)),
    ("bote", 0, dict(z=-4, rot=4, off=(-4, 0), dx=-4, dz=-7, head=8, pts=(-34, -48, 44, 58), ears=-24, tail=84, sq=.2),
     dict(rot=-8, z=9, off=(8, 5), dx=7, dz=-2, head=2, pts=(98, 84, -98, -84), ef=1.55, eb=1.55, ears=28, tail=-6, sq=-.12),
     dict(rot=24, z=2, off=(12, 1), dx=2, dz=-4, head=0, pts=(48, 34, -84, -66), ef=1.2, eb=1.3, ears=34, tail=60, sq=.08)),
]
CANINA = dict(z=0.0, fl=0, bl=0, tail=30, head=0, face="on", rot=0, off=(0, 0), ears=0, sit=0, sq=0.0, dx=0.0, dz=0.0, turn=0, pts=(0, 0, 0, 0), ef=1.0, eb=1.0)
_flor = gd.flor


def lobinha(d, p):
    """A Flor de sempre, com cada pata solta, pescoço que estica e giro no lugar."""
    if "pts" not in p:
        return _flor(d, p)
    limb, cabeca, base = gd.limb, gd.at_head, d.base
    patas = iter(zip(p["pts"], (p["ef"], p["ef"], p["eb"], p["eb"])))

    def perna(d, o, a0, a1, l0, l1, *a, **k):
        ang, e = next(patas)
        return limb(d, o, ang, ang * .6, l0 * e, l1 * e, *a, **k)

    def pescoco(d, pos, tilt, *a):
        x, y, z = pos
        d.cap((5, 0, z - 10), (x + p["dx"] - 3, 0, z + p["dz"] - 5), 6.6, 6, gd.M(gd.FUR))
        return cabeca(d, (x + p["dx"], y, z + p["dz"]), tilt, *a)
    gd.limb, gd.at_head, d.base = perna, pescoco, base @ R("Z", p["turn"])
    try:
        _flor(d, p)
    finally:
        gd.limb, gd.at_head, d.base = limb, cabeca, base


def sozinha(d, p):
    lobinha(d, p)
    b = 13 + p["z"]
    m = d.base @ d.m
    o = d.base.translation
    q = m @ Vector((17 + p["dx"], 0, b + 11 + p["dz"]))
    x, y = (q.x - o.x) / (Q * U), -(q.z - o.z) / (Q * U)
    PONTAS.append([round(x), round(y)])
    if "risco" in p:
        a, b, plano = p["risco"]
        arco = (2, -12, 25, 8, 196, 332, 9) if plano else (2, -14, 24, 20, 150 - a["rot"], -12 - b["rot"], 9)
        g.borrao(d, dict(p, arco=arco, cor=("#b08cff", "#f3f1f5")))


def flor():
    qs = cinco([(None, *k[1:]) for k in FLOR], CANINA, False)
    for i, p in enumerate(qs):
        if p["face"] == "on" and i % 5 in (1, 2):
            p["face"] = "bite"
    return qs


# ------------------------------------------------------------------ loba montada
SELA = dict(g.IDLE, ll=(66, -8), rl=(72, -2), la=(58, 86), ra=(46, 88), lean=6, face="mad")
LOBA = [
    # mordida
    ((dict(rot=9, dx=-4, dz=-3, head=10, pts=(-14, -26, 18, 28), ears=-12, tail=56), dict(lean=-18, la=(30, 70), ra=(20, 60))),
     (dict(rot=-3, off=(8, 1), dx=9, dz=-3, head=-6, face="bite", pts=(58, 40, -54, -40), ef=1.2, eb=1.2, ears=24, tail=8), dict(lean=26, la=(104, 100), ra=(150, 168), arm=1.3, face="yell")),
     (dict(off=(7, 0), dx=5, dz=-9, head=28, face="bite", pts=(30, 14, -26, -14), ears=6, tail=44), dict(lean=16, la=(90, 100), ra=(110, 150)))),
    # patada: a segunda mordida seguida vira este golpe
    ((dict(rot=-4, z=1, dx=4, dz=-4, head=4, pts=(6, -50, 4, 16), ears=-10, tail=70), dict(lean=-16, la=(70, 100), ra=(-40, 20))),
     (dict(rot=-17, z=3, off=(6, 2), dx=9, dz=-6, head=16, face="bite", pts=(20, 112, 0, -20), ef=1.55, eb=1.2, ears=20, tail=-6), dict(lean=-12, la=(150, 166), ra=(112, 140), arm=1.4, face="yell")),
     (dict(rot=10, off=(7, 0), dx=3, dz=-5, head=10, pts=(10, 40, -24, -12), ef=1.2, ears=14, tail=30), dict(lean=20, la=(50, 90), ra=(60, 50), arm=1.2))),
    # marretada
    ((dict(rot=-22, z=4, dx=7, dz=-4, head=-14, face="howl", pts=(92, 60, -8, -26), ef=1.2, ears=-14, tail=64), dict(tool="two", tool_ang=206, reach=21, lean=-14, face="yell")),
     (dict(rot=13, off=(7, 0), dx=5, dz=-13, head=20, face="bite", pts=(46, 30, -40, -24), ears=28, tail=-4), dict(tool="two", tool_ang=104, reach=34, lean=30, face="yell")),
     (dict(rot=8, off=(5, 0), dx=3, dz=-14, head=30, pts=(28, 14, -24, -10), ears=10, tail=24), dict(tool="two", tool_ang=96, reach=28, lean=24))),
]


def loba():
    sela = dict(SELA, tool_ang=120)
    ws = cinco([(None, 0, *(k[0] for k in c)) for c in LOBA], CANINA, False)
    cs = cinco([(None, 0, *(k[1] for k in c)) for c in LOBA], sela, False)
    return [dict(w=w, i=dict(c, **RITMO[i % 5])) for i, (w, c) in enumerate(zip(ws, cs))]


def em_dobro():
    """Na loba o jogo mostra a folha em dobro (assets/close). Mesma receita de tools/flor/close_r02.py."""
    g.pixfin.SUB = 2
    sh.Q *= .5
    stamp, faces = sh.stamp, sh.faces

    def stamp2(a, x, y, rows, pal):
        u = np.array([list(r) for r in rows])
        grid = np.pad(u, 1, constant_values=".")
        dst = u.repeat(2, 0).repeat(2, 1)
        for dy in (0, 1):
            for dx in (0, 1):
                v, h = grid[dy * 2:dy * 2 + len(rows), 1:-1], grid[1:-1, dx * 2:dx * 2 + u.shape[1]]
                oy, ox = grid[2 - dy * 2:2 - dy * 2 + len(rows), 1:-1], grid[1:-1, 2 - dx * 2:2 - dx * 2 + u.shape[1]]
                mask = (h == v) & (v != oy) & (h != ox)
                dst[dy::2, dx::2][mask] = h[mask]
        stamp(a, x * 2, y * 2, dst.tolist(), pal)

    def face2(a, F, look=None):
        sh.Q *= 2
        try:
            faces(a, F, look)
        finally:
            sh.Q *= .5
    sh.faces, sh.stamp = face2, stamp2


def borda(a):
    solid = (a[..., 3] > 0).astype(np.int16)
    count = sum(np.roll(solid, q, (0, 1)) for q in ((1, 0), (-1, 0), (0, 1), (0, -1)))
    a[(solid == 1) & (count == 2), 3] = 210
    a[(solid == 0) & (count == 2)] = [14, 6, 26, 60]


def ajuste(veste, i, p):
    """Tronco para trás: a peça das costas pende reta, senão a barra fura o chão.
    No contato de costas, a capa escura deitada no vento pegava a luz de cima e ficava com cara de avesso."""
    k = dict(capa=-p["lean"]) if p["lean"] < 0 else {}
    if veste in ("elfa", "ceifadora") and i % 5 == 2 and cos(radians(p["turn"])) < -.7:
        k["vento"] = .4
    return k


# ------------------------------------------------------------------ saída
def grade(fita, w, h, cols):
    n = fita.shape[1] // w
    out = np.zeros((-(-n // cols) * h, cols * w, 4), np.uint8)
    for i in range(n):
        out[i // cols * h:(i // cols + 1) * h, i % cols * w:(i % cols + 1) * w] = fita[:, i * w:(i + 1) * w]
    return out


def confere(cor, w, nome):
    for i in range(cor.shape[1] // w):
        a = cor[:, i * w:(i + 1) * w, 3] > 0
        lados = [n for n, v in (("cima", a[0]), ("baixo", a[-1]), ("esquerda", a[:, 0]), ("direita", a[:, -1])) if v.any()]
        if lados:
            print("AVISO:", nome, "quadro", i, "encosta em", *lados, flush=True)


CEL = dict(cols=8, w=216, h=172, ox=86, oy=130)
CEL_FLOR = dict(cols=10, w=100, h=84, ox=48, oy=68)
CEL_LOBA = dict(cols=8, w=432, h=336, ox=196, oy=300)     # em dobro; mesma célula de sprites/loba.json


def png8(path, a):
    """PNG de paleta, sem perda, quando a folha tem até 256 cores."""
    cores, idx = np.unique(a.reshape(-1, 4), axis=0, return_inverse=True)
    if len(cores) > 256:
        return g.png(path, a)
    idx = idx.reshape(a.shape[:2]).astype(np.uint8)

    def bloco(tag, d):
        return struct.pack(">I", len(d)) + tag + d + struct.pack(">I", zlib.crc32(tag + d))
    path.write_bytes(b"\x89PNG\r\n\x1a\n" + bloco(b"IHDR", struct.pack(">2I5B", a.shape[1], a.shape[0], 8, 3, 0, 0, 0))
                     + bloco(b"PLTE", cores[:, :3].tobytes()) + bloco(b"tRNS", cores[:, 3].tobytes())
                     + bloco(b"IDAT", zlib.compress(b"".join(b"\0" + r.tobytes() for r in idx), 9)) + bloco(b"IEND", b""))


def liga():
    """Troca os bonecos pelos desta ferramenta."""
    gd.ITEMS["martelo"] = gd.mallet
    gd.DOLLS["isis"] = (boneco, *gd.DOLLS["isis"][1:])
    gd.DOLLS["flor"] = (sozinha, *gd.DOLLS["flor"][1:])
    gd.flor = lobinha                                       # quem monta a loba chama por este nome


def passes_em(tmp):
    def passes(*a):
        r = bpy.context.scene.render
        r.threads_mode, r.threads = "FIXED", 4
        bpy.context.scene.cycles.device = "CPU"
        return g.pixfin.passes(*a, tmp=tmp + "/pass")
    return passes


def vestidas(pasta, nomes, vestes, pula):
    """As outras roupas. A loba sai no tamanho de assets/sprites/roupas, e não em dobro como a clássica."""
    liga()
    with tempfile.TemporaryDirectory() as tmp:
        sh.passes = passes_em(tmp)
        for veste in vestes:
            g.roupas.vestir(veste)
            (pasta / veste).mkdir(parents=True, exist_ok=True)
            for nome in nomes:
                arq = pasta / veste / (nome + ".png")
                if pula and arq.exists():
                    continue
                t0 = time.monotonic()
                monta = nome == "loba"
                cel = {k: v if k == "cols" else v // 2 for k, v in CEL_LOBA.items()} if monta else CEL
                qs = loba() if monta else [dict(p, **ajuste(veste, i, p)) for i, p in enumerate(arma(nome))]
                w, h, passo = cel["w"], cel["h"], 5 if monta else 25
                cor = np.concatenate([sh.strip("loba" if monta else "isis", qs[k:k + passo], w, h, cel["ox"], cel["oy"], monta)[0] for k in range(0, len(qs), passo)], 1)
                confere(cor, w, veste + "/" + nome)
                png8(arq, grade(cor, w, h, cel["cols"]))
                print("FIM", veste, nome, round(time.monotonic() - t0, 1), "s", flush=True)
    g.roupas.vestir(None)


def main(pasta, *nomes):
    pasta = Path(pasta).resolve()
    vestes = [n[7:] for n in nomes if n.startswith("roupas=")]
    nomes = [n for n in nomes if not n.startswith("roupas=")]
    if vestes:
        todas = vestes == ["todas"]
        return vestidas(pasta, nomes or [*ARMAS, "loba"], sorted(g.roupas.ROUPAS) if todas else vestes[0].split(","), todas)
    pasta.mkdir(parents=True, exist_ok=True)
    liga()
    with tempfile.TemporaryDirectory() as tmp:
        sh.passes = passes_em(tmp)
        # a loba fica por último: a folha em dobro muda a escala do desenho
        for nome in sorted(nomes or [*ARMAS, "flor", "loba"], key="loba".__eq__):
            t0 = time.monotonic()
            PONTAS.clear()
            boneca, cel, qs = ("flor", CEL_FLOR, flor()) if nome == "flor" else ("loba", CEL_LOBA, loba()) if nome == "loba" else ("isis", CEL, arma(nome))
            if nome == "loba":
                em_dobro()
            w, h, passo = cel["w"], cel["h"], 5 if nome == "loba" else 25
            fitas = [sh.strip(boneca, qs[k:k + passo], w, h, cel["ox"], cel["oy"], nome == "loba") for k in range(0, len(qs), passo)]
            cor, peca = (np.concatenate([f[j] for f in fitas], 1) for j in (0, 1))
            if nome == "loba":
                borda(cor)
            confere(cor, w, nome)
            mask = np.zeros((*peca.shape, 4), np.uint8)
            mask[..., 0], mask[..., 3] = peca * 40, 255
            g.png(pasta / (nome + ".png"), grade(cor, w, h, cel["cols"]))
            g.png(pasta / (nome + "_pecas.png"), grade(mask, w, h, cel["cols"]))
            (pasta / (nome + ".json")).write_text(json.dumps(dict(cel, rows=-(-len(qs) // cel["cols"]), **(dict(pontas=PONTAS) if PONTAS else {}))), encoding="utf8")
            print("FIM", nome, round(time.monotonic() - t0, 1), "s", len(qs), "quadros", flush=True)


if __name__ == "__main__":
    main(*sys.argv[sys.argv.index("--") + 1:])
