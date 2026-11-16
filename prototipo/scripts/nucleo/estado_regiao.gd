class_name EstadoRegiao
extends Resource
## Estado persistente de uma região ao ser descarregada (caminhos, objetos destruídos, itens).
## Só dados; as criaturas não entram aqui (renascem a cada entrada).

## Ids dos caminhos já abertos.
@export var caminhos_abertos: Array[StringName] = []
## Ids dos objetos destruídos.
@export var destruidos: Array[StringName] = []
## Ids dos itens já coletados.
@export var itens: Array[StringName] = []
