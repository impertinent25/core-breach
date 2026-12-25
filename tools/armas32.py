"""Armas da loja fora do corpo: presas nas costas (24 ângulos), ícones e os efeitos dos golpes. Uso: python3 armas32.py"""
import json, os, sys
from math import sin, cos, pi
import armas
import fx32
from fx32 import *

OUT = sh.OUT
AB, AB2, VERDE, LUZ, LUA = "#ff8a1e", "#e8641c", "#58b04a", "#ffe070", "#ffe88a"
PRETO, ROXO = "#2a2038", "#8c4cd0"


def costas(d, p):
    nome, fn, k = armas.COSTAS[p["i"]][:3]
    d.g = dict(opn=0, rock=0, rlen=1, curl=0, wav=0, phase=0)
    fn(d, (0, 0, 0), p["ang"], k, 0)


def icone(d, p):
    d.m = S(*[(1.45, 1.6, 1.1, 1, 1.5, 1.35, 1.1)[p["i"]]] * 3)
    costas(d, dict(i=p["i"], ang=(150, 180, 150, 150, 180, 150, 150)[p["i"]]))


def frente(giro=24):
    """Desfaz o giro da câmera: x vai para a direita e -y vem para nós. giro vira a cara um pouco para a direita."""
    return R("Z", 42 + giro)


def abobora(d, p):
    """Abóbora de cara fofa. k: tamanho; r: giro na tela."""
    d.m = R("Z", 42) @ S(p["k"], p["k"], p["k"]) @ R("Y", p.get("r", 0)) @ R("Z", 24)
    for i in range(9):
        a = i / 9 * 2 * pi + .35
        d.ell((cos(a) * 5.4, sin(a) * 5.4, 0), (6.6, 6.6, 8.6), M(AB if i % 2 else AB2))
    d.chain([(0, 0, 7), (1, 0, 11), (4, 0, 13.4)], [2.2, 1.7, 1.2], M(VERDE))
    for s_ in (-1, 1):
        d.ell((s_ * 4.2, -10.6, 1.6), (2.3, 1.8, 3.2), M(LUZ))
    for x, z in ((-5.4, -2.8), (-2, -4.6), (2, -4.6), (5.4, -2.8)):
        d.ell((x, -11.2 + abs(x) * .22, z), (2.3, 1.5, 1.3), M(LUZ))


def lua(d, p):
    a0 = p["r"]
    n = 13
    pts = [(cos(-1.9 + i * 3.8 / (n - 1) + a0) * 14, 0, sin(-1.9 + i * 3.8 / (n - 1) + a0) * 14) for i in range(n)]
    d.m = R("Z", 42)
    d.chain(pts, [.6 + 5.2 * sin(i * pi / (n - 1)) for i in range(n)], M(LUA))
    c = cos(a0) * 12, sin(a0) * 12
    for s_ in (-1, 1):                                         # rostinho dormindo
        d.ell((c[0] - 1, -5, c[1] + s_ * 2.2), (1.2, 1, .9), M(PRETO))
    d.ell((c[0] - 2.4, -4.8, c[1]), (.9, .8, 1.4), M("#ff8fb8"))


def fantasma(d, p):
    i = p["i"]
    b = M("#e8f6ff")
    d.m = frente(30)
    d.ell((0, 0, 24), (10.8, 10, 10.6), b)
    d.obj(unit("cyl"), T(0, 0, 9) @ S(10.8, 10, 15), b)
    for k in range(7):
        a = k / 7 * 2 * pi
        d.ell((cos(a) * 7.4, sin(a) * 6.8, 8 + sin(k * 2.1 + i * pi / 2) * 2.4), (4, 4, 5), b)
    for s_ in (-1, 1):
        d.ell((s_ * 4.2, -9.2, 25), (2.3, 1.8, 3.3), M(PRETO)); d.ell((s_ * 4.2 - .8, -10.6, 26.4), (1, .8, 1.1), M("#ffffff"))
        d.ell((s_ * 7.6, -7.4, 20.6), (1.9, 1.4, 1.2), M("#ff8fb8"))
        d.cap((s_ * 9, 0, 17), (s_ * 13.6, -4, 20 + 3 * sin(i * pi / 2 + s_)), 3.2, 2.2, b)
    d.ell((0, -10.2, 20), (1.8, 1.2, 1.9), M("#7a2430"))


def morcego(d, p):
    f = (28, 6, -26, 6)[p["i"]]
    d.m = frente(14) @ S(1.5, 1.5, 1.5)
    base = d.m.copy()
    d.ell((0, 0, 0), (5.2, 5, 5.2), M(ROXO))
    for s_ in (-1, 1):
        d.obj(unit("cone"), T(s_ * 3, 0, 3.4) @ S(1.9, 1.8, 5), M(ROXO))
        d.ell((s_ * 2.1, -4.4, 1), (1.7, 1.2, 1.9), M("#ffffff")); d.ell((s_ * 1.9, -5.4, .8), (.9, .7, 1.1), M(PRETO))
        d.ell((s_ * .9, -5, -2), (.6, .6, .9), M("#ffffff"))
        d.m = base @ R("Y", -s_ * f)
        d.ell((s_ * 8, 0, 1.4), (5, 1.4, 3.6), M("#5a3a9c")); d.ell((s_ * 13, 0, 2), (3.4, 1.2, 2.4), M("#5a3a9c"))
        d.m = base


