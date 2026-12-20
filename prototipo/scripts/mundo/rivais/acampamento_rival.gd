class_name AcampamentoRival
extends Node3D
## Acampamento de um rival numa região (cena acampamento_rival.tscn; plano de finalização v1, H1): a FiguraDuelista
## dele em pé sobre a esteira, os objetos com a cara dele (ConstrutorAcampamento) e, enquanto o jogador ainda não
## conversou com ele, um sinal dourado girando sobre a cabeça, visível de longe. Com o jogador perto, o rival vira
## para ele. A conversa em si e o "conhecido" ficam com o RivaisNaRegiao.
## Espaço local: o rival na origem olhando para -Z.

const CENA := "res://cenas/mundo/rivais/acampamento_rival.tscn"

## Distância (m) em que o rival passa a virar para o jogador.
@export var raio_atencao := 9.0
## Rapidez (1/s) com que ele vira.
@export var rapidez_virar := 4.0

var npc: NpcDados
var dados: AcampamentoDados
var figura: FiguraDuelista
## Ângulo (rad) da figura parada, sem ninguém por perto (de frente para `dados.olhar_para`).
var rumo_repouso := 0.0

@onready var _objetos: MeshInstance3D = $Objetos
@onready var _corpo: StaticBody3D = $Corpo
@onready var _sinal: Node3D = $Sinal
@onready var _luz: OmniLight3D = $Luz

var _alvo_rumo := 0.0


## Acampamento pronto do rival (null se ele não tem acampamento).
static func criar(p_npc: NpcDados) -> AcampamentoRival:
	if p_npc == null or p_npc.acampamento == null:
		return null
	var a := (load(CENA) as PackedScene).instantiate() as AcampamentoRival
	a.npc = p_npc
	a.dados = p_npc.acampamento
	a.name = "Acampamento_%s" % p_npc.id
	return a


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var v := VisualDuelista.do_npc(npc)
	var cor := VisualDuelista.cor_do_npc(npc, v) if v != null else Color(0.8, 0.6, 0.3)
	var montado := ConstrutorAcampamento.construir(dados.objetos, cor)
	_objetos.mesh = montado["malha"]
	_objetos.set_surface_override_material(0, ConstrutorDuelista.material_corpo())
	_corpo.collision_layer = Camadas.OBSTACULOS
	_corpo.collision_mask = 0
	for c: Vector4 in montado["colisoes"]:
		var forma := CollisionShape3D.new()
		var cil := CylinderShape3D.new()
		cil.radius = c.z
		cil.height = c.w
		forma.shape = cil
		forma.position = Vector3(c.x, c.w * 0.5, c.y)
		_corpo.add_child(forma)
	figura = FiguraDuelista.do_npc(npc)
	if figura != null:
		figura.fase = float(npc.posicao_escada) * 1.3
		figura.position = Vector3(0, 0.05, 0)
		add_child(figura)
		figura.definir_sombra(true)
		rumo_repouso = figura.rotation.y
	_alvo_rumo = rumo_repouso
	_montar_sinal()
	_luz.visible = dados.objetos.has(&"braseiro")
	_luz.light_color = Color(1.0, 0.55, 0.25)


## Losango dourado aceso (o mesmo "tem algo aqui" das bases do Salão).
func _montar_sinal() -> void:
	var l := ConstrutorDuelista.Lote.new()
	l.com_ossos = false
	var o := SphereMesh.new()
	o.radius = 0.18
	o.height = 0.5
	o.radial_segments = 4
	o.rings = 1
	l.juntar(o.get_mesh_arrays(), Transform3D(), 0, Color(1.0, 0.8, 0.32), 0.6)
	var malha := $Sinal/Malha as MeshInstance3D
	malha.mesh = l.malha()
	malha.set_surface_override_material(0, ConstrutorDuelista.material_corpo())


## Sinal sobre a cabeça: ligado enquanto o rival ainda não é conhecido.
func definir_conhecido(conhecido: bool) -> void:
	_sinal.visible = not conhecido


## true com o sinal de "ainda não conversou" aceso.
func tem_sinal() -> bool:
	return _sinal.visible


## Distância no plano (m) de `p` (mundo) até o rival.
func distancia(p: Vector3) -> float:
	var g := global_position
	return Vector2(p.x - g.x, p.z - g.z).length()


## true com `p` (mundo) ao alcance da conversa.
func ao_alcance(p: Vector3) -> bool:
	return distancia(p) <= dados.raio_conversa


## O rival vira para `p` (mundo); `null` volta ao rumo de repouso.
func atender(p: Variant) -> void:
	if p is Vector3:
		var local := to_local(p as Vector3)
		_alvo_rumo = atan2(-local.x, -local.z)
	else:
		_alvo_rumo = rumo_repouso


## Gesto do rival (ao começar a conversa).
func reagir() -> void:
	if figura != null and not figura.em_gesto():
		figura.gesto_escolhido()


func _process(delta: float) -> void:
	if figura != null:
		figura.rotation.y = lerp_angle(figura.rotation.y, _alvo_rumo, 1.0 - exp(-rapidez_virar * delta))
	if _sinal.visible:
		_sinal.rotation.y += delta * 1.6
		_sinal.position.y = 2.45 + sin(Time.get_ticks_msec() * 0.003) * 0.08
