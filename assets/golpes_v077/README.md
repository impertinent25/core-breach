# Golpes v077 da Isis: poses extremas da série de dez

Gerado por `tools/golpes_v077.py`. Por enquanto só existe a roupa padrão.

- `classica.png`: folha da roupa padrão. As outras roupas terão o nome usado em `Sheets.dressed` (`bailarina.png`...), como em `assets/chutes/`.
- `pecas.png`: máscara das peças de roupa (vermelho = peça x 40) para o parâmetro `parts` do material. Uma só para todas as roupas.
- `golpes.json`: `cols`, `rows`, `w`, `h`, `ox`, `oy`, `anims`, `costas` (ponto da arma nas costas, um por quadro).

Folha de 864 x 744, 6 colunas x 6 linhas, célula de 144 x 124, âncora dos pés em (72, 106). São 32 quadros; as células 32 a 35 ficam vazias.

| Golpe | preparo | borrão | contato | assenta | `seq` a 24 qps |
|---|---|---|---|---|---|
| m1 | 0 | | 1 | 2 | 0 1 1 2 2 2 |
| m2 | 3 | | 4 | 5 | 3 4 4 5 5 5 |
| m6 | 6 | | 7 | 8 | 6 7 7 8 8 8 |
| m7 | 9 | | 10 | 11 | 9 10 10 11 11 11 |
| m3 | 12 | 13 | 14 | 15 | 12 13 14 14 15 15 15 |
| crescente | 16 | | 17 | 18 | 16 16 17 17 18 18 |
| tesoura | 19 | | 20 | 21 | 19 19 20 20 21 21 |
| voadora | 22 | | 23 | 24 | 22 22 23 23 24 24 |
| joelho61 | 25 | | 26 | 27 | 25 25 26 26 27 27 |
| queda61 | 28 | 29 | 30 | 31 | 28 29 30 30 31 31 |

Cada `anims[golpe]` traz `n`, `fps`, `loop` e `seq`, lidos por `Sheets.frame_at`, e `quadros` com o índice de cada pose pelo nome. O `seq` põe o contato nos mesmos passos `from`..`to` de `player.gd` e `chutes.gd`. Nenhuma pose é a parada: fora da série, volte à folha principal.

Lote das 31 roupas, na raiz do projeto (pula o PNG que já existe):

```powershell
& "C:\Program Files\Blender Foundation\Blender 5.3\blender.exe" -b --factory-startup -t 4 -P tools\golpes_v077.py -- assets/golpes_v077
```

Tiras de conferência: `tools/golpes_v077_tira.py -- assets/golpes_v077 PASTA`.
