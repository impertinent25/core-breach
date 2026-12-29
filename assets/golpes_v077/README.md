# Golpes v077 da Isis: poses extremas da série de dez

Gerado por `tools/golpes_v077.py`. Tem as 31 roupas.

- `classica.png`: folha da roupa padrão. As outras roupas têm o nome usado em `Sheets.dressed` (`bailarina.png`...), como em `assets/chutes/`.
- `pecas.png`: máscara das peças de roupa (vermelho = peça x 40) para o parâmetro `parts` do material. Uma só para todas as roupas.
- `golpes.json`: `cols`, `rows`, `w`, `h`, `ox`, `oy`, `anims`, `costas` (ponto da arma nas costas, um por quadro).

Folha de 864 x 1116, 6 colunas x 9 linhas, célula de 144 x 124, âncora dos pés em (72, 106). São 50 quadros, cinco por golpe; as células 50 a 53 ficam vazias.

| Golpe | preparo | borrão | contato | assenta | volta | `seq` a 24 qps | `ponto` | gesto |
|---|---|---|---|---|---|---|---|---|
| m1 | 0 | 1 | 2 | 3 | 4 | 0 2 2 3 4 4 | 60, -17 | soco reto |
| m2 | 5 | 6 | 7 | 8 | 9 | 5 7 7 8 9 9 | 38, -31 | chute alto de frente |
| m6 | 10 | 11 | 12 | 13 | 14 | 10 12 12 13 14 14 | 27, -61 | gancho, corpo sobe |
| m7 | 15 | 16 | 17 | 18 | 19 | 15 17 17 18 19 19 | 39, 3 | varredura no chão |
| m3 | 20 | 21 | 22 | 23 | 24 | 20 21 22 22 23 24 24 | 36, -20 | giro, calcanhar de costas |
| crescente | 25 | 26 | 27 | 28 | 29 | 25 26 27 27 28 29 | 17, -55 | perna na vertical |
| tesoura | 30 | 31 | 32 | 33 | 34 | 30 31 32 32 33 34 | 32, -30 | salto com as pernas abertas |
| voadora | 35 | 36 | 37 | 38 | 39 | 35 36 37 37 38 39 | 31, -8 | mergulho em diagonal |
| joelho61 | 40 | 41 | 42 | 43 | 44 | 40 41 42 42 43 44 | 25, -34 | puxa e dá a joelhada |
| queda61 | 45 | 46 | 47 | 48 | 49 | 45 46 47 47 48 49 | 39, -4 | martelo de cima para baixo |

Cada `anims[golpe]` traz `n`, `fps`, `loop` e `seq`, lidos por `Sheets.frame_at`, `quadros` com o índice de cada pose pelo nome e `ponto`, onde o punho ou o pé acerta, em pixels a partir da âncora (y para baixo). O `seq` põe o contato nos mesmos passos `from`..`to` de `player.gd` e `chutes.gd`. Nenhuma pose é a parada: fora da série, volte à folha principal.

m1, m2, m6 e m7 têm um só passo antes do contato. Neles o borrão não está no `seq`: `Chutes.borrao` o mostra no último quadro de tela desse passo. No `assenta` o cabelo e a saia passam do ponto; na `volta` vão para o outro lado.

Lote das 31 roupas, na raiz do projeto (pula o PNG que já existe):

```powershell
& "C:\Program Files\Blender Foundation\Blender 5.3\blender.exe" -b --factory-startup -t 4 -P tools\golpes_v077.py -- assets/golpes_v077
```

Cada contato tem altura e direção próprias (rodada 3): ao mudar uma pose, confira na tira de silhuetas que ela não ficou igual a outra. Só nesta ferramenta: `legl` estica a perna de trás e `capa` desgira a peça das costas, para capa e asas não furarem o chão na varredura. `AJUSTES` guarda o acerto de um quadro numa roupa só: a brisa da capa (`vento`) na varredura e no giro, e a cauda da unicórnio, que encostava na borda de baixo no quadro 17. Não vire a Isis de cabeça para baixo: a saia mostra o avesso e o rosto perde pixels.

Tiras de conferência: `tools/golpes_v077_tira.py -- assets/golpes_v077 PASTA [sufixo]`.
