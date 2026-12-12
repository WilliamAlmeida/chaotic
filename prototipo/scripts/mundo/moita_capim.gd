class_name MoitaCapim
extends MultiMeshInstance3D
## Moita de capim alto (sem arte importada): lâminas que afinam na ponta num MultiMesh, espalhadas num círculo,
## pintadas pelo shaders/capim.gdshader (gradiente base escura -> ponta clara, cor variada por lâmina, vento na
## ponta e afastamento quando o Explorador passa). Só visual (sem colisão): dá referência e lugar para se
## posicionar na Região. A posição e a cor das lâminas vêm de um gerador semeado pelo nome do nó (ADR-0005: sem
## aleatoriedade global). É capim ALTO: agachado dentro dele, o explorador fica escondido
## (percepcao-e-furtividade.md, regra 3); a raiz da Região lê o grupo GRUPO.

## Grupo das moitas de capim alto (zonas de esconderijo).
const GRUPO: StringName = &"capim_alto"
const SHADER: Shader = preload("res://shaders/capim.gdshader")

## Perfil da lâmina (altura relativa, meia largura em m): afina até a ponta (um vértice só no topo).
const PERFIL: Array[Vector2] = [Vector2(0.0, 0.085), Vector2(0.38, 0.072), Vector2(0.72, 0.045)]
## Curvatura da lâmina para a frente na ponta (m, na altura 1).
const CURVA := 0.14
## Variação por lâmina: brilho (fator) e matiz (fração do círculo de cores).
const VARIACAO_BRILHO := Vector2(0.78, 1.15)
const VARIACAO_MATIZ := 0.035

## Raio da moita (m).
@export var raio := 2.6
## Quantidade de lâminas.
@export var quantidade := 70
## Altura média das lâminas (m).
@export var altura := 1.25
@export var cor := Color(0.36, 0.5, 0.3, 1)

## Material e malha comuns a todas as moitas (a cor de cada lâmina vai no custom data da instância).
static var _material: ShaderMaterial
static var _lamina: ArrayMesh
## Último quadro em que a posição do Explorador foi passada ao material (uma vez por quadro, não por moita).
static var _quadro_explorador := -1


func _ready() -> void:
	add_to_group(GRUPO)
	var rng: RandomNumberGenerator = Sorteio.gerador(0, StringName("capim:%s" % name))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = malha_lamina()
	mm.instance_count = quantidade
	for i: int in quantidade:
		var ang: float = rng.randf_range(0.0, TAU)
		var dist: float = raio * sqrt(rng.randf())
		var h: float = altura * rng.randf_range(0.7, 1.25)
		var base: Basis = Basis(Vector3.UP, rng.randf_range(0.0, TAU)) \
				* Basis(Vector3.RIGHT, rng.randf_range(-0.18, 0.18))
		base = base * Basis.from_scale(Vector3(rng.randf_range(0.8, 1.25), h, 1.0))
		mm.set_instance_transform(i, Transform3D(base, Vector3(cos(ang) * dist, -0.04, sin(ang) * dist)))
		mm.set_instance_custom_data(i, cor_lamina(cor, rng.randf(), rng.randf(), rng.randf()))
	multimesh = mm
	material_override = material()
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _process(_delta: float) -> void:
	var quadro := Engine.get_process_frames()
	if quadro == _quadro_explorador:
		return
	_quadro_explorador = quadro
	var expl := get_tree().get_first_node_in_group(Explorador.GRUPO) as Node3D
	if expl:
		material().set_shader_parameter(&"posicao_explorador", expl.get_global_transform_interpolated().origin)


## Zona de esconderijo: Vector4(x, y, z, raio) no mundo.
func zona() -> Vector4:
	var p := global_position
	return Vector4(p.x, p.y, p.z, raio)


## Cor de uma lâmina (rgb em sRGB) com a fase do vento em `a`: a cor da moita com brilho e matiz variados.
## `u_brilho`, `u_matiz` e `u_fase` em [0, 1] (vêm do gerador da moita).
static func cor_lamina(cor_moita: Color, u_brilho: float, u_matiz: float, u_fase: float) -> Color:
	var c := Color.from_hsv(fposmod(cor_moita.h + (u_matiz * 2.0 - 1.0) * VARIACAO_MATIZ, 1.0), cor_moita.s,
			clampf(cor_moita.v * lerpf(VARIACAO_BRILHO.x, VARIACAO_BRILHO.y, u_brilho), 0.0, 1.0))
	c.a = u_fase
	return c


## Material comum das moitas (shaders/capim.gdshader).
static func material() -> ShaderMaterial:
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = SHADER
	return _material


## Malha de uma lâmina com 1 m de altura: 3 pares de vértices pelo PERFIL e um vértice na ponta (5 triângulos).
## UV.y = altura relativa (0 base, 1 ponta); UV.x atravessa a lâmina.
static func malha_lamina() -> ArrayMesh:
	if _lamina != null:
		return _lamina
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pontos: Array[Vector3] = []
	var uvs: Array[Vector2] = []
	for p: Vector2 in PERFIL:
		var z := CURVA * p.x * p.x
		pontos.append_array([Vector3(-p.y, p.x, z), Vector3(p.y, p.x, z)])
		uvs.append_array([Vector2(0.0, p.x), Vector2(1.0, p.x)])
	pontos.append(Vector3(0.0, 1.0, CURVA))
	uvs.append(Vector2(0.5, 1.0))
	for i: int in pontos.size():
		st.set_normal(Vector3(0.0, 0.25, -1.0).normalized())
		st.set_uv(uvs[i])
		st.add_vertex(pontos[i])
	for s: int in PERFIL.size() - 1:
		var a := s * 2
		st.add_index(a)
		st.add_index(a + 2)
		st.add_index(a + 1)
		st.add_index(a + 1)
		st.add_index(a + 2)
		st.add_index(a + 3)
	var topo := pontos.size() - 1
	st.add_index(topo - 2)
	st.add_index(topo)
	st.add_index(topo - 1)
	_lamina = st.commit()
	return _lamina
