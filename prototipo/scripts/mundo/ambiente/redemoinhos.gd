class_name Redemoinhos
extends MultiMeshInstance3D
## Redemoinhos de areia que passeiam ao longe no Mar de Dunas (frente G5: vida e vento que se veem de longe). Um
## MultiMesh (uma chamada de desenho) com o giro, o balanço e o passeio no shader (shaders/mundo_redemoinho.gdshader);
## o script só monta. Só visual: sem colisão, translúcido, longe das trilhas de quem joga.

const SHADER := preload("res://shaders/mundo_redemoinho.gdshader")
## Altura (m), raio de baixo e de cima (m) do cone e quantos lados.
const ALTO := 15.0
const RAIO_BAIXO := 0.5
const RAIO_CIMA := 4.6
const LADOS := 12
const ANEIS := 6

## Onde (x, z) e o raio (m) do passeio de cada um.
var lugares: Array[Vector3] = []
var _grade: GradeAltura


## Redemoinhos nos `lugares` (x, z, raio do passeio), assentados no relevo `grade`.
static func criar(lista: Array[Vector3], grade: GradeAltura) -> Redemoinhos:
	var r := Redemoinhos.new()
	r.name = "Redemoinhos"
	r.lugares = lista
	r._grade = grade
	return r


func _ready() -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = malha()
	mm.instance_count = lugares.size()
	var g := RandomNumberGenerator.new()
	g.seed = 909
	var mn := Vector3(INF, INF, INF)
	var mx := Vector3(-INF, -INF, -INF)
	for i: int in lugares.size():
		var l := lugares[i]
		var p := Vector3(l.x, _grade.altura_em(l.x, l.y) - 0.3, l.y)
		var e := g.randf_range(0.8, 1.25)
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(e, e * g.randf_range(0.9, 1.3), e)), p))
		mm.set_instance_custom_data(i, Color(l.z, g.randf_range(0.05, 0.12) * (1.0 if i % 2 == 0 else -1.0), g.randf() * TAU, 0))
		mn = mn.min(p - Vector3(l.z, 0, l.z))
		mx = mx.max(p + Vector3(l.z, 0, l.z))
	multimesh = mm
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	material_override = mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var folga := Vector3(RAIO_CIMA * 1.5 + 1.0, 0.0, RAIO_CIMA * 1.5 + 1.0)
	custom_aabb = AABB(mn - folga, mx - mn + folga * 2.0 + Vector3(0, ALTO * 1.4, 0))


## Malha do cone aberto (UV.x = volta, UV.y = altura).
static func malha() -> ArrayMesh:
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	for k: int in ANEIS + 1:
		var t := float(k) / ANEIS
		var raio := lerpf(RAIO_BAIXO, RAIO_CIMA, t * t)
		for i: int in LADOS + 1:
			var a := TAU * i / LADOS
			v.append(Vector3(cos(a) * raio, t * ALTO, sin(a) * raio))
			uv.append(Vector2(float(i) / LADOS, t))
	for k: int in ANEIS:
		for i: int in LADOS:
			var a := k * (LADOS + 1) + i
			var b := a + LADOS + 1
			idx.append_array(PackedInt32Array([a, b, a + 1, a + 1, b, b + 1]))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m
