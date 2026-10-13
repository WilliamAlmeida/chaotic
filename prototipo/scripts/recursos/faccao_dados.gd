class_name FaccaoDados
extends Resource
## Uma das facções de Teralume: paleta da interface e marca usada nos emblemas.

@export var nome := ""
@export var lema := ""
@export var cor := Color("#8a97ab")
@export var cor_escura := Color("#1e2936")
@export var cor_clara := Color("#dfe6f0")
## Símbolo desenhado nos emblemas (chamas, onda, colmeia, sol).
@export_enum("chamas", "onda", "colmeia", "sol") var marca := "chamas"

var id: String:
	get:
		return resource_path.get_file().get_basename()
