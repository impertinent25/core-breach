> **Edição portátil v074.** Leia [CLAUDE.md](CLAUDE.md) para o estado atual, instruções e diferenças do áudio. As notas históricas abaixo descrevem versões anteriores.

# Maria Flor Adventures

Beat 'em up original em Godot 4.8, com arte em pixel no estilo 32 bits. A máquina de sorvete do parque fugiu e deu um sabor maluco a quatro capangas, que bagunçaram um pedaço do parque cada um. A loba de pelúcia Maria Flor fareja o caminho e a Isis resolve: as duas curam todo mundo, área por área, até descobrir que a pista leva à fábrica do Sorvetão.

Esta versão tem a fase 1 com nove lugares e 11 ondas, e o que se faz muda de um lugar para o outro:

| Lugar | O que acontece | Capanga |
|---|---|---|
| Portão e feira | luta no chão, para pegar o jeito dos golpes | |
| Bastidores do carrossel | morcegomas, andaimes para subir | Dona Manivela: investe com a chave de boca; com ela a esteira anda e os cavalos passam em disparada |
| Trilho desgovernado | a Isis monta num cavalo do carrossel: pular vãos, desviar de caixas e derrubar zumbis de patins, com o carrossel solto correndo atrás | |
| Poço da calda | subida por tampas e engrenagens enquanto a calda sobe; três válvulas fecham a calda | Capitão Canudo, no topo: solta esguichos em leque; quando a maré de calda sobe, a saída é subir nos pudins de menta |
| Voo de cesto | fuga de balão, com vento, morcegomas e fogos ao longe | |
| Túnel dos espelhos | o reflexo mostra quais enfeites são zumbis disfarçados; um espelho se mexe ao contrário e, quebrado, puxa a Isis para dentro: um trecho se joga com a Maria Flor (mordida, bote e uivo) | Madame Reflexo: copia golpe repetido (mudar de golpe quebra a cópia) e se divide em três; só a verdadeira não tem reflexo |
| Achados e Perdidos | juntar três peças da caixinha de música e defendê-la; bater no pião, no tambor e no urso faz os brinquedos ajudarem | |
| Trem fantasma | luta em vagões abertos, com vãos e placas baixas; soltar o engate manda a horda embora e a locomotiva acorda com fome | |
| Torre do parque | elevador de dois pratos que funciona como gangorra: cair com força de um lado joga para o alto quem está do outro; quatro andares abertos | Barão Algodão, no telhado: voa numa nuvem que fura com golpe forte ou pulo em cima, e a torre se inclina com ele |
| Coração da máquina | as quatro peças dos capangas acordam o parque inteiro; as frutas fazem a Maria Flor virar loba gigante, com a Isis montada | a máquina: só apanha com a porta do coração aberta; suga e cospe caramelos, solta engrenagens, sobe a calda e copia golpe repetido. No fim, golpe médio e forte juntos |
| Portão ao amanhecer | a onda de sorvete leva todos até a saída e o parque curado se despede | |

Um lugar vira o outro aos poucos: a parede se desfaz em pontinhos, a cor muda devagar e as peças do lugar seguinte começam a aparecer antes.

Tarefas da fase, mostradas num quadro no canto da tela: juntar moedas (50 valem uma vida), achar as estrelas e completar a tarefa do lugar (puxar as alavancas do carrossel, fechar as válvulas da torre, achar os disfarces, montar a caixinha, soltar o engate). No caminho há pistas de quem as duas procuram.

A transformação do fundo é sorteada a cada partida: acontece só em algumas áreas e numa onda diferente, sempre devagar e sem clarão. Além disso, o fundo vai mudando aos poucos a cada onda vencida (o trilho acelera, aparecem mais faíscas, bolhas, brilhos ou flocos no alto da tela).

Os capangas são chefes com três fases de vida, mostradas numa barra grande embaixo da tela:

