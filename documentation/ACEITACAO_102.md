# Etapa 10.2 — Menu principal definitivo (0.9.2)
Base aprovada: 0.9.1, 28/28 testes, 144 FPS. Conceito 10.1 aprovado: 10/10.
Extraia em pasta nova, importe project.godot e execute F5. Teste 1280×720 e 1920×1080. Use mouse, setas, Tab/Shift+Tab, Enter, Espaço e Esc. Confirmações começam com foco em Cancelar.

1. Menu mostra 0.9.2, arte noturna, título, paleta e botões conforme conceito.
2. Layout legível nas duas resoluções, sem sobreposição.
3. Mouse: estados normal, hover, pressionado e desabilitado legíveis.
4. Teclado: setas e Tab/Shift+Tab percorrem apenas opções ativas, foco visível.
5. Enter/Espaço acionam opção focada; não ativam Continuar.
6. Nova partida abre confirmação; Cancelar/Esc retorna ao menu.
7. Confirmar inicia a cinemática de 66 s; concluir ou pular abre o quarto corretamente.
8. Continuar desabilitado; Carregar partida informa indisponibilidade e exibe 3 espaços manuais e 1 automático, sem persistência.
9. Configurações abre Gráficos, Áudio e Controles/acessibilidade, todos informativos; voltar preserva foco.
10. Créditos abre informações provisórias e retorna.
11. Área técnica mostra sete laboratórios, sem poluir menu principal.
12. Cena técnica, Dawn e Makoto/Steve abrem e retornam.
13. Café da manhã, abertura, Jun e criatura abrem e retornam.
14. F2/F3/F4/F6/F7 funcionam no menu e na área técnica; não interrompem confirmações.
15. Esc no menu abre confirmação de saída; Cancelar/Esc não fecha jogo.
16. Confirmar saída encerra o jogo normalmente.
17. Trocas de tela suaves, sem sobreposição; navegação rápida mantém foco coerente.
18. História residencial, inventário e objetivos permanecem intactos.
19. Depurador sem erros/avisos novos.
20. FPS e carregamento satisfatórios.

Limites: menu nativo, não HTML; tema aplicado ao menu apenas; fonte do sistema com alternativas; arte PNG derivada do SVG aprovado. Configurações/salvamento ainda não implementados, não existem dados fictícios. Testes estáticos não substituem execução na Godot.
