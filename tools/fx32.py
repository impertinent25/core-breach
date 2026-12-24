"""Efeitos, frutas, brinquedos, caixas e retratos da versão 32 bits. Uso: python3 fx32.py"""
import json, os
from math import sin, cos, pi
import sheets32 as sh
from sheets32 import *
from pixel import Canvas, write, rgb
from PIL import ImageDraw

OUT, META = sh.OUT, {}
INKH = "#2a1238"
CR = ["#b87890", "#e8b4bc", "#fff0e4", "#ffffff"]
YE = ["#c8641c", "#ffa828", "#ffe070", "#fff8d0"]


def strip_out(name, frames):
    frames = [f if isinstance(f, Image.Image) else Image.fromarray(f) for f in frames]
    w, h = frames[0].size
    im = Image.new("RGBA", (w * len(frames), h))
    for i, f in enumerate(frames):
        im.paste(f, (i * w, 0))
    im.save(f"{OUT}/{name}.png")
    META[name] = {"cols": len(frames), "rows": 1, "w": w, "h": h}


def star(c, x, y, r, r2, n, col, rot=0.0):
    c.poly([(x + cos(rot + i * pi / n) * (r if i % 2 == 0 else r2), y + sin(rot + i * pi / n) * (r if i % 2 == 0 else r2)) for i in range(n * 2)], [col], 0, line=False)


def hand(rows, pal, k="k"):
    h, w = len(rows), max(len(r) for r in rows)
    a = np.zeros((h, w, 4), np.uint8)
    stamp(a, 0, 0, rows, pal)
    return a


