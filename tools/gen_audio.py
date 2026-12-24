"""Trilha e efeitos originais, sintetizados do zero. Grava em assets/audio.

Clima de fliperama de luta dos anos 90: funk com baixo estalado, metais e bateria quebrada,
mais um órgão de parque. Tudo é composto e sintetizado aqui; nada vem de gravação alheia.

    python3 gen_audio.py [sfx] [musica]
"""
import json, os, subprocess, sys, wave
import numpy as np
from scipy import signal

OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "audio")
SR = 32000
rng = np.random.default_rng(3)
COUNT = {}                                   # grupos com variações, para o jogo sortear


def T(d):
    n = int(d * SR)
    return n, np.arange(n) / SR


def mhz(m):
    return 440 * 2 ** ((m - 69) / 12)


def osc(f, n, kind="saw", duty=.5):
    p = np.cumsum(np.broadcast_to(np.asarray(f, float), (n,))) / SR % 1
    if kind == "pulse":
        return np.where(p < duty, 1.0, -1.0)
    if kind == "tri":
        return 4 * np.abs(p - .5) - 1
    if kind == "saw":
        return 2 * p - 1
    return np.sin(2 * np.pi * p)


def noise(n):
    return rng.uniform(-1, 1, n)


def filt(x, f, kind="low", q=2):
    f = np.clip(np.asarray(f, float), 30, SR * .45)
    return signal.sosfilt(signal.butter(q, f / (SR / 2), kind, output="sos"), x)


def sweep(x, f0, f1, rate):
    """Passa-baixa que fecha com o tempo: o 'uá' de baixo e de metais. Mistura dois filtros fixos."""
    t = np.arange(len(x)) / SR
    k = np.exp(-t * rate)
    return filt(x, f0) * k + filt(x, f1) * (1 - k)


def fit(x, n):
    return x[:n] if len(x) >= n else np.pad(x, (0, n - len(x)))


def adsr(n, a=.004, d=.1, s=.6, r=.03):
    t = np.arange(n) / SR
    e = np.minimum(t / a, 1) * (s + (1 - s) * np.exp(-t / d))
    return e * np.clip((n / SR - t) / r, 0, 1)


def write(name, x, peak, ogg=False):
    x = np.asarray(x, float)
    x = x / (np.abs(x).max() + 1e-9) * peak
    p = f"{OUT}/{name}.wav"
    ch = 1 if x.ndim == 1 else 2
    with wave.open(p, "wb") as w:
        w.setnchannels(ch); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((x * 32767).astype("<i2").tobytes())
    if ogg:
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", p, "-c:a", "libvorbis", "-q:a", "5", "-map_metadata", "-1", p[:-3] + "ogg"], check=True)
        os.remove(p)


def save(name, make, peak=.7, n=1):
    """n > 1 grava variações (nome1, nome2...) feitas com make(i)."""
    if n == 1:
        write(name, make(0), peak)
        return
    for i in range(n):
        write(f"{name}{i + 1}", make(i), peak)
    COUNT[name] = n


# --- efeitos -----------------------------------------------------------------

def hit(i, body=170, drop=22, ln=.16, crack=.5, grit=.5, tail=.0, sub=.0):
    """Golpe em três camadas: estalo (ataque), corpo grave que cai de tom e cauda de ruído."""
    v = (1.0, .93, 1.08)[i % 3]
    n, t = T(ln + tail)
    a = filt(noise(n), 2600 * v, "high") * np.exp(-t * 190) * crack
    b = osc(body * v * np.exp(-t * drop) + 42, n, "sin") * np.exp(-t * (5.5 / ln))
    b += np.tanh(osc(body * v * .5 * np.exp(-t * drop) + 30, n, "tri") * 3) * np.exp(-t * (7 / ln)) * sub
    c = filt(noise(n), 900 * v) * np.exp(-t * (4 / ln)) * grit
    d = filt(noise(n), (500, 2400), "band") * np.exp(-t * 9) * tail * 1.5
    return np.tanh((a + b + c + d) * 1.6)


