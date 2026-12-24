"""Efeitos, objetos, retratos e fonte. Uso: python3 gen_ui.py (precisa dos sprites de gen_dolls.py)."""
import json, os, sys
from math import sin, cos, pi
import numpy as np
from PIL import Image
from pixel import Canvas, write, text_mask, GLYPHS, COMBO, glyph, rgb
from toon3d import *
import gen_dolls as gd

OUT = gd.OUT
UI = os.path.join(OUT, "..", "ui")
META = {}
INKH = "#3a1e3e"
CR = ["#d99aa8", "#f3c9c4", "#fff0e4", "#ffffff"]
YE = ["#d9822b", "#ffb93d", "#ffe07a", "#fff8d0"]


def strip(name, frames):
    w, h = frames[0].size
    im = Image.new("RGBA", (w * len(frames), h))
    for i, f in enumerate(frames):
        im.paste(f, (i * w, 0))
    im.save(f"{OUT}/{name}.png")
    META[name] = {"cols": len(frames), "rows": 1, "w": w, "h": h}


def star(c, x, y, r, r2, n, col, rot=0.0):
    c.poly([(x + cos(rot + i * pi / n) * (r if i % 2 == 0 else r2), y + sin(rot + i * pi / n) * (r if i % 2 == 0 else r2)) for i in range(n * 2)], [col], 0, line=False)


