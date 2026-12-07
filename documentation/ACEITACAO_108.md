# Etapa 10.8 — Aceitação 0.9.8
Base 0.9.7.1, correção de áudio validada. Extraia o ZIP em pasta nova e abra project.godot. Use F5 e Configurações > Controles e acessibilidade. Os padrões mantêm os controles anteriores. Os atalhos são físicos (layout de referência QWERTY); letras A–Z e números 0–9; Shift reservado para correr, Espaço para diálogo. Esc, F11, setas e teclas de navegação permanecem fixos. Os controles próprios da abertura e dos laboratórios não são remapeados. Para trocar duas teclas, atribua uma tecla livre temporariamente. Ao salvar, os comandos passam a valer imediatamente. O aumento de fonte é localizado nos textos de leitura da residência, não no editor ou em todas as telas. A redução de efeitos desativa o fade de páginas do menu principal, não transições narrativas.

## Testes locais
1. Menu identifica versão 0.9.8 e abre as duas abas.
2. Todas as dez teclas padrão correspondem à versão anterior; setas movem Dawn.
3. Selecione Interagir e pressione F: o botão passa a mostrar F; antes de salvar, a alteração não é efetiva.
4. Tente atribuir F ao inventário: conflito é recusado sem alterar o comando.
5. Tente Esc (cancela captura), Tab, Enter, setas ou F11 (reservados); combinações Ctrl/Alt/Meta e Shift+letra são recusadas.
6. Remapeie deslocamento e corrida para teclas livres; salvar ativa o mapeamento e setas permanecem disponíveis.
7. Dicas de interação e rodapé usam as novas teclas nos três ambientes.
8. Remapeie inventário, diário, avançar fala e repor posição; valide que os comandos anteriores deixam de executar as ações remapeadas.
9. Esc e F11 continuam funcionando fora da captura; menus por mouse e teclado.
10. Cancelar / Voltar ou Esc descarta alterações não salvas.
11. Restaurar padrões prepara os valores; salvar efetiva a restauração.
12. Fechar e reabrir preserva configurações confirmadas.
13. Painel e rolagem funcionam no menu principal e durante pausa, em janela e tela cheia; botões inferiores visíveis.
14. 100/115/130% alteram os textos de leitura; confira HUD, diálogos, guarda-roupa, criado-mudo, inventário e diário sem cortes.
15. 24, 48 e 80 caracteres/s alteram a velocidade de revelação; pausa preserva progresso.
16. Exibição instantânea mostra a fala inteira, sem avançar automaticamente.
17. Salvar acessibilidade durante pausa de uma fala não reinicia ou avança a conversa; retomar preserva sessão.
18. Redução de efeitos elimina fade de páginas do menu principal sem afetar cinemática e portas.
19. Áudio mantém percentuais horizontais, sliders, botões e preferências; gráficos e F11 funcionam.
20. Makoto, diálogos do café, ícones, saídas de Steve/Dawn e os oito objetivos permanecem corretos.
21. Laboratórios e abertura conservam seus comandos próprios; nenhum erro novo e FPS satisfatório.

## Auditoria
Análise estática e modelos lógicos, não execução da Godot. A asserção geométrica histórica da porta principal já falhava na base aprovada; nenhuma trajetória foi alterada nesta etapa.
