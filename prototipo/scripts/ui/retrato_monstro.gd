class_name RetratoMonstro
extends SubViewport
## Renderiza a cena de um monstro (com o mesmo cel shading da luta) numa textura,
## usada como "arte" das cartas e como retrato na HUD (cena retrato_monstro.tscn).

## "corpo" (carta) ou "rosto" (HUD).
@export_enum("corpo", "rosto") var enquadramento := "corpo"
@export var balancar := true

var monstro: MonstroDados

var _t := 0.0

@onready var _pivo: Node3D = $Pivo
@onready var _camera: Camera3D = $Camera


func definir(novo: MonstroDados) -> void:
	if novo == monstro and is_node_ready() and _pivo.get_child_count() > 0:
		return
	monstro = novo
	if not is_node_ready():
		return
	for filho in _pivo.get_children():
		_pivo.remove_child(filho)
		filho.queue_free()
	var modelo: ModeloMonstro = monstro.cena.instantiate()
	modelo.escala_base = monstro.escala
	_pivo.add_child(modelo)
	var e := monstro.escala
	var foco := Vector3(0, 1.15 * e, 0)
	var distancia := 5.0 * e
	if enquadramento == "rosto":
		foco = Vector3(0, 1.55 * e, 0)
		distancia = 2.6 * e
	distancia *= modelo.distancia_retrato
	foco.y *= modelo.altura_retrato
	_camera.position = Vector3(0.9 * e, foco.y + 0.35 * e, -distancia)
	_camera.look_at(foco, Vector3.UP)


func _ready() -> void:
	if monstro:
		definir(monstro)


func _process(delta: float) -> void:
	if balancar:
		_t += delta
		_pivo.rotation.y = sin(_t * 0.7) * 0.45
