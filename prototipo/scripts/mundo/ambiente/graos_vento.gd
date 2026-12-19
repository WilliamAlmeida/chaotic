class_name GraosVento
extends MultiMeshInstance3D
## Grãos de areia correndo com o vento, baixos e rentes ao chão, em volta do jogador (frente G5, Mar de Dunas): riscos
## de 2 triângulos num MultiMesh só (shaders/mundo_graos_vento.gdshader), bem mais leves que as partículas e sem as
## "tábuas" que elas viram perto da câmera. Só visual.

const SHADER := preload("res://shaders/mundo_graos_vento.gdshader")
## Quantos grãos e o tamanho (m) de cada risco.
const QUANTOS := 140
const COMPRIMENTO := 0.32
const ESPESSURA := 0.018

var alvo: Node3D
var _mat: ShaderMaterial


func _ready() -> void:
	name = "GraosVento"
	top_level = true
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	material_override = _mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = malha()
	mm.instance_count = QUANTOS
	var g := RandomNumberGenerator.new()
	g.seed = 4321
	for i: int in QUANTOS:
		mm.set_instance_transform(i, Transform3D.IDENTITY)
		mm.set_instance_custom_data(i, Color(g.randf(), g.randf(), g.randf(), g.randf_range(5.0, 11.0)))
	multimesh = mm
	var caixa: Vector3 = _mat.get_shader_parameter(&"caixa") if _mat.get_shader_parameter(&"caixa") != null else Vector3(30, 1.6, 30)
	custom_aabb = AABB(-caixa * 0.5 - Vector3(0, 1, 0), caixa + Vector3(0, 3, 0))


func _process(_delta: float) -> void:
	if alvo == null or not is_instance_valid(alvo):
		var n: Node = get_parent()
		while n != null and not (n is Regiao):
			n = n.get_parent()
		alvo = (n as Regiao).explorador if n != null else null
		if alvo == null:
			return
	global_position = alvo.global_position
	_mat.set_shader_parameter(&"origem", global_position)


## Malha de um grão: um risco deitado (X = comprimento, Y = espessura).
static func malha() -> ArrayMesh:
	var v := PackedVector3Array([Vector3(-COMPRIMENTO * 0.5, -ESPESSURA, 0), Vector3(COMPRIMENTO * 0.5, -ESPESSURA * 0.3, 0),
		Vector3(COMPRIMENTO * 0.5, ESPESSURA * 0.3, 0), Vector3(-COMPRIMENTO * 0.5, ESPESSURA, 0)])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m