- Eles não caem com qualquer golpe: aguentam uns três combos em pé e só então vão ao chão.
- Fase 1: golpes simples. Fase 2 (dois terços da vida): chamam dois ajudantes e emendam dois golpes. Fase 3 (um terço): emendam três golpes, a arena muda e entra o especial.
- O especial sempre avisa antes: marcas coral crescem no chão por mais de um segundo e só então cai alguma coisa ali. Depois o chefe cansa e fica aberto por quase dois segundos.
- Dona Manivela faz uma roda de engrenagens em volta da Isis (o meio é seguro, mas a última cai no centro); Capitão Canudo varre a arena com uma fileira de calda que tem um vão; os cacos da Madame Reflexo seguem a Isis; o Barão Algodão espalha tufos pela arena.
- Na troca de fase o chefe para um instante e não leva dano.

O jogo abre num menu com a logo e botões com desenho: Armas, Jogar e Roupas grandes, no meio, e Salvos, Ajuda, Opções e Sair embaixo.

O menu e a loja foram pensados para uma criança usar sozinha:

- Tudo funciona com controle, teclado e mouse, e cada dica mostra o botão de verdade do aparelho em uso.
- Um presente azul marca o que já dá para comprar. O que falta aparece como uma barrinha que enche com as moedas, no cartão, no menu e no painel da fase.
- Comprar abre uma pergunta com o desenho do que é, SIM e NÃO. A compra já sai vestida ou na mão.
- Apagar um jogo salvo exige segurar o botão, e sair pergunta antes.

## Progresso, moedas e loja

- **Jogo salvo:** três espaços separados, cada um com moedas, armas, roupas, lugares abertos e a partida em andamento. O jogo salva sozinho nos pontos do mapa, a cada compra, a cada dez segundos se entrou moeda, ao voltar ao menu e ao sair. A gravação troca o arquivo só depois de pronta e guarda a versão de antes, para uma queda de luz não estragar nada. Os arquivos ficam na pasta de dados do jogo (`user://jogo1.json` a `jogo3.json`).
- **Mapa da fase:** dez pontos de salvamento, do portão ao coração da máquina. O último alcançado continua a partida com vida, pontos, frutas e mochila; qualquer outro já aberto começa uma partida nova dali.
- **Moedas:** as da fase, uma por zumbi, 15 por capanga, 10 por estrela de luz e um prêmio no fim (50, mais 5 por vida). Uma partida inteira rende de 370 a 400. O que foi ganho nunca se perde, nem quando as vidas acabam.

Armas para o golpe médio (M) e o forte (F). Na loja a Isis mostra cada combo de verdade, e a arma escolhida vai nas costas dela durante a fase:

| Arma | Preço | Combos |
|---|---|---|
| Soco e martelo | já é dela | caminhos sorteados, os de sempre |
| Patas de monstro | 60 | MMM arranha e dá o bote; F patada para o alto; MF salto; MMF furacão de garras; FF ataque de cócegas |
| Corda fantasma | 90 | MMM chicote e molinete; F laço que puxa; MF pular corda e tremer o chão; MMF helicóptero; FF fantasma que sobe |
| Sombrinha morcego | 110 | MMM espetada tripla; F abre e solta morcegos; MF voo rodopiando; MMF escudo que empurra e apaga tiros; FF pouso de morcego |
| Foice de lua | 130 | MMM varridas e pião; F lua voadora; MF colheita que puxa a fila; MMF roda gigante; FF salto com vara |
| Guitarra de osso | 150 | MMM pancadas do rock; F acorde que empurra; MF solo de joelhos; MMF moinho e acorde duplo; FF fim do show |
| Varinha de abóbora | 170 | MMM faíscas e leque; F abóbora que explode; MF roda de abóboras; MMF chuva de abóboras; FF carona assombrada |

Cada uma tem também mergulho no ar e um fim próprio para o especial.

Roupas, de 30 a 90 moedas: 15 normais (bailarina, joaninha, borboleta, bombeira, doutora, elfa, pirata, dinossaura, fada, sereia, unicórnio, super-heroína, cavaleira, astronauta e rainha) e 15 sombrias e fofas (zumbizinha, abobrinha, gata de bruxa, múmia, esqueletinha, boneca de pano, aranhinha, vampirinha, diabinha, lobinha, frankenstina, polvo do abismo, medusa, noiva fantasma e ceifadora da lua). A aba Neon tem o vestido de festa e as luzes de graça: peça por peça na Isis e na Maria Flor, com a cor à escolha.

