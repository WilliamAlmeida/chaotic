class_name NpcDados
extends Resource
## Oponente da Rede: pasta fixa, um Local e um nível na escada.

@export var nome := ""
@export var aparencia := ""
@export_enum("novato", "duelista", "mestre") var nivel := "novato"
@export var estilo := ""
## Posição na escada (1 = primeiro).
@export var posicao_escada := 1
## Carta escaneada autorada no estado do nível.
@export var monstro: ScanDados
@export var equipamento: EquipamentoDados
@export var deck: Array[PoderDados] = []
## null = Central da Rede.
@export var local: LocalDados

var id: String:
	get:
		return resource_path.get_file().get_basename()
