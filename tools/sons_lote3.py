"""Sons do elevador da torre, das nuvens do Barão e do coração da máquina, feitos do zero por síntese.
Uso: python3 sons_lote3.py"""
import numpy as np
from sons_lote2 import SR, box, hz, save, tube


def T(d): return np.arange(int(d * SR)) / SR


def slide(f0, f1, d, k=1.0):
    """Tom que escorrega de uma altura para outra."""
    t = T(d); return np.sin(2 * np.pi * np.cumsum(f0 + (f1 - f0) * (t / d) ** k) / SR)


def soft(x, n):
    """Tira o brilho: média de n amostras, duas vezes."""
    w = np.ones(n) / n; return np.convolve(np.convolve(x, w, "same"), w, "same")


def noise(d, seed): return np.random.default_rng(seed).normal(size=int(d * SR))


def seesaw():
    d = .75; t = T(d); w = 1 + .05 * np.sin(2 * np.pi * 13 * t) * np.exp(-t * 3)       # mola que joga para o alto
    ph = 2 * np.pi * np.cumsum((170 + 520 * (t / d) ** .6) * w) / SR
    x = (np.sin(ph) + .3 * np.sin(2 * ph)) * np.exp(-t * 3.2); n = int(.09 * SR)
    x[:n] += .8 * soft(noise(.09, 1), 30)[:n] * 4 * np.exp(-t[:n] * 40)
    return x


def puff():
    t = T(.5); return soft(noise(.5, 2), 16) * 4 * np.minimum(t / .02, 1) * np.exp(-t * 9) + .3 * slide(420, 190, .5) * np.exp(-t * 10)


def tilt():
    t = T(1.3); e = np.minimum(t / .15, 1) * np.minimum((1.3 - t) / .3, 1)
    ph = 2 * np.pi * np.cumsum(92 + 26 * np.sin(t * 5) + 9 * np.sin(t * 23)) / SR
    return soft(np.tanh(2.2 * np.sin(ph) + .8 * np.sin(2.7 * ph)), 7) * e


def clang():
    t = T(.55); return sum(a * np.sin(2 * np.pi * f * t) * np.exp(-t * k) for f, a, k in ((410, 1, 8), (655, .6, 11), (1130, .4, 15), (1790, .2, 22)))


def sneeze():
    a = T(.7); up = (slide(260, 520, .7) + .5 * slide(520, 1040, .7)) * np.minimum(a / .1, 1) * (a / .7) * .5
    b = T(.9); out = soft(noise(.9, 5), 9) * 4 * np.exp(-b * 5) + .9 * slide(420, 70, .9, .4) * np.exp(-b * 5)
    return np.concatenate([up, np.zeros(int(.12 * SR)), out])


def wave_():
    d = 3.4; t = T(d); e = np.sin(np.pi * np.minimum(t / d, 1)) ** 1.3
    x = soft(noise(d, 6), 40) * 9 * e; r = np.random.default_rng(3)
    for _ in range(46):                                 # bolhas no meio da onda
        a = int(r.uniform(.3, 2.9) * SR); f = r.uniform(180, 520); b = slide(f, f * 1.9, .09) * np.hanning(int(.09 * SR)); x[a:a + len(b)] += b * .5
    return x


def merge():
    d = 1.6; x = np.zeros(int((d + 1.4) * SR)); k = 0
    for i in range(12):                                 # as quatro peças girando cada vez mais perto
        a = int(d * (1 - (1 - i / 12) ** 1.7) * SR); n = box(67 + [0, 4, 7, 12][i % 4] + 2 * (i // 4), .5, .5); x[a:a + len(n)] += n
    y = sum(box(n, 1.3, .6) for n in (60, 67, 72, 76)); a = int(d * SR); x[a:a + len(y)] += y[:len(x) - a]
    return x


def beat():
    t = T(.62); x = np.sin(2 * np.pi * np.cumsum(46 + 60 * np.exp(-t * 30)) / SR) * np.exp(-t * 14); y = np.roll(x, int(.2 * SR)) * .7; y[:int(.2 * SR)] = 0
    return x + y


def wake():
    x = np.zeros(int(2.6 * SR))
    for i, n in enumerate((48, 52, 55, 60)):            # os quatro órgãos acendendo, um tubo para cada
        a = int(i * .42 * SR); y = tube(n + 24, 1.3); x[a:a + len(y)] += y[:len(x) - a]
    return x


def bubble():
    t = T(1.5); x = np.zeros(len(t)); r = np.random.default_rng(9)
    for i in range(26):
        a = int(r.uniform(0, 1.35) * SR); f = 140 + 260 * a / len(t) + r.uniform(0, 120); b = slide(f, f * 1.7, .11) * np.hanning(int(.11 * SR)); x[a:a + len(b)] += b[:len(x) - a]
    return x


def grow():
    t = T(1.5); f = hz(50) * 2 ** (np.floor(t / .1875) * 3 / 12 / 1.6); ph = 2 * np.pi * np.cumsum(f * (1 + .01 * np.sin(t * 40))) / SR
    return (np.sin(ph) + .35 * np.sin(2 * ph)) * np.minimum(t / .05, 1) * np.minimum((1.5 - t) / .3, 1)


if __name__ == "__main__":
    for n, x, p in (("gangorra", seesaw(), .5), ("nuvem_puf", puff(), .4), ("torre_inclina", tilt(), .4), ("lata", clang(), .35), ("espirro", sneeze(), .5), ("onda_sorvete", wave_(), .45),
                    ("fusao", merge(), .45), ("batida", beat(), .5), ("acorda", wake(), .45), ("calda_sobe", bubble(), .4), ("cresce", grow(), .45)):
        save(n, x, p)
