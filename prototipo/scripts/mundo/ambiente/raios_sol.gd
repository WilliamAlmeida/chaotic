class_name RaiosSol
extends MultiMeshInstance3D
## Fachos de sol entre as copas do Bosque Sussurrante (frente G5: luz própria da região). Um MultiMesh (uma chamada de
## desenho) de fachos inclinados, aditivos (shaders/mundo_raio_sol.gdshader); a força segue o período do relógio
## (dia inteiro, amanhecer e entardecer pela metade, noite nada), lida do ClimaTeralume da Regiao. Só visual.

const SHADER := preload("res://shaders/mundo_raio_sol.gdshader")
## Quantos fachos, a faixa de raio (m, a partir da Clareira) e o peso mínimo do Bosque no ponto.
const QUANTOS := 34
const RAIO_MIN := 16.0
const RAIO_MAX := 58.0
const PESO_MIN := 0.85
## Altura (m) e largura (m) de cada facho; inclinação (rad) na direção do sol da tarde.
const ALTO := 11.0
const LARGO := 1.7
const INCLINA := 0.38
## Força por período.
const FORCA := {&"amanhecer": 0.55, &"dia": 1.0, &"entardecer": 0.6, &"noite": 0.0}

var _geo: GeografiaRegiao
var _grade: GradeAltura
var _mat: ShaderMaterial
var _clima: ClimaTeralume


## Fachos sobre o relevo `grade`, onde a `geo` diz que é Bosque.
static func criar(geo: GeografiaRegiao, grade: GradeAltura) -> RaiosSol:
	var r := RaiosSol.new()
	r.name = "RaiosSol"
	r._geo = geo
	r._grade = grade
	return r


func _ready() -> void:
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	material_override = _mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = malha()
	var lugares: Array[Transform3D] = []
	var g := RandomNumberGenerator.new()
	g.seed = 5151
	for tentativa: int in QUANTOS * 20:
		if lugares.size() >= QUANTOS:
			break
		var ang := g.randf() * TAU
		var raio := sqrt(lerpf(RAIO_MIN * RAIO_MIN, RAIO_MAX * RAIO_MAX, g.randf()))
		var x := cos(ang) * raio
		var z := sin(ang) * raio
		var escala := g.randf_range(0.7, 1.3)
		if _geo.pesos(x, z)[0] < PESO_MIN or _geo.em_liquido(x, z, 2.0):
			continue
		var base := Basis(Vector3.UP, g.randf_range(-0.4, 0.4)) * Basis(Vector3.RIGHT, INCLINA) \
				* Basis.from_scale(Vector3(escala, g.randf_range(0.85, 1.2), escala))
		lugares.append(Transform3D(base, Vector3(x, _grade.altura_em(x, z) - 0.5, z)))
	mm.instance_count = lugares.size()
	for i: int in lugares.size():
		mm.set_instance_transform(i, lugares[i])
		mm.set_instance_custom_data(i, Color(g.randf(), 0, 0, 0))
	multimesh = mm


func _process(_delta: float) -> void:
	if _clima == null:
		# O MundoTeralume liga o clima no _ready dele, que roda depois do deste nó.
		_clima = _procurar_clima()
		if _clima == null:
			return
	var f := 0.0
	for p: StringName in FORCA:
		f += float(FORCA[p]) * _clima.peso_periodo(p)
	_mat.set_shader_parameter(&"forca", f)
	visible = f > 0.02


## Malha de um facho: dois planos cruzados de LARGO x ALTO, com a base em y = 0 (UV.y = 0 embaixo, 1 em cima).
static func malha() -> ArrayMesh:
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	for k: int in 2:
		var eixo := Vector3.RIGHT if k == 0 else Vector3.BACK
		var b := v.size()
		for canto: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
			v.append(eixo * (canto.x - 0.5) * LARGO * (1.0 + canto.y * 0.5) + Vector3.UP * canto.y * ALTO)
			uv.append(canto)
		idx.append_array(PackedInt32Array([b, b + 1, b + 2, b, b + 2, b + 3]))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


func _procurar_clima() -> ClimaTeralume:
	var n: Node = get_parent()
	while n != null and not (n is MundoTeralume):
		n = n.get_parent()
	return (n as MundoTeralume).clima if n != null else null
