# Aprovação — Etapa 9.7 / versão 0.8.9
Base: 0.8.8 aprovada, 20/20 testes, 144 FPS informados.

F5 > Laboratório da abertura — cinemática completa. Selecione os planos 10, 11 e 12, depois reproduza tudo em velocidade normal. Utilize H para ocultar a interface, 25% e +1 quadro para inspeção. Marque somente o que conferiu.

## Despertar e retorno ao sono
- [ ] O menu mostra a versão 0.8.9 e o laboratório inicia.
- [ ] Os primeiros 50 segundos permanecem satisfatórios.
- [ ] O corte do pesadelo para o quarto está satisfatório.
- [ ] Dawn utiliza o modelo e o pijama aprovados; o quarto mantém sua aparência.
- [ ] A passagem da posição deitada para sentada está satisfatória.
- [ ] Os movimentos de susto, cabeça e respiração estão satisfatórios.
- [ ] O retorno à posição deitada e o fechamento dos olhos estão satisfatórios.
## Madrugada e manhã
- [ ] A transição gradual da iluminação está satisfatória.
- [ ] O enquadramento da cama e da janela está satisfatório.
- [ ] O despertador toca no início do plano 12.
- [ ] O alcance da mão e a pressão do botão estão satisfatórios.
- [ ] O alarme para no momento do acionamento.
- [ ] Dawn retorna ao travesseiro acordada, sem clipping excessivo.
- [ ] O escurecimento aos 66 segundos está satisfatório.
## Reprodução e estabilidade
- [ ] Seleção dos 12 planos e busca direta/inversa funcionam, sem misturar cenários ou luzes.
- [ ] Pausa, reinício, avanço de quadro, velocidades e som funcionam.
- [ ] Ocultar interface e confirmação de saída funcionam.
- [ ] A história principal e a sequência de Makoto continuam independentes e intactas.
- [ ] Os laboratórios anteriores continuam funcionando.
- [ ] O depurador não apresenta erros ou novos avisos.
- [ ] O desempenho permanece satisfatório.

FPS: ______
Observações: ______

Limitações: não houve execução na Godot; a trajetória é procedural, sem simulação de tecido nem contato preciso dos dedos. O quarto é uma instância independente; a aparência da janela noturna é obtida por modulação de cor, não por nova textura de céu. A fala de Makoto não foi duplicada na cinemática; a conexão será feita na etapa 9.8. A posição final de Dawn é deitada com olhos abertos; a sequência de despertar existente permanece inalterada. O relógio não exibe novo horário numérico.