def effects():
    f = []
    for i, (a, b) in enumerate(((14, 8), (30, 11), (37, 8), (40, 3))):
        c = Canvas(84, 84)
        star(c, 42, 42, a + 3, b + 3, 8, "#e86f95", i * .2); star(c, 42, 42, a, b, 8, "#ffd45c", i * .2)
        if i < 3: star(c, 42, 42, a * .6, b * .7, 8, "#ffffff", i * .2)
        else:
            yy, xx = np.mgrid[0:84, 0:84]; c.a[np.hypot(xx - 41.5, yy - 41.5) < 26] = 0
        f.append(c.img())
    strip("fx_hit", f)
    f = []
    for i in range(6):
        c = Canvas(150, 76)
        if i < 2: star(c, 75, 48, 60 + i * 12, 18, 10, "#ffd45c", .16); star(c, 75, 48, 36 + i * 8, 12, 10, "#ffffff", .16)
        for k in range(14):
            a = k / 14 * 2 * pi; d = 18 + i * 9; r = max(1, 13 - i * 2.2 + k % 3)
            c.ell((75 + cos(a) * d, 54 + sin(a) * d * .32 - (k % 3) * i), r, r * .8, CR, line=False)
        f.append(c.img())
    strip("fx_slam", f)
    f = []
    for i in range(6):                                              # nuvem de cura, em vez de explosão
        c = Canvas(120, 120); rng = np.random.default_rng(4)
        for k in range(12):
            a, d = rng.uniform(0, 6.28), rng.uniform(4, 14) + i * 7
            r = (18, 25, 23, 17, 10, 4)[i] * rng.uniform(.6, 1)
            c.ell((60 + cos(a) * d, 60 + sin(a) * d - i * 2), r, r, [YE, ["#e07fa8", "#ffb0cc", "#ffd6e4", "#fff4f8"], CR][min(i // 2, 2)] if k % 3 else CR, line=False, bias=.25)
        c.outline("#c65f8c" if i < 4 else INKH)
        f.append(c.img())
    strip("fx_boom", f)
    f = []
    for i in range(4):
        c = Canvas(44, 22)
        for k in range(4):
            r = 6 - i * 1.4
            c.ell((12 + k * 7 + (k - 1.5) * i * 2, 15 - i * 2), r, r * .8, CR, line=False)
        f.append(c.img())
    strip("fx_dust", f)
    f = []
    for i in range(4):                                              # estrelinha girando
        c = Canvas(18, 18); star(c, 9, 9, 7.5, 3.4, 5, "#ffd45c", i * pi / 10 - pi / 2); star(c, 9, 9, 4, 2, 5, "#fff8d0", i * pi / 10 - pi / 2)
        f.append(c.outline(INKH).img())
    strip("fx_star", f)
    f = []
    for i in range(3):                                              # respingo de desenho animado
        c = Canvas(12, 12); r = (3.6, 2.8, 2)[i]
        c.ell((6, 7), r, r, ["#7a1838", "#b8264c", "#e23b5e", "#ff8a9c"], line=False); c.dot(6, 7 - r - 1, "#b8264c", 1, 2)
        f.append(c.outline("#5c1230").img())
    strip("fx_drop", f)
    f = []
    for i in range(2):
        c = Canvas(26, 24); k = 1 + i * .12
        for d in (-1, 1): c.ell((13 + d * 4.4 * k, 9), 5.4 * k, 5.4 * k, ["#b8386c", "#e85f94", "#ff8fb8", "#ffd0e0"], line=False)
        c.poly([(13 - 9.2 * k, 11), (13 + 9.2 * k, 11), (13, 21)], ["#e85f94"], 0, line=False)
        f.append(c.outline(INKH).img())
    strip("fx_heart", f)
    f = []
    for i in range(6):                                              # onda do uivo da Maria Flor
        c = Canvas(400, 150); r = 30 + i * 32
        yy, xx = np.mgrid[0:150, 0:400]; d = np.hypot(xx - 200, (yy - 75) * 2.7)
        for lo, hi, col in ((r - 16, r, "#b9e8ff"), (r - 10, r - 4, "#ffffff"), (r - 34, r - 28, "#ff9fc4")):
            c.a[(d > lo) & (d < hi)] = (*rgb(col), 230 - i * 30)
        f.append(c.img())
    strip("fx_howl", f)
    c = Canvas(52, 18); yy, xx = np.mgrid[0:18, 0:52]
    c.a[((xx - 25.5) / 25.6) ** 2 + ((yy - 8.5) / 8.8) ** 2 <= 1] = (22, 12, 48, 120); strip("shadow", [c.img()])
    f = []
    for i in range(2):
        c = Canvas(100, 50); c.poly([(5, 14), (62, 14), (62, 4), (94, 25), (62, 46), (62, 36), (5, 36)], YE, 1 if i == 0 else 3); write(c, 14, 11, "VAI!", INKH, 2)
        f.append(c.outline(INKH).img())
    strip("ui_vai", f)


def one(build, w, h, ox, oy, frames=1, scale=2):
    reset(); studio(w * frames * scale, h * scale, 32)
    for i in range(frames):
        build(Doll(T((i * w + ox) * U, 0, -oy * U) @ R("Z", -24) @ S(U, U, U)), i)
    camera(w * frames / 2 * U, -h / 2 * U, w * frames * U)
    im = crisp(render("/tmp/one.png"), scale)
    return [im.crop((i * w, 0, i * w + w, h)) for i in range(frames)]


def crate(d, i):
    """Caixa de brindes que quebra e solta um item."""
    red, gold, wh = mat("#d8455c", .5), mat("#ffc23d", .35, 0, .3), mat("#fff3e4", .6)
    if i < 2:
        d.m = R("Y", 0 if i == 0 else -5)
        d.obj(unit("box"), T(0, 0, 17) @ S(17, 15, 17), red)
        for z in (3, 31): d.obj(unit("box"), T(0, 0, z) @ S(18.4, 16.4, 3), gold)
        for x in (-11, 0, 11): d.obj(unit("box"), T(x, 0, 17) @ S(2.6, 15.8, 13), wh)
        d.obj(unit("star"), T(0, -17, 18) @ S(8, 3, 8), gold)
        d.obj(unit("star"), T(18, 0, 18) @ R("Z", 90) @ S(8, 3, 8), gold)
    else:
        for k in range(7):
            a = k * .9; d.obj(unit("box"), T(cos(a) * 13, sin(a) * 8, 3 + k % 2 * 3) @ R("Z", k * 50) @ R("Y", 20 * (k % 3 - 1)) @ S(9, 2.4, 3), (red, gold, wh)[k % 3])


def apple(d, i):
    d.cap((0, 0, 10), (0, 0, 30), 1.4, 1.4, mat("#ffe6c0", .6)); d.ell((0, 0, 11), (10, 10, 9), mat("#d81f3c", .12, .05, 0, 0) if False else mat("#e2203f", .12, 0, .8))
    d.obj(unit("cyl"), T(0, 0, 0) @ S(8, 8, 3), mat("#fff3e4", .6))


def bone(d, i):
    m = mat("#ffe2a8", .6)
    d.cap((-7, 0, 9), (7, 0, 13), 3.4, 3.4, m)
    for x, z in ((-9, 5.6), (-10.4, 11), (9, 16.4), (10.4, 11)): d.ell((x, 0, z), 4, m)


def arm(d, i):
    d.m = R("Y", i * 90); d.cap((-8, 0, 0), (0, 0, 0), 5, 4.4, mat("#f3efe4", .7)); d.cap((0, 0, 0), (9, 0, 0), 3.6, 3.4, mat("#9fd08a", .6)); d.ell((11, 0, 0), 5, mat("#9fd08a", .6)); d.ell((-11, 0, 0), (2, 3, 3), mat("#e23b5e", .5))


def portraits():
    """Cabeças em tamanho maior, 64x64."""
    def head(fn, pose, z, k):
        def b(d, i):
            d.base = d.base @ S(k, k, k) @ T(0, 0, -z); fn(d, pose)
        return b
    L = [("#4a63b8", head(gd.isis, dict(face="on", tool="none"), 60, 1.15)), ("#d86f98", head(gd.flor, dict(face="on"), 24, 1.7)),
         ("#3f8a86", head(gd.sorvetao, dict(face="mad", mouth=.6), 104, .82)), ("#5a4a9c", None)]
    out = []
    for bg, b in L:
        base = Image.new("RGBA", (64, 64), (*rgb(bg), 255))
        if b:
            base.alpha_composite(one(b, 64, 64, 30, 34)[0])
        else:                                                       # alto-falante do parque
            def spk(d, i):
                d.cap((0, 0, -30), (0, 0, 0), 3, 3, mat("#2c2f6e")); d.obj(unit("cone"), T(18, 0, 6) @ R("Y", -90) @ S(17, 17, 32), mat("#ffc23d", .35)); d.ell((17, 0, 6), (4, 14, 14), mat("#7a3d1a", .6)); d.ell((-10, 0, 6), 7, mat("#e23b4e", .4))
            base.alpha_composite(one(spk, 64, 64, 30, 38)[0])
        out.append(base)
    strip("portraits", out)


def font():
    chars = "".join(GLYPHS) + "".join(COMBO)
    c = Canvas(len(chars) * 6, 11); widths = []
    for i, ch in enumerate(chars):
        g = glyph(ch); widths.append(g.shape[1]); c.a[:, i * 6:i * 6 + g.shape[1]][g] = 255
    c.img().save(f"{UI}/font.png")
    json.dump({"chars": chars, "widths": widths}, open(f"{UI}/font.json", "w"), ensure_ascii=False)


if __name__ == "__main__":
    os.makedirs(UI, exist_ok=True)
    effects(); font()
    strip("prop_caixa", one(crate, 56, 60, 28, 50, 3)); strip("item_maca", one(apple, 32, 40, 16, 35)); strip("item_osso", one(bone, 34, 30, 17, 26)); strip("fx_braco", one(arm, 40, 40, 20, 20, 4))
    portraits()
    for n in gd.DOLLS:
        META[n] = json.load(open(f"{OUT}/{n}.json"))
    json.dump(META, open(f"{OUT}/sprites.json", "w"), indent=1)
    print("ok")
