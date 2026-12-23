"""Cenário dos bastidores do carrossel em 32 bits, em camadas para o jogo.
Uso: python3 stage32.py [fundo engrenagens parede frente]   (sem nomes, gera tudo)"""
import os, sys
import px32
from px32 import *

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "stage")
TILE, TILES = 825, 4                      # pixels por pedaço de parede; a fase tem 2200 unidades = 3300 px
DU = TILE * Q                             # o mesmo pedaço nas medidas do modelo
FALLS = (700, 2560)                       # canos estourados, em medidas do modelo
SIGNS = ((96, 120, 11, "CARROSSEL", "tinta", "ouro", 2.6), (1500, 112, -7, "PERIGO!", "amarelo", "preto", 2.2), (2840, 118, 6, "CUIDADO", "tinta", "ouro", 2.4), (3900, 114, -5, "FÁBRICA", "verde", "creme", 2.4))


def save(im, name):
    Image.fromarray(im).save(f"{OUT}/{name}.png")


def wall(s):
    """Estrutura em primeiro plano: viga do teto, colunas, um cano principal, mureta e placas."""
    L = TILES * DU + 80
    s.slab(-40, 0, 186, L, 30, 60, F("ferro")); s.box(-40, -10, 178, L, 16, 12, F("aco"))
    for x in np.arange(-10, L, 46):
        s.cap((x, -6, 190), (x + 23, -6, 220), 3.4, 3.4, F("aco")); s.cap((x + 23, -6, 220), (x + 46, -6, 190), 3.4, 3.4, F("aco"))
    for x in np.arange(0, L, 23):
        s.ell((x, -18, 184), 2.4, F("latao"))
    for k, x in enumerate(np.arange(30, L, 380)):
        m = "tinta" if k % 2 else "aco"
        s.slab(x, -4, 0, 38, 14, 190, F(m)); s.slab(x + 9, -7, 0, 20, 4, 190, F("ferro"))
        for z in range(8, 190, 20):
            s.ell((x + 4, -6, z), 2.2, F("latao")); s.ell((x + 34, -6, z + 4), 2.2, F("latao"))
        s.box(x - 8, -6, -2, 54, 24, 16, F("ferro")); s.box(x - 6, -6, 166, 50, 24, 16, F("ferro"))
        for i in range(4):
            s.obj(mesh_from("h", [(x + i * 10 - 2, -19, 1), (x + i * 10 + 3, -19, 1), (x + i * 10 + 10, -19, 12), (x + i * 10 + 5, -19, 12)], [(0, 1, 2, 3)], False), Matrix.Identity(4), F("amarelo"))

    def pipe(P, r, m="cobre"):
        s.chain(P, [r] * len(P), F(m))
        for i in range(len(P) - 1):
            a, b = np.array(P[i]), np.array(P[i + 1]); ln = np.linalg.norm(b - a)
            for t in np.arange(20, ln - 8, 78):
                q = a + (b - a) * t / ln; hor = abs(b[0] - a[0]) > abs(b[2] - a[2])
                s.box(q[0] - (4 if hor else r + 3), q[1] - 1, q[2] - (r + 3 if hor else 4), 8 if hor else 2 * r + 6, 2 * r + 4, 2 * r + 6 if hor else 8, F("aco"))
        for p in P[1:-1]:
            s.ell(p, r * 1.25, F(m))
    x0 = -40
    for fx in FALLS:                                               # o cano principal desce e estoura em dois pontos
        pipe([(x0, -14, 160), (fx - 90, -14, 160), (fx - 90, -14, 132), (fx, -14, 132), (fx, -14, 104)], 9)
        s.obj(unit("cyl"), T(fx, -14, 96) @ S(12, 12, 8), F("aco"))
        x0 = fx + 150
        pipe([(x0, -14, 240), (x0, -14, 160)], 9)
    pipe([(x0, -14, 160), (L, -14, 160)], 9)
    pipe([(1240, -16, 240), (1240, -16, 130), (1880, -16, 130), (1880, -16, 240)], 10, "verde")
    pipe([(3260, -16, 240), (3260, -16, 124), (3720, -16, 124), (3720, -16, 60), (4020, -16, 60)], 10, "verde")
    for i, x in enumerate(np.arange(52, L, 53)):                   # mureta remendada, com vãos para ver as engrenagens
        if i % 4 == 3 or min(abs(x + 24 - f) for f in FALLS) < 50:
            continue
        k = (i * 7) % 5; keep = s.m.copy(); s.m = s.m @ T(x, 0, 0) @ R("Y", (-3, 2, 0, 4, -1)[k]); h = (40, 48, 36, 44, 34)[k]
        s.slab(0, 6, -4, 48, 5, h, F(("aco", "tinta", "ferro", "aco", "verde")[k])); s.slab(3, 4, h - 10, 42, 3, 3, F("preto"))
        for q in (5, 42):
            s.ell((q, 3, h - 16), 2, F("latao")); s.ell((q, 3, 5), 2, F("latao"))
        if k in (0, 3):
            for q in range(4):
                s.slab(12, 3, 8 + q * 5, 24, 3, 2.4, F("preto"))
        s.m = keep
    for x, z, ang, text, back, ink, px in SIGNS:
        keep = s.m.copy(); s.m = s.m @ T(x, -34, z) @ R("Y", ang)
        w = len(text) * 6 * px
        s.box(-8, 4, -9, w + 10, 8, 13 * px, F(back)); s.sign(0, 0, -3, text, px, (ink, False)); s.m = keep
        for i in range(8):
            s.ell((x + 7, -30, z + 30 + i * 6), (2.4, 2, 3.6), F("aco"))
    for x in np.arange(240, L, 620):                               # cabo solto com lâmpada
        g = 30 + (x % 3) * 10
        s.chain([(x + 180 * t, -24, 186 - g * 4 * t * (1 - t)) for t in np.linspace(0, 1, 14)], [1.5] * 14, F("preto"))
        s.chain([(x + 90, -22, 186 - g), (x + 92, -22, 150 - g)], [1.6] * 2, F("preto")); s.ell((x + 92, -22, 146 - g), 3.4, G("ouro"))


