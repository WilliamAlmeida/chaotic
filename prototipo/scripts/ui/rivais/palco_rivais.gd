class_name PalcoRivais
extends Node3D
## O mundo 3D da tela Rivais (cena palco_rivais.tscn): uma escada no céu, com um degrau por rival, cada um mais alto que
## o anterior; o último, dono do título, usa a coroa na cabeça. Cada rival está na mesma base da Arena (BaseRival), que já mostra a
## situação dele: selo no vencido, luz dourada no disponível, holograma no bloqueado e silhueta no desconhecido. O
## escolhido dá um passo à frente e ganha o anel ciano. Só desenha e responde onde os rivais estão na tela.

const CENA_DEGRAU: PackedScene = preload("res://cenas/ui/rivais/degrau_rival.tscn")
const CENA_COROA: PackedScene = preload("res://cenas/ui/rivais/coroa.tscn")
const CENA_BASE: PackedScene = preload("res://cenas/salao/base_rival.tscn")

## De um degrau para o outro (m): para a direita, para cima e para o fundo.
const PASSO := Vector3(1.62, 0.44, -0.32)
## Caixa (m) que conta como o rival para o mouse, a partir do meio do degrau: meia largura, de baixo e de cima.
const MEIA_LARGURA := 0.78
const PE := -0.75
const CABECA := 3.0

@export_group("Escolhido")
@export var passo_a_frente := 0.42
@export var escala_escolhido := 1.1
@export_group("Câmera")
@export var posicao_camera := Vector3(0.0, 3.0, 17.2)
@export var alvo_camera := Vector3(0.0, 1.95, 0.0)
## Desvio lateral (m): o painel ocupa a direita da tela.
@export var desvio_camera := 2.5
## Quanto a câmera acompanha o escolhido (0 = parada, 1 = centrada nele).
@export var acompanhar := 0.05

var _bases: Array[BaseRival] = []
var _escolhido := 0
var _olhar := Vector3.ZERO
var _saltar := true

@onready var _camera: Camera3D = $Camera
@onready var _degraus: Node3D = $Degraus
@onready var _anel: Node3D = $Anel


func _ready() -> void:
	_camera.h_offset = desvio_camera


## Monta a escada: os rivais em ordem e a situação de cada um (EscadaNpcs.Situacao).
func montar(rivais: Array[NpcDados], situacoes: Array[int]) -> void:
	for no in _degraus.get_children():
		_degraus.remove_child(no)
		no.queue_free()
	_bases.clear()
	for i in rivais.size():
		var degrau := CENA_DEGRAU.instantiate() as Node3D
		degrau.position = _lugar(i)
		_degraus.add_child(degrau)
		(degrau.get_node(^"Faixa") as MeshInstance3D).material_override = _luz(_cor(situacoes[i]))
		var base := CENA_BASE.instantiate() as BaseRival
		# A escada já dá a altura: todos os pedestais iguais. A base olha para -Z; aqui, para a câmera.
		base.altura_degrau = 0.0
		base.rotation.y = PI
		degrau.add_child(base)
		var sit := situacoes[i]
		var desconhecido := sit == EscadaNpcs.Situacao.DESCONHECIDO
		base.definir(rivais[i], MiniaturaRival.Estado.BLOQUEADO if desconhecido
				else MiniaturaRival.estado_da_situacao(sit as EscadaNpcs.Situacao), desconhecido)
		_bases.append(base)
	if not _bases.is_empty():
		_coroar(_bases[-1].figura)
	_escolhido = clampi(_escolhido, 0, maxi(0, rivais.size() - 1))
	_saltar = true
	_atualizar(0.0)


## Põe a coroa na cabeça da figura: presa ao osso, acompanha a pose e a altura do rival.
func _coroar(figura: FiguraDuelista) -> void:
	if figura == null:
		return
	var encaixe := BoneAttachment3D.new()
	encaixe.name = "Coroa"
	figura.esqueleto.add_child(encaixe)
	encaixe.bone_name = ConstrutorDuelista.NOMES_OSSOS[ConstrutorDuelista.Osso.CABECA]
	encaixe.add_child(CENA_COROA.instantiate())


## Troca o escolhido; `com_gesto` = ele reage (se não está bloqueado).
func escolher(i: int, com_gesto := true) -> void:
	_escolhido = clampi(i, 0, maxi(0, _bases.size() - 1))
	if com_gesto and not _bases.is_empty():
		_bases[_escolhido].reagir()


func bases() -> Array[BaseRival]:
	return _bases


## Rival debaixo do ponto `p` da tela (-1 se nenhum).
func rival_em(p: Vector2) -> int:
	for i in _bases.size():
		if retangulo(i).has_point(p):
			return i
	return -1


## Retângulo do rival `i` na tela, do degrau à cabeça.
func retangulo(i: int) -> Rect2:
	var c := _lugar(i)
	var a := _camera.unproject_position(c + Vector3(-MEIA_LARGURA, CABECA, 0.0))
	var b := _camera.unproject_position(c + Vector3(MEIA_LARGURA, PE, 0.0))
	return Rect2(a, b - a).abs()


func _process(delta: float) -> void:
	_atualizar(delta)


## Meio do topo do degrau `i`; a escada fica centrada em x.
func _lugar(i: int) -> Vector3:
	var n := maxi(_degraus.get_child_count(), _bases.size())
	n = maxi(n, Dados.npcs_em_ordem().size())
	return Vector3((float(i) - float(n - 1) * 0.5) * PASSO.x, float(i) * PASSO.y, float(i) * PASSO.z)


func _atualizar(delta: float) -> void:
	if _bases.is_empty():
		return
	var peso := 1.0 if _saltar else 1.0 - exp(-9.0 * delta)
	_saltar = false
	for i in _bases.size():
		var dele := i == _escolhido
		_bases[i].position.z = lerpf(_bases[i].position.z, passo_a_frente if dele else 0.0, peso)
		_bases[i].scale = _bases[i].scale.lerp(Vector3.ONE * (escala_escolhido if dele else 1.0), peso)
	var alvo := _lugar(_escolhido) + Vector3(0.0, 0.0, passo_a_frente)
	_anel.position = _anel.position.lerp(alvo, peso)
	_olhar = _olhar.lerp(Vector3(alvo.x, 0.0, 0.0) * acompanhar, peso)
	_camera.look_at_from_position(posicao_camera + _olhar, alvo_camera + _olhar, Vector3.UP)


static func _cor(situacao: int) -> Color:
	match situacao:
		EscadaNpcs.Situacao.VENCIDO:
			return BaseRival.COR_VENCIDO
		EscadaNpcs.Situacao.DISPONIVEL:
			return BaseRival.COR_DISPONIVEL
		EscadaNpcs.Situacao.BLOQUEADO:
			return BaseRival.COR_BLOQUEADO.darkened(0.3)
	return Color(0.24, 0.24, 0.38)


static func _luz(cor: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = cor
	return m
