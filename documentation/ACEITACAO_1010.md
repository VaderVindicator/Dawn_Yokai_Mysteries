# Etapa 10.10 — 0.10.0 — roteiro de integração
Base 0.9.9 aprovada: 26/26, 144 FPS. Relato: escurecimento rápido e queda de FPS na passagem escadas → sala/cozinha. Vídeo ainda não recebido.

## Transição e diagnóstico
1. Nova partida: sair do quarto e descer as escadas pela primeira vez; não deve existir o fade escuro programado das escadas.
2. Verificar se a chegada ocorre no ponto e orientação originais, sem queda nem travamento.
3. Subir de volta ao corredor: sem fade programado; posição original na base da escada.
4. Repetir a ida/volta três vezes, sem pausar durante a medição; verificar câmera, luzes, personagens e FPS.
5. Conferir na saída da Godot as linhas [Escadas]: espera_ms, cache, cena_pronta_ms, maior_intervalo_ms (120 quadros); comparar a primeira passagem com as seguintes. Os valores são intervalos de processamento, não medição GPU isolada.
6. Se aparecer Preparando ambiente…, o cenário de origem deve permanecer visível até a carga terminar.
7. Se houver espera, pausar e retomar sem troca de cena durante a pausa.
8. Observar se há alteração nas malhas/vestimentas de Dawn, Makoto e Steve depois de repetir as passagens; cada ator deve conservar pose própria.

## Integração
9. Nova partida, abertura de 66 s, pausa, mute, pular e despertar normais.
10. Guardar roupa, ícones, foco, comentários e retratos corretos.
11. Inventário/diário e requisitos de saída do quarto corretos.
12. Pausar durante diálogo, café e caminhada; retomar sem avanço indevido.
13. Antes do café, Makoto e Steve presentes; falas, comida, bebida, saída de Steve normais.
14. Depois do café, retornar ao quarto e à cozinha; não repetir o café nem recriar Steve.
15. Sair de casa com todos os requisitos; tela de conclusão e reinício corretos.
16. Carregar salvamentos 0.9.9 existentes, sem alteração do schema.
17. Gravar manualmente nos três espaços, cancelar/confirmar sobrescrita, carregar posição e orientação.
18. Automático atualizado nas chegadas e café; carregar não o substitui imediatamente.
19. Salvar indisponível durante sequências e durante espera da transição.
20. F11, resolução Full HD, modos de janela, confirmação e reversão gráfica corretos.
21. Áudio independente, percentuais horizontais, botões e persistência corretos.
22. Remapeamento, conflitos, texto 130%, falas instantâneas e transições reduzidas corretos.
23. Laboratórios de Dawn, família, café, Jun, criatura e abertura funcionam.
24. Sem erros novos no depurador; comparar FPS de exploração e quedas nas transições.

## Limites
Removido somente o fade das escadas; as transições narrativas das portas e abertura não foram alteradas. Pré-carga de PackedScene não antecipa toda a instanciação nem compilação de shaders. Cache limitado de malhas usa os mesmos parâmetros exatos de bake; cada ator recebe Skeleton, Skin e pose próprios. Primeiro uso ainda pode ter custo. Sem execução Godot/GPU neste ambiente. A asserção histórica de distância da porta (077) já falhava na base; geometria e trajetórias não foram alteradas. Guardar vídeo e saída [Escadas] caso ainda haja queda expressiva.
