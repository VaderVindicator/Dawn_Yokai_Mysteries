# Etapa 11.1 — Perfil de desempenho (0.11.0)

Base aprovada pelo jogador: 0.10.0, 24/24 testes, exploração 144 FPS, menor indicação do contador na transição 100 FPS, escurecimento corrigido. 6,94 ms e 10 ms são recíprocos teóricos, não medições de picos. Nenhuma otimização de qualidade ou alteração de narrativa nesta etapa.

## Coleta local

1. Extraia o ZIP em nova pasta, importe project.godot, execute F5 em janela independente (debug). Preserve as preferências usadas na versão aprovada; use Full HD, mesma qualidade, MSAA, VSync e limite. Não altere essas opções no meio de uma comparação. Desative outras gravações/overlays se possível.
2. No menu, pressione F8 para começar. F9 acrescenta um marcador numérico (anote seu significado); F8 novamente encerra e grava. O indicador REC não captura cliques. A coleta acompanha cenas e pausas. Não use F8/F9 durante a captura de remapeamento. O limite é 120.000 intervalos ou 15 min, o que ocorrer primeiro. Pare antes de fechar o jogo: não há gravação contínua ou recuperação da coleta interrompida. A gravação ao terminar pode provocar uma breve pausa fora da amostra.
3. Registre a abertura completa (sem pular), despertar e 15 segundos de exploração por ambiente. Marque com F9 antes de descer as escadas pela primeira vez. Depois de entrar na cozinha, aguarde alguns segundos, suba e desça mais duas vezes. Marque cada passagem. Conclua o café e a saída de Steve; explore por 15 s, retorne ao quarto e saia de casa. Teste também carregar um slot existente e pausar/retomar. Se desejar capturas menores, faça uma sessão por trecho.
4. F8 termina. A saída da Godot mostra [Perfil] e o caminho absoluto da pasta de captura. No Windows normalmente fica em %APPDATA%/Godot/app_userdata/Dawn: Yokai Mysteries/diagnostics (use o caminho impresso, que é o correto). Envie summary.json, monitors.csv e frames.csv; não é necessário compartilhar saves ou preferências. Os arquivos contêm data/hora local e configurações gráficas, não são enviados automaticamente.

## Métricas
- frames.csv: intervalo entre chamadas consecutivas de _process medido pelo relógio monotônico, tempo relativo, cena atual, pausa, marcador e mudança de cena. Inclui custos de espera/sincronização; não é medição isolada da GPU. A mudança de cena atribui o intervalo ao destino e pode incluir trabalho do ambiente anterior.
- monitors.csv: amostragem a cada ~0,5 s, FPS do motor, tempo de processo/física em ms, nós e recursos, memória estática rastreada e memória de vídeo reportada, draw calls, primitivas, tamanho da janela e configurações efetivas. Não equivale à RAM total do processo ou à VRAM de todo o sistema. Zero pode significar indisponibilidade. Alguns monitores têm atualização mais lenta.
- summary.json: estatísticas do conjunto e por cena/pausa, registros de troca de cena. FPS médio = 1000*n/soma dos intervalos; P50/P95/P99 pelo posto mais próximo (ceil(p*n)); maior intervalo e contagem acima de 1000/60 e 1000/30 ms. Não confundir P99 com o menor FPS exibido no HUD. A primeira amostra parcial é descartada. A coleta tem custo próprio pequeno esperado, ainda não medido.

## Checklist local (12 testes)
1. Menu mostra 0.11.0, nova partida e saves da 0.10.0 abrem.
2. Sem F8 o indicador não aparece; jogo permanece normal.
3. F8 inicia coleta no menu e mostra REC; F9 aumenta marcador.
4. A abertura e o despertar mantêm som, diálogos e aparência.
5. Quarto, corredor e cozinha aparecem no registro da sessão.
6. Primeira descida e três travessias registram intervalos e mudanças de cena; não há tela preta programada.
7. Pausa e retomada preservam a sessão e aparecem separadamente no relatório.
8. F8 encerra e imprime o caminho; três arquivos são produzidos.
9. Nova captura cria outra pasta sem apagar a primeira; F9 fora de captura não grava.
10. CSVs e JSON abrem; métricas, resolução e escala correspondem à sessão.
11. Carregar/Salvar, áudio, F11, remapeamento e acessibilidade preservados.
12. Depurador sem novos erros e FPS normal satisfatório com e sem coleta.

## Próxima subetapa
11.2 usará as medições para priorizar otimização: malhas, custo de renderização, shaders e carregamento. Não pressupor gargalo CPU/GPU a partir de FPS isolado; usar também Debugger > Profiler / Visual Profiler da Godot em uma execução separada quando necessário. 11.3 memória/estabilidade; 11.4 exportação Windows; 11.5 testes do executável; 11.6 consolidação/lançamento. Sem execução do motor nesta entrega.
