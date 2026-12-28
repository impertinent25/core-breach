# Sons da campanha

O pacote de jogo utiliza os temas do Parque e da dupla em assets/som_v005, incluindo os três canais de cada luta. O tratamento está em tools/som/mix.py. A transformação da dupla usa fusao e a restauração do Parque usa nota3 na primeira vitória.

O Bosque volta a usar cinco instrumentais próprios do projeto em assets/audio. Ponte usa area_achados, Lago usa area3_espelhos, Mansão usa area4_torre, Expresso usa musica_final e Festa usa musica_fase. Os nomes são internos, no Parque os registros homônimos continuam direcionados a outros arquivos em som_v005. Consulte tools/gen_audio.py e tools/sons_lote2.py para o acervo original. Esta etapa não sintetiza novas músicas nem exige amostras de voz pessoais.

O canal Efeitos move vento, água, notas e mecanismo com a câmera. O volume musical recua em exploração e durante a fala, recupera intensidade antes das ondas e acompanha as etapas dos chefes. A carga toca energia e magia_forte. Limite do master em −4 dB no projeto padrão. Ajustes independentes em Música, Efeitos e Vozes.

A verificação automatizada de roteamento usa tests/mix_v006.gd e tests/som_v051.gd. Limite do canal não substitui a medição do arquivo capturado nem a avaliação da emenda e da inteligibilidade no aparelho.
