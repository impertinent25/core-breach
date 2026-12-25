# v004 • Provador e continuidade

O Godot 4.7.2 importa diretamente os recursos versionados. As 16 poses de repouso de cada roupa estão em folhas 4 × 4 com máscaras correspondentes. O provador, o menu e a pausa entre as demonstrações de armas usam o desenho ampliado. O corpo continua com os mesmos quadros, apoios e colisões do jogo. O atlas de traje só fica residente durante a prévia correspondente.

## Reprodução da arte

Em Blender 5.3 local, a partir da raiz Godot, use uma pasta de saída separada e um nome de lote novo. O piloto permite conferir uma roupa antes de processar todas.

    blender -b --factory-startup -t 2 --python-exit-code 1 -P tools/flor/trajes.py -- DESTINO piloto01 fada
    blender -b --factory-startup -t 2 --python-exit-code 1 -P tools/flor/trajes.py -- DESTINO lote01 todas

Os PNGs isis_* do lote correspondem aos 60 arquivos de assets/close/roupas. Os passes de luz e identificação permanecem fora do projeto de jogo.

## Testes

Use um perfil de teste isolado e uma pasta provas_v004 ao lado da raiz do jogo. Os testes gráficos precisam de janela. Escolha um nome de saída novo por execução. O argumento depois no teste da vitrine também valida os limites das 480 poses finais.

    godot --headless --import
    godot --fixed-fps 60 -s tests/trajes_v004.gd -- trajes01
    godot --fixed-fps 60 -s tests/vitrine_v004.gd -- depois
    godot --fixed-fps 60 -s tests/comparar_v004.gd -- final01
    godot --headless --fixed-fps 60 -s tests/test_loja.gd
    godot --headless --fixed-fps 60 -s tests/test_controle.gd
    godot --headless --fixed-fps 60 -s tests/mobile_v002.gd
    godot --headless --fixed-fps 60 -s tests/test_playthrough.gd

Para testar leitura de saves, execute o mesmo script em duas cópias irmãs do repositório. A primeira usa o commit efc2009. A segunda usa a versão nova. O perfil isolado e o identificador devem ser iguais entre os dois comandos. Para repetir, troque caso01 por outro identificador.

    godot --headless --path ../v003 -s ../v004/tests/continuidade_v004.gd -- gravar caso01
    godot --headless -s tests/continuidade_v004.gd -- validar caso01

Os testes de áudio exigem um perfil de teste no diretório qa_v004/audio_ seguido do nome do ensaio. Os argumentos menu, pausa, janela e ciclos exercitam fechamento e troca de faixa com o driver Dummy. Esses testes verificam os estados dos canais e o encerramento, sem avaliar a mixagem.

    godot --audio-driver Dummy -s tests/audio_v004.gd -- ciclos
