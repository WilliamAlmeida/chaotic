class_name Catalogo
extends Resource
## Lista de todas as cartas do jogo, na ordem em que aparecem no loadout.
## Carta nova: crie o .tres em res://dados/<tipo>/ e adicione aqui.

@export var faccoes: Array[FaccaoDados] = []
@export var monstros: Array[MonstroDados] = []
@export var ataques: Array[AtaqueDados] = []
@export var equipamentos: Array[EquipamentoDados] = []
@export var canticos: Array[CanticoDados] = []
@export var locais: Array[LocalDados] = []
