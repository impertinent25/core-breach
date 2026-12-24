"""Chão que muda aos poucos: entre um lugar e outro o piso novo entra peça por peça, ao longo de mais de uma tela.
Refaz só a faixa do chão das paredes já prontas. Rodar depois de fase32.py e fase32b.py.
Uso: python3 passagens.py"""
import numpy as np
from PIL import Image
import fase32 as f
import fase32b as fb
from px32 import H3, F3, bay, floor32

T = f.TILE
METAL = [(13 + 13 * r + 7 * r * (r - 1) // 2, 13 + r * 7, 34 + r * 6, r * 31, .4) for r in range(6)]
CHECK = [(y, rh, 55, y * .4, .4) for y, rh in ((14, 18), (32, 22), (54, 26), (80, 60))]


def pieces(h, w, x0, rows):
    """Número sorteado e centro de cada peça do piso, nas mesmas fileiras inclinadas do desenho."""
    yy, xx = np.mgrid[0:h, 0:w]; xx = xx + x0
    lot, mid = np.zeros((h, w)), np.zeros((h, w))
    for r, (y, rh, pw, off, sk) in enumerate([(0, 13, 30, 0, 0)] + rows):
        m = (yy >= y) & (yy < y + rh); sx = xx + (yy - y) * sk + off; k = np.floor(sx / pw).astype(int)
        lot[m] = (np.sin(k * 12.9898 + r * 78.233) * 43758.5453 % 1.0)[m]; mid[m] = ((k + .5) * pw - off)[m]
    return lot, mid


def change(a, b, x0, x1, rows=METAL):
    """a vira b entre x0 e x1: primeiro peças soltas, depois a maioria, e no fim só sobram remendos do piso antigo."""
    h, w = a.shape[:2]; lot, mid = pieces(h, w, 0, rows)
    k = np.clip((mid - x0) / (x1 - x0), 0, 1); k = k * k * (3 - 2 * k)
    m = lot < k; m[mid <= x0] = False; m[mid >= x1] = True
    # O piso antigo vai pegando a cor do novo antes de sumir.
    mean = b[14:, :, :3].reshape(-1, 3).mean(0) / np.maximum(a[14:, :, :3].reshape(-1, 3).mean(0), 1)
    t = np.clip((np.arange(w) - x0) / (x1 - x0), 0, 1)[None, :, None] * .55
    q = np.floor(t * 6 + bay(h, w)[..., None]) / 6
    old = np.clip(a[..., :3] * (1 + (mean - 1) * q), 0, 255)
    o = a.copy(); o[..., :3] = np.where(m[..., None], b[..., :3], old)
    edge = (m != np.roll(m, 1, 1)) | (m != np.roll(m, 1, 0)); edge[0] = False; edge[:, 0] = False
    o[edge, :3] = (10, 8, 26)
    # Fio de luz na borda de cima da peça nova, para ela assentar no chão.
    lit = m & np.roll(edge, 1, 0) & ~edge; lit[:14] = False
    o[lit, :3] = np.clip(o[lit, :3].astype(int) + 26, 0, 255)
    return o


def read(n):
    return np.asarray(Image.open(f"{f.OUT}/{n}.png").convert("RGBA")).copy()


def lay(names, floor):
    for i, n in enumerate(names):
        a = read(n); a[F3:, :, :3] = floor[:, i * T:(i + 1) * T, :3]; f.save(a, n)


def dawn():
    """Parede do amanhecer: as barracas da feira de volta, emendando sem corte no portão de entrada (parede_p0)."""
    gate, fair = read("parede_p0"), read("parede_p1")
    o = np.zeros_like(gate); o[:, :480] = fair[:, :480]; o[:45, 415:480] = 0; o[:71, 440:480] = 0
    fence = gate[:F3, 607:825].copy(); fence[:134, 78:] = 0          # o fio de luzes acaba no poste
    w = fence.shape[1]
    for x in (480, 480 + w - 1):
        n = min(w, T - x); o[:F3, x:x + n] = fence[:, :n]
        fence[:134, :56] = 0
    tail = T - 480 - 2 * w + 1
    if tail > 0:
        o[:134, T - tail:] = 0; o[134:F3, T - tail:] = fence[134:, 90:90 + tail]
    co = f.cobble(T * 2); near = co[:, :T][:, ::-1]                 # espelhado: a última pedra encontra a primeira do portão
    a = f.blend(co[:, T:], near, T - 260, T - 40); a[:14] = near[:14]; o[F3:, :, :3] = a[..., :3]; o[F3:, :, 3] = 255
    f.save(o, "parede_m0")


def main():
    dawn()
    metal = floor32(T * 4); co, tr = f.cobble(T * 4), f.track(T * 2)
    mint = np.asarray(f.shift(Image.fromarray(metal[:, :T]), .36, .9, 1.02))
    join = lambda *p: np.concatenate([q[..., :4] for q in p], 1)
    lay(["parede_p1", "parede0"], change(co[:, T:3 * T], join(metal[:, 3 * T:], read("parede0")[F3:]), 90, 1250))
    lay(["parede_t0"], change(metal[:, 2 * T:3 * T], tr[:, :T], 40, 800))
    lay(["parede_t4"], change(tr[:, :T], mint, 40, 780))
    ch = fb.checker(T * 2)
    lay(["parede_v1", "parede_e0"], change(join(co[:, T:2 * T], co[:, 2 * T:3 * T]), ch, 260, 1330, CHECK))
    lay(["parede_e2"], change(ch[:, :T], fb.carpet(T), 330, 815, CHECK))


if __name__ == "__main__":
    main()
