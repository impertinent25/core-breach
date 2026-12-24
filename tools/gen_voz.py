"""Vozes sintéticas em português: zumbis, visitantes curados e locutor. Grava em assets/audio.

Usa o Kokoro v1.0 (https://github.com/hexgrad/kokoro, Apache 2.0) pelo pacote kokoro-onnx, com
as vozes pt-br "pm_alex" (locutor) e "pm_santa" (zumbis e visitantes). Nenhuma imita uma pessoa
de verdade. A Isis não tem voz sintética: as falas dela vêm de gravações postas na pasta "sons".

    pip install kokoro-onnx
    KOKORO=/pasta/com/kokoro.onnx/e/voices.bin python3 gen_voz.py
"""
import json, os, wave
import numpy as np
from kokoro_onnx import Kokoro

OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "audio")
KOKORO = os.environ.get("KOKORO", "/tmp/kk")
SR = 24000

# grupo: (personagem, falas). O jogo sorteia uma fala do grupo e não repete a última.
FALAS = {
    "v_zumbi_ataque": ("zumbi", ["Sorvete...", "Que sono...", "Cérebro de morango...", "Mais calda...", "Casquinha..."]),
    "v_zumbi_derrota": ("zumbi", ["Ai...", "Ops...", "Fui...", "Ui ui ui..."]),
    "v_curado": ("curado", ["Obrigado!", "Valeu, Isis!", "Onde eu estou?", "Que sonho esquisito!", "Nunca mais tomo sorvete!", "Melhorei!"]),
    "v_loc_bom": ("locutor", ["Boa!", "Isso aí!", "Mandou bem!"]),
    "v_loc_otimo": ("locutor", ["Demais!", "Que combo!", "Sensacional!"]),
    "v_loc_incrivel": ("locutor", ["Incrível!", "Combo maluco!", "Ninguém segura!"]),
    "v_loc_onda": ("locutor", ["Onda limpa!", "Pode seguir!", "Caminho livre!"]),
    "v_loc_especial": ("locutor", ["Especial!", "Chuva de frutas!"]),
    "v_loc_energia": ("locutor", ["Energia cheia!"]),
    "v_loc_inicio": ("locutor", ["Valendo!"]),
    "v_loc_fim": ("locutor", ["Fase concluída!"]),
    "v_loc_over": ("locutor", ["Hora da soneca!"]),
}
# personagem: (voz, fator de altura). Fator < 1 deixa a voz mais grave sem mudar a duração.
TIPOS = {"zumbi": ("pm_santa", .8), "curado": ("pm_santa", 1.05), "locutor": ("pm_alex", 1.0)}


def fala(k, texto, voz, r):
    x, _ = k.create(texto, voice=voz, speed=1.0 / r, lang="pt-br")
    x = x.astype(float)
    n = int(len(x) / r)                                    # reamostra: sobe ou desce a altura
    x = np.interp(np.arange(n) * r, np.arange(len(x)), x)
    on = np.where(np.abs(x) > .02 * np.abs(x).max())[0]     # corta o silêncio das pontas
    x = x[max(on[0] - 300, 0):on[-1] + 2500]
    x[:120] *= np.linspace(0, 1, 120); x[-1200:] *= np.linspace(1, 0, 1200)
    return x / np.abs(x).max() * .85


def main():
    k = Kokoro(f"{KOKORO}/kokoro.onnx", f"{KOKORO}/voices.bin")
    cont = {}
    for grupo, (quem, falas) in FALAS.items():
        voz, r = TIPOS[quem]
        for i, texto in enumerate(falas):
            x = fala(k, texto, voz, r)
            with wave.open(f"{OUT}/{grupo}{i + 1}.wav", "wb") as w:
                w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
                w.writeframes((x * 32767).astype("<i2").tobytes())
        cont[grupo] = len(falas)
        print(grupo, len(falas))
    p = f"{OUT}/sons.json"
    tudo = json.load(open(p)) if os.path.exists(p) else {}
    tudo = {g: n for g, n in tudo.items() if not g.startswith("v_isis_")}
    tudo.update(cont)
    json.dump(tudo, open(p, "w"), indent=1, sort_keys=True)


if __name__ == "__main__":
    main()
