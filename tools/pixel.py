"""Mini-renderizador de pixel art: formas simples com luz em faixas e contorno."""
import numpy as np
from PIL import Image

LINE = "#1b1420"


def rgb(c):
    c = c.lstrip("#")
    return tuple(int(c[i:i + 2], 16) for i in (0, 2, 4))


class Canvas:
    """Tela pequena. As coordenadas passam por uma rotação opcional em torno de um pivô."""

    def __init__(self, w, h):
        self.w, self.h = w, h
        self.a = np.zeros((h, w, 4), np.uint8)
        yy, xx = np.mgrid[0:h, 0:w]
        self.xx, self.yy = xx + 0.5, yy + 0.5
        self.rot, self.pivot, self.off = 0.0, (0, 0), (0, 0)

    def pt(self, x, y):
        a = np.radians(self.rot)
        dx, dy = x - self.pivot[0], y - self.pivot[1]
        return (self.pivot[0] + dx * np.cos(a) - dy * np.sin(a) + self.off[0],
                self.pivot[1] + dx * np.sin(a) + dy * np.cos(a) + self.off[1])

    # --- escrita -------------------------------------------------------
    def _put(self, mask, idx, ramp, line=True):
        cols = np.array([rgb(c) for c in ramp], np.uint8)
        if line:
            m = np.pad(mask, 1)
            grow = (m[:-2, 1:-1] | m[2:, 1:-1] | m[1:-1, :-2] | m[1:-1, 2:]) & ~mask
            grow &= self.a[..., 3] > 0
            dark = (np.array(rgb(ramp[0])) * 0.45 + np.array(rgb(LINE)) * 0.4).astype(np.uint8)
            self.a[grow, :3] = dark
        self.a[mask, :3] = cols[np.clip(idx, 0, len(ramp) - 1)][mask]
        self.a[mask, 3] = 255

    def _shade(self, nx, ny, n, bias=0.0):
        nz = np.sqrt(np.clip(1 - nx * nx - ny * ny, 0, 1))
        lum = -0.48 * nx - 0.68 * ny + 0.55 * nz + bias
        return np.clip(((lum + 0.42) / 1.38 * n).astype(int), 0, n - 1)

    # --- formas --------------------------------------------------------
    def cap(self, p, q, r0, r1, ramp, line=True, bias=0.0):
        (x0, y0), (x1, y1) = self.pt(*p), self.pt(*q)
        vx, vy = x1 - x0, y1 - y0
        ll = vx * vx + vy * vy + 1e-6
        t = np.clip(((self.xx - x0) * vx + (self.yy - y0) * vy) / ll, 0, 1)
        r = r0 + (r1 - r0) * t
        dx, dy = self.xx - (x0 + vx * t), self.yy - (y0 + vy * t)
        mask = dx * dx + dy * dy <= r * r
        self._put(mask, self._shade(dx / r, dy / r, len(ramp), bias), ramp, line)

    def ell(self, c, rx, ry, ramp, ang=0.0, line=True, bias=0.0, clip=None):
        x, y = self.pt(*c)
        a = np.radians(self.rot + ang)
        dx, dy = self.xx - x, self.yy - y
        u = (dx * np.cos(a) + dy * np.sin(a)) / rx
        v = (-dx * np.sin(a) + dy * np.cos(a)) / ry
        mask = u * u + v * v <= 1
        if clip is not None:
            mask &= clip(self.xx, self.yy)
        nx = u * np.cos(a) - v * np.sin(a)
        ny = u * np.sin(a) + v * np.cos(a)
        self._put(mask, self._shade(nx, ny, len(ramp), bias), ramp, line)

    def mask_poly(self, pts):
        pts = [self.pt(*p) for p in pts]
        inside = np.zeros((self.h, self.w), bool)
        for i, (x0, y0) in enumerate(pts):
            x1, y1 = pts[(i + 1) % len(pts)]
            if y0 == y1:
                continue
            cond = (self.yy < max(y0, y1)) & (self.yy >= min(y0, y1))
            xi = x0 + (self.yy - y0) * (x1 - x0) / (y1 - y0)
            inside ^= cond & (self.xx < xi)
        return inside

    def poly(self, pts, ramp, idx=None, line=True):
        """Face plana. Sem idx, clareia em cima e escurece embaixo."""
        mask = self.mask_poly(pts)
        if not mask.any():
            return
        n = len(ramp)
        if idx is None:
            up = np.pad(mask, 1)[:-2, 1:-1]
            left = np.pad(mask, 1)[1:-1, :-2]
            down = np.pad(mask, 1)[2:, 1:-1]
            right = np.pad(mask, 1)[1:-1, 2:]
            sh = np.full(mask.shape, n // 2)
            sh[mask & (~down | ~right)] = max(n // 2 - 1, 0)
            sh[mask & (~up | ~left)] = min(n // 2 + 1, n - 1)
        else:
            sh = np.full(mask.shape, idx)
        self._put(mask, sh, ramp, line)

    def rect(self, x, y, w, h, ramp, idx=None, line=True):
        self.poly([(x, y), (x + w, y), (x + w, y + h), (x, y + h)], ramp, idx, line)

    def dot(self, x, y, c, w=1, h=1):
        px, py = self.pt(x, y)
        px, py = int(np.floor(px)), int(np.floor(py))
        self.raw(px, py, c, w, h)

    def raw(self, x, y, c, w=1, h=1, a=255):
        x0, y0, x1, y1 = max(x, 0), max(y, 0), min(x + w, self.w), min(y + h, self.h)
        if x1 > x0 and y1 > y0:
            self.a[y0:y1, x0:x1] = (*rgb(c), a)

    def arc(self, c, r0, r1, a0, a1, colors):
        """Rastro de golpe: afina do começo para o fim. Ângulos em graus, 0 = direita, sentido horário."""
        x, y = self.pt(*c)
        dx, dy = self.xx - x, self.yy - y
        d = np.hypot(dx, dy)
        ang = np.degrees(np.arctan2(dy, dx))
        t = ((ang - a0) % 360) / ((a1 - a0) % 360 or 360)
        inner = r1 - (r1 - r0) * np.clip(t, 0, 1)
        mask = (t <= 1) & (d <= r1) & (d >= inner)
        k = np.clip(((d - inner) / np.maximum(r1 - inner, 0.1) * len(colors)).astype(int), 0, len(colors) - 1)
        cols = np.array([rgb(c) for c in colors], np.uint8)
        self.a[mask, :3] = cols[k][mask]
        self.a[mask, 3] = 255

    def outline(self, color=LINE):
        m = np.pad(self.a[..., 3] > 0, 1)
        core = m[1:-1, 1:-1]
        grow = (m[:-2, 1:-1] | m[2:, 1:-1] | m[1:-1, :-2] | m[1:-1, 2:]) & ~core
        self.a[grow] = (*rgb(color), 255)
        return self

    def img(self):
        return Image.fromarray(self.a, "RGBA")


# --- fonte 5x7 própria, só maiúsculas, com acentos do português -----------
GLYPHS = {
 'A': "01110 10001 10001 11111 10001 10001 10001", 'B': "11110 10001 10001 11110 10001 10001 11110",
 'C': "01111 10000 10000 10000 10000 10000 01111", 'D': "11110 10001 10001 10001 10001 10001 11110",
 'E': "11111 10000 10000 11110 10000 10000 11111", 'F': "11111 10000 10000 11110 10000 10000 10000",
 'G': "01111 10000 10000 10011 10001 10001 01111", 'H': "10001 10001 10001 11111 10001 10001 10001",
 'I': "111 010 010 010 010 010 111", 'J': "00111 00010 00010 00010 00010 10010 01100",
 'K': "10001 10010 10100 11000 10100 10010 10001", 'L': "10000 10000 10000 10000 10000 10000 11111",
 'M': "10001 11011 10101 10101 10001 10001 10001", 'N': "10001 11001 10101 10101 10011 10001 10001",
 'O': "01110 10001 10001 10001 10001 10001 01110", 'P': "11110 10001 10001 11110 10000 10000 10000",
 'Q': "01110 10001 10001 10001 10101 10010 01101", 'R': "11110 10001 10001 11110 10100 10010 10001",
 'S': "01111 10000 10000 01110 00001 00001 11110", 'T': "11111 00100 00100 00100 00100 00100 00100",
 'U': "10001 10001 10001 10001 10001 10001 01110", 'V': "10001 10001 10001 10001 01010 01010 00100",
 'W': "10001 10001 10001 10101 10101 11011 10001", 'X': "10001 10001 01010 00100 01010 10001 10001",
 'Y': "10001 10001 01010 00100 00100 00100 00100", 'Z': "11111 00001 00010 00100 01000 10000 11111",
 '0': "01110 10001 10011 10101 11001 10001 01110", '1': "010 110 010 010 010 010 111",
 '2': "01110 10001 00001 00110 01000 10000 11111", '3': "11110 00001 00001 01110 00001 00001 11110",
 '4': "00010 00110 01010 10010 11111 00010 00010", '5': "11111 10000 11110 00001 00001 10001 01110",
 '6': "01110 10000 10000 11110 10001 10001 01110", '7': "11111 00001 00010 00100 00100 01000 01000",
 '8': "01110 10001 10001 01110 10001 10001 01110", '9': "01110 10001 10001 01111 00001 00001 01110",
 '.': "0 0 0 0 0 0 1", ',': "00 00 00 00 00 01 10", '!': "1 1 1 1 1 0 1", '?': "01110 10001 00001 00110 00100 00000 00100",
 ':': "0 0 1 0 0 1 0", '-': "000 000 000 111 000 000 000", '/': "00001 00001 00010 00100 01000 10000 10000",
 '+': "00000 00100 00100 11111 00100 00100 00000", '%': "11001 11001 00010 00100 01000 10011 10011",
 '(': "01 10 10 10 10 10 01", ')': "10 01 01 01 01 01 10", "'": "1 1 0 0 0 0 0", '"': "101 101 000 000 000 000 000",
 'º': "010 101 010 000 111 000 000", 'ª': "011 101 011 000 111 000 000", ' ': "000 000 000 000 000 000 000",
}
ACCENT = {'´': "00010 00100", '^': "00100 01010", '~': "01101 10010", '`': "01000 00100"}
COMBO = {'Á': 'A´', 'É': 'E´', 'Í': 'I´', 'Ó': 'O´', 'Ú': 'U´', 'Â': 'A^', 'Ê': 'E^', 'Ô': 'O^', 'Ã': 'A~', 'Õ': 'O~', 'À': 'A`', 'Ç': 'C,'}


def glyph(ch):
    """Matriz 11xN: 3 linhas para acento, 7 de letra, 1 de cedilha."""
    base, acc = (COMBO[ch][0], COMBO[ch][1]) if ch in COMBO else (ch, None)
    rows = GLYPHS[base].split()
    g = np.zeros((11, len(rows[0])), bool)
    for j, r in enumerate(rows):
        g[3 + j] = [c == '1' for c in r]
    if acc == ',':
        g[10, 2] = True
    elif acc:
        for j, r in enumerate(ACCENT[acc].split()):
            bits = [c == '1' for c in r]
            g[j] = bits[1:4] if g.shape[1] == 3 else bits
    return g


def text_mask(s):
    parts = []
    for ch in s:
        parts += [glyph(ch), np.zeros((11, 1), bool)]
    return np.hstack(parts[:-1])


def write(canvas, x, y, s, color, scale=1):
    m = np.kron(text_mask(s), np.ones((scale, scale), bool))
    h, w = m.shape
    x0, y0 = max(x, 0), max(y, 0)
    x1, y1 = min(x + w, canvas.w), min(y + h, canvas.h)
    if x1 <= x0 or y1 <= y0:
        return w
    canvas.a[y0:y1, x0:x1][m[y0 - y:y1 - y, x0 - x:x1 - x]] = (*rgb(color), 255)
    return w
