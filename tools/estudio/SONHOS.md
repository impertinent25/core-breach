# Guardiã dos Sonhos • v003

Godot 4.7.2 estável. A janela lógica continua 480 × 270. Os filmes rodam a oito quadros por segundo, com 48 células cada. A pasta de recursos inclui os PNGs finais. Não é preciso ter o Blender para jogar.

## Produção

Execute na raiz do repositório com Blender 5.3 e FFmpeg no PATH. Escolha um diretório externo novo no lugar de DESTINO. Os scripts leem somente os geradores deste projeto. Não use uma pasta de saída existente.

    blender -b --factory-startup -t 2 --python-exit-code 1 -P tools/flor/vida_r05.py -- DESTINO prova01
    blender -b --factory-startup -t 2 --python-exit-code 1 -P tools/flor/vida_r05.py -- DESTINO cena01
    blender -b --factory-startup -t 2 --python-exit-code 1 -P tools/flor/close_r02.py -- DESTINO lote01
    blender -b --factory-startup -t 2 --python-exit-code 1 -P tools/parque/restaurar.py -- DESTINO/parque cavalos parede0 parede1 acucar sombra
    blender -b --factory-startup -t 3 --python-exit-code 1 -P tools/sonhos.py -- DESTINO/teste previa
    blender -b --factory-startup -t 3 --python-exit-code 1 -P tools/sonhos.py -- DESTINO/filmes

Os PNGs flor_vida de prova01 correspondem a assets/sprites. As folhas de lote01, exceto os passes temporários, correspondem a assets/close. As imagens em parque/sprites ficam em assets/parque_v003. As cenas leem as folhas em assets/close, já versionadas. Os quatro arquivos sonho_0 a sonho_3 gerados no diretório filmes correspondem a assets/sonhos. Para testar arte nova, copie apenas os PNGs de produção para uma cópia isolada do projeto e faça uma nova importação. Não copie passes temporários, arquivos Blender ou capturas para o pacote.

## Verificação

Use um perfil de teste. Para os testes gráficos com prefixo, crie a pasta provas_v003 ao lado da raiz do jogo e use um prefixo distinto a cada execução.

    godot --headless --import
    godot --headless --fixed-fps 60 -s tests/test_playthrough.gd
    godot --headless --fixed-fps 60 -s tests/mobile_v002.gd
    godot --windowed --resolution 960x540 -s tests/menu_click.gd
    godot --windowed --resolution 960x540 --fixed-fps 60 -s tests/sonhos_v003.gd -- filme_a
    godot --windowed --resolution 960x540 --fixed-fps 60 -s tests/close_v003.gd -- detalhe_a
    godot --windowed --resolution 960x540 --fixed-fps 60 -s tests/clip_v003.gd -- clipe_a

O campo opcional films da partida usa um bit por cena. O formato dos saves continua na versão 1. Os testes de filmes cobrem toque e teclado, conclusão automática, recuperação de um save sintético anterior e retorno ao combate. O teste completo confirma que as quatro cenas foram chamadas ao longo da campanha.