def soco(i):
    """Soco: "pof" curto e abafado, como almofada. Sem estalo agudo."""
    v = (1.0, .92, 1.1)[i % 3]
    n, t = T(.12)
    tapa = filt(noise(n), 1100 * v) * np.exp(-t * 70) * .8
    corpo = osc(125 * v * np.exp(-t * 16) + 55, n, "sin") * np.exp(-t * 38)
    return filt(np.tanh((tapa + corpo) * 1.3), 2200)


def chute(i):
    """Chute: sopro curto e depois um "tum" mais grave e mais longo que o soco."""
    v = (1.0, 1.07, .94)[i % 3]
    n, t = T(.24)
    d = .035                                                # o sopro vem antes da batida
    sopro = filt(noise(n), (350 * v, 900 * v), "band") * np.clip(np.sin(np.pi * t / d), 0, 1) * (t < d) * .35
    tb = np.maximum(t - d, 0)
    on = t >= d
    corpo = osc(82 * v * np.exp(-tb * 9) + 44, n, "sin") * np.exp(-tb * 17) * on
    couro = filt(noise(n), (240 * v, 700 * v), "band") * np.exp(-tb * 45) * on * .9
    return filt(np.tanh((sopro + corpo + couro) * 1.3), 1800)


def corte(i):
    """Espada de lápis acertando: risco curto de lápis no papel e uma batida de madeira."""
    v = (1.0, 1.12)[i % 2]
    n, t = T(.16)
    risco = filt(noise(n), (900 * v, 2600 * v), "band") * np.exp(-t * 30) * (.6 + .4 * np.sin(2 * np.pi * 70 * t))
    toc = osc(260 * v * np.exp(-t * 12) + 90, n, "tri") * np.exp(-t * 34)
    return filt(np.tanh((risco * .7 + toc) * 1.2), 3200)


def esguicho(i):
    """Pistola de água: sopro molhado que desce de tom, com umas gotinhas no fim."""
    v = (1.0, .9)[i % 2]
    n, t = T(.2)
    k = np.exp(-t * 9)
    jato = filt(noise(n), (500 * v, 1500 * v), "band") * np.minimum(t / .015, 1) * np.exp(-t * 16)
    gota = osc((700 * v + 500 * k) * (1 + .2 * np.sin(2 * np.pi * 24 * t)), n, "sin") * np.exp(-t * 20) * .35
    return filt(jato + gota, 2600)


def barulho(f0, f1, ln, kind="saw", vib=0.0, rate=7.0, band=(300, 1800), grit=0.0, trem=0.0, bend=0.0):
    """Barulho de personagem sem palavra: um tom que desliza, com vibrato, passado por um filtro de boca."""
    n, t = T(ln)
    f = f0 * (f1 / f0) ** (t / ln) * (1 + vib * np.sin(2 * np.pi * rate * t)) * (1 + bend * np.sin(np.pi * t / ln))
    x = filt(osc(f, n, kind), band, "band") + filt(noise(n), band, "band") * grit
    x = x * (1 - trem * (.5 + .5 * np.sin(2 * np.pi * 19 * t)))
    return np.tanh(x * 2.5) * adsr(n, .012, ln * .5, .5, .05)


