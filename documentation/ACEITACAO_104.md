# Etapa 10.4 — HUD, inventário e diário (0.9.4)

Base 0.9.3 aprovada: 24/24 testes, 144 FPS. Ressalva: F11 não alterou a resolução observada; revisão da exibição adiada a pedido do jogador para 10.6. Nenhuma alteração em WindowDisplay nesta versão.

Extraia em nova pasta e importe `project.godot`. F5 > Nova partida. Realize os testes abaixo no motor (não foram executados pela auditoria estática).

## HUD
1. Menu informa 0.9.4 e a abertura funciona.
2. Cabeçalho exibe capítulo/localização e FPS continua legível.
3. HUD e rodapé são legíveis em janela inicial e maximizada.
4. O texto de interação surge somente ao aproximar-se de um objeto e desaparece ao afastar-se.
5. Os objetivos no quarto indicam uniforme, mochila e saída; celular e chaves aparecem como opcionais no quarto.
6. A troca de uniforme por pijama desfaz o indicador de uniforme.
7. Corredor e sala/cozinha mostram os objetivos da saída de casa.

## Inventário e diário
8. I abre inventário vazio (0/3), com três cartões pendentes.
9. Os ícones, textos e estados são legíveis.
10. Selecionar cada item com mouse ou teclado mostra a descrição correspondente sem coletá-lo.
11. Coletar mochila, celular e chaves atualiza os estados e contador (até 3/3).
12. J abre o diário com os oito objetivos da residência.
13. Os estados e contadores refletem uniforme, itens, quarto, escadas e café.
14. I/J alternam painéis; Esc e Voltar fecham; movimento volta sem alterações no progresso.
15. Painéis ocultam o indicador de interação e objetivos do HUD; diálogos e objetos mantêm suas interfaces aprovadas.

## Continuidade
16. Uniforme e mochila são obrigatórios para sair do quarto; celular e chaves podem ficar para depois.
17. Café, uniforme, mochila, celular e chaves continuam obrigatórios para sair de casa.
18. Voltar ao quarto mantém itens e eventos já realizados.
19. Pausa e retomada mantêm estado; Esc fecha os painéis antes de abrir pausa.
20. Laboratórios e cinemática continuam funcionando.
21. Depurador sem novos erros/avisos e FPS satisfatório.

O inventário é somente informativo, sem arrastar, usar, descartar, equipar ou salvar itens. A coleta continua nas interações originais. O diário é derivado das flags existentes, não um novo sistema de objetivos. F11 ainda pendente de avaliação na etapa gráfica 10.6.
