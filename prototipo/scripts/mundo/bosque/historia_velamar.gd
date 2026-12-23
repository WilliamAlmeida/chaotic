class_name HistoriaVelamar
extends HistoriaCriatura
## A história do Velamar do Bosque (design/conteudo/roteiro-bosque.md). Perdido, ele é um bicho d'água seco e sem brilho: chega
## à beira do lago, põe a pata e recua. Lido, entra, some por alguns segundos e volta com a lente do Posto, que larga na
## margem. Dali em diante nada em voltas largas e dorme na pedra rasa.

enum Passo {LIVRE, PATA, INDO, ENTRANDO, SUMIDO, VOLTANDO, LARGANDO, NADANDO, SAINDO}

const NOME := ^"Bosque_Velamar"
const OSSO_FITA := "Shin.L"
## Lugares (x, z) da margem por onde ele passeia, seco.
const MARGEM: Array[Vector2] = [Vector2(18.0, 18.6), Vector2(8.0, 28.2), Vector2(9.2, 35.2), Vector2(12.8, 38.8)]
## Onde ele mergulha, no meio do lago, e a pedra rasa onde dorme.
const FUNDO := Vector2(17.0, 29.0)
const PEDRA := Vector2(9.0, 31.0)
## Pata na água: quando recua e quanto dura (s); passo à frente (m).
const RECUA := 1.3
const PATA := 2.4
const PASSO_AGUA := 0.7
const TEMPO_SUMIDO := 3.4
const TEMPO_LARGAR := 1.8
## Nado: raio (m) da volta, pontos dela, e quanto (s) ele nada e fica em terra.
const RAIO_NADO := 5.0
const PONTOS_NADO := 10
const NADO := 32.0
const TERRA := 40.0
## Corpo deitado na água: giro (graus) para a frente e quanto (m) as costas ficam abaixo da superfície.
const DEITADO := 72.0
const COSTAS := 0.32
## Couro seco: quanto da cor falta.
const SECO := 0.55

var _recuou := false
var _agua := 0.0
var _volta := 0
var _em_terra := 0.0
var _pedra: Node3D


## null = a criatura ou o Posto não existem nesta cena.
static func criar(p_mundo: MundoTeralume, p_posto: PostoLeitores, p_falas: FalasHistoria) -> HistoriaVelamar:
	var h := HistoriaVelamar.new()
	h.name = "HistoriaVelamar"
	if not h._ligar(p_mundo, p_posto, p_falas, NOME):
		h.free()
		return null
	h._por_fita(OSSO_FITA, "2", 0.7)
	h._pedra = VeioMinerio.pedra_rasa()
	p_mundo.add_child(h._pedra)
	h._pedra.global_position = h._chao(PEDRA)
	h._pontos = PackedVector3Array(MARGEM.map(h._chao))
	h.criatura.origem = h._chao(MARGEM[0])
	h._por_em(h._chao(MARGEM[0]))
	if h.fase() == RegrasPosto.Fase.PERDIDA:
		h.criatura.desbotar(SECO)
	h._arrumar_rotina(true)
	return h


func especie() -> StringName:
	return RegrasPosto.VELAMAR


func marca() -> StringName:
	return RegrasPosto.VIRADA_VELAMAR


func em_virada() -> bool:
	return passo >= Passo.INDO and passo <= Passo.LARGANDO


func _interrompivel() -> bool:
	return passo in [Passo.LIVRE, Passo.PATA]


func _contar(delta: float) -> void:
	match passo:
		Passo.LIVRE:
			_livre(delta)
		Passo.PATA:
			_por_a_pata()
		Passo.INDO:
			if _chegou(_chao(MARGEM[0])):
				_ir(Passo.ENTRANDO)
				criatura.ir_reto(_chao(FUNDO))
		Passo.ENTRANDO:
			if _chegou(_chao(FUNDO)):
				criatura.parar()
				criatura.modelo.visible = false
				_respingo(1.6)
				_ir(Passo.SUMIDO)
		Passo.SUMIDO:
			if _t >= TEMPO_SUMIDO:
				criatura.modelo.visible = true
				_respingo(1.3)
				_ir(Passo.VOLTANDO)
				criatura.ir_reto(_chao(RegrasPosto.LENTE_NA_MARGEM))
		Passo.VOLTANDO:
			if _chegou(_chao(RegrasPosto.LENTE_NA_MARGEM)):
				criatura.parar()
				criatura.gesto(&"espera_sacudir", TEMPO_LARGAR)
				_ir(Passo.LARGANDO)
		Passo.LARGANDO:
			if _t >= TEMPO_LARGAR:
				_concluir_virada()
				posto.lente.atualizar()
		Passo.NADANDO:
			_nadar()
		Passo.SAINDO:
			if _chegou(_chao(MARGEM[1])):
				_soltar()
				_em_terra = 0.0
	_boiar(delta)


# --- Perdido -----------------------------------------------------------------------------------------------------