def barulhos():
    """Cada zumbi tem o seu barulho de ataque e de derrota; quem é curado dá uma risadinha de três notas."""
    V = {  # ataque (tom inicial, final, duração, ...), derrota
        "bocejo": (dict(f0=190, f1=120, ln=.42, vib=.03, band=(250, 1300)), dict(f0=170, f1=70, ln=.5, vib=.05, band=(200, 1000))),
        "rodinha": (dict(f0=260, f1=420, ln=.22, kind="pulse", band=(500, 2600)), dict(f0=440, f1=150, ln=.36, kind="pulse", vib=.08, rate=14, band=(400, 2400))),
        "algodao": (dict(f0=95, f1=70, ln=.5, grit=.25, vib=.04, band=(120, 800)), dict(f0=110, f1=45, ln=.7, grit=.3, band=(100, 700))),
        "bolinha": (dict(f0=520, f1=780, ln=.12, kind="sin", band=(400, 3000)), dict(f0=700, f1=260, ln=.2, kind="sin", band=(300, 3000))),
        "gelado": (dict(f0=210, f1=180, ln=.34, trem=.8, band=(300, 1700)), dict(f0=230, f1=90, ln=.5, trem=.8, band=(250, 1500))),
        "pirulito": (dict(f0=330, f1=620, ln=.2, kind="sin", bend=.2, band=(300, 3200)), dict(f0=640, f1=200, ln=.4, kind="sin", vib=.1, rate=11, band=(250, 3200))),
        "pipoca": (dict(f0=900, f1=1300, ln=.07, kind="pulse", grit=.6, band=(700, 4200)), dict(f0=1100, f1=400, ln=.14, kind="pulse", grit=.6, band=(600, 4200))),
        "morcegoma": (dict(f0=1500, f1=2300, ln=.1, kind="sin", vib=.06, rate=40, band=(1000, 5000)), dict(f0=2200, f1=700, ln=.22, kind="sin", vib=.08, rate=30, band=(600, 5000))),
        "manivela": (dict(f0=140, f1=260, ln=.5, kind="pulse", trem=.9, band=(200, 1800)), dict(f0=260, f1=60, ln=.9, kind="pulse", trem=.9, band=(150, 1600))),
        "canudo": (dict(f0=110, f1=90, ln=.55, grit=.5, vib=.1, rate=24, band=(150, 1200)), dict(f0=130, f1=50, ln=.9, grit=.5, vib=.1, rate=18, band=(120, 1000))),
        "reflexo": (dict(f0=420, f1=840, ln=.4, kind="sin", vib=.04, rate=9, bend=.15, band=(350, 3600)), dict(f0=880, f1=220, ln=.9, kind="sin", vib=.06, rate=8, band=(250, 3600))),
        "barao": (dict(f0=100, f1=150, ln=.6, vib=.05, rate=5, bend=.3, band=(130, 1100)), dict(f0=150, f1=45, ln=1.0, vib=.08, rate=4, band=(100, 900))),
        "chiclete": (dict(f0=80, f1=130, ln=.46, grit=.15, bend=.35, band=(110, 900)), dict(f0=120, f1=40, ln=.8, grit=.2, vib=.06, rate=5, band=(90, 800))),
    }
    for k, (a, d) in V.items():
        save(f"b_{k}_ataque", lambda i, a=a: barulho(**dict(a, f0=a["f0"] * (1, 1.09)[i], f1=a["f1"] * (1, .93)[i])), .5, 2)
        save(f"b_{k}_derrota", lambda i, d=d: barulho(**dict(d, f0=d["f0"] * (1, 1.07)[i])), .5, 2)
    def riso(i):
        notes = ((72, 76, 79), (74, 77, 81), (71, 74, 79))[i]
        return np.concatenate([barulho(mhz(m), mhz(m) * 1.06, .09, "sin", band=(300, 3500)) for m in notes])
    save("b_curado", riso, .42, 3)


def whoosh(i, ln, f0, f1):
    n, t = T(ln * (1, .9, 1.1)[i % 3])
    x = noise(n)
    k = np.clip(np.sin(np.pi * t / t[-1]), 0, 1)
    lo = filt(x, (f0 * .7, f0 * 1.6), "band"); hi = filt(x, (f1 * .7, f1 * 1.6), "band")
    return (lo * (1 - k) + hi * k) * k ** 1.5


def arp(notes, step, ln, kind="pulse", duty=.25, decay=9):
    n, t = T(ln)
    x = np.zeros(n)
    for k, m in enumerate(notes):
        on = t > k * step
        x += osc(mhz(m), n, kind, duty) * np.where(on, np.exp(-(t - k * step) * decay), 0)
    return filt(x, 6000)


def brass(notes, ln, n=None):
    """Acorde de metais: três serras desafinadas por nota, com o filtro abrindo no ataque."""
    n = n or int(ln * SR)
    t = np.arange(n) / SR
    x = np.zeros(n)
    for m in notes:
        f = mhz(m) * (1 - .03 * np.exp(-t * 40))              # entra de baixo, como sopro
        x += sum(osc(f * d, n, "saw") for d in (1, 1.006, .994))
    x = filt(x, 900) * .6 + filt(x, 3400) * np.minimum(t / .03, 1) * np.exp(-t * 3.5)
    return x * adsr(n, .012, .25, .7, .05) / max(len(notes), 1)


