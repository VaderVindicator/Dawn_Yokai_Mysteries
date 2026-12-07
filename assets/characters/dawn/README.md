# Dawn — Etapa 6 / 0.5.0

Modelo 3D procedural articulado, com malhas OBJ de cabelo, roupas e sapatos e materiais editáveis no Godot. Cena: `res://scenes/characters/dawn_final_model.tscn`. Frente local +Z. Os pivôs e o controlador da versão 0.4.2 são mantidos, incluindo colisores e caminhos de animação.

Conceito aprovado: `docs/reference/dawn_concept_approved.png`. Presilha de caveira com bandana vermelha permanece visível com todas as roupas. O modelo é uma interpretação geométrica do conceito, não uma reconstrução exata da ilustração, e não possui rig esquelético/deformação de pele.

Pijama lilás, uniforme marinheiro azul-marinho e roupa casual (camiseta clara, shorts jeans e tênis). O cardigan da versão anterior permanece como variante de uniforme. A roupa casual e o pijama não satisfazem o objetivo escolar. Modelo provisório de Makoto permanece intacto na cena antiga.

O cabelo usa textura de degradê com UV vertical. Grupos Outfit_* alternam visibilidade por roupa. Os olhos fechados são nós visuais independentes para a sequência de despertar.

Inspeção: abra `res://scenes/characters/dawn_model_preview.tscn` no editor e pressione F6. A/D ou setas giram a câmera, 1–4 trocam roupas, Espaço alterna repouso/caminhada/corrida. F5 executa a história normalmente.

O gerador de geometria está em `docs/tools/generate_dawn_meshes.py` (Python com NumPy, SciPy, trimesh e Pillow). Não é necessário executá-lo para jogar. As malhas OBJ já são incluídas.


## Revisão 0.5.1
Malhas faciais curvas e tecidos contínuos. `flex_fabric.gdshader` acompanha a rotação dos joelhos e cotovelos nos modelos de Dawn; Makoto mantém o rig original. Gerador em `docs/tools/generate_dawn_meshes.py`. A imagem conceitual permanece a meta visual; avaliar acabamento em jogo.

## Revisão 0.5.2
As malhas `flex_pants_leg052.obj`, `trouser_leg052.obj` e `shoe_leg052.obj` incorporam a escala Y 1,125 dos membros inferiores, com normais corrigidas pela inversa da escala. O gerador anterior é um registro da revisão 0.5.1; executá-lo diretamente recria as geometrias e a cena antigas, portanto não deve ser usado para sobrescrever esta revisão sem reaplicar a conversão.
