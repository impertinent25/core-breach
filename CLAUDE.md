# Maria Flor Adventures · Retomada da v074

Esta é a edição portátil do jogo. Leia este arquivo primeiro. O README histórico descreve o início do Parque. O projeto atual inclui dez paradas no Parque e cinco capítulos no Bosque, campanha contínua, visitas livres e troca entre Isis e Maria Flor. A cena inicial é `scenes/main.tscn`. O nome interno `Isis e Maria Flor` preserva o diretório de salvamento. Não o renomeie para acertar a marca.

## Ambiente

O projeto declara Godot 4.8 com GL Compatibility. A referência local usada nos testes é Godot 4.7.2 estável para Windows. Para começar, faça uma cópia de trabalho e abra `project.godot`. O primeiro import gera `.godot`, UIDs e mudanças em metadados. Revise o diff e evite incluir esses arquivos em massa. A janela de referência tem 960 × 540 px e a base lógica é 480 × 270.

Para ensaiar sem tocar nos dados do jogador, use outro perfil do sistema ou um diretório de dados temporário no processo de teste. No PowerShell, em uma sessão exclusiva, troque `godot` pelo caminho do executável se necessário.

```powershell
$env:APPDATA = Join-Path $env:TEMP ("mfa-" + [guid]::NewGuid())
New-Item -ItemType Directory -Path $env:APPDATA | Out-Null
godot --headless --import --single-threaded-scene --path .
godot --headless --path . --script res://tests/arcade_v074.gd
godot --headless --path . --script res://tests/sequencia_v061.gd
godot --headless --path . --script res://tests/armas_v062.gd
godot --headless --path . --script res://tests/campanha_v044.gd
godot --path . --windowed --resolution 960x540
```

O preset Windows inclui os JSON de runtime e exclui testes e geradores. O arquivo de projeto é suficiente para desenvolver. Certificados de assinatura, dados de jogador, gravações particulares, vídeos promocionais e automações externas de distribuição ficam fora desta cópia.

## Onde trabalhar

- `scripts/game.gd` coordena a partida. `scripts/bosque.gd` contém os capítulos e Lume. `scripts/telas.gd`, `viagem.gd` e `hud.gd` tratam a navegação, o mapa e os avisos.
- `scripts/sequencia.gd`, `player.gd`, `golpes_flor.gd` e `impacto72.gd` tratam golpes e impacto. Valide o golpe em vazio, a interrupção, os dois lados e os grupos antes de mexer em dano ou contagem de acertos.
- `scripts/movimento71.gd` e `gestos73.gd` tratam a continuidade da animação e as expressões. Preserve a leitura dos pés nas plataformas e da mão em cada arma.
- Na campanha, a visita avulsa a qualquer uma das 15 fases deve preservar o progresso. No celular, restaurar a interface de toque quando o último controle sair. No PC, a janela minimizada deve pausar o jogo.

## Diferença de som da edição portátil

A lógica v074 dos seis eventos de contato foi mantida, com a alternância, as exceções da série de dez, o ajuste de ganho por evento e a preferência por efeitos externos. Os seis recortes da edição particular não têm licença de redistribuição confirmada. Foram substituídos na fonte por recursos já presentes na base pública do projeto. O áudio resultante difere da edição particular.

| Evento | Arquivo em `assets/audio/` |
|---|---|
| Socos alternados | soco1.wav e soco2.wav |
| Chute | chute1.wav |
| Bote da Flor | mordida1.wav |
| Giro da Flor | vento1.wav |
| Jato comum | bolha1.wav |

O teste `tests/arcade_v074.gd` verifica os seis caminhos e o formato do banco portátil, além dos disparos de ataque. A lógica de busca de arquivos opcionais locais não autoriza a inclusão de vozes privadas ou de pacotes recebidos sem licença. Mantenha as pastas de efeitos adicionais fora do Git.

## Refino v075 (28/12)