def sfx():
    save("soco", soco, .42, 3)
    save("corte", corte, .4, 2)
    save("esguicho", esguicho, .36, 2)
    save("chute", chute, .46, 3)
    save("marreta", lambda i: hit(i, 120, 13, .26, .7, .9, tail=.1, sub=.7), .75, 3)
    # Golpe que fecha o combo: mais grave, com estalo de metal e cauda longa.
    def final(i):
        x = hit(i, 100, 9, .34, .9, 1.0, tail=.3, sub=1.0)
        n, t = T(.5)
        ring = sum(osc(f * (1, .97, 1.04)[i], n, "sin") * np.exp(-t * k) for f, k in ((1320, 9), (1987, 12), (2640, 16))) * .12
        x = fit(x, max(len(x), n)); x[:n] += ring
        return x
    save("final", final, .8, 3)
    save("vento", lambda i: whoosh(i, .13, 700, 2600), .3, 2)
    save("vento_forte", lambda i: whoosh(i, .24, 400, 2200), .42, 2)
    n, t = T(.16); save("pulo", lambda i: osc(260 + 1300 * t ** .7, n, "tri") * np.exp(-t * 13) + fit(whoosh(0, .16, 600, 1800), n) * .4, .32)
    save("pouso", lambda i: hit(i, 110, 30, .09, .2, .9), .4, 2)
    n, t = T(.22); save("dor", lambda i: fit(hit(0, 240, 12, .2, .8, .5), n) + osc(520 * np.exp(-t * 7), n, "pulse", .3) * np.exp(-t * 14) * .25, .55)
    def boom(i):
        n, t = T(.8)
        x = filt(noise(n), 700) * np.exp(-t * 5) * 1.6 + osc(80 * np.exp(-t * 6) + 30, n, "sin") * np.exp(-t * 5)
        x += filt(noise(n), 3000, "high") * np.exp(-t * 60) * .7
        return np.tanh(x * 1.8)
    save("explosao", boom, .75)
    n, t = T(.32); save("quebra", lambda i: filt(noise(n), 1500, "high") * np.exp(-t * 20) + sum(osc(f, n, "sin") * np.exp(-t * k) * .3 for f, k in ((2300, 14), (3100, 18), (4200, 25))) + fit(hit(0, 160, 20, .12, .3, .6, tail=.2), n) * .6, .5)
    save("pega", lambda i: arp((76, 81, 88), .06, .36, decay=8), .4)
    save("fruta", lambda i: arp(((84, 91), (86, 93), (88, 96))[i], .045, .14, decay=20), .28, 3)
    save("energia", lambda i: arp((72, 76, 79, 84, 88, 91, 96), .055, .8, decay=5) + brass((60, 64, 67), .8) * .5, .5)
    n, t = T(.4); save("vai", lambda i: osc(np.where(t % .2 < .1, 880, 1175), n, "pulse", .5) * np.where(t % .1 < .08, 1, 0) * .6, .3)
    n, t = T(.035); save("fala", lambda i: osc(480, n, "tri") * np.exp(-t * 70), .16)
    n, t = T(.06); save("menu", lambda i: osc(900, n, "tri") * np.exp(-t * 50), .22)
    def uivo(i):
        n, t = T(1.1)
        f = 330 + 270 * np.sin(np.pi * np.clip(t / 1.0, 0, 1)) ** .7
        f = f * (1 + .012 * np.sin(2 * np.pi * 6 * t))
        x = osc(f, n, "sin") + .4 * osc(f * 2, n, "sin") + .18 * osc(f * 3, n, "sin") + filt(noise(n), (900, 2000), "band") * .08
        return x * np.sin(np.pi * t / 1.1) ** .6
    save("uivo", uivo, .55)
    def latido(i):
        n, t = T(.14)
        f = (640, 560)[i] * np.exp(-t * 9)
        return (filt(osc(f, n, "saw"), 2400) + filt(noise(n), (800, 2600), "band") * .6) * np.exp(-t * 24)
    save("latido", latido, .5, 2)
    n, t = T(.09); save("mordida", lambda i: (filt(noise(n), 3000, "high") + osc(1700 * (1, 1.15)[i], n, "pulse", .5) * .3) * np.exp(-t * 60) + fit(hit(0, 300, 40, .06, .2, .2), n), .42, 2)
    save("cura", lambda i: arp((79, 83, 86, 91), .06, .5, "sin", decay=10) + fit(whoosh(0, .45, 2000, 5000), int(.5 * SR)) * .25, .42)
    # Brinquedos.
    n, t = T(.1); save("bolha", lambda i: osc((480, 600)[i] + 2600 * t, n, "sin") * np.exp(-t * 28), .36, 2)
    n, t = T(.16); save("estouro", lambda i: filt(noise(n), 1800, "high") * np.exp(-t * 80) + osc(900 * np.exp(-t * 20), n, "sin") * np.exp(-t * 30), .42)
    def quack(i):
        n, t = T(.34)
        f = np.where(t < .14, 500, 390) * (1 + .07 * np.sin(2 * np.pi * 36 * t))
        x = filt(osc(f, n, "saw"), (700, 2600), "band") * np.where((t < .12) | (t > .15), 1, 0)
        return np.tanh(x * 4) * np.exp(-t * 4)
    save("quack", quack, .5)
    n, t = T(.32); save("ioio", lambda i: osc(300 + 520 * np.sin(np.pi * t / .32), n, "tri") * np.sin(np.pi * t / .32) + fit(whoosh(0, .32, 800, 2000), n) * .3, .32)
    def vacina(i):
        n, t = T(.4)
        x = osc(1500 - 2400 * t, n, "sin") * np.exp(-t * 9) * .6 + filt(noise(n), 2500, "high") * np.exp(-t * 26) * .5
        x += osc(np.where(t > .16, 1320, 0), n, "tri") * np.where(t > .16, np.exp(-(t - .16) * 14), 0) * .5      # o "plim" do curativo
        return x
    save("vacina", vacina, .42)
    n, t = T(.3); save("giz", lambda i: filt(noise(n), (1800, 5000), "band") * (np.sin(2 * np.pi * 24 * t) > -.2) * np.sin(np.pi * t / .3), .28)
    # Um som para cada jeito de o zumbi sumir.
    n, t = T(.55); save("derrete", lambda i: filt(noise(n), 1200) * np.sin(np.pi * t / .55) * .8 + osc(260 * np.exp(-t * 3) * (1 + .2 * np.sin(2 * np.pi * 11 * t)), n, "sin") * np.exp(-t * 4), .4)
    n, t = T(.3); save("amassa", lambda i: fit(hit(0, 140, 16, .12, .6, .9), n) + np.pad(osc(180 + 500 * t[:int(.18 * SR)], int(.18 * SR), "sin") * np.exp(-t[:int(.18 * SR)] * 12), (int(.1 * SR), n - int(.28 * SR))) * .6, .5)
    def desmonta(i):
        n, t = T(.5)
        x = filt(noise(n), 1800, "high") * np.exp(-t * 70)
        for k, f in enumerate((700, 520, 880, 610)):                    # pecinhas quicando
            on = t > .05 + k * .09
            x += osc(f, n, "tri") * np.where(on, np.exp(-(t - .05 - k * .09) * 45), 0) * .5
        return x
    save("desmonta", desmonta, .42)
    n, t = T(.36); save("gruda", lambda i: np.tanh((filt(noise(n), 500) * np.exp(-t * 14) * 3 + osc(90 * np.exp(-t * 20) + 40, n, "sin") * np.exp(-t * 12)) * 2) + filt(noise(n), (900, 2400), "band") * np.exp(-t * 7) * .3, .55)
    n, t = T(.7); save("balao", lambda i: filt(osc(300 + 900 * t ** 1.6 * (1 + .03 * np.sin(2 * np.pi * 30 * t)), n, "saw"), (500, 3500), "band") * np.minimum(t / .05, 1) * np.clip((.7 - t) / .05, 0, 1), .32)
    n, t = T(.45); save("encolhe", lambda i: osc(1200 * np.exp(-t * 5) + 200, n, "tri") * np.exp(-t * 6) + osc(2400 * np.exp(-t * 5), n, "sin") * np.exp(-t * 9) * .3, .34)
    save("danca", lambda i: arp((72, 76, 79, 76, 81, 79), .08, .6, "pulse", .5, decay=14), .3)
    n, t = T(.14); save("soluco", lambda i: osc((500, 580)[i] * (1 + 6 * t), n, "sin") * np.exp(-t * 26) * np.minimum(t / .01, 1), .36, 2)
    # Vinhetas com metais.
    def vitoria(i):
        seq = [((62, 66, 69), 0, .16), ((62, 66, 69), .18, .16), ((65, 69, 72), .36, .3), ((67, 71, 74), .7, .3), ((69, 73, 76), 1.04, .3), ((74, 78, 81, 86), 1.4, 1.3)]
        x = np.zeros(int(2.9 * SR))
        for notes, at, ln in seq:
            b = brass(notes, ln + .1); x[int(at * SR):int(at * SR) + len(b)] += b
        return x + fit(np.pad(hit(0, 90, 8, .3, .5, .6, tail=.3, sub=.8), (int(1.4 * SR), 0)), len(x)) * .5
    save("vitoria", vitoria, .6)
    def derrota(i):
        x = np.zeros(int(2.6 * SR))
        for k, notes in enumerate(((57, 60, 64), (55, 59, 62), (53, 57, 60), (52, 56, 59))):
            b = brass(notes, .9 if k == 3 else .42); x[int(k * .46 * SR):int(k * .46 * SR) + len(b)] += b
        return x
    save("derrota", derrota, .5)


