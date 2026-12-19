class_name TabelaEnfeites
extends Resource
## Camadas de enfeites de uma região do mundo (res://dados/enfeites/<regiao>.tres), montadas em ordem por
## EnfeitesTeralume. A ordem importa: cada enfeite com colisão ocupa o lugar para os das camadas seguintes.

## Região (id de Dados.regiao) das camadas: escolhe o peso de região e a cor da sombra.
@export var regiao: StringName = &""
@export var camadas: Array[CamadaEnfeite] = []
