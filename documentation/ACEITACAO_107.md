# Etapa 10.7 — Validação local 0.9.7

Base aprovada: 0.9.6, 27/27 testes, 144 FPS, F11 e tela cheia funcionando em monitor 1920×1080. Extraia em pasta nova. F5 > Configurações > Áudio. Use janela independente para testar tela cheia. Não altere graphics.cfg para testar áudio.

1. Menu mostra 0.9.7; Áudio abre no menu principal.
2. Navegação por teclado e mouse, foco, percentuais e layout legíveis.
3. Testar música toca trecho romântico; Parar teste interrompe.
4. Testar efeitos toca despertador; Parar teste interrompe.
5. Volume geral 0 silencia os dois testes, 100 restaura.
6. Música 0 silencia apenas música; efeito permanece audível.
7. Efeitos 0 silencia apenas efeito; música permanece audível.
8. Alterações de volume intermediárias são graduais.
9. Cancelar ou Esc restaura os valores gravados; teste não vaza ao menu.
10. Restaurar padrões prepara 100/100/100; Aplicar grava.
11. Aplicar e salvar conserva valores após sair da tela e reiniciar jogo.
12. Preferências gráficas e F11 preservados.
13. Abertura completa com 100/100/100 mantém mix, cortes e duração de 66 s.
14. Música 0 mantém vento, batimentos, despertador; alarme cessa no instante aprovado.
15. Efeitos 0 mantém música e silencia alarme.
16. M ou Som alterna ambas as faixas sem alterar preferências.
17. Pausa, retomada e cancelamento de pular mantêm sincronismo.
18. Pular abertura não deixa som residual.
19. Laboratório permite busca, velocidade e reinício com ambas as faixas sincronizadas.
20. Áudio no menu de pausa permite testar e salvar mantendo partida congelada.
21. Retomar preserva progresso; alterações aplicadas persistem entre cenas.
22. Makoto, ícones, passagem pela porta e demais sistemas continuam aprovados.
23. Depurador sem novos erros/avisos e desempenho satisfatório.

As duas faixas partem do mesmo instante no mesmo quadro; sincronismo real depende do motor/driver. Sons de exploração não foram criados nesta etapa. O teste histórico geométrico da porta já falhava na base aprovada, e foi mantido sem alterações. Não há execução de Godot neste ambiente.