# --- música ------------------------------------------------------------------

class Song:
    """Faixa estéreo em laço: o que passa do fim volta ao começo, sem emenda."""

    def __init__(self, bpm, bars):
        self.s = 60 / bpm / 4                                  # uma semicolcheia
        self.total = int(round(bars * 16 * self.s * SR))
        self.x = np.zeros((self.total, 2))

    def add(self, step, snd, vol, pan=0.0):
        i = int(round(step * self.s * SR)) % self.total
        g = np.array([np.cos((pan + 1) * np.pi / 4), np.sin((pan + 1) * np.pi / 4)]) * vol * 1.4
        k = min(len(snd), self.total - i)
        self.x[i:i + k] += snd[:k, None] * g
        if k < len(snd):
            self.x[:len(snd) - k] += snd[k:len(snd), None][:self.total] * g

    def ln(self, steps):
        return int(steps * self.s * SR)


def kick():
    n, t = T(.2)
    return np.tanh((osc(48 + 150 * np.exp(-t * 40), n, "sin") * np.exp(-t * 15) + filt(noise(n), 3000, "high") * np.exp(-t * 300) * .3) * 2)


def snare(ghost=False):
    n, t = T(.11 if ghost else .19)
    x = filt(noise(n), (1200, 7000), "band") * np.exp(-t * (40 if ghost else 20)) + osc(200 * np.exp(-t * 12) + 150, n, "tri") * np.exp(-t * 30) * .7
    return np.tanh(x * 1.8)


