class_name HologramaMonstro
extends Node3D
## Projetor do pedestal do Desafiar: mostra o monstro do oponente atual como um holograma que gira devagar.
## Instancia a cena da espécie, troca os materiais pelo shader de holograma e encaixa o modelo numa altura
## fixa, qualquer que seja o tamanho da espécie. Sem oponente (ou sem cena), fica o marcador `SemOponente`.

const SHADER_HOLOGRAMA: Shader = preload("res://shaders/salao_holograma.gdshader")

## Cor do holograma.
@export var cor: Color = Color(1.0, 0.36, 0.22, 1.0)
## Altura (m) que o modelo ocupa no pedestal.
@export var altura_alvo: float = 1.7
## Largura (m) máxima do modelo (monstros largos encolhem até caber).
@export var largura_maxima: float = 1.9
## Giro do holograma (graus por segundo).
@export var giro_graus_s: float = 26.0

var _modelo: Node3D
var _material: ShaderMaterial

@onready var _pivo: Node3D = $Pivo
@onready var _sem_oponente: Node3D = $SemOponente


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_material = ShaderMaterial.new()
	_material.shader = SHADER_HOLOGRAMA
	_material.set_shader_parameter(&"cor", cor)


## Mostra o monstro no pedestal; null (ou espécie sem cena) deixa o marcador de "sem oponente".
func mostrar(monstro: MonstroDados) -> void:
	limpar()
	if monstro == null or monstro.cena == null:
		return
	_modelo = monstro.cena.instantiate() as Node3D
	if _modelo == null:
		return
	_pivo.add_child(_modelo)
	for no in _modelo.find_children("*", "MeshInstance3D", true, false):
		var malha := no as MeshInstance3D
		malha.material_override = _material
		malha.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_encaixar()
	_sem_oponente.visible = false


## Tira o monstro e volta ao marcador de "sem oponente".
func limpar() -> void:
	if is_instance_valid(_modelo):
		_pivo.remove_child(_modelo)
		_modelo.queue_free()
	_modelo = null
	_sem_oponente.visible = true


## Há um monstro no pedestal.
func tem_monstro() -> bool:
	return is_instance_valid(_modelo)


func _process(delta: float) -> void:
	_pivo.rotate_y(deg_to_rad(giro_graus_s) * delta)


## Escala e centra o modelo: pés no pedestal, altura_alvo de altura, no máximo largura_maxima de largura.
func _encaixar() -> void:
	var caixa := AABB()
	var primeira := true
	var para_pivo: Transform3D = _pivo.global_transform.affine_inverse()
	for no in _modelo.find_children("*", "MeshInstance3D", true, false):
		var malha := no as MeshInstance3D
		if malha.mesh == null:
			continue
		var local: AABB = (para_pivo * malha.global_transform) * malha.get_aabb()
		caixa = local if primeira else caixa.merge(local)
		primeira = false
	if primeira or caixa.size.y <= 0.001:
		return
	var largura: float = maxf(maxf(caixa.size.x, caixa.size.z), 0.001)
	var fator: float = minf(altura_alvo / caixa.size.y, largura_maxima / largura)
	var centro: Vector3 = caixa.get_center()
	_modelo.scale *= fator
	_modelo.position = (_modelo.position - Vector3(centro.x, caixa.position.y, centro.z)) * fator
