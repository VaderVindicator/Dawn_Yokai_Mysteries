# Etapa 10.6 — Configurações gráficas (0.9.6)
Base: revisão 0.9.5.1 aprovada, 23/23 testes, 144 FPS. O número interno 0.9.5 da revisão anterior foi regularizado.

## Exibição e F11
Pare a execução na Godot. Na aba Game/Jogo, abra o menu da barra de jogo e desmarque **Embed Game on Next Play** (incorporar jogo na próxima execução). Uma janela flutuante ainda pode ser incorporada. Execute com F5 e clique na janela independente antes de usar F11. Veja https://docs.godotengine.org/en/stable/tutorials/editor/game_embedding.html.

Menu principal > Configurações > Gráficos (também disponível no menu de pausa). A tela exibe o tamanho informado pelo sistema de janelas da Godot, a resolução do monitor atual, a área útil, o FPS e o modo. A referência de layout continua 1920 × 1080 com aspecto 16:9. O modo janela oferece tamanhos 16:9 que cabem na área útil com margem para decoração; 1920 × 1080 pode não aparecer como janela em monitor Full HD. Tela cheia sem bordas e exclusiva usam a resolução do desktop; não alteram o modo de vídeo do monitor. O F11 alterna temporariamente sem gravar no disco. A preferência confirmada e o modo temporário podem diferir; a linha de diagnóstico mostra o modo real reportado. Se o jogo estiver incorporado (quando detectável), os controles de modo/resolução ficam desabilitados e F11 apresenta orientação. Se a incorporação não for detectada, ainda pode impedir a troca; teste em janela independente. DPI, driver e sistema podem influenciar os números e modos disponíveis.

## Opções
Qualidade 3D: escala 65%, 85%, 100%; UI preservada. Sombras: atlas reduzido para baixa/média, tamanho original em alta. MSAA off/2x/4x/8x. FPS ilimitado/30/60/120/144/165/240; VSync ligado/desligado. Limite de FPS é teto, não garantia; VSync pode limitar pelo monitor. Renderer Forward Plus preservado. Padrões: janela 1280 × 720 quando compatível, 100%, sombras originais, MSAA 2x, ilimitado, VSync ligado. Aplicar testa por 15 segundos; Manter e salvar grava `user://graphics.cfg`; Reverter, Esc ou tempo esgotado restauram estado anterior. Foco inicial em Reverter; F11 bloqueado na confirmação. Se tamanho/modo solicitado não for confirmado pelo motor, o menu reverte em vez de gravar. Restaurar padrões prepara opções sem aplicar; Cancelar alterações/Voltar descarta rascunho. Preferências não são saves de história. Áudio, controles e partidas continuam para próximas etapas.

## Testes locais
1. Abrir gráficos do menu principal e da pausa; conferir diagnóstico e textos.
2. Testar janela independente, F11 ida/volta e restauração de janela maximizada.
3. Testar tamanhos disponíveis, tela cheia sem bordas e exclusiva; conferir dimensões reportadas e proporções.
4. Confirmar uma mudança, cancelar outra, deixar 15 s expirar; verificar que nada não confirmado persiste.
5. Testar qualidade, sombras, MSAA, FPS e VSync; restaurar padrão e confirmar.
6. Encerrar e iniciar; conferir preferências. Iniciar nova partida e pular/assistir abertura; testar pausa e retomada sem perda de estado.
7. Verificar Makoto definitiva, ícones das roupas, travessias da porta, HUD, diálogos, inventário e laboratórios.
8. Conferir depurador e FPS. Se tela cheia ainda não funcionar, registrar modo de execução, resolução do monitor, janela real reportada e mensagem F11.

## Limites da auditoria
Godot não instalada no ambiente de preparação. Testes de fonte e modelo lógico não demonstram execução do GDScript, renderização, dimensões físicas, desempenho ou funcionamento do driver. A regressão histórica `validate_house_exit_077.py` falha na mesma asserção geométrica tanto na base 0.9.5.1 aprovada quanto nesta versão; as rotas corrigidas pelo usuário foram preservadas byte a byte. As outras cinco rotinas históricas passaram nas duas versões. Não se afirma ausência de clipping a partir da auditoria.
