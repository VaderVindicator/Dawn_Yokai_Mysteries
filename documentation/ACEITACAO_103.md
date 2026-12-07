# Etapa 10.3 — Menu de pausa (0.9.3)
Base 0.9.2 aprovada: 20/20, 144 FPS; ressalva: janela atingiu 1908 × 968.
Extraia em pasta nova, importe project.godot, execute F5 (janela independente para testar F11; o modo incorporado do editor pode limitar a janela).

1. Menu mostra 0.9.3; nova partida inicia abertura de 66 s.
2. F11 alterna tela cheia/janela no menu; em monitor Full HD independente, confira dimensões do modo de tela cheia.
3. F11 restaura janela/maximização; sem cortes ou deformação; confira 1280 × 720 e a área disponível.
4. Esc na abertura conserva a confirmação original de pular, sem abrir menu residencial.
5. Esc durante entrada de Makoto congela a cena; espere 5 s e retome.
6. Durante diálogo, Esc pausa sem avançar fala; retome e avance com E/Espaço.
7. No quarto, Esc e botão Pausa abrem menu; cenário escurecido e tema satisfatórios.
8. Pause andando/correndo; posição, pose e câmera permanecem fixas; retome.
9. Navegue por setas, Tab, Shift+Tab, Enter, Espaço e mouse; foco visível e opções desabilitadas ignoradas.
10. Esc em inventário/diário/armário/criado-mudo fecha o painel primeiro; botão Pausa preserva painel quando acessível.
11. Retomar restaura foco e estado anterior; roupa e itens permanecem.
12. Configurações > Gráficos, Áudio e Controles/acessibilidade; voltar preserva pausa e foco.
13. Salvar/carregar estão desabilitados e informam Etapa 10.9; nenhum arquivo de salvamento criado.
14. Pause durante passagem pela porta (inclusive fade), aguarde e retome; sem duplicação de eventos.
15. Pause no corredor/escada e retome; objetivos mantidos.
16. Pause enquanto Dawn caminha até a mesa; aguarde e retome sem salto.
17. Pause durante café, mastigação e fala; aguarde e retome na mesma fase.
18. Pause durante caminhada/gesto de Steve até a porta; aguarde e retome sem avanço.
19. Pause durante saída de Dawn; retome e conclua normalmente.
20. Voltar ao menu exige confirmação; Cancelar mantém pausa e Retomar preserva sessão.
21. Confirmar volta ao menu sem manter a árvore pausada; nova partida reinicia sessão.
22. F11 funciona com pausa aberta sem retomar a jogabilidade.
23. Laboratórios, abertura e sequência residencial preservados.
24. Depurador sem novos erros/avisos; FPS e tempos satisfatórios.

Esc fecha painéis de itens antes de pausar; durante diálogos abre pausa, não avança fala. F11 é temporário; preferências persistentes de exibição na 10.6. O modo fullscreen não altera resolução física do monitor. A Godot não foi executada neste ambiente. Os testes acima são manuais.
