# Arquitetura técnica — Etapa 3

## Fluxo
Menu principal → SceneRouter.BEDROOM → `scenes/chapter_01/dawn_bedroom.tscn`.
A opção de teste técnico continua apontando para `scenes/technical/technical_room.tscn` (original).

## Módulos
- `scenes/characters/dawn_prototype.tscn`: CharacterBody3D, cápsula de colisão, visual orientável; grupo `player`.
- `scenes/characters/dawn_prototype_model.tscn`: malhas primitivas e pivôs independentes para braços/pernas; frente local +Z. Substituível por um GLB animado na Etapa 6.
- `scripts/player/player_controller.gd`: entrada, deslocamento relativo à câmera, aceleração, gravidade, rotação, move_and_slide, pose e reset.
- `scripts/player/dawn_prototype_model.gd`: ciclos de pose, balanço e transição suave em função da velocidade real.
- `scripts/camera/follow_camera.gd`: câmera ortográfica com deslocamento fixo e foco interpolado, limitado ao quarto. A câmera não gira livremente nem atravessa a geometria durante o seguimento.
- `scripts/player/bedroom_prototype.gd`: integração da cena, spawn, HUD, reset e retorno ao menu; reservado para evoluir às interações.
- `scripts/core`: autoloads GameState, SceneRouter e Narrative.

## Colisões
Camada 1 World: piso, paredes, móveis, barreiras de frente/direita. Camada 2 Player: Dawn (máscara World). Camadas 3 Interactable e 4 NPC reservadas. Tapete visual sem colisão para não prender a cápsula. Escrivaninha com bloqueador invisível para impedir a passagem sob a mesa. Porta sem transição nesta versão.

## Decisões provisórias
Câmera de 8,7 unidades de tamanho ortográfico, inclinação de aproximadamente 35 graus, acompanhamento parcial de 20%, com limites em X/Z. Pijama lilás, olhos castanhos e cabelo escuro/ruivo representados com formas simples. Escala e proporções chibi não são as dimensões realistas da ficha de Dawn. Velocidades, paleta e câmera são ajustáveis. Iluminação de cor constante em vez do céu ausente, luz direcional principal e preenchimento sem sombra.

## Evolução
Etapa 4: detalhar o quarto e móveis; preservar o controlador, os dados e a câmera. Etapa 5: usar o nó Interactables e o grupo player para implementar interação, objetivos e inventário. A narrativa e os diálogos continuam nos JSON originais. Se exportar posteriormente, incluir os JSON no filtro de arquivos não reconhecidos como recursos.

## Revisão 0.2.1
O modelo visual DawnModel/Body agora possui UpperBody com pivô no quadril, Head, braços com Elbow e pernas com Knee. O controlador físico permanece intacto e chama update_pose como antes.

## Etapa 4 — 0.3.0
A cena `dawn_bedroom.tscn` instancia `assets/environments/bedroom/bedroom_geometry.tscn` como `Geometry`. A cena de recursos concentra o cenário, seus StaticBody3D, BoxShape3D e malhas visuais. Todos os móveis e detalhes são editáveis no Inspector. Texturas próprias em `assets/textures/bedroom/`; a estrela é uma malha OBJ fechada. O piso usa uma textura de tábuas e o teclado uma textura de teclas para limitar draw calls. Detalhes pequenos e quads não lançam sombras, mas recebem iluminação conforme o material.

A área permanece 7 × 6 unidades; piso em y=0. Os limites invisíveis de frente/direita permanecem. Porta passou para a parede esquerda (x=-3.40, z=2.04), com recorte na parede, colisor próprio e estante deslocada (z=0.64). Os móveis principais usam colisões simplificadas e o tapete não tem colisor. Não há mudança nos arquivos do controlador de Dawn, do modelo/articulações, da câmera, dos autoloads ou nos cinco JSON narrativos. A luz do quarto mantém os ajustes anteriores. O menu e HUD foram atualizados para 0.3.0.

### Preparação para Etapa 5
`Interactables` contém Marker3D com `metadata/interaction_id` e `metadata/display_name`: bed, wardrobe, backpack, bookshelf, computer, nightstand, phone, keys, door. Os marcadores representam pontos de aproximação no chão, não áreas de detecção. O sistema futuro poderá criar áreas ou testar distância e usar IDs dos JSON existentes. Telefone e chaves compartilham a posição do criado-mudo; mochila e guarda-roupa têm pontos próximos, e a seleção de ações será definida na Etapa 5. A porta ainda está fechada; abrir o caminho exige remover/desativar o colisor da porta e implementar a transição de cena. Os modelos visuais dos itens estão separados na cena para facilitar ocultá-los após a coleta. O espelho é uma textura estilizada e a janela uma paisagem ilustrada, sem reflexo/exterior em tempo real.