## Como jogar

Abra a pasta no Godot 4.8 e rode a cena principal.

| Ação | Teclado | Controle |
|---|---|---|
| Andar em todas as direções | WASD ou setas | direcional ou analógico |
| Correr | dois toques para o lado, ou Shift | segurar LB |
| Esquivar (rola na direção apertada e não leva dano no meio) | F ou Ctrl | tocar LB |
| Pular (segure para ir mais alto; de novo no ar dá o pulo duplo) | Espaço | A |
| Golpe médio | J ou Z | X |
| Golpe forte | K ou X | Y |
| Usar o brinquedo | I ou V | RB |
| Trocar de brinquedo | Q e E | L2 e R2 |
| Especial, com dez frutas | L ou C | B |
| Pausa, volume, botões do controle, voltar ao menu e sair | Enter, Esc ou P | Start |
| Tela cheia | F11 | |

- Combos: J J J J e K K K, e dá para emendar médio em forte no meio. Cada combo começa por um caminho sorteado, diferente do anterior, então a mesma sequência de botões mostra golpes diferentes (soco, chute, gancho, empurrão, rasteira) e sempre fecha num golpe final. Depois de jogar o zumbi para o alto dá para pular atrás dele.
- No ar, J dá um chute e K mergulha no chão. Correndo, J vira carrinho.
- Zumbi derrotado solta uma fruta, que voa sozinha até a Isis; os maiores valem mais. Dez pontos de fruta enchem a energia e liberam o especial.
- Caixas guardam maçã do amor, que cura, e brinquedos: bolhas que prendem, giz de cera que desenha um bicho mordedor, patinho gigante que cai do teto, ioiô que puxa e a Vacina Maluca, uma seringa de brinquedo com suco de fruta que cura na hora com um efeito sorteado.
- Os brinquedos ficam guardados numa mochila de até sete; o repetido soma os usos. A troca por L2 e R2 passa também pelas mãos livres.
- O bastão de lápis e a pistola de água são armas: têm durabilidade em vez de usos, mostrada numa barrinha, e ela só gasta quando o golpe acerta. Pegar outra igual deixa a arma nova. Com a arma na mão, os botões de golpe usam a arma:
  - Bastão de lápis, com golpes simples de kung fu: médio emenda estocada, varrida baixa, golpe de cima e um giro completo que acerta em volta; forte começa pelo golpe de cima e emenda o giro. Especial: Rabisco Gigante, um desenho que atravessa a tela.
  - Pistola: médio emenda dois esguichos e um jatão; forte atira para cima, bom contra quem voa. Especial: Tsunami de Bolso, uma onda que carrega o grupo.
  - O especial da arma usa a energia das frutas no botão de especial. De mãos livres sai o especial de sempre.
- Zumbis: bocejo, rodinha, algodão e bolinha, mais o gelado (joga bola de sorvete de longe), o pirulito (carrinho comprido), a pipoca (bando apressado) e o chicletão (gigante). Cada área deixa todos um pouco mais resistentes e rápidos.
- O morcegoma voa fora do alcance dos golpes do chão. A sombra mostra onde ele está; dá para acertar com pulo, com golpe que joga para cima ou com brinquedo, e de tempos em tempos ele desce para morder.
- Maria Flor morde mais vezes quando a Isis está cercada e, com a tela cheia, solta sozinha o Uivo da Lua: cresce, uiva, atordoa o grupo e atravessa correndo. Ela ajuda, mas o golpe final é da Isis.
- O caminho da fase aparece no alto da tela, com um ponto por onda. Ao entrar numa área nova aparece o nome dela.
- Quem perde as três vidas continua do mesmo ponto, com metade dos pontos.

## Controle

Qualquer controle que o Windows reconheça funciona, ligado antes ou depois de abrir o jogo. Um aviso aparece quando ele conecta, as dicas de botão da tela mudam sozinhas entre teclado e controle, e o jogo pausa se o controle cair no meio da luta. Se os botões vierem trocados, a pausa tem "Configurar controle", que pede um botão para cada ação e guarda a escolha.

