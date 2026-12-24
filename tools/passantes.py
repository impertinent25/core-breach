"""Objetos que passam pendurados no trilho do fundo, um jogo por área (a primeira usa os cavalos).
Uso: python3 passantes.py"""
import os
from PIL import Image, ImageDraw

DIR = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "stage")
K = (14, 6, 26, 255)                         # contorno


def tone(c, k):
    return tuple(max(0, min(255, int(v * k))) for v in c) + (255,)


def blob(d, box, c, light=True):
    """Forma arredondada com contorno, sombra embaixo e brilho em cima."""
    x0, y0, x1, y1 = box
    d.ellipse(box, fill=tone(c, 1), outline=K)
    d.chord((x0 + 1, y0 + 1, x1 - 1, y1 - 1), 20, 160, fill=tone(c, .72))
    if light:
        d.ellipse((x0 + (x1 - x0) * .22, y0 + (y1 - y0) * .16, x0 + (x1 - x0) * .44, y0 + (y1 - y0) * .34), fill=tone(c, 1.35))


def barril(d, i):
    c = ((70, 190, 150), (90, 170, 200), (120, 200, 110), (60, 160, 170))[i]
    d.line((40, 0, 40, 22), fill=K, width=2)
    d.rounded_rectangle((22, 22, 58, 68), 9, fill=tone(c, 1), outline=K)
    d.rounded_rectangle((23, 46, 57, 67), 8, fill=tone(c, .72))
    for y in (30, 58):
        d.rectangle((22, y, 58, y + 4), fill=(230, 180, 70, 255), outline=K)
    d.rectangle((28, 26, 32, 40), fill=tone(c, 1.35))
    # calda escorrendo pela borda
    for x, h in ((30, 8), (38, 13), (47, 6)):
        d.rounded_rectangle((x, 20, x + 5, 22 + h), 2, fill=(190, 255, 220, 255), outline=K)


def espelho(d, i):
    c = ((230, 180, 70), (210, 120, 220), (120, 200, 240), (240, 140, 160))[i]
    d.line((40, 0, 40, 14), fill=K, width=2)
    box = ((22, 14, 58, 70), (18, 20, 62, 64), (26, 12, 54, 72), (20, 16, 60, 68))[i]
    d.ellipse(box, fill=tone(c, 1), outline=K)
    x0, y0, x1, y1 = box
    d.ellipse((x0 + 5, y0 + 5, x1 - 5, y1 - 5), fill=(170, 220, 250, 255), outline=K)
    d.chord((x0 + 6, y0 + 6, x1 - 6, y1 - 6), 30, 150, fill=(120, 170, 225, 255))
    d.line((x0 + 11, y1 - 22, x0 + 20, y0 + 12), fill=(255, 255, 255, 255), width=2)
    d.line((x0 + 16, y1 - 20, x0 + 22, y0 + 20), fill=(255, 255, 255, 255), width=1)


def balao(d, i):
    cs = ((255, 120, 170), (120, 200, 255), (255, 210, 90), (180, 130, 255))
    for k, (x, y) in enumerate(((30, 12), (48, 20), (38, 30))[: 2 + i % 2]):
        c = cs[(i + k) % 4]
        d.line((x + 9, y + 24, 40, 76), fill=K, width=1)
        blob(d, (x, y, x + 18, y + 24), c)
        d.polygon(((x + 7, y + 24), (x + 11, y + 24), (x + 9, y + 27)), fill=tone(c, .72), outline=K)


if __name__ == "__main__":
    for name, draw in (("passa1", barril), ("passa2", espelho), ("passa3", balao)):
        im = Image.new("RGBA", (324, 81))
        for i in range(4):
            cell = Image.new("RGBA", (81, 81))
            draw(ImageDraw.Draw(cell), i)
            im.alpha_composite(cell, (i * 81, 0))
        im.save(f"{DIR}/{name}.png")
        print(name)
