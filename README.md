# Isis e Maria Flor contra os zumbis fofinhos

Beat 'em up original em Godot 4.8. A máquina de sorvete do Parque Lua Doce enlouqueceu e quem provou virou zumbi. A Isis ganhou uma marreta no jogo de força, a loba de pelúcia Maria Flor nunca sai do lado dela, e uma marretada bem dada faz os visitantes voltarem ao normal.

A fase 1 tem sete ondas e o minichefe Sorvetão, e dura uns 5 minutos.

## Como jogar

Abra a pasta no Godot 4.8 e rode a cena principal.

| Ação | Teclado | Controle |
|---|---|---|
| Andar | WASD ou setas | direcional ou analógico |
| Bater (soco, chute, marretada) | J ou Z | X |
| Pular (bata no ar para dar a voadora) | K ou Espaço | A |
| Uivo da Maria Flor, com a barra amarela cheia | L ou X | Y |
| Pausa | Esc ou P | Start |
| Tela cheia | F11 | |

- Caixas de brindes guardam maçã do amor, que cura, e osso, que enche a barra.
- O Sorvetão mostra no chão a faixa do jato antes de cuspir. Saia da faixa ou pule.
- Depois de três ataques o cérebro dele congela, e o dano dobra.
- Quem perde as três vidas continua do mesmo ponto, com metade dos pontos.

## Organização

- `scripts/`: regras do jogo. `stage.gd` tem as ondas, as caixas e as falas; `actor.gd` é a base de quem luta.
- `assets/`: sprites, cenário, sons e fonte, todos gerados pelos scripts de `tools/`.
- `tests/`: `test_combat.gd` confere as regras de golpe e `test_playthrough.gd` joga a fase inteira.

A lógica usa 320×180 unidades e a tela tem 640×360 pixels, com escala inteira.

## Testes

```
godot --headless --import
godot --headless -s tests/test_combat.gd
godot --headless --fixed-fps 60 -s tests/test_playthrough.gd
godot --headless --fixed-fps 60 -s tests/test_playthrough.gd -- --lento
```

## Refazer a arte e o som

A arte é modelada em 3D por código e renderizada no Blender como sprite. Precisa de Python 3.13, `bpy`, `numpy`, `pillow` e, para a música, `ffmpeg`. Rode de dentro de `tools/`, nesta ordem:

```
python3 gen_dolls.py     # personagens (demora; --rapido para rascunho)
python3 gen_park.py      # cenário
python3 gen_ui.py        # efeitos, retratos e fonte
python3 gen_audio.py     # sons e música
```

## Versão para Windows

```
godot --headless --export-release "Windows" export/IsisEMariaFlor.exe
```

Personagens, cenário, falas, sons e código são originais deste projeto.