def deep2(s):
    for k in (0, 900):
        keep = s.m.copy(); s.m = s.m @ T(k, 0, 0); deep(s); s.m = keep


def gears():
    for name, r, teeth, spokes, m, k in (("eng_a", 108, 24, 6, "latao", (.62, .56, .64)), ("eng_b", 76, 18, 6, "tinta", (.7, .64, .8)), ("eng_c", 52, 12, 4, "cobre", (.8, .76, .82))):
        c, n, per = int(r / Q) + 6, 8, 2 * pi / spokes
        im = layer32(c * 2 * n, c * 2, lambda S_: [gear(S_, (i * 2 + 1) * c * Q, c * Q, r, teeth, spokes, -per * i / n, m) for i in range(n)], c * Q, seed=int(r), rust=9)
        save(dm(im, k), name)
    save(dm(np.hstack(horses32()), (.86, .84, .92)), "cavalos")


def fall_frames():
    """Jorro de calda: quatro quadros com as listras descendo."""
    out = []
    for i in range(4):
        a = np.zeros((124, 40, 3), np.uint8); a[:] = (1, 2, 3)
        px32.fall32.__globals__["np"].random.default_rng
        r = np.random.default_rng(7); st = r.integers(0, 30, 64)
        for y in range(0, 124):
            k = y / 124; ww = 14 * (.8 + .3 * k) + sin(y * .22 + i * 1.57) * 1.1; cx = 13 + 7 * k ** .5
            for q in range(int(-ww / 2) - 1, int(ww / 2) + 2):
                X = int(cx + q); e = abs(q) >= ww / 2; sh = (y - i * 6 + st[q % 64]) % 24
                a[y, X] = GO[0] if e else GO[2 if q > ww * .32 else 3 if q > ww * .15 else 5 if sh < 9 and q % 2 == 0 else 4]
        al = (a != (1, 2, 3)).any(2)
        out.append(np.dstack([a, al.astype(np.uint8) * 255]))
    save(np.hstack(out), "queda")


def walls():
    Wp = TILE * TILES
    fl = floor32(Wp)
    GT = goo_top(Wp + 40, 1.0, 5, 0)
    GT = np.where(GT > 11, 11 + (GT - 11) * .3, GT)                # pingos curtos; poucos compridos
    for i in range(TILES):
        def b(s, i=i):
            s.m = T(-i * DU, 0, 0); wall(s)
        a = layer32(TILE, H3, b, 44, 5 + i, rust=.7)
        a = dm(a, (.9, .88, .97))
        a[F3:, :, :3] = fl[:, i * TILE:(i + 1) * TILE, :3]; a[F3:, :, 3] = 255
        rgb = a[..., :3].copy(); solid = a[..., 3].copy()
        mark = rgb.copy()
        goo32(rgb, GT[i * TILE:(i + 1) * TILE] * 1.5 + 33, 26)
        solid[(rgb != mark).any(2)] = 255
        for fx in FALLS:                                           # poça onde a calda cai
            x = fx / Q - i * TILE + 6
            if -60 < x < TILE + 60:
                mark = rgb.copy(); pud32(rgb, x, 183, 30, int(fx)); solid[(rgb != mark).any(2)] = 255
        for j, (x, y, r) in enumerate(((380, 250, 34), (1530, 246, 40), (2260, 254, 30), (3010, 248, 38))):
            x -= i * TILE
            if -60 < x < TILE + 60:
                pud32(rgb, x, y, r, j + 3)
        save(np.dstack([rgb, solid]), f"parede{i}")
        print("parede", i, flush=True)


def backdrop():
    yy, xx = np.mgrid[0:H3, 0:W3]; B = bay(H3, W3); v = (yy - 27) / 138 * 6 + np.sin(xx * .034) * .4 + np.sin(xx * .014 + yy * .035) * .6
    PP = np.array([hexrgb(c) for c in ("#06040f", "#0e061e", "#1c082e", "#320a3e", "#520f48", "#7c1846", "#a02a40")])
    a = PP[np.clip(np.floor(v + B), 0, 6).astype(int)].astype(np.uint8)
    save(np.dstack([a, np.full((H3, W3), 255, np.uint8)]), "brasa")
    save(layer32(1350, H3, deep2, 44, 3, rust=9), "fundo")


def front():
    """Canos quebrados em silhueta, bem perto da câmera; nunca descem até os personagens."""
    a = np.zeros((96, 960, 4), np.uint8)
    for i, X in enumerate((90, 520, 800)):
        e = (70, 88, 58)[i]
        for q in range(-1, 20):
            z = e + (q * 7 % 5) * 3
            a[:z, X + q] = (30, 22, 62, 255) if q in (4, 5, 6) else (8, 5, 22, 255); a[z - 2:z, X + q] = (74, 54, 120, 255)
        for y in range(20, e - 12, 40):
            a[y:y + 10, X - 4:X + 23] = (8, 5, 22, 255); a[y + 1, X - 3:X + 22] = (44, 34, 84, 255)
    save(a, "frente")


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    todo = [a for a in sys.argv[1:] if not a.startswith("-")] or ["fundo", "engrenagens", "parede", "frente"]
    if "fundo" in todo: backdrop()
    if "engrenagens" in todo: gears(); fall_frames()
    if "frente" in todo: front()
    if "parede" in todo: walls()
