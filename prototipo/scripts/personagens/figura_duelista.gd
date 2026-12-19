class_name FiguraDuelista
extends Node3D
## Figura 3D de um rival (cena figura_duelista.tscn; plano de finalização v1, G1): o ConstrutorDuelista monta as malhas
## a partir do VisualDuelista e esta peça cria o esqueleto e anima: espera própria de cada rival (respira, mexe a
## cabeça, gesto pequeno de tempos em tempos) e o gesto ao ser escolhido (`gesto_escolhido`). Também apaga a figura
## em holograma ou silhueta (rival bloqueado).
## Uso: `FiguraDuelista.do_npc(npc)` ou `instantiate()` + `definir(visual, cor)`.

const CENA := "res://cenas/personagens/figura_duelista.tscn"
const SHADER_HOLOGRAMA := preload("res://shaders/salao_holograma.gdshader")

enum Aparencia { NORMAL, HOLOGRAMA, SILHUETA }

## Duração (s) do gesto ao ser escolhido.
@export var duracao_gesto := 1.6
## Duração (s) do gesto pequeno da espera.
@export var duracao_tique := 1.1
## Rapidez com que a pose entra e sai do gesto (1/s).
@export var rapidez_gesto := 7.0
## A figura anima sozinha (false = parada; capturas e testes chamam `posar`).
@export var animar := true
## Fase inicial do tempo (s): figuras lado a lado não respiram juntas.
@export var fase := 0.0

var visual: VisualDuelista
var aparencia := Aparencia.NORMAL

var _t := 0.0
var _gesto := -1.0
var _peso_gesto := 0.0
var _rest: Array[Vector3] = []

@onready var esqueleto: Skeleton3D = $Esqueleto
@onready var _corpo: MeshInstance3D = $Esqueleto/Corpo
@onready var _detalhes: MeshInstance3D = $Esqueleto/Detalhes


## Figura pronta de um rival (visual pelo id, cor da facção da criatura). null se o rival não tem visual.
static func do_npc(npc: NpcDados) -> FiguraDuelista:
	var v := VisualDuelista.do_npc(npc)
	if v == null:
		return null
	var f := (load(CENA) as PackedScene).instantiate() as FiguraDuelista
	f.definir(v, VisualDuelista.cor_do_npc(npc, v))
	return f


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_t = fase
	if visual != null and esqueleto.get_bone_count() == 0:
		_montar(_cor_pendente)
	set_process(animar)


var _cor_pendente := Color.WHITE


## Monta a figura do visual com a cor de destaque (facção). Pode ser chamado antes de entrar na árvore.
func definir(v: VisualDuelista, cor: Color) -> void:
	visual = v
	_cor_pendente = cor
	if is_node_ready():
		_montar(cor)


## Liga ou desliga a animação sozinha.
func definir_animar(valor: bool) -> void:
	animar = valor
	set_process(valor)


## Normal, holograma (bloqueado no Salão; `cor` do holograma) ou silhueta escura (bloqueado na interface).
func definir_aparencia(a: Aparencia, cor := Color(0.45, 0.6, 0.85)) -> void:
	aparencia = a
	var mat: Material = null
	if a != Aparencia.NORMAL:
		var m := ShaderMaterial.new()
		m.shader = SHADER_HOLOGRAMA
		if a == Aparencia.HOLOGRAMA:
			m.set_shader_parameter(&"cor", cor)
			m.set_shader_parameter(&"opacidade", 0.42)
			m.set_shader_parameter(&"energia", 0.8)
		else:
			m.set_shader_parameter(&"cor", Color(0.1, 0.13, 0.2))
			m.set_shader_parameter(&"opacidade", 0.97)
			m.set_shader_parameter(&"forca_borda", 2.6)
			m.set_shader_parameter(&"linhas_por_metro", 0.0)
			m.set_shader_parameter(&"energia", 1.0)
		mat = m
	_corpo.material_override = mat
	_detalhes.material_override = mat
	_detalhes.visible = a == Aparencia.NORMAL


## Toca o gesto do rival ao ser escolhido (punho ao alto, reverência...).
func gesto_escolhido() -> void:
	_gesto = 0.0


## true enquanto o gesto de escolhido está tocando.
func em_gesto() -> bool:
	return _gesto >= 0.0


