# Unicórnio da Aurora • v005

O mesmo item `unicornio` serve ao provador, à partida e à montaria. O preço e o formato dos arquivos salvos permanecem compatíveis. O primeiro tema de área começa ao assumir o controle. No menu e no provador, os canos dos bastidores deixam de cobrir o rosto de Isis.

## Recursos

- Em Blender 5.3, execute `blender -b --factory-startup -t 2 -P tools/flor/unicornio.py -- DESTINO close01` e repita com `lote01`. Use uma pasta separada para os resultados. O modelo fica em `tools/unicornio_v005.py` e o utilitário de vitrine em `tools/flor/retrato.gd`.
- A trilha original e os efeitos novos foram gerados no Sound. O jogo usa os arquivos finais de `assets/som_v005`. As duas personagens reagem ao texto com dez efeitos de voz sem palavras, ajustáveis em Vozes. Os três componentes do tema de chefe tocam sincronizados. O material bruto de edição fica fora do repositório. Os utilitários em `tools/som` dependem dessas tomadas para refazer a mixagem.
- Arquivos externos de som conservam a prioridade. Para conferir os sons integrados, use uma pasta de execução e um perfil de teste sem substituições.

## Verificação

Use Godot 4.7.2 com uma pasta APPDATA descartável terminada em `qa_v005` no Windows. Rode primeiro `godot --headless --import`.

- Execute `godot --headless --audio-driver Dummy -s tests/unicornio_v005.gd` para as 808 poses de Isis, 56 montadas e 16 do provador. Repita com `tests/som_v005.gd` para a trilha e os efeitos.
- Com v004 e v005 em pastas irmãs, execute a partir da v005 `godot --headless --audio-driver Dummy --path ../v004 -s ../v005/tests/salvo_v005.gd -- gravar caso01`. No mesmo perfil, use `godot --headless --audio-driver Dummy -s tests/salvo_v005.gd -- ler caso01`. Escolha outro identificador ao repetir.
- Para a campanha, use `godot --headless --audio-driver Dummy --fixed-fps 60 -s tests/test_playthrough.gd`.
- Crie `../provas_v005`. Use `godot --windowed --resolution 960x540 --fixed-fps 60 --audio-driver Dummy -s tests/mostruario_v005.gd -- depois` para oito cenas em tamanho nativo e em Full HD. Use outro prefixo para cada nova captura.
- Para gravar o vídeo com a mixagem do próprio motor, escolha uma pasta de saída vazia e use `godot --write-movie SAIDA/parque.png --windowed --resolution 480x270 --fixed-fps 30 --audio-driver Dummy -s tests/filme_v005.gd`. O teste percorre o menu, abre o provador, inclui o filme de abertura, mostra as falas do portão e joga com entradas simuladas.
