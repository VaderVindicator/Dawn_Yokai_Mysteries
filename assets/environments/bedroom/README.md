# Quarto de Dawn — revisão 0.3.2
Cena `bedroom_geometry.tscn`, editável no Inspector. A pasta `meshes_031` contém malhas OBJ procedurais próprias (bordas arredondadas e colcha com caimento). Os materiais são recursos Godot; texturas em `assets/textures/bedroom`. A cama, móveis e decoração são nós separados. As colisões são volumes simples e podem ser ajustadas no editor.

Celular, chaves e mochila estão agrupados em `Nightstand/PhoneItem`, `Nightstand/KeysItem` e `Wardrobe/BackpackItem`. O roteiro mantém esses itens no criado-mudo e no guarda-roupa, diferentemente da imagem conceitual. Os pontos em `Interactables` da cena jogável foram reposicionados; ainda não há lógica de coleta. `WallDecor` e os grupos `Decor` são provisórios. A janela principal possui abertura na parede, mas usa uma vista externa ilustrativa; espelho estático. Sem dependências externas.

Layout 0.3.2: cama alargada por transformações das malhas, sem escalar o corpo físico; guarda-roupa ampliado com duas portas separadas e fechadas; mesa reta e estante baixa junto à borda direita. As dimensões dos recursos de colisão são independentes das escalas visuais. O espelho continua estático.
