# Etapa 8.8 — Roteiro de aceitação (0.7.9)

Importar o projeto em pasta nova e utilizar a mesma Godot, resolução e renderizador da versão 0.7.8. Iniciar pelo F5. Não usar F6 para simular uma partida completa, pois o estado em memória depende das transições. Abrir a aba Depurador e observar erros e avisos durante toda a sessão. Cada teste deve ser marcado apenas depois de observado.

## A — Partida completa (recolher todos os itens antes de descer)
1. Menu indica 0.7.9 e abre uma nova partida.
2. Sequência de despertar, despertador e diálogo de Makoto funcionam.
3. Movimento, corrida, câmera e colisões no quarto estão satisfatórios.
4. A porta do quarto exige uniforme escolar e mochila (testar ausência de cada um).
5. Os quatro trajes funcionam; uniforme e mochila aparecem corretamente.
6. Celular e chaves podem ser coletados; inventário e diário refletem os itens.
7. Porta do quarto, corredor, escadas e transições funcionam.
8. A porta principal fica bloqueada antes do café mesmo com todos os itens.
9. Proporções, roupas e posicionamento dos pais estão satisfatórios.
10. Dawn aproxima-se, gira, afasta a cadeira e senta sem saltos ou clipping excessivo.
11. As dez falas originais aparecem na ordem correta; avanço E/Espaço/mouse funciona.
12. Animações de comer, beber e conversar estão satisfatórias.
13. Steve se despede, levanta, caminha e atravessa a porta; ela fecha corretamente.
14. Dawn termina o café, levanta e recupera controle, câmera e colisões.
15. Com todos os requisitos, Dawn sai pela porta e chega à tela de conclusão, com os seis objetivos exibidos.

## B — Nova partida (esquecer itens e retornar)
16. Nova partida limpa os itens, trajes e progresso; pais e despertar reaparecem.
17. Sair do quarto apenas com uniforme e mochila funciona.
18. Após o café, tentativa de saída sem celular e chaves mostra pensamento e bloqueia a porta.
19. Voltar ao quarto, coletar somente celular, descer: falta apenas a chave; porta continua bloqueada.
20. Voltar, coletar chave, descer: itens persistem, café não se repete, Steve não reaparece; saída funciona.
21. Em partida adicional, coletar chave e não celular: após café, pensamento aponta o celular e bloqueia saída. Recolher celular libera saída.

## C — Ferramentas e estabilidade
22. Voltar ao menu pela tela de conclusão e testar os laboratórios F2, F3 e F4 (modelos, roupas, animações e controles).
23. Inventário (I), diário (J), pausa/fechamento (Esc) e reposicionamento (R) funcionam durante exploração livre; não perdem progresso.
24. Depurador sem erros ou avisos, inclusive os dois avisos corrigidos em 0.7.8.
25. FPS satisfatório na mesma configuração; registrar típico e, se possível, mínimo durante quarto, café e saída.

Se houver falha, informar número, passos de reprodução, mensagem do depurador (arquivo e linha), FPS e captura/vídeo quando útil. Não avançar para a Etapa 9 antes de aprovar. A tela final encerra somente a sequência residencial. Não há cenário exterior jogável nem salvamento em disco.
