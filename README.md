# Core Breach

Vertical slice original de beat 'em up em pixel art, feito em Godot 4.

A referência de linguagem visual foi um curta em estilo side-scroller. Personagens, cenário, sons e código deste repositório são originais. Nenhum sprite, logo, fala ou trilha de terceiros entra no projeto.

## Como jogar

Abra a pasta no Godot 4.8 e rode a cena principal.

- Mover: WASD ou setas
- Golpe: J ou Z. Aperte de novo no fim do golpe para encadear o combo de 3
- Pulo: K ou Espaço

O setor trava a câmera em duas ondas. A seta GO aparece quando a onda acaba.

## Recorte técnico

- Resolução lógica 320×180, escala inteira, filtro nearest
- Eixos X, Z e Y, sombra no chão e ordenação pelo pé
- Golpe só acerta com tolerância de profundidade
- Hitstop, combo, queda, levantar com invencibilidade
- IA com um token de ataque
- Dois arquétipos: brawler e runner
