# Etapa 9.8 — Abertura integrada 0.9.0
Base aprovada: 0.8.9, 21/21 testes, 144 FPS informados. Extraia o ZIP em pasta nova e importe project.godot na mesma versão da Godot usada nos testes anteriores. Abra F5. A auditoria offline não substitui o teste do motor.

## Roteiro local (24 critérios)
1. O menu mostra 0.9.0 e Jogar abre a cinemática, sem iniciar diretamente o quarto.
2. A preparação inicial termina e a reprodução começa sem congelamento prolongado.
3. Os 12 planos de 66 segundos seguem a ordem aprovada.
4. Os primeiros 50 s permanecem visualmente satisfatórios.
5. Os planos do quarto e a passagem madrugada/manhã permanecem satisfatórios.
6. O áudio acompanha os cortes, sem repetição ou cortes indevidos.
7. O volume dos atos e a transição sonho/pesadelo são satisfatórios.
8. O despertador toca uma vez e para no acionamento.
9. Espaço e Pausar/Continuar congelam e retomam imagem e áudio.
10. M e o botão Som alternam o áudio sem alterar o avanço da história.
11. Esc abre a confirmação, pausando a abertura.
12. Cancelar enquanto reproduz retoma no instante correto.
13. Cancelar quando já pausado mantém a pausa.
14. Concluir os 66 s abre automaticamente o quarto, com dissolução escura.
15. Dawn está acordada no travesseiro, iluminação coerente, sem segundo alarme.
16. A entrada e as duas falas originais de Makoto acontecem uma vez; Dawn recupera controle.
17. Inventário inicial vazio e objetivos não concluídos ao entrar no quarto.
18. Confirmar skip no começo abre o mesmo quarto, sem perder o diálogo.
19. Confirmar skip durante o pesadelo também abre o quarto, sem áudio residual.
20. Ao voltar ao quarto após o café, a abertura e a entrada de Makoto não se repetem.
21. Uma nova partida pelo menu e pela tela de conclusão reinicia a abertura e a sessão.
22. O laboratório continua independente; seleção de planos, velocidade, pausa, busca inversa e saída ao menu funcionam sem afetar a sessão; demais laboratórios funcionam.
23. O depurador não apresenta erros ou novos avisos.
24. O desempenho continua satisfatório; anote FPS e possíveis travamentos no preparo e nas transições.

Teste sugerido: uma partida completa sem skip, uma pulando logo no início e outra pulando no pesadelo. Verifique também o retorno ao quarto para coletar celular/chaves sem repetir o café. A sequência residencial ainda termina na tela temporária A caminho da escola.
