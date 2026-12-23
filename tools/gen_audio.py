"""Trilha e efeitos originais, sintetizados do zero. Grava em assets/audio."""
import os, subprocess, wave
import numpy as np

OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "audio")
SR = 32000
rng = np.random.default_rng(3)
N = {n: i for i, n in enumerate(("C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"))}


def hz(n):
    return 440 * 2 ** ((N[n[:-1]] + 12 * (int(n[-1]) + 1) - 69) / 12)


def osc(f, n, kind="pulse", duty=.25, vib=0.0):
    t = np.arange(n) / SR
    f = np.broadcast_to(np.asarray(f, float), (n,)) * (1 + vib * np.sin(2 * np.pi * 5.5 * t) * np.clip(t * 5, 0, 1))
    p = np.cumsum(f) / SR % 1
    if kind == "pulse":
        return np.where(p < duty, 1.0, -1.0)
    if kind == "tri":
        return np.round((4 * np.abs(p - .5) - 1) * 8) / 8
    if kind == "saw":
        return 2 * p - 1
    return np.sin(2 * np.pi * p)


def env(n, a=.004, d=.2, s=.5, r=.02):
    t = np.arange(n) / SR
    e = np.minimum(t / a, 1) * (s + (1 - s) * np.exp(-t / d))
    return e * np.clip((n / SR - t) / r, 0, 1)