- Bosque em pixel: `tools/bosque_pixel.py` reduz árvores, nuvens e céu a poucos tons com contorno; `scripts/luz_bosque.gdshader` ilumina as árvores em degraus. Rodar o script de novo só a partir dos renders originais (commit 52931b7), nunca em cima da saída.
- `scripts/bosque.gd`: moedas pelo caminho (`TRAILS`, `ARCS`, `_coin_step`), aviso de luta por capítulo (`FIGHT`), duas ondas a mais na Mansão e uma na Festa. `scripts/bosque_arte.gd`: `_ground_life` enfeita o chão da Ponte e do Lago.
- `scripts/hud.gd`: na partida a pausa abre curta (`SIMPLE`); "Mais opções" (`MORE`) mostra as linhas de antes. Os índices de `MENU` não mudaram.
- Teste: `tests/refino_v075.gd`. Desempenho medido com desenho por software, v074 e v075 intercaladas: sem diferença fora do ruído.

## Brincadeiras do caminho v076 (28/12)

- `scripts/bosque_tarefas.gd`: três paradas por capítulo do Bosque, cada capítulo com um jeito de brincar (Ponte: pular e pegar vaga-lumes; Lago: pular na flor que brilha; Mansão: bater no retrato que ri; Expresso: pular e puxar o apito; Festa: ficar perto do amigo tímido, que entra na fila). A parada segura o caminho (`barrier`) e o portal espera por `tarefas.done()`. Perto do apito as sombras do trem não nascem (`busy`).
- Rodada com parecer de direção externo: cada parada pede um pouco mais que a anterior (`SWARM`, `ORDER`, `LAUGH`), o retrato que ri muda de lugar a cada acerto, cada apito acorda um passageiro e o amigo da Festa pede pulo junto. Quem fica `PATIENCE` segundos sem acertar recebe a Flor no lugar certo (`show`, lido em `scripts/percurso_flor.gd`).
- Surpresa do capítulo ao resolver a terceira parada (`party`, desenhada em `_surprise` e presa à tela): coração de vaga-lumes, peixe de luz, fila de fantasminhas, fumaça em coração e roda de estrelas.
- Desenho em `scripts/bosque_arte.gd` (`_tasks`). Posições em `SPOTS`: ao mudar ondas ou peças de um capítulo, confira que nenhuma luta começa dentro de uma parada.
- O robô de `tests/bosque_v032.gd` resolve as paradas (`_task`) e fecha o Bosque em cerca de 5 minutos e 20 segundos (antes 4). Teste das regras: `tests/tarefas_v076.gd`. Testes que teleportam a dupla pelo capítulo devem pôr `b.tarefas.index=3`.

## Fluidez dos golpes v077 (28/12)

