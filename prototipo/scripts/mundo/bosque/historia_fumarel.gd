class_name HistoriaFumarel
extends HistoriaCriatura
## A história do Fumarel do Bosque (design/conteudo/roteiro-bosque.md). Perdido, ele ronda, solta fumaça e pula para trás,
## com medo dela. Lido, vai ao Posto numa noite, acende o braseiro da varanda e se deita ali. Dali em diante é ele quem guarda
## a porta: à noite vigia e sai para caçar de tempos em tempos (é a hora de entrar); de dia, dorme na varanda.

enum Passo {LIVRE, SUSTO, INDO, CHEGANDO, ACENDENDO}

const NOME := ^"Bosque_Fumarel"
const OSSO_FITA := "Forearm.L"
## Susto: quando ele pula para trás, quanto (m) pula e quanto dura tudo (s).
const PULO := 0.55
const RECUO := 1.1
const SUSTO := 1.9
const TEMPO_ACENDER := 1.6
## Quanto (s) ele guarda a porta e quanto fica fora, caçando.
const GUARDA := 75.0
const CACA := 60.0

var fora := false

var _pulou := false
var _acendeu := false
var _turno := 0.0
var _origem := Vector3.ZERO


## null = a criatura ou o Posto não existem nesta cena.
static func criar(p_mundo: MundoTeralume, p_posto: PostoLeitores, p_falas: FalasHistoria) -> HistoriaFumarel:
	var h := HistoriaFumarel.new()
	h.name = "HistoriaFumarel"
	if not h._ligar(p_mundo, p_posto, p_falas, NOME):
		h.free()
		return null
	h._origem = h.criatura.origem
	h._por_fita(OSSO_FITA, "1", 0.56)
	h._arrumar_rotina(true)
	return h


func especie() -> StringName:
	return RegrasPosto.FUMAREL


func marca() -> StringName:
	return RegrasPosto.VIRADA_FUMAREL


func em_virada() -> bool:
	return fase() != RegrasPosto.Fase.VIDA_NOVA and passo >= Passo.INDO and passo != ROTEIRO


func _interrompivel() -> bool:
	return passo in [Passo.LIVRE, Passo.SUSTO]


func _contar(delta: float) -> void:
	_reconhecer_o_leitor()
	match passo:
		Passo.LIVRE:
			_livre(delta)
		Passo.SUSTO:
			_assustar()
		Passo.INDO:
			if _chegou(posto.frente_da_porta()):
				_ir(Passo.CHEGANDO)
				criatura.ir_reto(posto.junto_do_braseiro())
		Passo.CHEGANDO:
			if _chegou(posto.junto_do_braseiro()):
				criatura.parar()
				criatura.olhar_para(posto.braseiro())
				_acendeu = false
				_ir(Passo.ACENDENDO)
		Passo.ACENDENDO:
			_acender()


func _livre(delta: float) -> void:
	if _cuidar_da_virada() or dormindo():
		return
	if fase() == RegrasPosto.Fase.VIDA_NOVA:
		_vigiar(delta)
		return
	_pausa -= delta
	if _pausa > 0.0 or not criatura.cerebro.esperando() or not _calma():
		return
	_conduzir(Passo.SUSTO)
	_pulou = false
	criatura.gesto(&"espera_sacudir", PULO)
	_fumaca()
	if _longe_do_jogador() <= VER:
		falas.dizer(&"fumaca")


func _assustar() -> void:
	if not _pulou and _t >= PULO:
		_pulou = true
		criatura.gesto(&"recuo", SUSTO - PULO)
		var tras := criatura.global_basis.z * RECUO
		if not criatura.test_move(criatura.global_transform, tras + Vector3.UP * 0.2):
			create_tween().tween_property(criatura, ^"global_position", criatura.global_position + tras, 0.35) \
				.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if _t >= SUSTO:
		_soltar()


## Baforada que sai do focinho e sobe.
func _fumaca() -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.amount = 26
	p.lifetime = 1.6
	p.explosiveness = 0.7
	p.direction = Vector3(0, 0.6, -1)
	p.spread = 25.0
	p.initial_velocity_min = 0.6
	p.initial_velocity_max = 1.1
	p.gravity = Vector3(0, 0.7, 0)
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.2
	var some := Curve.new()
	some.add_point(Vector2(0, 0.4))
	some.add_point(Vector2(0.35, 1.0))
	some.add_point(Vector2(1, 0.0))
	p.scale_amount_curve = some
	var m := SphereMesh.new()
	m.radius = 0.11
	m.height = 0.22
	m.radial_segments = 8
	m.rings = 4
	p.mesh = m
	p.material_override = VeioMinerio.material_liso(Color(0.36, 0.34, 0.38, 0.75))
	criatura.add_child(p)
	p.position = Vector3(0, 1.05, -1.1)
	p.emitting = true
	p.finished.connect(p.queue_free)


func _partir() -> void:
	_conduzir(Passo.INDO)
	criatura.ir_para(posto.frente_da_porta())
	if fase() != RegrasPosto.Fase.VIDA_NOVA:
		falas.dizer(&"fumarel_vai", true)


## A garra raspa a bacia e o fogo pega. Se já havia fogo (o jogador acendeu), ele só cheira e se deita ao lado.
func _acender() -> void:
	if not _acendeu:
		_acendeu = true
		criatura.gesto(&"espera_olhar" if posto.aceso() else &"atacar", TEMPO_ACENDER * 0.8)
		posto.acender(TEMPO_ACENDER * 0.45)
	if _t < TEMPO_ACENDER:
		return
	falas.dizer(&"fogo", true)
	if fase() == RegrasPosto.Fase.VIDA_NOVA:
		_soltar()
		_arrumar_rotina(false)
	else:
		_concluir_virada()


## Depois da lembrança ele não estranha mais o jogador no Posto; caçando, continua perigoso.
func _reconhecer_o_leitor() -> void:
	if Lembranca.vista(&"bosque") and not is_instance_valid(mundo.cenas.diretor if mundo.cenas != null else null):
		criatura.percepcao.suspensa = fase() == RegrasPosto.Fase.VIDA_NOVA and not fora


# --- Vida nova ---------------------------------------------------------------------------------------------------

func _vigiar(delta: float) -> void:
	# Alguém apagou o fogo: ele volta e acende.
	if not posto.aceso() and _calma():
		_partir()
		return
	_turno += delta
	# Deitado à porta, com o focinho para a Clareira.
	if not fora and criatura.cerebro.esperando() and _calma():
		criatura.olhar_para(Vector3.ZERO)
	if _turno < (CACA if fora else GUARDA) or not _calma():
		return
	fora = not fora
	_turno = 0.0
	_por_no_posto()


## À noite, guarda ou caça; no resto do dia fica na varanda (dormindo ou acordando).
func _arrumar_rotina(de_uma_vez: bool) -> void:
	if fase() != RegrasPosto.Fase.VIDA_NOVA or criatura.perdida:
		return
	fora = false
	_turno = 0.0
	if de_uma_vez:
		_por_em(posto.guarda())
	_por_no_posto()


## O território dele muda de lugar junto: ele não abandona a porta por estar longe de onde nasceu.
func _por_no_posto() -> void:
	criatura.origem = _origem if fora else posto.guarda()
	criatura.cerebro.trocar_pontos(_pontos if fora else PackedVector3Array([posto.guarda()]))
