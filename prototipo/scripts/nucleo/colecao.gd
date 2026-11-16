class_name Colecao
extends Resource
## Coleção do jogador: cartas escaneadas e registros. Só dados.

@export var scans: Array[ScanDados] = []
@export var poderes_registrados: Array[StringName] = []
## Equipamentos que o jogador tem (ids).
@export var equipamentos: Array[StringName] = []
@export var ecos: Array[StringName] = []
@export var locais: Array[StringName] = []
