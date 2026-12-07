# Revisão 0.11.0.1 — Etapa 11.1

Base 0.11.0: 7/12 testes aprovados; 144 FPS na exploração, menor indicação durante transição 81 FPS. F8 interrompia a execução; F9 não marcava; houve erros no depurador sem mensagens anexadas. F8 (parar execução) e F9 (alternar breakpoint) são atalhos do editor. A revisão retira ambos do coletor, sem alterar os comandos do editor.

## Teste rápido antes da sessão longa
1. Extraia o ZIP em outra pasta e importe project.godot. Execute F5 (debug). No topo da janela aparecem três botões: Iniciar diagnóstico, Marcar trecho, Abrir relatórios. Não use F8/F9 para o coletor.
2. Clique em Iniciar diagnóstico. O botão muda para Encerrar e salvar; REC e FPS aparecem. Aguarde 5 s, clique Marcar trecho, aguarde 5 s e confira o marcador 1. Abrir relatórios fica desabilitado durante a gravação.
3. Clique Encerrar e salvar. Confira a mensagem Perfil salvo e o caminho absoluto na Saída (Output) da Godot. Clique Abrir relatórios: abre a última pasta exportada nesta execução; antes de uma exportação, abre a pasta diagnostics.
4. Confira frames.csv, monitors.csv e summary.json. O CSV de quadros tem 6 colunas, o de monitores tem 20; o JSON deve conter overall, by_scene_and_pause, scene_switches e monitor_samples. O marcador deve aparecer no CSV. Repita uma captura curta, conferindo que a pasta anterior foi mantida.
5. Se houver erro, copie as mensagens completas (ou capture a tela) do depurador e a Saída [Perfil]. Se a gravação falhar, Tentar salvar novamente conserva as amostras em memória; não feche o jogo antes de tentar salvar.
6. Com o teste rápido aprovado, siga o percurso da coleta anterior: abertura, quarto, corredor, três travessias das escadas, café e saída de Steve, retorno e saída de casa. Clique Marcar trecho antes das travessias. Use os mesmos ajustes gráficos de 0.10.0. Teste pausa e retomada durante a coleta. Termine pelo botão Encerrar e salvar. Envie os três arquivos da sessão, sem saves ou preferências.

## Observações
- Arquivos ficam em user://diagnostics, não em res://. No Windows, use o botão ou o caminho real impresso; a pasta normalmente está dentro de %APPDATA%/Godot/app_userdata. O nome pode ser normalizado pelo motor.
- O coletor é opcional e disponível em debug. A barra técnica não captura foco de teclado. Abrir o Explorer fica bloqueado durante a coleta para não introduzir oscilações artificiais.
- Limite de 120.000 intervalos ou 15 min. Exportação é feita ao terminar; se o editor interromper o processo abruptamente, dados em memória são perdidos. A tentativa de exportação falha pode deixar arquivos incompletos; use somente os relatórios cuja exportação foi confirmada.
- Métricas, limites e formato dos CSVs foram preservados. A coleta tem custo próprio; não é uma medição isolada da GPU. Os relatórios não são enviados automaticamente.
- Não houve otimização gráfica nesta revisão. Godot não instalada neste ambiente; compilação, aparência, gravação e mensagens do depurador devem ser validadas localmente.