## Liga ou desliga a sombra das malhas.
func definir_sombra(ligada: bool) -> void:
	var modo := GeometryInstance3D.SHADOW_CASTING_SETTING_ON if ligada else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_corpo.cast_shadow = modo
	_detalhes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Põe a figura na pose do tempo `t` (s), com o gesto de escolhido em `f_gesto` (0..1; < 0 = sem gesto).
func posar(t: float, f_gesto := -1.0) -> void:
	if visual == null or esqueleto.get_bone_count() == 0:
		return
	var tique := _tique(t)
	var p := PosesDuelista.espera(visual.espera, t, tique)
	var peso := 0.0
	if f_gesto >= 0.0:
		peso = smoothstep(0.0, 0.18, f_gesto) * (1.0 - smoothstep(0.82, 1.0, f_gesto))
		var g := PosesDuelista.gesto(visual.gesto, f_gesto)
		for k in g:
			var de = p.get(k, Vector3.ZERO if k is int else 0.0)
			p[k] = lerp(de, g[k], peso)
	_aplicar(p)


func _process(delta: float) -> void:
	_t += delta
	var f := -1.0
	if _gesto >= 0.0:
		_gesto += delta / duracao_gesto
		if _gesto >= 1.0:
			_gesto = -1.0
		else:
			f = _gesto
	posar(_t, f)


## Força (0..1) do gesto pequeno da espera: sobe e desce em `duracao_tique` a cada `intervalo_tique` segundos.
func _tique(t: float) -> float:
	var ciclo := fposmod(t, visual.intervalo_tique)
	if ciclo > duracao_tique:
		return 0.0
	return sin(PI * ciclo / duracao_tique)


func _aplicar(p: Dictionary) -> void:
	for i in esqueleto.get_bone_count():
		var rot: Vector3 = p.get(i, Vector3.ZERO)
		# y gira o osso em torno do próprio eixo antes de abrir (z) e erguer (x): é o que vira o cotovelo de um braço.
		esqueleto.set_bone_pose_rotation(i, Quaternion.from_euler(Vector3(rot.x, 0, rot.z)) * Quaternion(Vector3.UP, rot.y))
		esqueleto.set_bone_pose_position(i, _rest[i])
	var q := ConstrutorDuelista.Osso.QUADRIL
	esqueleto.set_bone_pose_position(q, _rest[q] + Vector3(0, float(p.get("quadril_y", 0.0)), 0))
	if visual.objeto != "nenhum":
		# O objeto da mão (cajado) fica em pé, qualquer que seja a pose do braço.
		var o := ConstrutorDuelista.Osso.OBJETO
		var pai := esqueleto.get_bone_global_pose(ConstrutorDuelista.Osso.ANTEBRACO_DIR)
		var inclinado := Basis.from_euler(Vector3(0.05, 0, -0.08))
		esqueleto.set_bone_pose_rotation(o, (pai.basis.inverse() * inclinado).get_rotation_quaternion())


func _montar(cor: Color) -> void:
	esqueleto.clear_bones()
	_rest.clear()
	for o in ConstrutorDuelista.ossos(visual):
		var i := esqueleto.add_bone(String(o[0]))
		if int(o[1]) >= 0:
			esqueleto.set_bone_parent(i, int(o[1]))
		esqueleto.set_bone_rest(i, Transform3D(Basis(), o[2]))
		_rest.append(o[2])
	esqueleto.reset_bone_poses()
	esqueleto.scale = Vector3.ONE * 0.9 * visual.altura
	var malhas := ConstrutorDuelista.construir(visual, cor)
	var skin := esqueleto.create_skin_from_rest_transforms()
	_corpo.mesh = malhas["corpo"]
	_corpo.material_override = null
	_corpo.set_surface_override_material(0, ConstrutorDuelista.material_corpo())
	_corpo.skin = skin
	_detalhes.mesh = malhas["detalhes"]
	_detalhes.set_surface_override_material(0, ConstrutorDuelista.material_detalhe())
	_detalhes.skin = skin
	# Caixa larga: a animação move braços e capa para fora da pose de repouso.
	var caixa := AABB(Vector3(-1.0, -0.2, -1.0), Vector3(2.0, 2.6, 2.0))
	_corpo.custom_aabb = caixa
	_detalhes.custom_aabb = caixa
	posar(_t)
