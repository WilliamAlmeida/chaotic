class_name BaseRival
extends Node3D
## Base de um rival no Salão (cena base_rival.tscn; plano de finalização v1, G1): pedestal sextavado com a altura do
## degrau, placa com o número e o nome, e a FiguraDuelista em cima. O estado na escada se lê de longe:
## - disponível (o próximo desafio): figura viva, disco e feixe dourados, luz quente;
## - vencido: figura viva, disco verde e um selo dourado com visto girando sobre a cabeça;
## - bloqueado (conhecido, falta vencer um anterior): a figura vira holograma azul apagado, com um cadeado no lugar
##   do selo;
## - desconhecido (ainda não encontrado na região dele, H1): silhueta escura com o cadeado.
## A base olha para -Z (a placa fica na frente). Peças paradas numa malha só (cor no vértice, shader toon_figura).

const COR_DISPONIVEL := Color(1.0, 0.78, 0.3)
const COR_VENCIDO := Color(0.3, 0.95, 0.55)
const COR_BLOQUEADO := Color(0.45, 0.6, 0.85)
const PEDRA := Color(0.36, 0.34, 0.56)
const PEDRA_ESC := Color(0.22, 0.21, 0.36)
const METAL := Color(0.2, 0.21, 0.33)
const OURO := Color(0.97, 0.76, 0.33)
const PLACA := Color(0.11, 0.11, 0.19)

## Altura (m) do topo do pedestal do 1º degrau e quanto cada degrau sobe.
@export var altura_base := 0.34
@export var altura_degrau := 0.1
## Altura (m) do selo acima do topo do pedestal, numa figura de altura 1 (chapéu e cabelo passam de 1,9).
@export var altura_selo := 2.34
## Distância (m) à frente da base onde o jogador fica para interagir.
@export var distancia_frente := 1.35

var npc: NpcDados
var estado: int = MiniaturaRival.Estado.BLOQUEADO
## true = o jogador ainda não encontrou o rival na região dele (silhueta escura).
var desconhecido := false
var figura: FiguraDuelista
## Altura do topo do pedestal (m).
var altura := 0.34

@onready var _pedestal: MeshInstance3D = $Pedestal
@onready var _disco: MeshInstance3D = $Disco
@onready var _feixe: MeshInstance3D = $Feixe
@onready var _luz: OmniLight3D = $Luz
@onready var _selo: Node3D = $Selo
@onready var _selo_malha: MeshInstance3D = $Selo/Giro/Malha
@onready var _numero: Label3D = $Placa/Numero
@onready var _nome: Label3D = $Placa/Nome
@onready var _forma: CollisionShape3D = $Corpo/Forma


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var corpo := $Corpo as StaticBody3D
	corpo.collision_layer = Camadas.TERRENO
	corpo.collision_mask = 0
	_selo_malha.material_override = ConstrutorDuelista.material_corpo()


## Põe o rival na base com o estado da escada (MiniaturaRival.Estado: BLOQUEADO, DISPONIVEL ou VENCIDO);
## `p_desconhecido` = bloqueado por ainda não ter sido encontrado na região.
func definir(novo: NpcDados, novo_estado: int, p_desconhecido := false) -> void:
	if novo != npc:
		npc = novo
		altura = altura_base + altura_degrau * float(maxi(novo.posicao_escada - 1, 0))
		_montar_pedestal()
		if figura != null:
			figura.queue_free()
		figura = FiguraDuelista.do_npc(novo)
		if figura != null:
			figura.position = Vector3(0, altura, 0)
			figura.fase = float(novo.posicao_escada) * 1.7
			add_child(figura)
			figura.definir_sombra(true)
		_numero.text = str(novo.posicao_escada)
		_nome.text = novo.nome
	estado = novo_estado
	desconhecido = p_desconhecido and novo_estado == MiniaturaRival.Estado.BLOQUEADO
	_aplicar_estado()