def hat(open_=False):
    n, t = T(.2 if open_ else .04)
    return filt(noise(n), 7000, "high") * np.exp(-t * (16 if open_ else 110))


def tom(m):
    n, t = T(.22)
    return osc(mhz(m) * (1 + .5 * np.exp(-t * 20)), n, "sin") * np.exp(-t * 13)


def crash():
    n, t = T(1.2)
    return filt(noise(n), 4500, "high") * np.exp(-t * 3.5)


def bass(m, n, pop=False):
    """Baixo estalado: a nota 'pop' é aguda, curta e brilhante; a normal é gorda e fecha rápido."""
    t = np.arange(n) / SR
    f = mhz(m)
    x = osc(f, n, "saw") + osc(f * 1.003, n, "pulse", .4) * .7
    if pop:
        x = sweep(x, 4200, 900, 30) * np.exp(-t * 16) + filt(noise(n), 3500, "high") * np.exp(-t * 200) * .8
    else:
        x = sweep(x, 1800, 260, 22) * adsr(n, .003, .16, .55, .02) + osc(f, n, "sin") * adsr(n, .003, .2, .7, .02) * .7
        x += filt(noise(n), 2500, "high") * np.exp(-t * 260) * .5      # o tapa do polegar
    return np.tanh(x * 1.3)


