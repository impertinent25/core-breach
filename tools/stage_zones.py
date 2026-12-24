"""Paredes das áreas novas da fase: as mesmas peças dos bastidores em outra cor.
Uso: python3 stage_zones.py"""
import os
from PIL import Image
from recolor import shift

DIR = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "stage")
# nova: (origem, giro do matiz, saturação, brilho, espelha?)
ZONES = {
    "parede_b0": ("parede1", .36, .9, 1.02, False),    # sala da calda de menta: verde e azul-piscina
    "parede_b1": ("parede2", .36, .9, 1.02, False),
    "parede_c0": ("parede3", .62, .8, 1.1, False),     # entrada do túnel dos espelhos: azul frio e lilás
    "parede_c1": ("parede1", .62, .8, 1.1, False),
    "parede_d0": ("parede2", .88, .95, 1.08, False),   # torre do parque: rosa de algodão-doce e roxo
    "parede_d1": ("parede0", .88, .95, 1.08, False),
}

if __name__ == "__main__":
    for new, (src, dh, ks, kv, flip) in ZONES.items():
        im = shift(Image.open(f"{DIR}/{src}.png"), dh, ks, kv)
        if flip:
            im = im.transpose(Image.FLIP_LEFT_RIGHT)
        im.save(f"{DIR}/{new}.png")
        print(new)