- Inimigo que apanha (`scripts/enemy.gd`): `_apanhou` é chamado quando `flash` sobe. Pisca branco por 3 quadros e vermelho claro por 4, no máximo 3 vezes por segundo na tela inteira (`Enemy.piscadas` é uma lista só para todos; quem apanha no mesmo quadro pisca junto). O golpe leve espera 0,5 s (`ESPERA`) e usa só 2 das 3 vagas; a terceira fica para `forte` (golpe pesado avulso ou o décimo da série), que assim pisca sempre no fim da série. `flash` segue positivo em todo contato; o que aparece na tela é `_clarao`. `_baque` espreme e achata o corpo; chefe e titã ficam em 35%.
- `scripts/impacto72.gd`: anel que só afina (`_anel`) e lascas em leque (`_leque`), no mesmo nó da faísca.
- `Player.arranque` reparte o passo do golpe: começa rápido e freia, com a mesma distância total. A série de socos anda mais (`sequencia.gd`) e `conter` a segura antes do alvo. `Player._inclinado` desloca o desenho em pixels inteiros, só em ATTACK.
- Tremor de até 3 px para os lados (`shake_lado`), só em golpe pesado ou final e nunca em chefe; `shake`, usado pelas cenas, só mexe na vertical. No Bosque a câmera é outra e não treme.
- Rastros em `assets/combo_v077/`, gerados por `python tools/estudio/combo_v077.py PASTA_NOVA`. A v010 fica como referência. Os chutes usam `assets/chutes_v077/tracos.png`, gerado por `python tools/estudio/chute_v077.py PASTA_NOVA`; `assets/chutes/tracos.png` é o antigo.
- Poses extremas da série de socos em `assets/golpes_v077/` (as 31 roupas). `Chutes.folha` escolhe a folha de cada animação: se a roupa não tem PNG ali, vale o desenho de antes. Para uma roupa nova basta pôr o PNG com o nome de `Sheets.dressed`. O JSON tem de manter `n` e `fps` da folha antiga, porque a janela de dano lê esse relógio; o quadro `borrao` aparece no máximo uma vez no `seq`; quem só tem um passo de preparo (m1, m2, m6, m7) o mostra no último quadro de tela desse passo (`Chutes.borrao`). `ponto` é onde o punho ou o pé acerta: `Player.ponto_de_contato` leva para lá o anel e a faísca, só no desenho. `Settings.poses_novas=false` desliga tudo.
- Com a folha nova, `conter` para a Isis 26 unidades antes do alvo (6 com a folha antiga) e ela é desenhada na frente do inimigo da mesma linha, com o rastro entre os dois.
- Rodada 3 (29/12), a pedido do autor, que achou os movimentos repetitivos: cada contato da série tem altura e direção próprias (reto, alto, gancho, rasteiro, de costas, vertical, aberto, joelho, mergulho, martelo). No ar a ordem é crescente, tesoura, joelho61, voadora, queda61. Pose nova não pode ter silhueta igual à de outra: confira com `tools/golpes_v077_tira.py`.
- Na série só o décimo golpe pesa (`heavy`, tremor, som `final`): `sequencia.gd` alivia a voadora do toque 9. Avulsa ela continua pesada.
- Vídeo de comparação: `tests/filme_v077.gd` (modo `--write-movie`), que também roda em versões antigas.
- Teste: `tests/fluidez_v077.gd`.
- Rodada 4 (29/12), a pedido do autor, que quase não via os golpes: `Player._ritmo()` muda só o relógio da animação por pose (preparo cerca de 0,12 s, contato 0,18 s mais a pausa do impacto, borrão rápido; o décimo 25% mais longo). São uns 0,35 s entre contatos, apertando rápido ou não, e o toque adiantado fica guardado 0,45 s (`fila`). Fichas, dano e fps das folhas não mudam. Queda, carga, tiro, especial e golpes de vários acertos ficam no tempo antigo. O alvo voa um pouco mais nos toques 7 a 9 para esperar o contato seguinte.
- Armas, Flor e loba em `assets/golpes_extra_v077/`, escolhidas por `scripts/golpes_extra.gd`: armas e loba nas 31 roupas (`ROUPA/NOME.png`), Flor só no figurino original. Roupa sem PNG ali usa a folha antiga. Só a folha da roupa e da arma atuais fica na memória, e o provador não lê nenhuma. A ordem dos quadros sai de `from`/`to` do golpe; a janela de dano não muda. A loba só troca a folha de close do desenho (em dobro na clássica, tamanho comum com `close_crisp` nas outras), o corpo continua na antiga.
## Próxima revisão

Confira primeiro as mudanças pedidas pelo autor. Não tome resultados automatizados por validação de uso infantil, fluidez de uma campanha inteira ou aprovação em aparelho físico. O verificador opcional de atualizações consulta o canal do projeto e a distribuição exige uma versão própria, além de autorização. Não publique builds nem credenciais por meio desta cópia.

## Observação sobre a importação no Windows

Em duas tentativas de importação inicial, o binário local do Godot 4.7.2 retornou erro nativo. A segunda gerou os 759 recursos e os respectivos metadados antes do erro de saída. Em caso de falha, confira os avisos e repita a importação acima antes dos testes. No ambiente verificado, o editor 4.7.2 descarta três propriedades de compressão e mipmap em 231 metadados de textura. A fonte conserva os parâmetros originais do Git. Não é preciso copiar o cache de outro computador.