def clav(m, n):
    t = np.arange(n) / SR
    return filt(osc(mhz(m), n, "pulse", .18), (500, 5000), "band") * np.exp(-t * 22)


def lead(m, n, bend=0.0):
    t = np.arange(n) / SR
    f = mhz(m) * (1 - bend * np.exp(-t * 30)) * (1 + .006 * np.sin(2 * np.pi * 5.8 * t) * np.clip(t * 4, 0, 1))
    x = osc(f, n, "saw") + osc(f * 1.005, n, "pulse", .35) * .6
    return sweep(x, 5200, 1900, 9) * adsr(n, .008, .2, .75, .04)


def organ(m, n):
    """Órgão de parque: flauta com um pouco de sopro."""
    t = np.arange(n) / SR
    f = mhz(m) * (1 + .004 * np.sin(2 * np.pi * 6.5 * t))
    x = osc(f, n, "sin") + .5 * osc(f * 2, n, "sin") + .22 * osc(f * 3, n, "sin") + filt(noise(n), (2000, 5000), "band") * .05
    return x * adsr(n, .015, .3, .8, .03)


# Acordes: (fundamental do baixo, notas do acorde).
CH = {"Em": (28, (64, 67, 71, 74)), "A7": (33, (64, 67, 69, 73)), "C": (36, (64, 67, 71, 72)), "B7": (35, (63, 66, 69, 74)),
      "G": (31, (62, 67, 71, 74)), "D": (38, (62, 66, 69, 74)), "Am": (33, (64, 67, 69, 72)), "F#": (30, (64, 66, 69, 73))}
A = ["Em", "Em", "A7", "A7", "C", "B7", "Em", "B7"]
B = ["G", "D", "Em", "C", "G", "D", "Am", "B7"]
C = ["Em", "Em", "F#", "B7", "Em", "A7", "C", "B7"]
# Melodias próprias: "nota:duração" em semicolcheias, "-" é pausa. Notas em número MIDI.
TEMA = ["76:2 -:1 79:2 -:1 83:2 81:2 79:1 76:2 -:3", "74:2 76:2 -:2 71:2 74:2 76:4 -:2", "73:2 -:1 76:2 -:1 81:2 79:2 76:1 73:2 -:3", "76:1 79:1 81:2 -:2 85:2 83:2 81:2 79:4",
        "79:3 76:3 72:2 -:2 76:2 79:4", "78:2 -:1 75:2 -:1 71:2 75:2 78:2 81:4", "83:2 -:1 79:2 -:1 76:2 -:2 79:2 76:2 74:2", "75:2 78:2 81:2 83:6 -:4"]
PARQUE = ["79:2 83:2 86:2 83:2 79:2 83:2 86:4", "78:2 81:2 86:2 81:2 78:2 81:2 85:4", "76:2 79:2 83:2 79:2 76:2 79:2 88:4", "84:3 83:3 79:2 76:4 79:4",
          "86:2 83:2 79:2 83:2 86:2 91:2 90:4", "88:3 86:3 81:2 78:4 81:4", "84:2 81:2 76:2 81:2 84:2 88:2 84:4", "83:2 81:2 78:2 75:2 78:4 83:4"]


def riff(s, bar, notes, vol, voice, pan=0.0, shift=0, **k):
    st = bar * 16
    for tok in notes.split():
        m, l = tok.split(":")
        if m != "-":
            s.add(st, voice(int(m) + shift, s.ln(float(l) * .95), **k), vol, pan)
        st += float(l)
    assert abs(st - (bar + 1) * 16) < 1e-6, notes


def drums(s, b, fill=False, busy=False, light=False):
    o = b * 16
    for st in (0, 7, 10) + ((3,) if busy else ()):
        s.add(o + st, kick(), .4)
    for st in (4, 12):
        s.add(o + st, snare(), .36)
    if not light:
        for st in (9, 15) + ((2,) if busy else ()):
            s.add(o + st, snare(True), .12)            # notas fantasma dão o balanço
    for st in range(16):
        if busy or st % 2 == 0:
            s.add(o + st, hat(st == 14), (.1 if st % 4 == 2 else .06) * (1.2 if st == 14 else 1), .3)
    if fill:
        for k, (st, m) in enumerate(((12, 50), (13, 50), (14, 45), (15, 41))):
            s.add(o + st, tom(m), .3, -.4 + k * .25)
            s.add(o + st, snare(True), .18)


