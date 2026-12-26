"""Monta vitrine.png (um retrato de cada roupa para a loja) e mapa_fase.png (os quadrinhos do mapa).
python3 loja32.py                    vitrine, a partir das folhas prontas em roupas/
python3 loja32.py --mapa=/tmp/fotos  mapa, a partir das fotos de tests/foto_menu.gd -- --pontos"""
import json
import os
import re
import sys

from PIL import Image

AQUI = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(AQUI, "../assets/sprites")
W, H = 46, 53
# De onde sai cada quadrinho do mapa na foto de 480x270: canto de cima e da esquerda (recorte de 240x138).
MAPA = [(20, 20), (170, 60), (70, 60), (60, 10), (200, 30), (150, 10), (120, 60), (110, 70), (150, 70), (230, 40)]


def vitrine():
    ordem = [""] + re.findall(r'\["(\w+)", "[^"]+", \d+\]', open(f"{AQUI}/../scripts/loja.gd").read())
    m = json.load(open(f"{OUT}/isis.json"))
    x, y = m["ox"] - W // 2, m["oy"] - 74
    folha = Image.new("RGBA", (W * 8, H * 4))
    for i, nome in enumerate(ordem):
        path = f"{OUT}/roupas/isis_{nome}.png" if nome else f"{OUT}/isis.png"
        if not os.path.exists(path):
            print("falta", nome)
            continue
        q = Image.open(path).convert("RGBA").crop((x, y, x + W, y + H))
        folha.paste(q, (i % 8 * W, i // 8 * H))
    folha.save(f"{OUT}/vitrine.png")


def mapa(pasta):
    folha = Image.new("RGB", (80 * len(MAPA), 46))
    for i, (x, y) in enumerate(MAPA):
        q = Image.open(f"{pasta}/mapa_{i}.png").convert("RGB").crop((x, y, x + 240, y + 138))
        folha.paste(q.resize((80, 46), Image.LANCZOS), (i * 80, 0))
    folha.save(f"{OUT}/mapa_fase.png")


if __name__ == "__main__":
    pasta = next((a[7:] for a in sys.argv if a.startswith("--mapa=")), None)
    mapa(pasta) if pasta else vitrine()