def cara(d, p):
    """Carona assombrada: a abóbora gigante que a varinha solta para dar um susto. o: boca aberta."""
    k, o = p["k"], p["o"]
    d.m = frente(28) @ S(k, k, k)
    for i in range(11):
        a = i / 11 * 2 * pi + .28
        d.ell((cos(a) * 20, sin(a) * 14, 0), (15, 15, 30), M(AB if i % 2 else AB2))
    d.chain([(0, 0, 26), (-2, 0, 36), (4, 0, 41)], [6, 4.6, 3], M(VERDE))
    for s_ in (-1, 1):
        d.ell((s_ * 12, -26, 7), (7, 4, 8.6), M(LUZ)); d.ell((s_ * 11, -30, 6), (2.8, 1.6, 4), M(PRETO))
        d.cap((s_ * 19, -27, 18), (s_ * 7, -29.6, 14), 2, 2, M("#8c2c10"))
    d.ell((0, -26, -12), (17, 5, 6 + 6 * o), M(PRETO))
    d.ell((0, -29.6, -15 - 3 * o), (8, 2.4, 2.4 + 2 * o), M("#ff5a8a"))
    for x in (-8, 0, 8):
        d.obj(unit("box"), T(x, -30.6, -9 + 5 * o) @ S(2.6, 1, 2.4), M("#ffffff"))


def arcos():
    """Riscos que acompanham os golpes: garra, corte e onda do acorde."""
    def risco(w, h, cx, cy, r, grosso, a0, a1, i, cols):
        a = np.zeros((h, w, 4), np.uint8)
        yy, xx = np.mgrid[0:h, 0:w]
        d, t = np.hypot(xx - cx, yy - cy), np.arctan2(yy - cy, xx - cx)
        k = np.clip((t - a0) / (a1 - a0), 0, 1)
        g = grosso * np.sin(k * pi) ** .7
        in_ = (t > a0) & (t < a1) & (k > i / 4 - .3)
        B = bay(h, w)
        for f, c in ((1, cols[0]), (.68, cols[1]), (.34, cols[2])):
            m = in_ & (np.abs(d - r) < g * f * .5) & (B > max(0, i - 1) / 3 * .75)
            a[m] = (*rgb(c), 255)
        return a
    def junta(*q):
        o = q[0].copy()
        for x in q[1:]:
            o[x[..., 3] > 0] = x[x[..., 3] > 0]
        return o
    strip_out("fx_garra", [junta(*[risco(60, 52, -14 + k * 10, 26 + k * 2, 34, 7, -.8, .8, i, ("#7a3cc0", "#c88cff", "#ffffff")) for k in range(3)]) for i in range(4)])
    strip_out("fx_corte", [risco(104, 92, 26, 46, 40 + i * 2, 19, -1.25, 1.25, i, ("#8890d8", "#cfe4ff", "#ffffff")) for i in range(4)])
    strip_out("fx_acorde", [junta(*[risco(56, 88, -30 - j * 0, 44, 48 + j * 13 + i * 2, 7, -.72, .72, 0, (("#c03c8c", "#ff8fd0", "#ffffff"), ("#6a48d0", "#a890ff", "#ffffff"), ("#2c8cc0", "#8fe8ff", "#ffffff"))[(j + i) % 3]) for j in range(3)]) for i in range(3)])


PECAS = {
    "armas": lambda: models("armas", icone, [dict(i=i) for i in range(len(armas.COSTAS))], 64, 64, 32, 32),
    "fx_abobrinha": lambda: models("fx_abobrinha", abobora, [dict(k=.62, r=i * 90) for i in range(4)], 24, 24, 12, 12),
    "fx_abobora": lambda: models("fx_abobora", abobora, [dict(k=1.35, r=r) for r in (0, 16, 0, -16)], 44, 44, 22, 24),
    "fx_lua": lambda: models("fx_lua", lua, [dict(r=r) for r in (0, .12, 0, -.12)], 44, 44, 20, 22),
    "fx_fantasma": lambda: models("fx_fantasma", fantasma, [dict(i=i) for i in range(4)], 40, 44, 20, 38),
    "fx_morcego": lambda: models("fx_morcego", morcego, [dict(i=i) for i in range(4)], 60, 40, 30, 20),
    "fx_cara": lambda: models("fx_cara", cara, [dict(k=.5, o=0), dict(k=.8, o=.4), dict(k=1.02, o=1), dict(k=.98, o=.8)], 120, 124, 58, 66),
    "arcos": arcos,
}


def presas():
    gd.DOLLS["_peca"] = (costas,)
    n = len(armas.COSTAS)
    linhas = [sh.strip("_peca", [dict(i=i, ang=k * 15) for k in range(24)], 96, 96, 48, 48, True)[0] for i in range(n)]
    sh.grava(Image.fromarray(np.concatenate(linhas)), f"{OUT}/costas.png")
    fx32.META["costas"] = {"cols": 24, "rows": n, "w": 96, "h": 96}


if __name__ == "__main__":
    PECAS["costas"] = presas
    for nome in sys.argv[1:] or PECAS:
        PECAS[nome]()
    path = f"{OUT}/sprites.json"
    novo = json.load(open(path)) | fx32.META
    json.dump(novo, open(path, "w"), indent=1)
    print("ok")
