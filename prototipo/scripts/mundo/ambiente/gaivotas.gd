class_name Gaivotas
extends MultiMeshInstance3D
## Bandos de gaivotas voando em círculo sobre a costa (frente G5: vida que se vê de longe na Costa das Marés). Um
## MultiMesh (uma chamada de desenho) com o voo todo no shader (shaders/mundo_gaivota.gdshader): o script só monta.
## Só visual: alto (acima de 12 m), sem colisão, não atrapalha mira nem scan.

const SHADER := preload("res://shaders/mundo_gaivota.gdshader")
## Gaivotas por bando.
const POR_BANDO := 4

## Bandos: (x, z, altura do voo em y no mundo, raio do círculo) de cada um.
var bandos: Array[Vector4] = []


## Gaivotas com os bandos dados (ver `bandos`).
static func criar(lista: Array[Vector4]) -> Gaivotas:
	var g := Gaivotas.new()
	g.name = "Gaivotas"
	g.bandos = lista
	return g


func _ready() -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	# Com cor por instância (branca): sem ela, o COLOR do shader não recebe a cor de vértice certa.
	mm.use_colors = true
	mm.mesh = malha()
	mm.instance_count = bandos.size() * POR_BANDO
	var r := RandomNumberGenerator.new()
	r.seed = 7331
	var i := 0
	for b: Vector4 in bandos:
		for k: int in POR_BANDO:
			var escala := r.randf_range(1.3, 1.7)
			var pos := Vector3(b.x + r.randf_range(-3.0, 3.0), b.z + r.randf_range(-2.0, 4.0), b.y + r.randf_range(-3.0, 3.0))
			mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * escala), pos))
			mm.set_instance_color(i, Color.WHITE)
			var sentido := 1.0 if k % 2 == 0 else -1.0
			mm.set_instance_custom_data(i, Color(b.w * r.randf_range(0.6, 1.0), sentido * r.randf_range(0.22, 0.38),
					r.randf() * TAU, r.randf_range(0.6, 2.0)))
			i += 1
	multimesh = mm
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	material_override = mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# O shader tira as aves do lugar da instância: a caixa de corte cobre o voo inteiro.
	var maior := 0.0
	for b: Vector4 in bandos:
		maior = maxf(maior, b.w)
	var mn := Vector3(INF, INF, INF)
	var mx := Vector3(-INF, -INF, -INF)
	for b: Vector4 in bandos:
		mn = mn.min(Vector3(b.x, b.z, b.y))
		mx = mx.max(Vector3(b.x, b.z, b.y))
	var folga := Vector3(maior + 6.0, 6.0, maior + 6.0)
	custom_aabb = AABB(mn - folga, mx - mn + folga * 2.0)


## Malha de uma gaivota (bico para -Z, asas no eixo X, ~1,9 m de envergadura): corpo claro, asas brancas com as
## pontas escuras.
static func malha() -> ArrayMesh:
	var m := ConstrutorMalha.new()
	var branco := Color(0.96, 0.97, 0.98)
	var cinza := Color(0.72, 0.75, 0.8)
	var ponta := Color(0.2, 0.22, 0.26)
	m.caixa(ConstrutorMalha.t(Vector3(0, -0.06, 0)), Vector3(0.16, 0.13, 0.62), cinza, 0.8, 0.0, branco)
	m.caixa(ConstrutorMalha.t(Vector3(0, -0.02, -0.36)), Vector3(0.05, 0.04, 0.12), Color(0.95, 0.7, 0.2), 0.5)
	for lado: float in [-1.0, 1.0]:
		m.caixa(ConstrutorMalha.t(Vector3(lado * 0.3, 0.0, 0.02), Vector3(0, 0, lado * 0.12)),
				Vector3(0.46, 0.02, 0.26), cinza, 1.0, 0.0, branco)
		m.caixa(ConstrutorMalha.t(Vector3(lado * 0.72, 0.05, 0.06), Vector3(0, lado * 0.25, lado * -0.1)),
				Vector3(0.42, 0.02, 0.18), branco, 1.0, 0.0, ponta)
	return m.malha()
