class_name CatalogoFalas
extends Resource
## Falas de um companheiro (um .tres em res://dados/falas/). Só a lista; quem decide quando falar é o RitmoFalas.

@export var falas: Array[FalaDados] = []


## A fala do gatilho, ou null.
func do_gatilho(gatilho: StringName) -> FalaDados:
	for f in falas:
		if f.gatilho == gatilho:
			return f
	return null
