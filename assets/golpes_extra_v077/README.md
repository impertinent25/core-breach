# Poses novas das armas, da Maria Flor e da loba

Mesma receita de `assets/golpes_v077/`: cinco quadros por golpe (preparo, borrão, contato, assenta, volta).
Armas e loba têm as 31 roupas da Isis; a Flor, só o figurino original. Roupa sem PNG aqui usa a folha de sempre.

- Sete armas: `NOME.png`, dez toques, célula 216x172.
- `flor.png`: doze golpes na ordem de `FLOR` em `scripts/golpes_extra.gd`, célula 100x84.
- `loba.png`: mordida, patada e marretada, em dobro como `assets/close/loba.png`, célula 432x336. Mordida e patada se alternam.
- `*_pecas.png`: máscara de peças. `*.json`: grade, âncora e ponta da arma por quadro.

- `ROUPA/NOME.png`: as 30 roupas da loja, só a cor (PNG de paleta). Ficha e máscara são as da clássica. A loba delas sai no tamanho de `assets/sprites/roupas/` (célula 216x168), e não em dobro, para não mudar de nitidez entre a pose parada e o golpe.

O jogo lê só a folha da roupa e da arma atuais (`aquece`) e nenhuma no provador.

O jogo monta a ordem dos quadros a partir de `from` e `to` do golpe, com o `n` e o `fps` antigos: dano, janela e alcance não mudam.

    blender -b --factory-startup -t 4 -P tools/golpes_extra_v077.py -- assets/golpes_extra_v077 [nomes]
    blender -b --factory-startup -t 4 -P tools/golpes_extra_v077.py -- assets/golpes_extra_v077 [nomes] roupas=todas

`roupas=todas` pula o PNG que já existe; `roupas=gata,fada` redesenha só essas. Com o tronco para trás, a capa pende reta (`ajuste`): inclinada, a barra furava o chão.

Teste: `tests/golpes_extra_v077.gd`. Vídeo de comparação: `tests/filme_extra_v077.gd`.
