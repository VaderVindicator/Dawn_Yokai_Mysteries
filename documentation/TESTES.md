# Testes de aceitação — Etapa 3 (0.2.1)
Execute no PC com a Godot já utilizada na Etapa 2. Não substitua o projeto anterior.

| Teste | Resultado esperado |
|---|---|
| Importar e pressionar F5 | Menu 0.2.1 sem erros de importação ou scripts |
| Jogar protótipo | Quarto e Dawn aparecem; contador FPS atualiza |
| WASD e setas | Movimento nos sentidos da tela; quatro diagonais possíveis |
| Soltar teclas | Dawn desacelera e retorna à pose de repouso |
| Shift + movimento | Velocidade maior (3,7 m/s em espaço livre, após aceleração) |
| Girar em várias direções | Modelo gira gradualmente em direção ao deslocamento |
| Caminhar sobre o tapete | Passa sem ficar presa |
| Colidir com cama, guarda-roupa, estante, mesa e porta | Não atravessa a geometria nem entra sob a escrivaninha |
| Caminhar contra todas as bordas, inclusive abertas | Não cai para fora; desliza ao longo dos limites |
| Câmera | Acompanha parcialmente com suavidade, sem rotação livre |
| R | Reposiciona Dawn ao lado da cama e recentra a câmera |
| Iluminação | Comparar com cena técnica original; faces antes pretas devem ficar mais claras |
| FPS | Observar em movimento por pelo menos 1 minuto; anotar valor típico, quedas e tamanho da janela |
| Esc / Voltar | Retorna ao menu; abrir de novo inicia no ponto inicial |
| Redimensionar janela | HUD e área jogável permanecem legíveis |
| Cena técnica original | Continua acessível e retorna ao menu |
| Depurador | Nenhum erro vermelho durante os testes |

Se houver erro, envie a captura da aba Depurador e a primeira mensagem de erro (com arquivo e linha), junto com a versão exata da Godot. Se houver queda de desempenho, envie o FPS, resolução e renderizador. Não se espera que interações, troca de roupa ou porta de saída funcionem nesta etapa.

## Regressão da revisão 0.2.1
1. Caminhar e pressionar Shift em espaço livre: verificar inclinação do tronco, cotovelos flexionados, joelhos e passadas mais amplas.
2. Soltar Shift em movimento: retornar suavemente à caminhada; soltar todas as teclas: retornar ao repouso.
3. Correr contra a cama e a parede: sem deslocamento, a pose deve voltar ao repouso; a colisão deve continuar bloqueando Dawn.
4. Pressionar R durante a corrida, soltar as teclas e observar a pose neutra; continuar correndo em todas as direções.
5. Observar silhueta, contatos dos pés e possíveis interpenetrações de braços/cabelos. A animação procedural não possui IK.
6. Comparar FPS com os 100 observados na versão 0.2.0, na mesma resolução e configuração. Conferir depurador.

## Aceitação da Etapa 4 — versão 0.3.0
Faça em uma nova pasta, na mesma engine e resolução da versão aprovada.

| Teste | Resultado esperado |
|---|---|
| Importar ZIP e F5 | Menu 0.3.0; sem erro de importação das texturas e estrela OBJ |
| Explorar quarto | Cama detalhada, criado-mudo, estante, guarda-roupa, mesa, tapete, janela e porta visíveis |
| Observar detalhes | Luminária estrela, celular, chaves, despertador, roupas e mochila no armário; mangas/livros, PC e pôsteres |
| Caminhar em todo o quarto | Espaço livre entre cama, estante, porta e armário; tapete não bloqueia |
| Tentar atravessar móveis e bordas | Dawn não atravessa os volumes principais, nem cai pelas bordas |
| Correr em vários sentidos | Animação corporal revisada 0.2.1 preservada, sem alteração da física |
| Aproximar-se da porta | Porta fechada, alcançável, sem transição (esperado nesta etapa) |
| Câmera e legibilidade | Personagem continua visível na maior parte do percurso; observe pontos de oclusão pelos móveis |
| R, Esc, reabrir quarto | Reset, retorno ao menu e nova entrada funcionam |
| Medir FPS por 1 minuto | Registrar valor típico e mínimo na mesma resolução/renderer; meta 60 FPS, referência 100 FPS |
| Depurador | Sem erros vermelhos |

