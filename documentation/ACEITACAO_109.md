# 0.9.9 — Etapa 10.9: salvamento e carregamento
Base 0.9.8 aprovada: 21/21, 144 FPS, sem observações. Extraia em pasta nova, importe project.godot e execute F5. Os arquivos de usuário permanecem na pasta de dados do mesmo projeto. Não apague seus arquivos de preferências.

## Funcionamento
- Três espaços manuais e um automático em user://saves. Continuar escolhe a maior revisão válida, não a data do relógio. Espaços vazios/inválidos ficam indisponíveis para carregar; sobrescrita manual exige confirmação. Cópia anterior .bak consultada se a principal falhar. Arquivos .tmp não são tratados como partidas. SHA-256 verifica integridade acidental, não é proteção contra adulteração intencional.
- Dados: capítulo, cena, coordenadas, orientação visual, roupa, flags duráveis (inventário e oito objetivos derivados), data local e tempo de sessão residencial sem pausa. Não grava velocidade, animações, câmera exata ou progresso dentro de falas. Sem imagens de miniatura, exclusão de slots ou nuvem.
- Automático: após despertar, chegada segura ao corredor/sala/quarto e café concluído; tela A caminho da escola. Não salva continuamente nem após cada coleta. Nova partida preserva espaços manuais; o automático anterior é substituído no próximo ponto seguro. Carregar uma partida não gera automático imediatamente. A posição é restaurada com pequena folga vertical para reassentar na física.
- Salvar manualmente somente em exploração apoiada no piso, sem diálogo, armário em movimento, passagem ou sequência familiar ativa. Pode carregar outro espaço durante pausa, com confirmação. Nenhuma gravação de história nos laboratórios/abertura. Ao carregar final, retorna à tela de conclusão, sem iniciar novo cenário.
- Preferências de gráficos, áudio e acessibilidade permanecem separadas. Não execute duas instâncias gravando a mesma pasta simultaneamente. Backup não é garantia contra perda de energia ou dano ao disco.

## Checklist local (26 testes)
1. Menu versão 0.9.9, Continuar desabilitado sem arquivo válido (use cópia/backup da pasta de saves para testar sem dados).
2. Carregar mostra três manuais e automático, vazios inicialmente.
3. Nova partida e abertura funcionam.
4. Pausar durante a entrada de Makoto bloqueia salvar.
5. Durante o diálogo do despertar salvar permanece bloqueado.
6. Após despertar, automático aparece no quarto.
7. Salvar no espaço 01 antes de coletar itens funciona.
8. Salvar espaço 02 com uniforme e mochila mantém espaço 01.
9. Coletar celular/chaves e salvar espaço 03 mostra os dados corretos.
10. Cancelar sobrescrita mantém o espaço anterior.
11. Confirmar sobrescrita atualiza o espaço escolhido.
12. Carregar espaço 01 na pausa exige confirmação; cancelar preserva a sessão.
13. Confirmar restaura posição, direção, roupa, itens e objetivos, sem repetir Makoto.
14. Carregar de novo o espaço 03 restaura todos os itens.
15. Ao chegar ao corredor o automático é atualizado após a passagem.
16. Salvar e carregar nas escadas preserva a altura/localização sem cair.
17. Chegada à sala atualiza automático; Steve está presente antes do café.
18. Salvar fica indisponível durante o café e a saída de Steve.
19. Café concluído gera automático; carregar não repete a conversa nem recria Steve.
20. Voltar ao quarto preserva progresso; automático muda de localização.
21. Salvar em local diferente, fechar e abrir jogo, carregar preserva dados.
22. Continuar abre o espaço válido mais recentemente gravado.
23. Sair de casa gera automático na tela final; carregar exibe conclusão.
24. Nova partida conserva manuais; automático só muda no próximo ponto seguro.
25. Em cópia de teste, corromper .json com .bak válido permite recuperar cópia anterior; sem backup válido, o slot fica indisponível e os demais funcionam. Restaure seus arquivos originais depois.
26. Áudio, gráficos/F11, remapeamento, acessibilidade, laboratórios e FPS mantêm funcionamento; depurador sem novos erros.

Auditoria estática em VALIDACAO_099.txt. Godot não disponível neste ambiente. A validação geométrica histórica da saída pode falhar na mesma asserção da revisão 0.9.5.1; a trajetória não foi alterada.
