# Dawn: Yokai Mysteries — 1.0.0 Demo
Etapa 11.6: fonte consolidado a partir da 0.11.4 definitivamente aprovada. Exportação e publicação ainda dependem de validação local e confirmação dos direitos. Nenhum EXE neste ZIP.

- Exportação: `documentation/EXPORTACAO_116.md`
- Aceitação final: `documentation/ACEITACAO_116.md`
- Registro de publicação: `documentation/REGISTRO_PUBLICACAO_100.md`
- Relatório técnico: `documentation/RELATORIO_TECNICO_100.md`
- Inventário e revisão de direitos: `documentation/INVENTARIO_DIREITOS_100.csv` e `documentation/REVISAO_DIREITOS_100.md`
- Documentação de jogadores: `distribution/`
- Formulário e verificação: `tools/windows/`

## Histórico (registros preservados)
# Atualização 0.11.4 — Etapa 11.5: homologação do executável
Base 0.11.3 aprovada pelo testador: 20/20, 144 FPS, mínimo observado 130 FPS, distribuição informada 345 MB. Sem mudanças na jogabilidade. Perfis Demo e QA preservados. Roteiro em `documentation/ACEITACAO_115.md`, formulário offline em `tools/windows/Testes-Demo.html`, verificador de distribuição em `tools/windows/verificar_distribuicao.py`. Exportação e execução da 0.11.4 pendentes; estabilidade prolongada, outros computadores e direitos/licenças ainda não homologados.

# Atualização 0.11.3 — Etapa 11.4: exportação Windows
Perfis Demo release e QA debug, ícone Windows, filtros de recursos técnicos, documentação e script PowerShell. O ZIP contém projeto-fonte preparado, não executável compilado. Siga `documentation/EXPORTACAO_114.md`; validação em `documentation/ACEITACAO_114.md`. Direitos/licenças e estabilidade de 30–60 min pendentes antes de publicar.

# Atualização 0.11.2 — Etapa 11.3: memória e estabilidade
Base aprovada 0.11.1. Ciclo de vida explícito de caches por cena, descarte seletivo em lotes, classificação de malhas fora do laço de vértices, coleta longa opcional em partes e novas métricas de memória. Sem redução visual intencional nem alterações nos saves. Ver documentation/ACEITACAO_113.md. Godot indisponível neste ambiente; resultados reais exigem testes locais.

# Atualização 0.11.1 — Etapa 11.2: otimização seletiva
Base aprovada 0.11.0.1. Abertura em 21 passos de preparação, pré-carga antecipada de cenas, reaproveitamento de geometria idêntica, arrays de skinning pré-dimensionados, cache de Jun e grade de rotas da cozinha reutilizável. Novos tempos de operações no summary.json; CSVs e saves compatíveis. Sem redução visual intencional. Roteiro e metas em documentation/ACEITACAO_112.md. Godot indisponível neste ambiente; resultados de desempenho e compilação exigem testes locais.

## Histórico anterior
# Atualização 0.11.0.1 — Etapa 11.1: revisão do diagnóstico
Base 0.11.0: 7/12 testes, 144 FPS na exploração e mínimo informado de 81 FPS nas transições. F8/F9 removidos do coletor por conflito com o editor. Barra de botões no topo em debug: Iniciar diagnóstico, Marcar trecho, Encerrar e salvar, Abrir relatórios. Relatórios em user://diagnostics. A pasta real é informada na Saída da Godot. Se falhar a exportação, Tentar salvar novamente conserva os dados em memória enquanto o jogo estiver aberto. Nenhuma alteração nos modelos, saves, configurações ou transições. Ver documentation/ACEITACAO_111_REVISAO.md. Sem execução da Godot neste ambiente.
