class_name CanticoDados
extends Resource
## Cântico (magia musical): cura, dano ou escudo. Monstro da mesma facção ganha +15%.

@export var nome := ""
@export_multiline var descricao := ""
@export var faccao: FaccaoDados
@export_enum("cura", "dano", "escudo") var tipo := "cura"
@export var valor := 40.0
## Dano: alcance em metros.
@export var alcance := 12.0
## Dano: segundos de atordoamento no alvo.
@export var atordoar := 0.0

var id: String:
	get:
		return resource_path.get_file().get_basename()


func cor() -> Color:
	return faccao.cor if faccao else Color("#b07cff")
