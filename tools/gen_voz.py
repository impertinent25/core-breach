"""Vozes sintéticas em português: Isis, zumbis, visitantes curados e locutor. Grava em assets/audio.

Usa o Piper (https://github.com/rhasspy/piper) com a voz pt-br "edresson", treinada no
TTS-Portuguese Corpus de Edresson Casanova (CC BY 4.0). Cada personagem é a mesma voz com
velocidade e altura mudadas; nenhuma imita uma pessoa de verdade.

    PIPER=/caminho/piper VOZ=/caminho/pt-br-edresson-low.onnx python3 gen_voz.py
"""
import json, os, subprocess, tempfile, wave
import numpy as np

OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "audio")
PIPER = os.environ.get("PIPER", "/tmp/tts/bin/piper/piper")
VOZ = os.environ.get("VOZ", "/tmp/tts/voz/pt-br-edresson-low.onnx")
SR = 32000

# grupo: (personagem, falas). O jogo sorteia uma fala do grupo e não repete a última.
FALAS = {
    "v_isis_golpe": ("isis", ["Rá!", "Iá!", "Toma!", "Opa!", "Sai pra lá!"]),
    "v_isis_dor": ("isis", ["Ai!", "Ui!", "Ei!"]),
    "v_isis_vacina": ("isis", ["Hora da vacina!", "Não dói nada!", "Só uma picadinha!", "Quem é o próximo?"]),
    "v_isis_especial": ("isis", ["Salada de frutas!", "Energia das frutas!"]),
    "v_isis_bolhas": ("isis", ["Bolhas!", "Olha a bolha!"]),
    "v_isis_giz": ("isis", ["Vai, rabisco!", "Pega eles, rabisco!"]),
    "v_isis_pato": ("isis", ["Olha o patinho!", "Cuidado com o pato!"]),
    "v_isis_ioio": ("isis", ["Vem cá!", "Ioiô!"]),
    "v_isis_pega": ("isis", ["Oba!", "Legal!", "Brinquedo novo!"]),
    "v_isis_inicio": ("isis", ["Vamos, Maria Flor!"]),
    "v_isis_vitoria": ("isis", ["Conseguimos, Maria Flor!"]),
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
# personagem: (duração no Piper, fator de reamostragem). Fator > 1 sobe a voz e encurta a fala.
TIPOS = {"isis": (1.38, 1.42), "zumbi": (1.25, .74), "curado": (1.1, 1.14), "locutor": (.98, .92)}


def fala(texto, dur):
    with tempfile.NamedTemporaryFile(suffix=".wav") as f:
        subprocess.run([PIPER, "--model", VOZ, "--length_scale", str(dur), "--output_file", f.name], input=texto.encode(), check=True, capture_output=True)
        with wave.open(f.name) as w:
            sr = w.getframerate()
            x = np.frombuffer(w.readframes(w.getnframes()), "<i2").astype(float) / 32768
    return x, sr


def trata(x, sr, quem, k, i):
    if quem == "curado":
        k *= (1.0, .86, 1.12)[i % 3]                       # visitantes diferentes
    n = int(len(x) * SR / (sr * k))
    x = np.interp(np.arange(n) * sr * k / SR, np.arange(len(x)), x)
    on = np.where(np.abs(x) > .02 * np.abs(x).max())[0]     # corta o silêncio das pontas
    x = x[max(on[0] - 300, 0):on[-1] + 2500]
    t = np.arange(len(x)) / SR
    if quem == "zumbi":
        x = x * (1 + .35 * np.sin(2 * np.pi * 5.5 * t)) + .25 * np.interp(t * 1.012 % t[-1], t, x)   # voz mole, tremida
    if quem == "locutor":
        x = np.tanh(x / np.abs(x).max() * 2.6)             # voz de fliperama: comprimida, com eco curto
        d = int(.085 * SR); e = np.zeros(len(x) + 3 * d); e[:len(x)] = x
        for q in (1, 2, 3):
            e[q * d:q * d + len(x)] += x * .32 ** q
        x = e
    x[:160] *= np.linspace(0, 1, 160); x[-1600:] *= np.linspace(1, 0, 1600)
    return x / np.abs(x).max() * .85


def main():
    cont = {}
    for grupo, (quem, falas) in FALAS.items():
        dur, k = TIPOS[quem]
        for i, texto in enumerate(falas):
            x, sr = fala(texto, dur)
            x = trata(x, sr, quem, k, i)
            with wave.open(f"{OUT}/{grupo}{i + 1}.wav", "wb") as w:
                w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
                w.writeframes((x * 32767).astype("<i2").tobytes())
        cont[grupo] = len(falas)
        print(grupo, len(falas))
    p = f"{OUT}/sons.json"
    tudo = json.load(open(p)) if os.path.exists(p) else {}
    tudo.update(cont)
    json.dump(tudo, open(p, "w"), indent=1, sort_keys=True)


if __name__ == "__main__":
    main()