func _livre(delta: float) -> void:
	if _cuidar_da_virada() or dormindo():
		return
	if fase() == RegrasPosto.Fase.VIDA_NOVA:
		_em_terra += delta
		if _em_terra >= TERRA and _calma():
			_comecar_a_nadar()
		return
	_pausa -= delta
	if _pausa > 0.0 or not criatura.cerebro.esperando() or not _calma():
		return
	_conduzir(Passo.PATA)
	_recuou = false
	var meio := _chao(MapaTeralume.LAGO)
	var d := criatura.global_position.direction_to(meio)
	criatura.velocidade = PASSO_AGUA / RECUA
	criatura.ir_reto(criatura.global_position + Vector3(d.x, 0, d.z) * PASSO_AGUA)
	if _longe_do_jogador() <= VER:
		falas.dizer(&"seco")


func _por_a_pata() -> void:
	if not _recuou and _t >= RECUA:
		_recuou = true
		criatura.parar()
		criatura.gesto(&"recuo", PATA - RECUA)
		_respingo(0.4)
		create_tween().tween_property(criatura, ^"global_position",
			criatura.global_position + criatura.global_basis.z * PASSO_AGUA, 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if _t >= PATA:
		_soltar()


func _partir() -> void:
	_conduzir(Passo.INDO, VELOCIDADE * 0.8)
	criatura.ir_para(_chao(MARGEM[0]))
	falas.dizer(&"velamar_vai", true)


# --- Água --------------------------------------------------------------------------------------------------------

## Deita o corpo na superfície onde o lago é fundo, e o põe de pé na margem.
func _boiar(delta: float) -> void:
	var fundo := MapaTeralume.LAGO_NIVEL - criatura.global_position.y
	var nada := passo >= Passo.ENTRANDO and passo != Passo.LARGANDO
	var alvo := smoothstep(0.35, 0.85, fundo) if nada else 0.0
	if is_equal_approx(_agua, alvo) and alvo == 0.0:
		return
	_agua = move_toward(_agua, alvo, delta * 1.8)
	var m := criatura.modelo
	m.rotation.x = -deg_to_rad(DEITADO) * _agua
	# Na chuva, ele salta fora da água.
	var salto := 0.0
	if passo == Passo.NADANDO and StringName(mundo.relogio.clima(&"bosque")) == &"chuva":
		salto = maxf(0.0, sin(_t * 1.4)) * 1.1
	m.position.y = (fundo - COSTAS - sin(_t * 2.1) * 0.05 + salto) * _agua
	if _agua <= 0.0:
		m.rotation.x = 0.0
		m.position.y = 0.0


func _comecar_a_nadar() -> void:
	_conduzir(Passo.NADANDO, VELOCIDADE * 0.55)
	_volta = 0
	criatura.ir_reto(_na_volta(0))
	_respingo(0.8)


func _nadar() -> void:
	var p := _na_volta(_volta)
	var d := p - criatura.global_position
	if Vector2(d.x, d.z).length() < 0.9:
		_volta += 1
		criatura.ir_reto(_na_volta(_volta))
	if _t >= NADO:
		_sair_da_agua()


func _sair_da_agua() -> void:
	_ir(Passo.SAINDO)
	criatura.ir_reto(_chao(MARGEM[1]))


func _na_volta(i: int) -> Vector3:
	return _chao(MapaTeralume.LAGO + Vector2.from_angle(PI + TAU * i / PONTOS_NADO) * RAIO_NADO)


func _respingo(tamanho: float) -> void:
	Som.tocar(&"passo_agua", criatura.global_position, -0.2, 4.0)
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.amount = 22
	p.lifetime = 0.9
	p.explosiveness = 0.95
	p.direction = Vector3.UP
	p.spread = 38.0
	p.initial_velocity_min = 1.6 * tamanho
	p.initial_velocity_max = 3.2 * tamanho
	p.scale_amount_min = 0.4
	p.scale_amount_max = 1.0
	var m := SphereMesh.new()
	m.radius = 0.07
	m.height = 0.14
	m.radial_segments = 6
	m.rings = 3
	p.mesh = m
	p.material_override = VeioMinerio.material_liso(Color(0.75, 0.92, 1.0))
	mundo.add_child(p)
	p.global_position = Vector3(criatura.global_position.x, MapaTeralume.LAGO_NIVEL, criatura.global_position.z)
	p.emitting = true
	p.finished.connect(p.queue_free)


# --- Vida nova ---------------------------------------------------------------------------------------------------

func _arrumar_rotina(de_uma_vez: bool) -> void:
	_em_terra = TERRA * 0.6
	var pontos := _pontos
	if fase() == RegrasPosto.Fase.VIDA_NOVA and dormindo():
		pontos = PackedVector3Array([_chao(PEDRA) + Vector3.UP * 0.25])
	if de_uma_vez and pontos.size() == 1:
		_por_em(pontos[0])
	criatura.cerebro.trocar_pontos(pontos)
	if de_uma_vez and fase() == RegrasPosto.Fase.VIDA_NOVA and not dormindo():
		_em_terra = TERRA - 6.0


func _ao_virar_periodo(periodo: StringName) -> void:
	# Nadando, sai da água antes de dormir.
	if passo == Passo.NADANDO:
		_sair_da_agua()
	super(periodo)
	if passo == Passo.SAINDO:
		_arrumar_rotina.call_deferred(false)