## true quando o jogador pode desafiar este rival pela base (disponível ou vencido).
func destravada() -> bool:
	return estado != MiniaturaRival.Estado.BLOQUEADO


## Ponto (mundo) na frente da base, onde o jogador fica para interagir.
func ponto_frente() -> Vector3:
	return global_transform * Vector3(0, 0, -distancia_frente)


## O rival reage (gesto de escolhido), se não está bloqueado.
func reagir() -> void:
	if figura != null and destravada() and not figura.em_gesto():
		figura.gesto_escolhido()


## Vira a figura para o `rumo` (rad, no mundo; NAN = de volta para a frente da base). `de_uma_vez` = sem girar devagar.
func virar(rumo := NAN, de_uma_vez := false) -> void:
	if figura == null:
		return
	var giro := 0.0 if is_nan(rumo) else wrapf(rumo - global_rotation.y, -PI, PI)
	if de_uma_vez:
		figura.rotation.y = giro
		return
	create_tween().tween_property(figura, ^"rotation:y", giro, 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _aplicar_estado() -> void:
	var cor := COR_DISPONIVEL if estado == MiniaturaRival.Estado.DISPONIVEL else (
		COR_VENCIDO if estado == MiniaturaRival.Estado.VENCIDO else COR_BLOQUEADO)
	var bloqueado := estado == MiniaturaRival.Estado.BLOQUEADO
	if figura != null:
		var aparencia := FiguraDuelista.Aparencia.NORMAL
		if desconhecido:
			aparencia = FiguraDuelista.Aparencia.SILHUETA
		elif bloqueado:
			aparencia = FiguraDuelista.Aparencia.HOLOGRAMA
		figura.definir_aparencia(aparencia, COR_BLOQUEADO)
		figura.definir_animar(not bloqueado)
		figura.definir_sombra(not bloqueado)
		if bloqueado:
			figura.posar(2.0)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = cor.darkened(0.1) if not bloqueado else Color(cor, 1.0).darkened(0.45)
	_disco.material_override = mat
	_disco.position.y = altura + 0.006
	var disponivel := estado == MiniaturaRival.Estado.DISPONIVEL
	_feixe.visible = disponivel
	_feixe.position.y = altura + 1.25
	_luz.visible = disponivel
	_luz.position = Vector3(0, altura + 1.5, -0.9)
	_selo.visible = true
	_selo.position.y = altura + altura_selo * (figura.visual.altura if figura != null else 1.0)
	_selo_malha.mesh = _malha_selo(estado)
	var cor_texto := Color(1, 0.92, 0.7) if not bloqueado else Color(0.62, 0.68, 0.8)
	_numero.modulate = OURO if not bloqueado else Color(0.5, 0.56, 0.68)
	_nome.modulate = cor_texto


func _montar_pedestal() -> void:
	var l := ConstrutorDuelista.Lote.new()
	l.com_ossos = false
	var h := altura
	_cil(l, 0.78, 0.86, 0.16, Vector3(0, 0.08, 0), METAL, 6)
	_cil(l, 0.58, 0.64, h - 0.26, Vector3(0, 0.16 + (h - 0.26) * 0.5, 0), PEDRA, 6)
	_cil(l, 0.665, 0.665, 0.045, Vector3(0, h - 0.13, 0), OURO, 6)
	_cil(l, 0.72, 0.66, 0.1, Vector3(0, h - 0.05, 0), PEDRA_ESC, 6)
	# Atril da placa na frente.
	_caixa(l, Vector3(0.12, 0.5, 0.12), Vector3(0, 0.25, -0.98), Vector3.ZERO, METAL)
	var placa := Transform3D(Basis.from_euler(Vector3(deg_to_rad(35.0), 0, 0)), Vector3(0, 0.6, -1.0))
	_caixa_em(l, placa, Vector3(1.16, 0.44, 0.05), Vector3.ZERO, PLACA)
	for y in [-0.21, 0.21]:
		_caixa_em(l, placa, Vector3(1.2, 0.035, 0.07), Vector3(0, y, 0), OURO)
	for x in [-0.58, 0.58]:
		_caixa_em(l, placa, Vector3(0.035, 0.45, 0.07), Vector3(x, 0, 0), OURO)
	_caixa_em(l, placa, Vector3(0.025, 0.34, 0.06), Vector3(0.28, 0, 0), OURO)
	_pedestal.mesh = l.malha()
	_pedestal.set_surface_override_material(0, ConstrutorDuelista.material_corpo())
	var cil := CylinderShape3D.new()
	cil.radius = 0.8
	cil.height = h
	_forma.shape = cil
	_forma.position.y = h * 0.5


## Selo sobre a cabeça: medalha dourada com visto (vencido), cadeado (bloqueado), estrela (disponível).
func _malha_selo(e: int) -> ArrayMesh:
	var l := ConstrutorDuelista.Lote.new()
	l.com_ossos = false
	match e:
		MiniaturaRival.Estado.VENCIDO:
			_cil(l, 0.17, 0.17, 0.05, Vector3.ZERO, OURO, 16, Vector3(90, 0, 0))
			_cil(l, 0.13, 0.13, 0.07, Vector3.ZERO, Color(0.18, 0.72, 0.36), 16, Vector3(90, 0, 0), 0.3)
			_caixa(l, Vector3(0.04, 0.1, 0.09), Vector3(-0.035, -0.01, 0), Vector3(0, 0, 40), Color.WHITE, 0.4)
			_caixa(l, Vector3(0.04, 0.17, 0.09), Vector3(0.035, 0.02, 0), Vector3(0, 0, -35), Color.WHITE, 0.4)
		MiniaturaRival.Estado.BLOQUEADO:
			_caixa(l, Vector3(0.2, 0.16, 0.07), Vector3(0, -0.04, 0), Vector3.ZERO, Color(0.5, 0.56, 0.7))
			var arco := TorusMesh.new()
			arco.inner_radius = 0.05
			arco.outer_radius = 0.08
			arco.rings = 12
			arco.ring_segments = 6
			l.juntar(arco.get_mesh_arrays(), Transform3D(Basis.from_euler(Vector3(deg_to_rad(90.0), 0, 0)),
				Vector3(0, 0.05, 0)), 0, Color(0.5, 0.56, 0.7), 0.0)
		_:
			# Losango dourado (o próximo desafio).
			var o := SphereMesh.new()
			o.radius = 0.12
			o.height = 0.34
			o.radial_segments = 4
			o.rings = 1
			l.juntar(o.get_mesh_arrays(), Transform3D(), 0, COR_DISPONIVEL, 0.6)
	return l.malha()


static func _cil(l: ConstrutorDuelista.Lote, rt: float, rb: float, h: float, pos: Vector3, cor: Color, lados: int,
		rot := Vector3.ZERO, brilho := 0.0) -> void:
	var m := CylinderMesh.new()
	m.top_radius = rt
	m.bottom_radius = rb
	m.height = h
	m.radial_segments = lados
	m.rings = 1
	l.juntar(m.get_mesh_arrays(), Transform3D(Basis.from_euler(rot * (PI / 180.0)), pos), 0, cor, brilho)


static func _caixa(l: ConstrutorDuelista.Lote, tam: Vector3, pos: Vector3, rot: Vector3, cor: Color,
		brilho := 0.0) -> void:
	_caixa_em(l, Transform3D(), tam, pos, cor, brilho, rot)


static func _caixa_em(l: ConstrutorDuelista.Lote, base: Transform3D, tam: Vector3, pos: Vector3, cor: Color,
		brilho := 0.0, rot := Vector3.ZERO) -> void:
	var m := BoxMesh.new()
	m.size = tam
	l.juntar(m.get_mesh_arrays(), base * Transform3D(Basis.from_euler(rot * (PI / 180.0)), pos), 0, cor, brilho)