def noise(n, hold=1):
    return np.repeat(rng.uniform(-1, 1, n // hold + 1), hold)[:n]


def lowpass(x, k):
    c = np.ones(k) / k
    return np.convolve(x, c, "same")


def save(name, x, ogg=False, peak=.8):
    x = x / (np.abs(x).max() + 1e-9) * peak
    p = f"{OUT}/{name}.wav"
    with wave.open(p, "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((x * 32767).astype("<i2").tobytes())
    if ogg:
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", p, "-c:a", "libvorbis", "-q:a", "5", "-map_metadata", "-1", p[:-3] + "ogg"], check=True)
        os.remove(p)


class Song:
    def __init__(self, bpm, bars):
        self.s = 60 / bpm / 4
        self.total = int(round(bars * 16 * self.s * SR))
        self.x = np.zeros(self.total)

    def add(self, step, snd, vol):
        i = int(round(step * self.s * SR)) % self.total
        k = min(len(snd), self.total - i)
        self.x[i:i + k] += snd[:k] * vol
        if k < len(snd):                                   # a sobra volta ao começo: laço sem emenda
            self.x[:len(snd) - k] += snd[k:] * vol

    def note(self, step, ln, n, vol, kind="pulse", duty=.25, vib=0.0, d=.2, s=.5):
        k = int(ln * self.s * SR)
        self.add(step, osc(hz(n), k, kind, duty, vib) * env(k, d=d, s=s), vol)

    def kick(self, st, v=.55):
        n = int(.16 * SR); t = np.arange(n) / SR
        self.add(st, osc(45 + 130 * np.exp(-t * 38), n, "sin") * np.exp(-t * 17), v)

    def snare(self, st, v=.3):
        n = int(.15 * SR); t = np.arange(n) / SR
        self.add(st, (noise(n, 2) * .8 + osc(190, n, "tri") * .5) * np.exp(-t * 24), v)

    def hat(self, st, v=.09, o=False):
        n = int((.12 if o else .035) * SR); t = np.arange(n) / SR
        self.add(st, noise(n) * np.exp(-t * (24 if o else 95)), v)

    def agogo(self, st, hi, v=.1):
        n = int(.11 * SR); t = np.arange(n) / SR; f = 1180 if hi else 880
        self.add(st, (osc(f, n, "sin") + .5 * osc(f * 1.51, n, "sin")) * np.exp(-t * 30), v)


def riff(song, bar, notes, vol, **k):
    """notes: 'nota:duração' em semicolcheias, '-' é pausa."""
    st = bar * 16
    for tok in notes.split():
        n, l = tok.split(":")
        if n != "-":
            song.note(st, float(l) * .92, n, vol, **k)
        st += float(l)
    assert abs(st - bar * 16) % 16 < 1e-6, notes


def fase():
    """Baião de parquinho em Ré dórico, 126 bpm, 24 compassos."""
    s = Song(126, 24)
    prog = ["D", "D", "G", "D", "D", "F", "G", "A"] * 2 + ["A#", "A#", "C", "C", "G", "G", "A", "A"]
    third = {"D": "F", "G": "B", "F": "A", "A": "C#", "A#": "D", "C": "E"}
    fifth = {"D": "A", "G": "D", "F": "C", "A": "E", "A#": "F", "C": "G"}
    for b, c in enumerate(prog):
        o = b * 16
        for st, n, l in ((0, c, 3), (3, c, 2), (6, fifth[c], 2), (8, c, 3), (11, fifth[c], 2), (14, c, 2)):
            s.note(o + st, l * .9, n + ("1" if N[n] >= 7 else "2"), .34, "tri", d=.3, s=.7)
        for st in (0, 3, 6, 8, 11, 14):
            s.kick(o + st, .5 if st in (0, 8) else .3)
        for st in (4, 12):
            s.snare(o + st)
        if b % 8 == 7:
            for st in (13, 14, 15):
                s.snare(o + st, .2)
        for st in range(16):
            s.hat(o + st, .1 if st % 4 == 2 else .05, st == 14)
        for st, h in ((0, 1), (3, 1), (6, 0), (8, 1), (10, 0), (13, 0)):
            s.agogo(o + st, h, .055)
        for st in (2, 5, 7, 10, 13, 15):
            for n in (third[c], fifth[c]):
                s.note(o + st, .8, n + "4", .045, duty=.5, d=.05, s=.1)
    A = ["D5:2 -:1 F5:2 -:1 G5:2 A5:3 G5:1 F5:2 D5:2", "C5:2 D5:4 -:2 A4:2 C5:2 D5:4", "B4:2 -:1 D5:2 -:1 G5:2 B5:3 A5:1 G5:2 F5:2",
         "E5:2 F5:2 E5:2 D5:6 -:4", "D5:2 -:1 F5:2 -:1 G5:2 A5:3 C6:1 B5:2 A5:2", "A5:3 G5:1 F5:4 C5:2 F5:2 A5:4",
         "B5:3 A5:3 G5:2 D5:2 G5:2 B5:4", "A5:2 G5:2 E5:2 C#5:2 E5:4 A5:4"]
    for r in (0, 8):
        for i, m in enumerate(A):
            riff(s, r + i, m, .15, duty=.25, vib=.004, d=.25, s=.45)
            if r:
                riff(s, r + i, m.replace("5:", "4:").replace("6:", "5:"), .07, duty=.5, d=.2, s=.4)
    B = ["F5:6 D5:2 F5:4 A#5:4", "A5:6 F5:2 D5:8", "G5:6 E5:2 G5:4 C6:4", "B5:4 G5:4 E5:8",
         "D5:2 G5:2 B5:2 D6:6 B5:4", "C6:3 B5:3 G5:2 D5:8", "E5:2 A5:2 C#6:2 E6:6 C#6:4", "D6:2 C#6:2 A5:2 G5:2 E5:4 A4:4"]
    for i, m in enumerate(B):
        riff(s, 16 + i, m, .14, duty=.125, vib=.006, d=.5, s=.6)
        c = prog[16 + i]
        for st in range(16):
            n = (c, third[c], fifth[c], third[c])[st % 4]
            s.note(i * 16 + 256 + st, .8, n + "4", .05, duty=.25, d=.06, s=.2)
    save("musica_fase", s.x, True, .75)


def chefe():
    """Tema do Sorvetão: 152 bpm, Mi frígio."""
    s = Song(152, 16)
    root = ["E", "E", "F", "E", "E", "E", "G", "F"] * 2
    for b, c in enumerate(root):
        o = b * 16
        for st in range(16):
            n = c + ("2" if st % 8 in (3, 6) else "1")
            s.note(o + st, .85, n, .22, "saw", d=.09, s=.35); s.note(o + st, .85, n, .18, "tri", d=.2, s=.5)
            s.hat(o + st, .09 if st % 2 == 0 else .05)
        for st in (0, 2, 6, 8, 10, 13):
            s.kick(o + st, .5)
        for st in (4, 12) + ((14, 15) if b % 4 == 3 else ()):
            s.snare(o + st, .34)
        n = int(.09 * SR); t = np.arange(n) / SR
        for st in (7, 15):
            s.add(o + st, osc(1500 - 9000 * t, n, "pulse", .5) * np.exp(-t * 25), .05)
    M = ["E5:2 F5:2 E5:2 -:2 E5:2 G5:2 F5:2 E5:2", "B4:6 -:2 D5:2 E5:2 F5:4", "A5:3 G5:3 F5:2 C5:4 F5:4", "E5:8 -:4 B4:2 D5:2",
         "E5:2 F5:2 E5:2 -:2 B5:2 A5:2 G5:2 F5:2", "E5:3 G5:3 B5:2 E6:8", "D6:4 B5:4 G5:4 D5:4", "C6:2 A5:2 F5:2 C5:2 F5:4 D#5:4"]
    for r in (0, 8):
        for i, m in enumerate(M):
            riff(s, r + i, m, .15, duty=.25 if r else .125, vib=.005, d=.25, s=.5)
            if r:
                riff(s, r + i, m.replace("5:", "4:").replace("6:", "5:"), .09, duty=.5, d=.25, s=.5)
    save("musica_chefe", s.x, True, .75)


def jingle(name, seq, bpm=140):
    s = Song(bpm, 3)
    st = 0
    for tok in seq.split():
        n, l = tok.split(":")
        l = float(l)
        for q, v in zip(n.split("+"), (.2, .12, .12)):
            s.note(st, l * .95, q, v, duty=.25, vib=.004, d=.4, s=.6)
        st += l
    save(name, s.x[:int((st + 4) * s.s * SR)])


def sfx():
    def T(d):
        n = int(d * SR); return n, np.arange(n) / SR
    n, t = T(.13); save("soco", (lowpass(noise(n), 5) * 1.6 + osc(210 * np.exp(-t * 16) + 50, n, "tri")) * np.exp(-t * 30))
    n, t = T(.17); save("chute", (lowpass(noise(n), 8) * 2 + osc(150 * np.exp(-t * 14) + 45, n, "pulse", .5) * .6) * np.exp(-t * 24))
    n, t = T(.42); save("marreta", (lowpass(noise(n), 12) * 2.4 + osc(120 * np.exp(-t * 12) + 34, n, "sin") * 1.6) * np.exp(-t * 10) + osc(900, n, "tri") * np.exp(-t * 60) * .4)
    n, t = T(.12); save("vento", lowpass(noise(n), 4) * np.sin(np.pi * t / t[-1]) ** 2, peak=.35)
    n, t = T(.22); save("vento_forte", lowpass(noise(n), 7) * np.sin(np.pi * t / t[-1]) ** 2, peak=.5)
    n, t = T(.16); save("pulo", osc(240 + 1500 * t, n, "pulse", .5) * np.exp(-t * 14), peak=.35)
    n, t = T(.08); save("pouso", lowpass(noise(n), 14) * np.exp(-t * 40), peak=.4)
    n, t = T(.25); save("dor", osc(420 * np.exp(-t * 6), n, "pulse", .25) * np.exp(-t * 12) + lowpass(noise(n), 3) * np.exp(-t * 30))
    n, t = T(.5); save("explosao", lowpass(noise(n, 3), 9) * np.exp(-t * 8) * 2 + osc(90 * np.exp(-t * 7) + 30, n, "sin") * np.exp(-t * 8))
    n, t = T(.3); save("quebra", noise(n) * np.exp(-t * 18) + sum(osc(f, n, "sin") * np.exp(-t * k) * .4 for f, k in ((2300, 14), (3100, 18), (4200, 25))), peak=.55)
    n, t = T(.32); save("pega", osc(np.where(t < .07, 660, np.where(t < .14, 880, 1320)), n, "pulse", .25) * np.exp(-t * 7), peak=.45)
    n, t = T(.4); save("vai", osc(np.where(t % .2 < .1, 880, 1175), n, "pulse", .5) * np.where(t % .1 < .08, 1, 0), peak=.4)
    n, t = T(.5); save("alerta", osc(np.where(t % .16 < .08, 760, 540), n, "pulse", .5) * np.exp(-t * 2), peak=.4)
    n, t = T(.9); save("jato", (osc(180 + 900 * t, n, "saw") * .5 + osc(362 + 1810 * t, n, "sin")) * np.sin(np.pi * t / .9) ** .5, peak=.5)
    n, t = T(.5); save("invocar", (noise(n, 6) * .6 + osc(330, n, "pulse", .3)) * (np.sin(2 * np.pi * 14 * t) > 0) * np.exp(-t * 2), peak=.4)
    n, t = T(.04); save("fala", osc(520, n, "pulse", .5) * np.exp(-t * 60), peak=.22)
    n, t = T(1.0); f = 330 + 260 * np.sin(np.pi * np.clip(t / .95, 0, 1)) ** .7; save("uivo", (osc(f, n, "sin", vib=.012) + .35 * osc(f * 2, n, "sin", vib=.012) + .15 * osc(f * 3, n, "sin")) * np.sin(np.pi * t / 1.0) ** .6, peak=.6)
    n, t = T(.13); save("latido", (osc(620 * np.exp(-t * 9), n, "saw") + lowpass(noise(n), 4) * .5) * np.exp(-t * 26), peak=.5)
    n, t = T(.45); save("cura", sum(osc(q, n, "sin") * np.where(t > k * .06, np.exp(-(t - k * .06) * 11), 0) for k, q in enumerate((784, 988, 1175, 1568))) + lowpass(noise(n), 6) * np.exp(-t * 16) * .5, peak=.45)
    n, t = T(.09); save("bolha", osc(500 + 2600 * t, n, "sin") * np.exp(-t * 30), peak=.4)
    n, t = T(.16); save("estouro", (noise(n) * np.exp(-t * 70) + osc(900 * np.exp(-t * 20), n, "sin") * np.exp(-t * 30)), peak=.45)
    n, t = T(.3); save("quack", osc(np.where(t < .13, 520, 400) * (1 + .06 * np.sin(2 * np.pi * 34 * t)), n, "saw") * np.where((t < .11) | (t > .14), 1, 0) * np.exp(-t * 5), peak=.5)
    n, t = T(.3); save("ioio", osc(300 + 500 * np.sin(np.pi * t / .3), n, "tri") * np.sin(np.pi * t / .3), peak=.35)
    n, t = T(.34); save("vacina", (osc(1400 - 2600 * t, n, "sin") * .6 + lowpass(noise(n), 3) * .5) * np.exp(-t * 9), peak=.45)
    n, t = T(.1); save("fruta", osc(np.where(t < .05, 1046, 1568), n, "pulse", .25) * np.exp(-t * 22), peak=.3)
    n, t = T(.28); save("giz", lowpass(noise(n, 2), 2) * (np.sin(2 * np.pi * 22 * t) > -.2) * np.sin(np.pi * t / .28), peak=.3)
    n, t = T(.6); save("energia", sum(osc(q, n, "pulse", .25) * np.where(t > k * .07, np.exp(-(t - k * .07) * 7), 0) for k, q in enumerate((523, 659, 784, 1046, 1318, 1568))), peak=.45)
    n, t = T(.1); save("mordida", (osc(1900, n, "pulse", .5) * .4 + noise(n)) * np.exp(-t * 55), peak=.45)
    jingle("vitoria", "D5+A4+F4:2 D5:1 D5:1 F5+C5+A4:4 G5+D5+B4:4 A5+E5+C#5:4 D6+A5+F#5:12")
    jingle("derrota", "A4+F4+D4:4 G4+D4+B3:4 F4+D4+A#3:4 E4+C#4+A3:12", 110)


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    sfx(); fase(); chefe()
