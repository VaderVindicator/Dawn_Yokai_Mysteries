# Etapa 9.4.3 — Jun Song, v0.8.3

Base: 0.8.2 aprovada (16/16 testes, 144 FPS informados pelo jogador). Abra pelo menu F6. O modelo conserva todas as malhas OBJ originais e a cena estática original; o esqueleto, as cópias skinned e os morphs são construídos em tempo de execução. São poses de articulação, não novos ciclos de caminhada/corrida. A história principal e a cinemática de 25 s não foram alteradas.

## Procedimento
- Pressione F5 no editor; no menu selecione Inspecionar Jun Song (F6).
- 1/2: casual/uniforme. 3/4/5/6: calmo/sorrindo/surpreso/pesadelo. N: alternar cor dos olhos independentemente da expressão; B: piscadas automáticas; slider Fechar os olhos: controle manual (desativa auto); Z: rosto; C: comparar; A/D: órbita; R: restaurar; Esc: menu.
- Selecione Braços e punhos, Flexão dos joelhos, Tronco e cabeça. Mova o slider Intensidade da pose de 0 a 1 e de volta a 0; repita para as duas roupas. Examine de frente, perfil e costas, procurando clipping, distorção e deslocamento das juntas.
- Examine cada expressão em close-up. Verifique transições, piscadas, brilho violeta e retorno ao castanho. Mude roupas durante uma pose. Volte à pose neutra e confira a aparência e a escala comparando com Dawn.
- Refaça a história residencial e a montagem de verão; confira os laboratórios anteriores e os avisos do depurador.

## Limitações
Godot não foi executada neste ambiente. O rig é criado em runtime, não um arquivo de autoria Blender. A cabeça acompanha o osso sem deformar o crânio; os morphs atuam nas malhas faciais existentes, não em toda a pele do rosto. Não há rig de dedos, simulação de cabelo/tecido, lip sync ou ciclos completos de movimento nesta versão. O gesto de pesadelo é uma expressão facial; a transformação da criatura permanece reservada a 9.6.
