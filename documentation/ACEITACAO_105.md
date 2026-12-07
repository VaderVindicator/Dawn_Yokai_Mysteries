# Etapa 10.5 — Aceitação da versão 0.9.5
Base: 0.9.4 aprovada (21/21, 144 FPS). Extraia em pasta nova, importe project.godot e execute F5.

## Diálogos
1. Menu 0.9.5 e abertura completa funcionam.
2. Makoto e Dawn têm identificação, retratos e falas originais na entrada de Makoto.
3. Texto aparece progressivamente sem salto de linhas ou cortes.
4. E completa texto parcial sem mudar fala; novo E avança.
5. Espaço e botão apresentam o mesmo comportamento.
6. Após texto completo, um acionamento avança exatamente uma fala.
7. Esc pausa durante a revelação e retomar preserva seu estado.
8. Contador 1/2 e 2/2 do despertar funciona; controle volta após a fala final.
9. Retrato de Dawn acompanha pijama, casual e uniforme (variantes escolares compartilham retrato).
10. Comentários dos objetos e mensagens de requisitos preservam texto e retornos.

## Interações
11. Guarda-roupa lateral mantém as portas e animação visíveis.
12. Botões e foco do guarda-roupa seguem o tema aprovado.
13. Trocar roupa exibe comentário e retorna ao guarda-roupa.
14. Coletar mochila desabilita a opção após comentário e preserva o item.
15. Criado-mudo exibe ícones e coleta celular e chaves uma única vez.
16. Setas/Tab ignoram ações desabilitadas; Enter/mouse funcionam.
17. Esc fecha os painéis e restaura a exploração; I/J funcionam normalmente.

## Família e estabilidade
18. Dez falas do café têm retrato correto, contador e texto original; completar texto não inicia animação seguinte.
19. Comer/beber e saída de Steve continuam nos mesmos momentos.
20. Regras de saída, inventário e diário permanecem corretos; retornar ao quarto não repete eventos.
21. Pausa e laboratórios anteriores funcionam.
22. Depurador sem novos erros/avisos; desempenho e legibilidade satisfatórios em janela inicial/maximizada.

Pendência acordada: resolução/F11 será tratada na Etapa 10.6. Não há dublagem, retratos animados ou salvamento em disco. A auditoria offline não substitui testes na Godot.
