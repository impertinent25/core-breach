"""Sons das armas da loja, sintetizados do zero: guitarra, estalo da corda, mágica e abóbora. Uso: python3 gen_sons_armas.py"""
import numpy as np
from gen_audio import T, SR, mhz, osc, noise, filt, write


def corda(m, ln, brilho=.5, pos=.13):
    """Corda dedilhada: um ruído curto que circula e vai perdendo o agudo a cada volta."""
    n, _ = T(ln)
    p = int(SR / mhz(m))
    b = filt(noise(p * 2), 5200)[p:]
    b -= np.roll(b, int(p * pos))
    out = np.empty(n)
    for i in range(0, n, p):
        k = min(p, n - i)
        out[i:i + k] = b[:k]
        b = (b * (.5 + brilho * .5) + np.roll(b, 1) * (.5 - brilho * .5)) * .992
    return out


def rock(notas, ln, ganho=5.0, ataque=.0, queda=3.0):
    """Acorde com distorção de amplificador pequeno, sem agudo que fere o ouvido."""
    n, t = T(ln)
    s = np.zeros(n)
    for i, m in enumerate(notas):
        d = int(i * ataque * SR)
        s[d:] += corda(m, ln)[:n - d]
    s = np.tanh(filt(s, 180, "high") * ganho / max(1e-6, np.abs(s).max()))
    return filt(filt(s, 2600), 3400) * np.exp(-t * queda) * np.clip((ln - t) / .05, 0, 1)


def estalo():
    n, t = T(.22)
    sopro = filt(noise(n), (700, 2200), "band") * np.clip(t / .06, 0, 1) ** 2 * (t < .06) * .5
    q = np.maximum(t - .06, 0)
    return sopro + (filt(noise(n), (900, 3600), "band") * np.exp(-q * 85) * 1.4 + osc(240 * np.exp(-q * 30) + 90, n, "sin") * np.exp(-q * 40) * .6) * (t >= .06)


def magia(notas, passo, ln):
    n, t = T(ln)
    s = np.zeros(n)
    for i, m in enumerate(notas):
        d = int(i * passo * SR)
        q = t[:n - d]
        s[d:] += (np.sin(2 * np.pi * mhz(m) * q) + .3 * np.sin(2 * np.pi * mhz(m) * 2.76 * q) * np.exp(-q * 20)) * np.exp(-q * 13)
    return filt(s, 3200)


def abobora():
    n, t = T(.3)
    oco = osc(150 * np.exp(-t * 9) + 70, n, "sin") * np.exp(-t * 15)
    polpa = filt(noise(n), (260, 1300), "band") * np.exp(-t * 24) * (1 + .6 * np.sin(2 * np.pi * 31 * t))
    return np.tanh((oco + polpa * .9) * 1.4)


def bu():
    """O susto da carona: um 'buu' grave de brincadeira, que sobe e desce."""
    n, t = T(.8)
    f = 130 + 70 * np.sin(np.pi * np.clip(t / .7, 0, 1)) + 7 * np.sin(2 * np.pi * 7 * t)
    s = osc(f, n, "saw") * .6 + osc(f * 1.5, n, "tri") * .4
    return filt(filt(s, (180, 760), "band"), 1300) * np.clip(t / .05, 0, 1) * np.clip((.8 - t) / .3, 0, 1)


if __name__ == "__main__":
    write("nota1", rock([40, 47], .32, queda=9), .34)
    write("nota2", rock([43, 50], .32, queda=9), .34)
    write("nota3", rock([45, 52, 57], .5, queda=6), .38)
    write("acorde", rock([40, 47, 52, 56, 59], .95, ataque=.012, queda=3.2), .4)
    write("solo", np.concatenate([rock([m], .085, ganho=4, queda=3) for m in (64, 67, 69, 71, 69, 67)]), .26)
    write("estalo", estalo(), .36)
    write("magia", magia([79, 86], .035, .24), .24)
    write("magia_forte", magia([67, 72, 76, 79, 84], .05, .55), .28)
    write("abobora_paf", abobora(), .36)
    write("b_abobora", bu(), .4)
