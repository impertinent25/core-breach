# Poses novas das armas, da Maria Flor e da loba

Mesma receita de `assets/golpes_v077/`: cinco quadros por golpe (preparo, borrão, contato, assenta, volta).
Só a roupa clássica e a Flor original. Qualquer outro caso usa a folha de sempre.

- Sete armas: `NOME.png`, dez toques, célula 216x172.
- `flor.png`: doze golpes na ordem de `FLOR` em `scripts/golpes_extra.gd`, célula 100x84.
- `loba.png`: mordida, patada e marretada, em dobro como `assets/close/loba.png`, célula 432x336. Mordida e patada se alternam.
- `*_pecas.png`: máscara de peças. `*.json`: grade, âncora e ponta da arma por quadro.

O jogo monta a ordem dos quadros a partir de `from` e `to` do golpe, com o `n` e o `fps` antigos: dano, janela e alcance não mudam.

    blender -b --factory-startup -t 4 -P tools/golpes_extra_v077.py -- assets/golpes_extra_v077 [nomes]

Teste: `tests/golpes_extra_v077.gd`. Vídeo de comparação: `tests/filme_extra_v077.gd`.
