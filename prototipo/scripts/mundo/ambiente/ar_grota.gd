class_name ArGrota
extends RefCounted
## O ar da Grota Velha (frente H4): poeira fina que flutua devagar e brilha na luz (um MultiMesh, uma chamada de
## desenho, o movimento todo no shader mundo_poeira_grota) e a névoa baixa em duas camadas rentes ao chão (uma malha,
## shader mundo_nevoa_grota), mais rala perto da câmera e das bordas. Só visual, sem processamento por quadro.

const SHADER_POEIRA := preload("res://shaders/mundo_poeira_grota.gdshader")
const SHADER_NEVOA := preload("res://shaders/mundo_nevoa_grota.gdshader")
## Raio (m do centro) e altura (m acima do chão) do volume da poeira.
const RAIO_POEIRA := 8.6
const ALTO_POEIRA := 6.0
## Altura (m acima do chão) das duas camadas de névoa.
const CAMADAS_NEVOA := [0.2, 0.55]

var _p: PlantaGrota
var _ap: AparenciaGrota
var _g := RandomNumberGenerator.new()


func _init(planta: PlantaGrota, aparencia: AparenciaGrota) -> void:
	_p = planta
	_ap = aparencia
	_g.seed = 6619


## Nó da poeira (MultiMeshInstance3D em coordenadas do mundo).
func poeira() -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = _quadrado()
	mm.instance_count = _ap.n_poeira
	var chao_medio := _p.chao(_p.centro.x, _p.centro.y)
	for i: int in _ap.n_poeira:
		var a := _g.randf() * TAU
		var r := sqrt(_g.randf()) * RAIO_POEIRA
		var q := _p.ponto(a, r)
		var y := _p.chao(q.x, q.y) + _g.randf_range(0.3, ALTO_POEIRA) * (0.4 + 0.6 * _g.randf())
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(q.x, y, q.y)))
		# Semente, velocidade, tamanho e fase do brilho.
		mm.set_instance_custom_data(i, Color(_g.randf(), _g.randf_range(0.5, 1.0), _g.randf_range(0.6, 1.0), _g.randf()))
	var no := MultiMeshInstance3D.new()
	no.name = "Poeira"
	no.multimesh = mm
	var mat := ShaderMaterial.new()
	mat.shader = SHADER_POEIRA
	mat.set_shader_parameter(&"cor", _ap.cor_poeira)
	no.material_override = mat
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	no.custom_aabb = AABB(Vector3(_p.centro.x - RAIO_POEIRA - 2.0, chao_medio - 3.0, _p.centro.y - RAIO_POEIRA - 2.0),
			Vector3(RAIO_POEIRA * 2.0 + 4.0, ALTO_POEIRA + 6.0, RAIO_POEIRA * 2.0 + 4.0))
	no.visibility_range_end = 55.0
	return no


## Nó da névoa baixa.
func nevoa() -> MeshInstance3D:
	var v := PackedVector3Array()
	var normais := PackedVector3Array()
	var cores := PackedColorArray()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	var fatias := 64
	var r0 := 1.5
	var r1 := 9.2
	var aneis := 12
	for camada: int in CAMADAS_NEVOA.size():
		var base := v.size()
		for k: int in aneis + 1:
			var r := lerpf(r0, r1, float(k) / aneis)
			for i: int in fatias:
				var a := TAU * i / fatias
				var q := _p.ponto(a, r)
				v.append(Vector3(q.x, _p.chao(q.x, q.y) + float(CAMADAS_NEVOA[camada]), q.y))
				normais.append(Vector3.UP)
				var m := smoothstep(r0, r0 + 2.0, r) * (1.0 - smoothstep(r1 - 1.0, r1, r))
				cores.append(Color(1, 1, 1, m))
				uv.append(Vector2(float(camada), 0.0))
		for k: int in aneis:
			for i: int in fatias:
				var j := (i + 1) % fatias
				var a := base + k * fatias + i
				var b := base + k * fatias + j
				var c := base + (k + 1) * fatias + j
				var d := base + (k + 1) * fatias + i
				idx.append_array(PackedInt32Array([a, c, b, a, d, c]))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = normais
	arr[Mesh.ARRAY_COLOR] = cores
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_INDEX] = idx
	var malha := ArrayMesh.new()
	malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var no := MeshInstance3D.new()
	no.name = "Nevoa"
	no.mesh = malha
	var mat := ShaderMaterial.new()
	mat.shader = SHADER_NEVOA
	mat.set_shader_parameter(&"cor", _ap.cor_nevoa)
	mat.set_shader_parameter(&"opacidade", _ap.opacidade_nevoa)
	no.material_override = mat
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	no.visibility_range_end = 70.0
	return no


## Um quadrado de 1 m (o shader vira para a câmera e escala).
static func _quadrado() -> ArrayMesh:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(-0.5, -0.5, 0), Vector3(0.5, -0.5, 0), Vector3(0.5, 0.5, 0),
		Vector3(-0.5, 0.5, 0)])
	arr[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)])
	arr[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m
