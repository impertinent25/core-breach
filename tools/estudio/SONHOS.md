# Guardiã dos Sonhos • v024

O jogo lê as quatro cenas de `assets/sonhos/v024/`. Cada cena tem 180 quadros de 480 × 270 a 30 fps. O Godot combina o cenário com os personagens, figurinos e luzes no momento da reprodução.

Para gerar os fundos e as marcações de cena, execute na raiz do projeto com Blender 5.3 e FFmpeg no PATH. Escolha uma pasta de saída nova, fora do projeto.

    blender -b --factory-startup -t 3 --python-exit-code 1 -P tools/estudio/cinema_v024.py -- DESTINO/filmes_v024

Copie para `assets/sonhos/v024/` somente os 12 atlas `filme_I_K.png` (I de 0 a 3, K de 0 a 2), `planos.json` e `luzes.json`. Guarde a cena Blender e os quadros avulsos fora do pacote. A versão atual dispensa os atlas das versões anteriores.

    godot --headless --import
    godot --headless --audio-driver Dummy -s res://tests/cinema_v022.gd

## Arquivo de produção da v003

As instruções abaixo documentam a geração original. Os quatro atlas de 48 quadros podem ser recriados a partir do script histórico.

## Produção

Execute na raiz do repositório com Blender 5.3 e FFmpeg no PATH. Escolha um diretório externo novo no lugar de DESTINO. Os scripts leem somente os geradores deste projeto. Não use uma pasta de saída existente.

    blender -b --factory-startup -t 2 --python-exit-code 1 -P tools/flor/vida_r05.py -- DESTINO prova01
    blender -b --factory-startup -t 2 --python-exit-code 1 -P tools/flor/vida_r05.py -- DESTINO cena01
    blender -b --factory-startup -t 2 --python-exit-code 1 -P tools/flor/close_r02.py -- DESTINO lote01
    blender -b --factory-startup -t 2 --python-exit-code 1 -P tools/parque/restaurar.py -- DESTINO/parque cavalos parede0 parede1 acucar sombra
    blender -b --factory-startup -t 3 --python-exit-code 1 -P tools/sonhos.py -- DESTINO/teste previa
    blender -b --factory-startup -t 3 --python-exit-code 1 -P tools/sonhos.py -- DESTINO/filmes

Os PNGs flor_vida de prova01 correspondem a assets/sprites. As folhas de lote01, exceto os passes temporários, correspondem a assets/close. As imagens em parque/sprites ficam em assets/parque_v003. As cenas leem as folhas em assets/close, já versionadas. Os quatro arquivos sonho_0 a sonho_3 eram usados na v003. Para testar arte nova, copie apenas os PNGs de produção para uma cópia isolada do projeto e faça uma nova importação. Não copie passes temporários, arquivos Blender ou capturas para o pacote.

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
