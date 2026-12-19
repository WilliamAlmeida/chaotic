class_name CabecalhoSecao
extends HBoxContainer
## Título de uma seção do painel Opções: ícone da seção e o nome em caixa alta (ex.: "SOM"). Só apresentação.

## Ícone da seção (biblioteca de ícones).
@export var icone: StringName = &""
## Nome da seção.
@export var texto := "":
	set(v):
		texto = v
		if is_node_ready():
			_rotulo.text = v

@onready var _rotulo: Label = %Texto

var _icone: Icone


func _ready() -> void:
	_rotulo.text = texto
	_icone = Icone.criar(icone, 28)
	_icone.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	add_child(_icone)
	move_child(_icone, 0)


## O ícone da seção (testes).
func icone_no() -> Icone:
	return _icone