def bass_bar(s, b, chord, nxt, tr=0):
    o = b * 16
    r = CH[chord][0] + tr
    lead_in = CH[nxt][0] + tr - 1                              # chega por baixo na próxima fundamental
    for st, m, l, pop in ((0, r, 2, 0), (3, r + 12, 1, 1), (6, r, 1, 0), (7, r + 10, 1, 0), (8, r, 2, 0), (10, r + 7, 1, 0), (11, r + 12, 1, 1), (13, r + 7, 1, 0), (14, r + 10, 1, 0), (15, lead_in, 1, 0)):
        s.add(o + st, bass(m, s.ln(l * .9), bool(pop)), .26 if pop else .27)


def musica(name, bpm, tr, hot):
    """32 compassos: tema com metais, tema de novo com contracanto, parte do parque e uma virada só de base."""
    s = Song(bpm, 32)
    prog = A + A + B + C
    for b, c in enumerate(prog):
        o = b * 16
        sec = b // 8
        notes = [m + tr for m in CH[c][1]]
        drums(s, b, fill=b % 8 == 7, busy=hot or sec == 3, light=sec == 2 and not hot)
        bass_bar(s, b, c, prog[(b + 1) % 32], tr)
        if b % 8 == 0:
            s.add(o, crash(), .16, .2)
        # Guitarra de funk abafada: acordes curtos no contratempo.
        for st in (2, 5, 8, 11, 14) if sec != 2 else (2, 6, 10, 14):
            for k, m in enumerate(notes[:3]):
                s.add(o + st, clav(m, s.ln(.8)), .08, -.5 + k * .1)
        # Metais: dois ataques curtos e um longo, respondendo à melodia.
        if sec in (0, 1, 3):
            for st, l in ((3, .9), (6, .9)) + (((13, 2.6),) if b % 2 == 1 else ()):
                s.add(o + st, brass(notes, 0, s.ln(l)), .26 if sec != 3 else .32, .35)
        if sec == 2:
            for st in range(0, 16, 2):                                    # órgão de parque em arpejo
                m = notes[(st // 2) % 4] + (12 if st % 8 >= 4 else 0)
                s.add(o + st, organ(m, s.ln(1.7)), .07, -.3)
    for i, m in enumerate(TEMA):
        riff(s, i, m, .17, lead, .1, tr, bend=.03)
        riff(s, 8 + i, m, .17, lead, .1, tr, bend=.03)
        riff(s, 8 + i, m, .06, organ, -.4, tr + 12)                      # contracanto uma oitava acima
    for i, m in enumerate(PARQUE):
        riff(s, 16 + i, m, .17, organ, 0.0, tr)
        if hot:
            riff(s, 16 + i, m, .07, lead, .3, tr)
    # Virada: a melodia sai e os metais respondem em bloco; rufo no fim para voltar ao tema.
    for b in range(24, 32):
        o = b * 16
        notes = [m + tr for m in CH[C[b - 24]][1]]
        for st in (0, 10):
            s.add(o + st, brass([m + 12 for m in notes[1:]], 0, s.ln(1.6)), .16, -.2)
    for st in range(8):
        s.add(31 * 16 + 8 + st, snare(st % 2 == 1), .1 + st * .03)
    x = np.tanh(s.x * .9)
    write(name, x, .7, ogg=True)


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    todo = sys.argv[1:] or ["sfx", "musica"]
    if "sfx" in todo:
        sfx()
        barulhos()
        p = f"{OUT}/sons.json"
        tudo = json.load(open(p)) if os.path.exists(p) else {}
        tudo.update(COUNT)
        print("ATENÇÃO: socos, chutes, barulhos dos zumbis e outros foram trocados pelos sons CC0 de tools/sons_cc0 (ver LEIA.md).")
        print("Depois de rodar este script, copie de novo aqueles arquivos e as quantidades de sons-novos.json.")
        json.dump(tudo, open(p, "w"), indent=1, sort_keys=True)
    if "musica" in todo:
        musica("musica_fase", 144, 0, False)
        musica("musica_final", 156, 2, True)
