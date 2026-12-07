# Relatório técnico consolidado — 1.0.0 Demo
## Aprovações do responsável
| Etapa | Versão | Resultado |
|---|---|---|
| 11.1 | 0.11.0.1 | 15/15, 144 FPS; mínimo observado 100 |
| 11.2 | 0.11.1 | 20/20, 144 FPS; mínimo 130, melhora significativa |
| 11.3 | 0.11.2 | 18/18, 144 FPS; mínimo 130, coleta 12min44s, aprovada com ressalvas |
| 11.4 | 0.11.3 | 20/20, EXE 144 FPS, mínimo 130, 345 MB informados |
| 11.5 | 0.11.4 | 24/24, EXE 144 FPS, mínimo 130, 345 MB; 31 min QA e Release informados; aprovada definitivamente |
| 11.6 | 1.0.0 | Fonte consolidado; exportação e aceitação final pendentes |

## Medições da base 0.11.4
Recalculadas de frames(5–10).csv, monitors(5–10).csv e summary(5–10).json. Seis partes contínuas, 259,086 intervalos e 3,558 amostras, 1801.14 s de parede. FPS médio 143.936, P95 7.279 ms, P99 7.359 ms, maior intervalo 183.242 ms; 3 intervalos >100 ms. Picos estático 106.304 MiB, vídeo 412.168 MiB. Zero órfãos na última amostra. Estes monitores não medem toda a RAM/VRAM do processo.
O jogo permaneceu no quarto após ~3min20s; a coleta não prova estabilidade de ciclos completos repetidos. Sessão Release de 31 min e integridade declaradas pelo testador, sem arquivos independentes de homologação/integridade recebidos. Não houve teste em outro PC. Dados agregados: BASELINE_QA_114.json. Não são resultados da 1.0.0.

## Consolidação
Sem alterações de jogabilidade, caches, áudio, modelos, narrativa, save schema, preferências ou filtros de exportação. Apenas identificação, créditos, ferramentas de distribuição e documentação. Mantidos os registros históricos, incluindo a asserção geométrica antiga da porta (falha conhecida). Requisitos mínimos não homologados; EXE não assinado; direitos/atribuições pendentes de confirmação. Godot/PowerShell não disponíveis no ambiente de preparação. Teste final no computador do responsável é obrigatório.

## Continuidade
Preserve o ZIP-fonte desta edição e a distribuição exportada homologada com hash. Use nova branch/revisão para a expansão escolar, mantendo saves e recursos da demo como referência. Não reexecute geradores antigos sobre malhas aprovadas sem backup e revisão. Nenhuma parte da expansão foi implementada nesta etapa.
