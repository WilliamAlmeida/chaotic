class_name Catalogo
extends Resource
## Lista de todas as cartas do jogo, na ordem em que aparecem no loadout.
## Carta nova: crie o .tres em res://dados/<tipo>/ e adicione aqui.

@export var faccoes: Array[FaccaoDados] = []
@export var monstros: Array[MonstroDados] = []
@export var poderes: Array[PoderDados] = []
@export var equipamentos: Array[EquipamentoDados] = []
@export var canticos: Array[CanticoDados] = []
@export var locais: Array[LocalDados] = []
@export var npcs: Array[NpcDados] = []
## Regiões do mundo de Teralume (BiomaDados), na ordem Bosque, Cinzas, Marés, Rocha, Dunas.
@export var regioes: Array[BiomaDados] = []
## Resources Ajustes* (id = nome do arquivo: combate, mao, scan...).
@export var ajustes: Array[Resource] = []