## Volume e sons

A pausa tem volumes separados de música, efeitos e vozes, salvos entre as partidas. Um limitador no canal final segura os picos.

Cada parte da fase tem um tema próprio, e um passa para o outro sem corte. Nos capangas entra um tema em três camadas, uma por fase de vida. Os golpes têm três camadas (estalo, corpo e cauda) e variações sorteadas. Ninguém fala. Os barulhos dos zumbis, do Morcegoma, da Maria Flor, dos capangas, dos socos, do bastão, da pistola de água e dos especiais são efeitos de desenho animado (blé, pato de borracha, kazoo, molas, buzinas), todos CC0 ou criados por código: a origem e a licença de cada um estão em `tools/sons_cc0/`. Cada grupo tem de 2 a 4 variações, o jogo nunca repete a mesma em seguida e toca no máximo 6 efeitos ao mesmo tempo. Quem é curado dá uma risadinha de três notas.

Para trocar um som sem mexer no jogo, crie uma pasta `sons` ao lado do executável e ponha nela um arquivo com o mesmo nome, em `.wav`, `.ogg` ou `.mp3`. Um arquivo sem número (`soco.wav`) vale no lugar de todas as variações (`soco1`, `soco2`...); arquivos numerados (`soco1.wav`, `soco2.wav`...) viram as variações. Os que não tiverem arquivo continuam com o som original.

| Nome | Quando toca |
|---|---|
| `soco`, `chute`, `marreta`, `final` | golpe leve, chute, golpe forte e golpe que fecha o combo |
| `vento`, `vento_forte` | golpe saindo, antes de acertar |
| `pulo`, `pouso`, `dor` | pulo, queda no chão e a Isis levando um golpe |
| `mordida`, `latido`, `uivo` | zumbi mordendo, Maria Flor mordendo e uivando no especial |
| `fruta`, `energia`, `explosao` | pega uma fruta; energia cheia e começo do especial; fim do especial |
| `cura`, `quebra`, `pega` | zumbi volta ao normal; caixa quebrando; pega maçã ou brinquedo |
| `bolha`, `estouro`, `quack`, `ioio`, `giz`, `vacina` | brinquedos |
| `derrete`, `amassa`, `desmonta`, `gruda`, `balao`, `encolhe`, `danca`, `soluco` | cada jeito de o zumbi sumir |
| `fala`, `vai`, `menu` | letras das falas; seta de seguir em frente; menu da pausa |
| `corte`, `estalo`, `nota1` a `nota3`, `acorde`, `solo`, `magia`, `magia_forte`, `abobora_paf`, `b_abobora` | armas da loja: garras e foice, corda, guitarra e varinha |
| `vitoria`, `derrota` | fim da fase; fim das vidas |
| `tema_menu`, `area1_carrossel`, `area2_calda`, `area3_espelhos`, `area4_torre` | música do menu e de cada parte da fase, em laço |
| `chefe_base`, `chefe_camada2`, `chefe_camada3` | música dos capangas, uma camada por fase de vida |
| `b_<zumbi>_ataque`, `b_<zumbi>_derrota`, `b_curado` | barulhos de cada zumbi (bocejo, rodinha, algodao, bolinha, gelado, pirulito, pipoca, chiclete, morcegoma, manivela, canudo, reflexo, barao) e de quem é curado |
| `v_isis_golpe`, `v_isis_dor`, `v_isis_vacina`, `v_isis_especial`, `v_isis_bolhas`, `v_isis_giz`, `v_isis_pato`, `v_isis_ioio`, `v_isis_pega`, `v_isis_inicio`, `v_isis_vida_baixa`, `v_isis_vitoria` | falas da Isis: o jogo não traz nenhuma e só toca as gravações postas na pasta `sons` |

## Organização

