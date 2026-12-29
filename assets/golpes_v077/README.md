# Golpes v077 da Isis: poses extremas da série de dez

Gerado por `tools/golpes_v077.py`. Por enquanto só existe a roupa padrão.

- `classica.png`: folha da roupa padrão. As outras roupas terão o nome usado em `Sheets.dressed` (`bailarina.png`...), como em `assets/chutes/`.
- `pecas.png`: máscara das peças de roupa (vermelho = peça x 40) para o parâmetro `parts` do material. Uma só para todas as roupas.
- `golpes.json`: `cols`, `rows`, `w`, `h`, `ox`, `oy`, `anims`, `costas` (ponto da arma nas costas, um por quadro).

Folha de 864 x 1116, 6 colunas x 9 linhas, célula de 144 x 124, âncora dos pés em (72, 106). São 50 quadros, cinco por golpe; as células 50 a 53 ficam vazias.

| Golpe | preparo | borrão | contato | assenta | volta | `seq` a 24 qps | `ponto` |
|---|---|---|---|---|---|---|---|
| m1 | 0 | 1 | 2 | 3 | 4 | 0 2 2 3 4 4 | 60, -17 |
| m2 | 5 | 6 | 7 | 8 | 9 | 5 7 7 8 9 9 | 46, -17 |
| m6 | 10 | 11 | 12 | 13 | 14 | 10 12 12 13 14 14 | 60, -12 |
| m7 | 15 | 16 | 17 | 18 | 19 | 15 17 17 18 19 19 | 38, -3 |
| m3 | 20 | 21 | 22 | 23 | 24 | 20 21 22 22 23 24 24 | 34, -31 |
| crescente | 25 | 26 | 27 | 28 | 29 | 25 26 27 27 28 29 | 24, -46 |
| tesoura | 30 | 31 | 32 | 33 | 34 | 30 31 32 32 33 34 | 34, -28 |
| voadora | 35 | 36 | 37 | 38 | 39 | 35 36 37 37 38 39 | 40, -17 |
| joelho61 | 40 | 41 | 42 | 43 | 44 | 40 41 42 42 43 44 | 27, -23 |
| queda61 | 45 | 46 | 47 | 48 | 49 | 45 46 47 47 48 49 | 39, -4 |

Cada `anims[golpe]` traz `n`, `fps`, `loop` e `seq`, lidos por `Sheets.frame_at`, `quadros` com o índice de cada pose pelo nome e `ponto`, onde o punho ou o pé acerta, em pixels a partir da âncora (y para baixo). O `seq` põe o contato nos mesmos passos `from`..`to` de `player.gd` e `chutes.gd`. Nenhuma pose é a parada: fora da série, volte à folha principal.

m1, m2, m6 e m7 têm um só passo antes do contato. Neles o borrão não está no `seq`: `Chutes.borrao` o mostra no último quadro de tela desse passo. No `assenta` o cabelo e a saia passam do ponto; na `volta` vão para o outro lado.

Lote das 31 roupas, na raiz do projeto (pula o PNG que já existe):

```powershell
& "C:\Program Files\Blender Foundation\Blender 5.3\blender.exe" -b --factory-startup -t 4 -P tools\golpes_v077.py -- assets/golpes_v077
```

Tiras de conferência: `tools/golpes_v077_tira.py -- assets/golpes_v077 PASTA [sufixo]`.