Não se espera interação com a tecla E, coleta, troca de roupa, reflexo real no espelho ou saída para o corredor. Anote se algum móvel esconde Dawn, se a passagem parece estreita, ou se a iluminação não combina com a referência. Envie capturas de dois pontos do quarto e o FPS, se possível.

## Aceitação da revisão 0.3.1 — Etapa 4.2
Importe em pasta nova. Use a mesma Godot e resolução da versão 0.3.0 para comparar.

| Teste | Resultado esperado |
|---|---|
| Importar e F5 | Menu 0.3.1; sem erros de OBJ/PNG |
| Explorar quarto | Cama junto à janela, estante e guarda-roupa à esquerda, mesa em L, cadeira e estante baixa visíveis |
| Tecidos e superfícies | Colcha xadrez com caimento e bordas suaves; piso e tapete sem falhas visíveis |
| Luz | Ambiente mais quente, iluminação local na janela e luminária; sem superfícies pretas excessivas |
| Itens da história | Mochila no armário, celular e chaves no criado-mudo, lâmpada estrela, computador, livros e pôsteres provisórios |
| Caminhar | Percorrer cama, armário, estante, criado-mudo, computador e porta; nenhum bloqueio indevido |
| Colisões | Não atravessar cama, mesa em L, cadeira, estante baixa, porta ou limites |
| Corrida | Animação corporal preservada; câmera acompanha e Dawn permanece visível durante a maior parte da circulação |
| R/Esc | Retornar à posição inicial, voltar ao menu e reabrir quarto; cena técnica original acessível |
| Desempenho | Medir FPS típico e mínimo por 1 minuto na resolução anterior; meta 60, referência anterior 100 |
| Depurador | Sem erros vermelhos |

A decoração final ainda será definida. E não funciona como interação; a porta não leva ao corredor. Espelho e vista externa são estáticos. Envie capturas e observações de composição, iluminação, oclusão e FPS antes de aprovar.

## Aceitação da revisão 0.3.2
| Teste | Resultado esperado |
|---|---|
| Importar e F5 | Menu 0.3.2; sem erros |
| Cama | Casal, dois travesseiros, cabeceira junto à parede, colcha sem deformações inesperadas |
| Guarda-roupa | Ampliado, duas portas fechadas, espelho e gavetas |
| Escrivaninha | Reta e alinhada à borda direita, monitor e cadeira corretamente orientados |
| Estante baixa | Girada e alinhada à borda direita, sem sobreposição à mesa |
| Circulação | Dawn alcança todos os móveis, sem atravessá-los ou cair |
| Câmera | Dawn continua visível, sem oclusões excessivas |
| Corrida e teclas | WASD/setas, Shift, R, Esc mantêm funcionamento |
| Desempenho | Meta 60 FPS; versão anterior medida pelo usuário: 100 FPS |
| Depurador | Sem erros |

## Aceitação da Etapa 4.3 — 0.3.3
1. Importar em pasta nova, F5, confirmar versão 0.3.3 e ausência de erros.
2. Abrir quarto: comparar com 0.3.2, conferir cama, armário, mesa e estantes nas mesmas posições.
3. Conferir pôsteres, relógio, livro na cama, caixa no armário, planta e acessórios.
4. Caminhar, correr, testar colisões e R/Esc.
5. Medir FPS na mesma resolução por 1 minuto (referência 100 FPS, meta 60).
6. Opcional no editor: abrir um módulo, ocultar um objeto decorativo, salvar, executar, e desfazer. Não editar a versão de backup.
7. Confirmar ausência de erros do depurador.

## Revisão 0.3.4 — colisão de cabeça e cabelo
1. Importar em nova pasta, confirmar versão 0.3.4 e abrir o quarto.
2. Andar até o canto da janela/cortinas; parar, girar e aproximar-se pelos lados. A cabeça e o cabelo não devem penetrar a cortina.
3. Repetir no guarda-roupa, estante alta, porta e paredes.
4. Aproximar-se da cama, criado-mudo, escrivaninha, cadeira e estante baixa; verificar sobreposição visual e bloqueio.
5. Repetir correndo e mudando de direção. O tronco fica mais ereto perto de obstáculos, retornando à inclinação original em área livre; braços e pernas continuam correndo.
6. Circular entre cama e escrivaninha até a janela e retornar. A folga física é menor, mas a passagem deve continuar utilizável.
7. Verificar R, Esc, câmera e aparência aprovada.
8. Verificar FPS e depurador. Referência anterior: 95–100 FPS; meta 60 FPS.
Opcional: ativar Formas de colisão visíveis no menu Depurar da Godot antes de F5; desligar para avaliar aparência e desempenho.


