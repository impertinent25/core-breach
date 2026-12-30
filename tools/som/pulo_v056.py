"""Efeitos de movimento de Maria Flor, v056. Python 3, apenas biblioteca padrão.
Gere em uma pasta nova com python pulo_v056.py CAMINHO.
Amostras sintetizadas de pressão, impacto e ar, sem arquivos ou fontes externas.
"""
import argparse
import math
import random
import struct
import wave
from pathlib import Path

RATE = 48000


def contour(value):
    x = min(1., max(0., value))
    return x*x*(3.-2.*x)


class Air:
    """Filtro passa-faixa de frequência móvel, sem realimentação entre gestos."""
    def __init__(self):
        self.x1 = self.x2 = self.y1 = self.y2 = 0.

    def tick(self, signal, centre, q):
        phase = 2.*math.pi*centre/RATE
        alpha = math.sin(phase)/(2.*q)
        y = (alpha*(signal-self.x2) + 2.*math.cos(phase)*self.y1
             - (1.-alpha)*self.y2)/(1.+alpha)
        self.x1, self.x2 = signal, self.x1
        self.y1, self.y2 = y, self.y1
        return y


def impulse(airborne):
    rng = random.Random(49592 if airborne else 1651)
    duration = .156 if airborne else .202
    first, breath, edge = Air(), Air(), Air()
    f = 0.
    out = []
    for i in range(round(duration*RATE)):
        t = i/RATE
        x = t/duration
        v = contour((x-.035)/.712)
        n = rng.uniform(-1.,1.)
        # Compressão do apoio. O segundo salto não repete a batida dos pés.
        contact = contour(t/.002)*math.exp(-t*63.)
        thump = math.sin(2.*math.pi*(98.*t+2.15*(1.-math.exp(-74.*t))))
        knock = first.tick(n,380.-145.*v,.82)
        foot = (.46*thump+1.1*knock)*contact*(.09 if airborne else 1.)
        # A abertura do ar dá a direção do movimento. O grave acompanha o ar
        # e desaparece antes do fim, sem um tom sustentado.
        f += 2.*math.pi*(133.+(43. if airborne else 0.)+235.*v)/RATE
        arc = contour((x-.02)/.29)*(1.-contour((x-.41)/.55))
        push = (math.sin(f)+.09*math.sin(f*2.03))*(.26 if airborne else .339)*arc
        gust = breath.tick(n,(372. if airborne else 302.)+535.*v,1.65)
        soft = edge.tick(n,1000.+530.*v,1.35)
        env = contour(x/.33)*(1.-contour((x-.37)/.61))
        y = foot+push+(.84*gust+.17*soft)*env
        out.append(math.tanh(1.42*y)*contour((1.-x)/.14))
    peak = .276 if airborne else .386
    gain = peak/max(map(abs,out))
    return [round(y*gain*32767.) for y in out]


def write(folder):
    folder.mkdir(parents=True, exist_ok=True)
    for airborne in (False,True):
        p = folder/("pulo_duplo.wav" if airborne else "pulo.wav")
        pcm = impulse(airborne)
        with p.open('xb') as out, wave.open(out,'wb') as w:
            w.setparams((1,2,RATE,0,"NONE","not compressed"))
            w.writeframes(struct.pack("<%dh"%len(pcm),*pcm))
        print(p.name, len(pcm), "frames")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("folder", type=Path)
    write(parser.parse_args().folder)
