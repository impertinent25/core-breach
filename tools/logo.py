"""Logo "Maria Flor Adventures" em pixel art, desenho original. Uso: python3 logo.py"""
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFont

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "sprites")
FONT = "/usr/share/fonts/opentype/inter/Inter-ExtraBold.otf"
W, H = 300, 104
INK = (36, 20, 58)


def text_mask(txt, size, track=0):
    f = ImageFont.truetype(FONT, size)
    im = Image.new("L", (W * 2, size * 2), 0)
    d = ImageDraw.Draw(im)
    x = 4
    for c in txt:
        d.text((x, 2), c, 255, font=f)
        x += int(f.getlength(c)) + track
    a = np.asarray(im) > 110
    ys, xs = np.where(a)
    return a[ys.min():ys.max() + 1, xs.min():xs.max() + 1]


def grow(m, r):
    out = m.copy()
    for dy in range(-r, r + 1):
        for dx in range(-r, r + 1):
            if dx * dx + dy * dy <= r * r + 1:
                out |= np.roll(np.roll(m, dy, 0), dx, 1)
    return out


def paint(a, m, x, y, ramp, edge, edge2=None):
    """Letras com degradê em faixas, contorno duplo e sombra para baixo."""
    h, w = m.shape
    big = np.zeros((H, W), bool)
    big[y:y + h, x:x + w] = m
    sh = np.roll(grow(big, 3), 3, 0)
    a[sh] = (*INK, 255)
    a[grow(big, 3)] = (*INK, 255)
    a[grow(big, 2)] = (*(edge2 or edge), 255)
    a[grow(big, 1)] = (*edge, 255)
    for r in range(h):
        row = big[y + r]
        k = min(int(r / h * len(ramp)), len(ramp) - 1)
        # trama entre uma faixa e a outra
        if int(r / h * len(ramp) * 2) % 2 == 1 and k + 1 < len(ramp):
            cols = np.where(row)[0]
            a[y + r, cols[(cols + r) % 2 == 0]] = (*ramp[k], 255)
            a[y + r, cols[(cols + r) % 2 == 1]] = (*ramp[k + 1], 255)
        else:
            a[y + r, row] = (*ramp[k], 255)
    hi = big & ~np.roll(big, 1, 0)                       # fio de luz no alto de cada letra
    a[hi] = (255, 255, 255, 255)


def main():
    a = np.zeros((H, W, 4), np.uint8)
    d = Image.fromarray(a)
    dr = ImageDraw.Draw(d)
    # lua crescente atrás do nome
    dr.ellipse((206, 2, 286, 82), fill=(*INK, 255))
    dr.ellipse((209, 5, 283, 79), fill=(255, 226, 138, 255))
    dr.ellipse((226, -2, 300, 66), fill=(0, 0, 0, 0))
    a = np.asarray(d).copy()
    for i, (x, y) in enumerate(((20, 10), (52, 3), (196, 14), (276, 70), (8, 60))):   # estrelinhas
        c = (255, 244, 200, 255) if i % 2 else (255, 160, 210, 255)
        for dx, dy in ((0, 0), (1, 0), (-1, 0), (0, 1), (0, -1)):
            a[y + dy, x + dx] = c
    m1 = text_mask("MARIA FLOR", 40, 1)
    paint(a, m1, (W - m1.shape[1]) // 2, 12, [(255, 250, 235), (255, 214, 226), (255, 150, 196), (232, 90, 160)], (150, 40, 110), (92, 22, 84))
    m2 = text_mask("ADVENTURES", 20, 4)
    x2 = (W - m2.shape[1]) // 2
    d = Image.fromarray(a); dr = ImageDraw.Draw(d)
    dr.rectangle((x2 - 14, 62, x2 + m2.shape[1] + 13, 94), fill=(*INK, 255))             # faixa
    dr.rectangle((x2 - 12, 64, x2 + m2.shape[1] + 11, 92), fill=(44, 190, 200, 255))
    dr.rectangle((x2 - 12, 86, x2 + m2.shape[1] + 11, 92), fill=(28, 130, 160, 255))
    dr.rectangle((x2 - 12, 64, x2 + m2.shape[1] + 11, 65), fill=(170, 250, 240, 255))
    a = np.asarray(d).copy()
    paint(a, m2, x2, 70, [(255, 252, 220), (255, 226, 120), (255, 180, 60)], (120, 60, 20))
    # patinha no lugar do pingo da faixa
    for cx, cy, r in ((x2 - 26, 82, 5), (x2 - 32, 74, 2), (x2 - 27, 71, 2), (x2 - 21, 73, 2)):
        yy, xx = np.ogrid[:H, :W]
        a[(xx - cx) ** 2 + (yy - cy) ** 2 <= (r + 1.4) ** 2] = (*INK, 255)
    for cx, cy, r in ((x2 - 26, 82, 5), (x2 - 32, 74, 2), (x2 - 27, 71, 2), (x2 - 21, 73, 2)):
        yy, xx = np.ogrid[:H, :W]
        a[(xx - cx) ** 2 + (yy - cy) ** 2 <= r * r] = (255, 150, 196, 255)
    Image.fromarray(a).save(f"{OUT}/logo.png")
    print("logo", W, H)


if __name__ == "__main__":
    main()