def effects():
    f = []
    for i, (a, b) in enumerate(((11, 6), (23, 8), (28, 6), (30, 2))):       # estrela do impacto
        c = Canvas(64, 64)
        star(c, 32, 32, a + 3, b + 3, 8, "#d8447c", i * .2); star(c, 32, 32, a, b, 8, "#ffd45c", i * .2)
        if i < 3:
            star(c, 32, 32, a * .6, b * .7, 8, "#ffffff", i * .2)
        else:
            yy, xx = np.mgrid[0:64, 0:64]; c.a[np.hypot(xx - 31.5, yy - 31.5) < 20] = 0
        f.append(c.img())
    strip_out("fx_hit", f)
    f = []
    for i in range(6):                                                      # pancada no chão
        c = Canvas(112, 58)
        if i < 2:
            star(c, 56, 36, 45 + i * 9, 14, 10, "#ffd45c", .16); star(c, 56, 36, 27 + i * 6, 9, 10, "#ffffff", .16)
        for k in range(14):
            a = k / 14 * 2 * pi; d = 14 + i * 7; r = max(1, 10 - i * 1.7 + k % 3)
            c.ell((56 + cos(a) * d, 41 + sin(a) * d * .32 - (k % 3) * i * .8), r, r * .8, CR, line=False)
        f.append(c.outline(INKH).img())
    strip_out("fx_slam", f)
    f = []
    for i in range(6):                                                      # nuvem de cura
        c = Canvas(90, 90); rng = np.random.default_rng(4)
        for k in range(12):
            a, d = rng.uniform(0, 6.28), rng.uniform(3, 10) + i * 5.2
            r = (14, 19, 17, 13, 8, 3)[i] * rng.uniform(.6, 1)
            c.ell((45 + cos(a) * d, 45 + sin(a) * d - i * 1.5), r, r, [YE, ["#c8508c", "#ff9cc4", "#ffd0e4", "#fff4f8"], CR][min(i // 2, 2)] if k % 3 else CR, line=False, bias=.25)
        f.append(c.outline("#a03c78" if i < 4 else INKH).img())
    strip_out("fx_boom", f)
    f = []
    for i in range(4):
        c = Canvas(34, 18)
        for k in range(4):
            r = 4.6 - i * 1.05
            c.ell((9 + k * 5.4 + (k - 1.5) * i * 1.6, 12 - i * 1.6), r, r * .8, CR, line=False)
        f.append(c.outline(INKH).img())
    strip_out("fx_dust", f)
    f = []
    for i in range(4):
        c = Canvas(14, 14); star(c, 7, 7, 6, 2.7, 5, "#ffd45c", i * pi / 10 - pi / 2); star(c, 7, 7, 3.1, 1.5, 5, "#fff8d0", i * pi / 10 - pi / 2)
        f.append(c.outline(INKH).img())
    strip_out("fx_star", f)
    f = []
    for i in range(3):                                                      # respingo de desenho animado
        c = Canvas(10, 10); r = (2.9, 2.3, 1.6)[i]
        c.ell((5, 6), r, r, ["#7a1838", "#b8264c", "#e23b5e", "#ff8a9c"], line=False); c.dot(5, 6 - r - 1, "#b8264c", 1, 2)
        f.append(c.outline("#4c0c28").img())
    strip_out("fx_drop", f)
    f = []
    for i in range(3):                                                      # pingo de calda
        c = Canvas(8, 10); r = (2.4, 2.0, 1.4)[i]
        c.ell((4, 6), r, r + .6, ["#701050", "#e03490", "#ff5cac", "#ffe0f0"], line=False); c.dot(4, 6 - r - 2, "#e03490", 1, 2)
        f.append(c.outline("#30062c").img())
    strip_out("fx_calda", f)
    f = []
    for i in range(2):
        c = Canvas(20, 18); k = 1 + i * .12
        for d in (-1, 1):
            c.ell((10 + d * 3.3 * k, 7), 4.1 * k, 4.1 * k, ["#b8386c", "#e85f94", "#ff8fb8", "#ffd0e0"], line=False)
        c.poly([(10 - 7 * k, 8.4), (10 + 7 * k, 8.4), (10, 16)], ["#e85f94"], 0, line=False)
        f.append(c.outline(INKH).img())
    strip_out("fx_heart", f)
    for name, w, h, cols, n in (("fx_howl", 300, 112, ("#b9e8ff", "#ffffff", "#ff9fc4"), 6), ("fx_ring", 150, 50, ("#ffe070", "#ffffff", "#ff9c5c"), 5)):
        f = []
        for i in range(n):                                                  # onda no chão: anel que abre, com trama em vez de transparência
            c = Canvas(w, h); r = w * .1 + i * w * .4 / n
            yy, xx = np.mgrid[0:h, 0:w]; d = np.hypot(xx - w / 2, (yy - h / 2) * w / h); B = bay(h, w)
            for lo, hi, col in ((r - w * .04, r, cols[0]), (r - w * .025, r - w * .01, cols[1]), (r - w * .085, r - w * .07, cols[2])):
                c.a[(d > lo) & (d < hi) & (B > i / n * .8)] = (*rgb(col), 255)
            f.append(c.img())
        strip_out(name, f)
    c = Canvas(40, 14); yy, xx = np.mgrid[0:14, 0:40]
    c.a[((xx - 19.5) / 19.6) ** 2 + ((yy - 6.5) / 6.8) ** 2 <= 1] = (10, 6, 30, 130); strip_out("shadow", [c.img()])
    f = []
    for i in range(2):
        c = Canvas(84, 40); c.poly([(4, 11), (52, 11), (52, 3), (80, 20), (52, 37), (52, 29), (4, 29)], YE, 1 if i == 0 else 3); write(c, 10, 9, "VAI!", INKH, 2)
        f.append(c.outline(INKH).img())
    strip_out("ui_vai", f)
    # bolhas de sabão: aro claro, brilho e miolo em trama rala
    for name, s in (("fx_bolha", 52), ("fx_bolhinha", 16)):
        f = []
        for i in range(2):
            a = np.zeros((s, s, 4), np.uint8); yy, xx = np.mgrid[0:s, 0:s]; rx, ry = (s / 2 - 1.5) * (1 - .05 * i), (s / 2 - 1.5) * (1 - .05 * (1 - i))
            d = np.hypot((xx - s / 2 + .5) / rx, (yy - s / 2 + .5) / ry)
            a[(d < 1) & ((xx + yy * 2) % 5 == 0)] = (200, 240, 255, 255)
            a[(d < 1) & (d > 1 - 2.2 / rx)] = (150, 220, 255, 255); a[(d < 1 - 2.2 / rx) & (d > 1 - 3.4 / rx) & (xx < s * .45) & (yy < s * .5)] = (255, 255, 255, 255)
            a[(d < 1) & (d > 1 - 2.2 / rx) & (xx > s * .6) & (yy > s * .55)] = (255, 150, 210, 255)
            a[np.hypot(xx - s * .3, yy - s * .28) < max(s * .06, 1.2)] = (255, 255, 255, 255)
            f.append(a)
        strip_out(name, f)
    # curativo colorido
    strip_out("fx_curativo", [hand(["..kkkkkkkkkk..", ".kpppywwypppk.", "kppypwwwwpyppk", "kpppywwwwypppk", ".kpypywwypypk.", "..kkkkkkkkkk.."], {"k": INKH, "p": "#ff8fb8", "y": "#ffe070", "w": "#fff3e8"})])
    strip_out("fx_nota", [hand(["....kkkk", "...kccck", "...kckkk", "...kck..", ".kkkck..", "kccck...", "kccck...", ".kkk...."], {"k": INKH, "c": c}) for c in ("#ffe070", "#8fe8ff", "#ff8fb8")])
    strip_out("fx_confete", [hand(["kkkk", "kcck", "kcck", "kkkk"], {"k": INKH, "c": c}) for c in ("#ffe070", "#8fe8ff", "#ff8fb8", "#7ad85a")])
    # poça em que o zumbi derrete
    f = []
    for r in (9, 15, 20, 20):
        a = np.zeros((16, 48, 3), np.uint8); a[:] = (1, 2, 3); pud32(a, 24, 9, r, 2)
        f.append(np.dstack([a, ((a != (1, 2, 3)).any(2) * 255).astype(np.uint8)]))
    strip_out("fx_poca", f)


FRUIT = {"k": "#2a0c24", "R": "#e8284c", "r": "#9c1038", "h": "#ff8ca0", "g": "#48b040", "G": "#1c6c38", "y": "#ffe07a", "Y": "#ffc428", "o": "#c87818", "w": "#fff8d0",
         "U": "#8c3cc8", "u": "#4c1c80", "v": "#c88cf0", "O": "#ff8c28", "n": "#c8501c", "l": "#ffc478"}
FRUITS = [
    ["....kGk.....", "..kkGgGkk...", ".krGggGGrk..", "krRRGGRRRrk.", "kRhRyRRyRRk.", "kRhRRRRRRRk.", "kRRyRRyRRrk.", ".kRRRRRRrk..", ".krRyRRrrk..", "..krRRrrk...", "...krrrk....", "....kkk....."],
    ["........kk..", ".......kok..", "......kYYk..", ".....kYYyk..", "....kYYyk...", "...kYYYyk...", ".kkYYYyyk...", "kYYYYyyk....", "kwYYyyok....", ".kkyook.....", "...kkk......", "............"],
    ["....kGk.....", "...kGgk.....", "..kkkGkkk...", ".kUvkkUvUk..", "kUvUkUvUUUk.", "kUUUkUUUUuk.", ".kkkUvUkkk..", ".kUvkUUkvUk.", ".kUUUkkUUuk.", "..kkUvUkkk..", "...kUUuk....", "....kkk....."],
    ["....kGgk....", "...kkGkkk...", "..kOOOOOOk..", ".kOlOOOOOOk.", "kOllOOOOOOOk", "kOlOOOOOOOnk", "kOOOOOOOOOnk", "kOOOOOOOOnnk", ".kOOOOOOnnk.", "..kOOOnnnk..", "...kkkkkk...", "............"],
]


def M(c):
    return pixfin.flat_mat(c)


def crate(d, p):
    """Caixa de brindes que quebra e solta um brinquedo."""
    i = p["i"]
    red, gold, wh = M("#d8455c"), M("#ffc23d"), M("#fff3e4")
    if i < 2:
        d.m = R("Y", 0 if i == 0 else -5)
        d.obj(unit("box"), T(0, 0, 17) @ S(17, 15, 17), red)
        for z in (3, 31):
            d.obj(unit("box"), T(0, 0, z) @ S(18.4, 16.4, 3), gold)
        for x in (-11, 0, 11):
            d.obj(unit("box"), T(x, 0, 17) @ S(2.6, 15.8, 13), wh)
        d.obj(unit("star"), T(0, -17, 18) @ S(8, 3, 8), gold)
    else:
        for k in range(7):
            a = k * .9; d.obj(unit("box"), T(cos(a) * 13, sin(a) * 8, 3 + k % 2 * 3) @ R("Z", k * 50) @ R("Y", 20 * (k % 3 - 1)) @ S(9, 2.4, 3), (red, gold, wh)[k % 3])


def apple(d, p):
    d.cap((0, 0, 10), (0, 0, 30), 1.4, 1.4, M("#ffe6c0")); d.ell((0, 0, 11), (10, 10, 9), M("#e2203f")); d.ell((-3, -8, 15), (3, 1.5, 2), M("#ffffff"))
    d.obj(unit("cyl"), T(0, 0, 0) @ S(8, 8, 3), M("#fff3e4"))


def duck(d, p):
    """Patinho de borracha. sq amassa quando ele cai gigante."""
    k = p.get("k", 1.0)
    d.m = S(k, k, k * (1 - p.get("flat", 0))) @ T(0, 0, 0)
    y, o = M("#ffd23f"), M("#ff8c28")
    d.ell((0, 0, 9), (12, 10, 8.6), y); d.ell((-10, 0, 13), (5, 6, 4.4), y, R("Y", -30))
    d.ell((7, 0, 21), (8, 8, 7.6), y); d.ell((15, 0, 19.6), (5, 5.4, 2.2), o); d.ell((15.6, 0, 17.6), (4, 4.6, 1.6), M("#e8641c"))
    d.ell((-1, -9, 10), (6.4, 2.4, 4.6), M("#ffb020"), R("Y", 16))
    for s_ in (-1, 1):
        d.ell((11, s_ * 5.6, 23), (2, 1.6, 2.5), M("#1c1018")); d.ell((11.6, s_ * 6.4, 24), .8, M("#ffffff"))


def toy(d, p):
    i = p["i"]
    if i == 0:                                    # frasco de bolhas com a varinha
        d.obj(unit("cyl"), T(-4, 0, 0) @ S(7, 7, 16), M("#ff8fb8")); d.obj(unit("cyl"), T(-4, 0, 16) @ S(5, 5, 4), M("#7a5cc4"))
        d.cap((8, 0, 2), (8, 0, 16), 1.2, 1.2, M("#7a5cc4")); d.obj(unit("torus"), T(8, 0, 22) @ R("X", 90) @ S(5, 5, 5), M("#7a5cc4")); d.ell((8, -2, 22), (3.6, .6, 3.6), M("#c8f0ff"))
        d.ell((-4, -7, 8), (4, 1, 4), M("#fff3e8"))
    elif i == 1:                                  # giz de cera
        for x, c, a in ((-7, "#ffd23f", -14), (0, "#ff5a8a", 4), (7, "#5ab8f0", 18)):
            keep = d.m.copy(); d.m = d.m @ T(x, 0, 2) @ R("Y", a)
            d.obj(unit("cyl"), S(3.4, 3.4, 17), M(c)); d.obj(unit("cone"), T(0, 0, 17) @ S(3.4, 3.4, 7), M(c)); d.obj(unit("cyl"), T(0, 0, 4) @ S(3.7, 3.7, 7), M("#fff3e8")); d.m = keep
    elif i == 2:
        duck(d, dict(k=.86))
    elif i == 3:                                  # ioiô
        for y in (-3.2, 3.2):
            d.obj(unit("cyl"), T(0, y, 11) @ R("X", 90) @ T(0, 0, -2.4) @ S(10, 10, 4.8), M("#e23b4e"))
        d.obj(unit("star"), T(0, -6, 11) @ S(6, 2, 6), M("#ffd23f"))
        d.chain([(0, 0, 21), (5, 0, 25), (10, 0, 22), (9, 0, 17)], [.9] * 4, M("#fff3e8")); d.obj(unit("torus"), T(10, 0, 14) @ R("X", 90) @ S(3, 3, 3), M("#fff3e8"))
    elif i == 4:
        d.m = d.m @ S(.5, .5, .5)
        gd.syringe(d, (-12, 0, 12), 62)
    elif i == 5:                                  # espada de lápis
        d.m = d.m @ S(.58, .58, .58)
        gd.pencil(d, (-14, 0, 8), 58)
    else:                                         # pistola de água
        d.m = d.m @ S(.72, .72, .72)
        gd.watergun(d, (-12, 0, 18), 90)


def models(name, fn, poses, cw, ch, ox, oy):
    gd.DOLLS["_peca"] = (fn,)
    a = sh.strip("_peca", poses, cw, ch, ox, oy, True)[0]
    strip_out(name, [a[:, i * cw:(i + 1) * cw] for i in range(len(poses))])


def rabisco():
    """Bicho desenhado com giz de cera: o traço treme de um quadro para o outro."""
    f = []
    for i in range(4):
        r = np.random.default_rng(i + 3)
        im = Image.new("RGBA", (60, 42)); dr = ImageDraw.Draw(im)
        def j(p, k=1.4): return [(x + r.uniform(-k, k), y + r.uniform(-k, k)) for x, y in p]
        def oval(cx, cy, rx, ry, n=14, turns=2.1): return [(cx + cos(t) * rx, cy + sin(t) * ry) for t in np.linspace(0, 2 * pi * turns, int(n * turns))]
        lg = (5, -5, -4, 5)[i]
        for pts, col, w in ((oval(26, 24, 15, 8), "#ffe070", 2), (oval(44, 15, 8, 7), "#ffe070", 2), ([(38, 10), (36, 2), (42, 7)], "#ff8fb8", 2), ([(46, 8), (49, 1), (51, 9)], "#ff8fb8", 2),
                            ([(16, 30), (16 + lg, 39)], "#8fe8ff", 2), ([(22, 31), (22 - lg, 39)], "#8fe8ff", 2), ([(32, 31), (32 + lg, 39)], "#8fe8ff", 2), ([(38, 30), (38 - lg, 39)], "#8fe8ff", 2),
                            ([(11, 22), (4, 14 + lg * .6), (2, 8 + lg)], "#ff8fb8", 2), ([(45, 19), (48, 22), (51, 18), (54, 22), (57, 18)], "#ffffff", 1), ([(52, 15), (58, 16)], "#ffffff", 1)):
            dr.line(j(pts), fill=col, width=w, joint=None)
        dr.ellipse((45, 11, 48, 14), fill="#2a1238"); dr.point((46, 12), "#ffffff")
        a = np.array(im); B = bay(42, 60); a[(a[..., 3] > 0) & (r.random((42, 60)) < .13)] = 0; a[a[..., 3] > 0, 3] = 255
        f.append(a)
    strip_out("fx_rabisco", f)


def portraits():
    def head(fn, pose, z, k):
        def b(d, p):
            d.base = d.base @ S(k, k, k) @ T(0, 0, -z); fn(d, pose)
        return b
    out = []
    for bg, b in (("#3c4ca0", head(gd.isis, dict(face="on", tool="none"), 60, 1.1)), ("#c05c8c", head(gd.flor, dict(face="on"), 24, 1.6)), ("#5a4a9c", None)):
        base = Image.new("RGBA", (48, 48), (*rgb(bg), 255))
        if b:
            gd.DOLLS["_peca"] = (b,)
            base.alpha_composite(Image.fromarray(sh.strip("_peca", [{}], 48, 48, 22, 26, True)[0]))
        else:                                                       # alto-falante do parque
            def spk(d, p):
                d.cap((0, 0, -30), (0, 0, 0), 3, 3, M("#2c2f6e")); d.obj(unit("cone"), T(18, 0, 6) @ R("Y", -90) @ S(17, 17, 32), M("#ffc23d")); d.ell((17, 0, 6), (4, 14, 14), M("#7a3d1a")); d.ell((-10, 0, 6), 7, M("#e23b4e"))
            gd.DOLLS["_peca"] = (spk,)
            base.alpha_composite(Image.fromarray(sh.strip("_peca", [{}], 48, 48, 22, 30, True)[0]))
        out.append(base)
    strip_out("portraits", out)


if __name__ == "__main__":
    effects()
    strip_out("frutas", [np.pad(hand(r, FRUIT), ((1, 1), (1, 1), (0, 0))) for r in FRUITS])
    rabisco()
    models("prop_caixa", crate, [dict(i=i) for i in range(3)], 44, 46, 22, 38)
    models("item_maca", apple, [{}], 24, 30, 12, 26)
    models("brinquedos", toy, [dict(i=i) for i in range(7)], 30, 30, 15, 25)
    models("fx_pato", duck, [dict(k=3.0), dict(k=3.0, flat=.28)], 96, 80, 44, 72)
    models("fx_ioio", toy, [dict(i=3)], 30, 30, 15, 25)
    portraits()
    json.dump(META, open(f"{OUT}/sprites.json", "w"), indent=1)
    print("ok")
