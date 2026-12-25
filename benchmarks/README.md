# Benchmark de desempenho

Mede o tempo de cada quadro do jogo numa cena pesada (cena `pesada-v1`: a fase 1 inteira
mais 160 sprites em movimento e um fundo animado com 400 linhas) e guarda o resultado.

- **p50**: metade dos quadros é mais rápida que isto.
- **p90**: 90% dos quadros ficam abaixo deste tempo.
- **p99**: os 1% quadros mais lentos ficam abaixo deste tempo. É o que dá o engasgo.
- O FPS de cada percentil é 1000 / tempo. Ex.: p99 de 33 ms = 30 FPS, ou seja, 99% dos quadros rodam a 30 FPS ou mais.

## Como rodar

No Windows, com o `.exe` exportado e nada pesado aberto (leva uns 70 segundos):

```
IsisEMariaFlor.exe --benchmark --versao=NOME_DA_VERSAO
```

Ao terminar, o jogo fecha e mostra os números. O histórico fica em
`%APPDATA%\Godot\app_userdata\Isis e Maria Flor\benchmarks\historico.jsonl`.
Para o medidor ao vivo durante o jogo, aperte **F3**.

Rodar pelo Godot no Linux: `godot --path . -- --benchmark --versao=NOME` (sem placa de vídeo, o resultado é só de CPU).

## Como guardar no repositório

1. Copie a última linha do `historico.jsonl` do seu computador para `benchmarks/historico.jsonl` deste repositório, no fim do arquivo.
2. Rode `python3 benchmarks/backlog.py`. Ele atualiza `benchmarks/backlog.md`.
3. Faça commit dos dois arquivos.

Não há nome de usuário, nome do computador nem caminho pessoal nas linhas do histórico. Só sistema, processador, placa, renderizador, tamanho da janela e versão.

## Regras de comparação

- Compare só resultados com a mesma máquina, cena, vsync e duração. O script faz isso sozinho.
- O backlog lista só o que **piorou** em relação ao resultado anterior comparável, quando p50, p90 ou p99 subiram mais de 10% e mais de 0,5 ms.
- Variação menor que isso é ruído e não entra no backlog.

## Rotina a cada novidade grande

1. Antes de começar, anote a versão atual (`--versao=`) já no histórico. Se não houver resultado da versão anterior na mesma máquina, rode primeiro.
2. Faça a mudança, depois rode `--benchmark --versao=NOME_NOVO` na mesma máquina.
3. Adicione a linha ao histórico e rode `backlog.py`. Se o backlog ganhou item, investigue antes de seguir.

## Resultados

| Versão | Máquina | p50 | p90 | p99 | Observação |
|---|---|---|---|---|---|
| pr1-base | Linux sem GPU (llvmpipe, 4 núcleos virtuais) | 100,0 ms (10 FPS) | 124,6 ms (8 FPS) | 138,9 ms (7 FPS) | Linha de base só para testar o script. Não representa o PC de Hagy. |
