class_name Montagem
extends Resource
## Loadout salvo: espécie escaneada, equipamento, cântico e poderes, só por id/dados.

@export var nome: String = ""
## Scan usado como monstro (cópia).
@export var scan: ScanDados
@export var equipamento_id: StringName = &""
@export var cantico_id: StringName = &""
@export var poderes: Array[StringName] = []
