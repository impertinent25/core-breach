# Maria Flor • Blender 5.3
Os adaptadores importam somente os geradores existentes em tools e escrevem em pasta de saída separada. A partir da raiz Godot, defina MARIA_FLOR_OUT como uma pasta nova. No PowerShell, use

    $env:MARIA_FLOR_OUT = 'C:/caminho/novo'
    New-Item -Type Directory "$env:MARIA_FLOR_OUT/passes" -Force
    foreach ($n in 'parede0','parede1','fundo') {ffmpeg -loglevel error -i "assets/stage/$n.png" -pix_fmt rgba -f rawvideo -n "$env:MARIA_FLOR_OUT/passes/$n.rgba"}
    blender -b --factory-startup -t 4 --python-exit-code 1 -P tools/estudio/render_r02.py -- r02 parede0 parede1 fundo
    blender -b --factory-startup -t 4 --python-exit-code 1 -P tools/estudio/render_r06.py -- r06 mordeficha pisca caramelo rodaranha suspiro

O carrossel usa Cycles em tiras de até 180 px nativos. Padrão A é o original, B usa trama 0,68 e saturação local de 93,5%, C usa 0,48 e 89%. Os arquivos *_r02_B.png correspondem a assets/stage/*_v002.png. A máscara protege a calda e o piso. Os passes intermediários são temporários e retêm a última tira. Cada cena abre com a câmera ortográfica. Os materiais codificam ID e profundidade, o acabamento em seis tons ocorre após o render no Python. A aba Rendering guarda o PNG pronto. As folhas dos cinco monstros são gravadas em renders com os JSONs. Não copiar arquivos sobre o projeto de origem.