## Etapa 4.2 — 0.3.1
Referência aprovada em `referencia/conceito_aprovado.png` (não é recurso de execução). Quarto 8 × 7 unidades, piso y=0. Cama girada 90° ao fundo, criado-mudo junto à cabeceira, guarda-roupa e estante na esquerda, mesa em L e cadeira na frente, estante baixa à direita. Porta fechada na parede esquerda em z=2,32. Geometria e colisões seguem em uma cena independente; 46 novas malhas de borda suavizada e uma colcha OBJ de superfície contínua com textura xadrez. Objetos de coleta agrupados em `PhoneItem`, `KeysItem`, `BackpackItem`. Marcadores em `Interactables` ajustados. Lógica de câmera mantida; os parâmetros exportados na cena foram modificados para acomodar nova planta (offset 9, 12,5, 11; tamanho ortográfico 10,4). Iluminação mais quente com preenchimento na janela e luminária; janela principal com recorte real, vista ilustrada. Sem alteração nos cinco JSON narrativos, no controlador de Dawn ou nas animações. Sem implementação de interações nesta revisão.

## Etapa 4.2 — revisão 0.3.2
Mantém 8 × 7 unidades. As mudanças de layout estão nos nós Bed, Nightstand, Wardrobe, Desk, Chair, LowRack e Rug da cena `bedroom_geometry.tscn`. Os recursos R052 e R085 foram ampliados para a nova cama e guarda-roupa. As portas do guarda-roupa têm malhas independentes; BackpackItem permanece no interior. A mesa agora é reta: Return e CollisionReturn foram removidos. A cena `dawn_bedroom.tscn` atualiza os marcadores, posição inicial e luz do criado-mudo. Não há alterações no controlador físico, câmera ou dados narrativos. Decoração final pendente.

## Etapa 4.3 — 0.3.3
Seis subcenas de decoração instanciadas mantendo os mesmos caminhos e propriedades locais. Catálogo documental, modelo de quadro opcional. Colisões, marcadores, câmera, personagem, iluminação e dados narrativos preservados. Não há editor de decoração em jogo nem novas interações.

## Revisão 0.3.4 — volumes físicos e inclinação adaptativa
Dawn tem duas CollisionShape3D filhas diretas, cápsulas verticais fixas: corpo raio 0,48, altura 1,45; HeadGuard raio 0,60, altura 1,81. O controlador consulta envelopes adicionais de raio 0,63 / 0,68 / 0,74 após o movimento durante a corrida e transição; o modelo limita somente as rotações da cabeça/tronco a fatores 0,4 / 0,6 / 0,8 / 1,0. O envelope maior é uma consulta, não uma colisão ativa. A recuperação da inclinação é gradual; a redução é imediata quando necessária. Velocidades, câmera e articulações dos membros mantidas. BackWall/WindowGuard protege a janela, peitoril e cortinas; caixas de oito móveis/porta corrigidas. Marcadores e spawn ajustados para os volumes novos.


## 0.4.0 — Etapa 5
- `GameState`: estado de sessão, flags de objetivo, roupa selecionada, coleta idempotente, regra de saída (roupa e mochila). Sem persistência em disco.
- `scripts/player/bedroom_prototype.gd`: coordena proximidade dos marcadores, menus, diálogos, coleta, visuais e transição. Agrupa mochila no guarda-roupa e celular/chaves no criado-mudo.
- `scripts/ui/bedroom_hud.gd`: HUD e painéis de escolha, inventário e diário; emite ação escolhida. O jogador fica sem entrada de movimento durante painéis.
- `data/dialogues/bedroom_interactions.json`: comentários adicionais provisórios. `data/dialogues/chapter_01.json`: falas originais.
- `DawnPrototypeModel.apply_outfit`: troca visual de materiais sem modificar rig, medidas ou colisores.
- `hallway.tscn` e `scripts/interaction/hallway_preview.gd`: corredor técnico reversível, sem escada/decoração definitiva. Estado permanece no autoload durante troca de cena.
- Geometria, módulos decorativos, colisores, controlador físico e câmera do quarto preservados byte a byte.

## 0.4.1 — revisão da Etapa 5
`wakeup_sequence.gd` encena atores visuais sem física durante o despertar; o controlador de Dawn original é ocultado e desativado temporariamente. As falas são lidas do mesmo JSON original. `bedroom_hud.gd` possui painel de diálogo inferior e menus de objeto laterais. `bedroom_prototype.gd` coordena a sequência, bloqueio de entrada, animação de armário e progressão. `GameState` continua armazenando wakeup_seen, roupas e itens.

## 0.4.2 — portas e passagem guiada
`DawnAnimatedDoor` (`scripts/interaction/animated_door.gd`) centraliza pivô visual, abertura/fechamento por Tween, gesto de braço, caminhada e piso externo temporário. `wakeup_sequence.gd` reutiliza o componente; quarto e corredor usam flags transitórias `entering_hallway` e `returning_bedroom`. A barreira estática permanece fechada fisicamente enquanto o movimento dirigido pausa a física da personagem; o controle só retorna após fechar a porta. A folha do quarto abre para fora; a do corredor abre para dentro do corredor. A interface e o GameState original continuam sem alterações.