# Etapa 5 — 0.4.0 (testes locais)
1. Importar, F5 e abrir Jogar — Férias de verão. Ver as duas falas originais de despertar, avançar com Espaço/E e recuperar controle.
2. Aproximar-se da cama, estante e computador: E deve mostrar os comentários correspondentes, sem mover Dawn durante os painéis.
3. Aproximar-se da porta sem os dois objetivos: bloqueada com mensagem. Completar só a mochila ou só a roupa, confirmar que ainda é bloqueada.
4. Guarda-roupa: abre visualmente; escolher os dois uniformes e verificar troca de materiais. Recolher mochila, conferir ocultação visual e que não pode ser coletada duas vezes.
5. Criado-mudo: recolher celular e/ou chaves, verificar ocultação dos objetos e permanência da bandeja. Conferir inventário I e diário J. Testar ambos os menus, fechar com Esc e retomar movimento.
6. Pressionar R: itens e roupa não se perdem. Caminhar e correr contra móveis e cortinas, inclusive com uniforme.
7. Após roupa + mochila, sair sem celular/chaves. Corredor técnico abre; voltar com E próximo à porta, botão ou Esc. Verificar itens/roupa preservados e recolher opcionais deixados no quarto. Sair novamente.
8. Voltar ao menu e iniciar nova partida: sessão limpa; Dawn usa pijama, objetos reaparecem e diálogo inicial retorna.
9. Verificar depurador, FPS e cena técnica antiga. Meta 60 FPS, referência anterior 95–100 FPS. Não confundir a prévia do corredor com o cenário definitivo.

## Revisão 0.4.1 — testes locais prioritários
1. Nova partida: Dawn deitada antes de Makoto entrar; porta abre, Makoto entra, porta fecha.
2. Makoto aproxima-se da cama e as duas falas originais surgem na parte inferior.
3. E, Espaço ou Continuar avançam uma fala; não há movimento livre durante a sequência.
4. Makoto sai, Dawn senta e se levanta, controles e objetivos reaparecem.
5. Cama, estante, computador, coleta, troca de roupa e mensagens da saída usam a caixa inferior.
6. Guarda-roupa: abrir com E, observar o nicho e a animação enquanto menu fica lateral. Fechar com botão ou Esc. Repetir após coletar mochila e trocar de roupa.
7. Sair sem opcionais, voltar ao quarto: abertura não se repete, roupas e itens persistem.
8. Nova partida reinicia a sequência e o inventário. Conferir R, corrida, colisões, câmera, FPS e Depurador.

## Revisão 0.4.2 — testes prioritários
1. Importe em nova pasta e confirme a versão 0.4.2.
2. Observe Makoto entrar e sair: porta totalmente aberta antes de cruzar; cabeça, cabelo, braços e pernas não atravessam a folha ou batentes.
3. Confirme as falas inferiores e a animação de despertar.
4. Tente sair sem roupa/mochila: porta continua bloqueada.
5. Após cumprir objetivos, aproxime Dawn de vários ângulos e saia: gesto, abertura, travessia e chegada ao corredor; porta fecha depois de entrar.
6. Retorne via E perto da porta, depois repita por Esc e botão. Verifique gesto, abertura, travessia e fechamento no quarto.
7. Pressione WASD, Shift, E, R e Esc durante a animação: não deve interromper ou duplicar a passagem. Ao terminar, controle volta.
8. Volte sem celular/chaves, recolha-os e repita a transição; itens, roupa e objetivos persistem e despertar não repete.
9. Repita a ida e volta três vezes, verifique clipping e depurador.
10. Confira que o guarda-roupa, inventário e corrida ainda funcionam. Registre FPS.

## Revisão 0.5.4 — Saia
1. F5 inicia a versão 0.5.4 sem erros de importação ou shader.
2. Uniforme escolar: caminhada e corrida sem pernas atravessando as faces anterior, posterior e laterais da saia.
3. Cardigan escolar: repetir o teste em todos os ângulos.
4. Alternar caminhada/corrida/repouso, girar e parar: observar pregas, cor e silhueta.
5. Trocar entre os quatro trajes: somente as saias recebem deformação adicional.
6. No quarto, testar corrida, obstáculos, portas e trocas de roupa; verificar FPS e depurador.