- `scripts/`: regras do jogo. `stage.gd` tem as ondas, as caixas e as falas; `actor.gd` é a base de quem luta.
- `assets/`: sprites, cenário, sons e fonte, todos gerados pelos scripts de `tools/`.
- `scripts/outfit.gd` e `flash.gdshader`: a roupa de neon. Cada folha de personagem tem uma irmã `_pecas.png` que diz a que peça cada pixel pertence.
- `scripts/save.gd`, `caminho.gd`, `loja.gd` e `telas.gd`: jogo salvo, pontos do mapa, preços e telas do menu. `moldura.gd` desenha a moldura com luzinhas, os painéis e os botões. `armas.gd` tem os golpes de cada arma e `magias.gd`, os efeitos que elas soltam.
- `tests/`: `test_loja.gd` confere jogo salvo, compras, combos e o começo em cada ponto; `foto_menu.gd` fotografa o menu e a loja (`--pontos`, cada ponto do mapa; `--armas`, os combos; `--paineis`, pausa e painéis da fase) e `foto_eventos.gd`, as brigas de capanga com o fundo transformado; `foto_cenas.gd`, cada lugar da fase; `foto_final.gd`, a cena da janela; `test_combat.gd` confere as regras de golpe e `test_playthrough.gd` joga a fase inteira.

A lógica usa 320×180 unidades e a tela tem 480×270 pixels (1 unidade = 1,5 pixel), com escala inteira.

## Testes

```
godot --headless --import
godot --headless -s tests/test_combat.gd
godot --headless -s tests/test_controle.gd
godot --headless --fixed-fps 60 -s tests/test_loja.gd
godot --headless --fixed-fps 60 -s tests/test_torre.gd          # todos os pulos da torre
godot --headless --fixed-fps 60 -s tests/test_playthrough.gd
godot --headless --fixed-fps 60 -s tests/test_playthrough.gd -- --lento
godot --headless --fixed-fps 60 -s tests/test_playthrough.gd -- --onda=5   # começa numa cena
```

Para gravar quadros do jogo (precisa de tela, por exemplo com `xvfb-run`):

```
godot --fixed-fps 60 -s tests/test_playthrough.gd -- --demo --shots=pasta --cada=2 --ate=60
```

## Refazer a arte e o som

Os personagens são bonecos 3D feitos por código, renderizados no Blender e convertidos em pixel art com poucas cores por material. Precisa de Python 3.13, `bpy`, `numpy`, `pillow` e, para a música, `ffmpeg`. Rode de dentro de `tools/`:

```
python3 sheets32.py      # personagens (demora); as poses ficam em anims32.py
python3 sheets32.py --roupa=todas   # a Isis com as 30 roupas (horas; o que já existe é pulado, FIOS=1 para rodar vários ao mesmo tempo)
python3 sheets32.py --costas        # só os pontos da arma nas costas
python3 armas32.py       # armas nas costas, ícones e efeitos da loja
python3 gen_sons_armas.py # sons das armas da loja
python3 ui32.py          # moldura, luzinhas e botões dos menus
python3 loja32.py        # retratos da loja e quadrinhos do mapa
python3 stage32.py       # cenário
python3 fx32.py          # efeitos, itens, brinquedos e retratos
python3 gen_audio.py     # efeitos e música
python3 sheets32.py gelado pirulito pipoca chiclete   # só os zumbis das áreas novas
python3 stage_zones.py   # paredes das áreas novas, a partir das dos bastidores
python3 fase32.py        # portão, feira, trilho, poço, balão e peças de subir
python3 fase32.py plat_tampa plat_pudim plat_engrenagem plat_guias   # só algumas peças de subir e os trilhos das que se mexem
python3 fase32b.py       # espelhos, achados e perdidos e trem
python3 passagens.py     # chão que troca aos poucos entre os lugares (depois dos dois de cima)
python3 sons_lote2.py    # caixinha, canos, vidro e apito
python3 fase32c.py       # torre, nuvens, coração da máquina, onda e amanhecer
python3 sons_lote3.py    # gangorra, nuvens, máquina e onda de sorvete
python3 passantes.py     # objetos que passam no trilho do fundo
python3 logo.py          # logo do menu
```

Os outros arquivos de `tools/` são a base que esses usam e os estudos de estilo anteriores.

## Versão para Windows

```
godot --headless --export-release "Windows" export/IsisEMariaFlor.exe
```

Personagens, cenário, falas, sons e código são originais deste projeto.
