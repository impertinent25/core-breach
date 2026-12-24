"""Sons do túnel dos espelhos, dos Achados e Perdidos e do trem fantasma, feitos do zero por síntese.
A melodia da mamãe tem cinco notas; aqui a caixinha toca as três primeiras.
Uso: python3 sons_lote2.py"""
import os, subprocess, wave
import numpy as np

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "audio")
SR = 44100
MAMAE = [79, 76, 81, 86, 84]                      # sol, mi, lá, ré, dó


def hz(n): return 440 * 2 ** ((n - 69) / 12)


def box(n, dur=1.4, v=1.0):
    """Lâmina de caixinha de música: ataque seco e harmônicos que somem depressa."""
    t = np.arange(int(dur * SR)) / SR; f = hz(n)
    return v * sum(a * np.sin(2 * np.pi * f * m * t) * np.exp(-t * d) for a, m, d in ((1, 1, 3.2), (.35, 2.76, 9), (.18, 5.4, 18), (.2, 2, 5))) * np.minimum(t / .002, 1)


def tube(n, dur=1.1):
    """O cano que responde: sopro grave e redondo."""
    t = np.arange(int(dur * SR)) / SR; f = hz(n - 24) * (1 + .012 * np.sin(t * 30) * np.exp(-t * 5))
    ph = 2 * np.pi * np.cumsum(f) / SR; e = np.minimum(t / .05, 1) * np.exp(-t * 3)
    return (np.sin(ph) + .4 * np.sin(2 * ph) + .22 * np.sin(3 * ph)) * e


def save(name, x, peak=.6):
    x = x / np.abs(x).max() * peak; x[-400:] *= np.linspace(1, 0, 400)
    with wave.open(f"{OUT}/{name}.wav", "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x * 32767).astype("<i2").tobytes())
    print(name)


def glass():
    r = np.random.default_rng(4); x = np.zeros(int(.9 * SR))
    for k in range(16):                           # caquinhos tilintando, sem estouro
        a = int((.02 + .5 * r.random() ** 1.6) * SR); n = box(96 + r.integers(0, 16), .3, .3 + .7 * r.random()); x[a:a + len(n)] += n[:len(x) - a]
    return x


def whistle():
    t = np.arange(int(1.1 * SR)) / SR; e = np.minimum(t / .06, 1) * np.minimum((1.1 - t) / .25, 1) * (1 - .8 * ((t > .3) & (t < .38)))
    b = np.random.default_rng(1).normal(size=len(t)); b = np.convolve(b, np.ones(12) / 12, "same")
    return e * (sum(np.sin(2 * np.pi * hz(n) * t * (1 + .004 * np.sin(t * 34))) for n in (69, 73, 76)) + .5 * b)


def lullaby():
    """Tema calmo do depósito: caixinha com um baixo macio, em volta das cinco notas da mamãe."""
    beat = .46; bars = 16; x = np.zeros(int((bars * 3 * beat + 0) * SR))
    def add(t, y):
        a = int(t * SR); i = (np.arange(len(y)) + a) % len(x); np.add.at(x, i, y)       # o fim emenda no começo
    chords = [(48, 64, 67), (45, 64, 69), (41, 65, 69), (43, 62, 67)] * 4
    tune = {0: [79, None, 76], 1: [81, None, None], 2: [77, 76, 74], 3: [79, None, None], 4: [79, None, 76], 5: [81, None, 84], 6: [83, 81, 79], 7: [74, None, None],
            8: [79, None, 76], 9: [81, None, None], 10: [86, None, 84], 11: [79, None, None], 12: [77, 76, 77], 13: [76, None, 72], 14: [74, None, 77], 15: [74, None, 71]}
    for b, (lo, m, h) in enumerate(chords):
        t0 = b * 3 * beat; t = np.arange(int(3 * beat * SR)) / SR
        add(t0, .5 * np.sin(2 * np.pi * hz(lo) * t) * np.minimum(t / .03, 1) * np.exp(-t * 1.5) * np.minimum((t[-1] - t) / .05, 1))
        add(t0 + beat, box(m, 1, .22)); add(t0 + 2 * beat, box(h, 1, .22))
        for k, n in enumerate(tune[b]):
            if n:
                add(t0 + k * beat, box(n, 1.8, .55))
    return x


if __name__ == "__main__":
    for i in range(3):
        save(f"caixa_{i + 1}", box(MAMAE[i]), .5); save(f"cano_{i + 1}", tube(MAMAE[i]), .5)
    save("vidro", glass(), .45); save("apito", whistle(), .4)
    save("area_achados", lullaby(), .5)
    p = f"{OUT}/area_achados"
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", p + ".wav", "-c:a", "libvorbis", "-q:a", "4", p + ".ogg"], check=True); os.remove(p + ".wav")
