# Etapa 9.4.4 — Aceitação local de Jun Song (0.8.4)

Extraia o ZIP em pasta nova, importe project.godot na mesma versão da Godot usada na aprovação de 0.8.3 e execute F5. No menu, abra Inspecionar Jun Song (F6). Selecione os clipes no painel inferior. Use Espaço para pausar/retomar o corpo; H oculta/exibe interface, permitindo inspecionar os pés. Expressões e piscadas são independentes da pausa corporal. A/D gira a câmera. Teste os clipes em ambas as roupas; use 25% e perfil para avaliar joelhos, braços e punhos. O seletor de pose manual interrompe a reprodução. R restaura o estado inicial. Em modo sem repetição, o clipe para no final; Reproduzir volta ao início.

## Animações
- [ ] Repouso mantém aparência e postura naturais.
- [ ] Caminhada alterna braços e pernas de modo satisfatório.
- [ ] Corrida tem ritmo e amplitude satisfatórios.
- [ ] Pés e joelhos não apresentam deslocamentos/deformações excessivos.
- [ ] Conversa apresenta gestos de mão e cabeça satisfatórios.
- [ ] Aceno está satisfatório.
- [ ] Oferecer a mão está satisfatório.
- [ ] Aproximação e retorno à postura inicial estão satisfatórios.
- [ ] As duas vestimentas acompanham os movimentos sem clipping excessivo.
- [ ] Expressões, piscadas e olhos roxos continuam funcionando durante os movimentos.

## Laboratório
- [ ] Projeto inicia na versão 0.8.4 e o menu F6 funciona.
- [ ] Seletor de clipes e botão Rever funcionam.
- [ ] Espaço e o botão Pausar/Reproduzir funcionam.
- [ ] Barra de tempo e avanço de 1/60 s funcionam.
- [ ] Velocidades 100%, 50% e 25% funcionam.
- [ ] Repetir e execução única funcionam.
- [ ] H oculta/exibe a interface; câmera e comparação com Dawn permanecem satisfatórias.
- [ ] Pose manual interrompe o clipe; R restaura a inspeção.

## Regressão
- [ ] Montagem de verão de 25 segundos permanece intacta.
- [ ] História principal e laboratórios anteriores funcionam.
- [ ] Depurador não apresenta erros ou avisos novos.
- [ ] Desempenho permanece satisfatório.

As animações são individuais, em posição fixa, sem contato sincronizado com Dawn, sem articulação dos dedos, sem sincronização labial. Não há teste de execução automatizado da Godot neste pacote.
