# Módulos de decoração — 0.3.3
As seis cenas são instanciadas em `bedroom_geometry.tscn`, nas mesmas posições e com os mesmos nomes de nós da versão aprovada. Edite a cena do módulo para alterar apenas seus objetos. Não é necessário refazer a geometria principal.

| Cena | Conteúdo |
|---|---|
| `wall_decor.tscn` | Pôsteres e relógio |
| `bed_decor.tscn` | Livro sobre a cama |
| `wardrobe_decor.tscn` | Caixa sobre o armário |
| `desk_decor.tscn` | Cadernos e porta-lápis |
| `low_rack_decor.tscn` | Livros da estante baixa |
| `bookshelf_decor.tscn` | Planta decorativa |

## Acrescentar um pôster (opcional, não visível por padrão)
1. Importe uma imagem PNG/JPG original ou autorizada em `assets/textures/bedroom/`.
2. Abra `wall_decor.tscn` e instancie `poster_template.tscn` como filho. Renomeie a instância.
3. Posicione e gire o novo quadro. A frente local é +Z: use rotação Y=0 na parede de fundo ou Y=90 na esquerda. Compare os quadros existentes. Evite sobrepor janelas, porta e outros elementos.
4. Abra a instância como cena própria (salve uma cópia), selecione Art e duplique seu material antes de trocar Albedo Texture. Ajuste dimensões do quadro e da arte de acordo com a proporção da imagem.
5. Salve e execute F5. A cena-modelo não está instanciada de fábrica.

## Novos objetos
Crie uma cena Node3D com meshes/GLB, sem colisão se decorativa e pequena. Instancie no módulo correspondente ou adicione um novo módulo sob o móvel. Use coordenadas locais; confira o tamanho da superfície e o enquadramento. Não altere colisões nem grupos PhoneItem, KeysItem e BackpackItem sem revisar a Etapa 5. O catálogo em `data/decoration/bedroom_catalog.json` é documental, não é carregado pelo gameplay.
