class_name EquipamentoDados
extends Resource
## Carta de Equipamento: bônus de atributos, elemento extra e o modelo preso ao monstro.

@export var nome := ""
@export_multiline var descricao := ""
## Cena do modelo (res://cenas/equipamentos/<id>.tscn).
@export var cena: PackedScene
## Ícone da carta (espada, escudo ou amuleto).
@export_enum("espada", "escudo", "amuleto") var modelo := "espada"
## Encaixe do ModeloMonstro onde o equipamento é preso.
@export_enum("mao_dir", "mao_esq", "peito") var encaixe := "mao_dir"
@export var cor := Color("#cccccc")
@export var bonus_atributos: Dictionary[String, int] = {}
@export var elemento := ""

var id: String:
	get:
		return resource_path.get_file().get_basename()
