class_name HistoriaCraguil
extends HistoriaCriatura
## A história do Craguil do Bosque (design/conteudo/roteiro-bosque.md). Perdido, ele morde pedra comum e cospe: tem fome e
## não lembra do que come. Lido, vai sozinho até o Posto, quebra o entulho da porta e come o minério. Dali em diante, de dia
## procura veios pelo Bosque, cada vez num lugar, e à noite dorme na palha do Posto.

enum Passo {LIVRE, MORDENDO, INDO, QUEBRANDO, COMENDO, INDO_DORMIR, SAINDO}

const NOME := ^"Bosque_Craguil"
## Mordida na pedra comum: quanto dura, quando ele cospe (s).
const MORDIDA := 2.8
const CUSPIDA := 1.0
## Virada: golpes no entulho e o tempo (s) de cada um; depois, bocados de minério.
const GOLPES := 3
const TEMPO_GOLPE := 1.3
const BOCADOS := 3
const TEMPO_BOCADO := 1.7
## Focinho no chão (m à frente do corpo) e quanto (s) ele leva para baixar e levantar a cabeça.
const FOCINHO := 1.25
const BAIXAR := 0.45
const OSSO_FITA := "Forearm.L"

var _vezes := 0
var _cuspiu := false
var _veios: Array[VeioMinerio] = []
var _cabeca: CabecaNoChao
var _comida: Array[Node3D] = []


## null = a criatura ou o Posto não existem nesta cena.
static func criar(p_mundo: MundoTeralume, p_posto: PostoLeitores, p_falas: FalasHistoria) -> HistoriaCraguil:
	var h := HistoriaCraguil.new()
	h.name = "HistoriaCraguil"
	if not h._ligar(p_mundo, p_posto, p_falas, NOME):
		h.free()
		return null
	h._por_fita(OSSO_FITA, "3")
	h._cabeca = CabecaNoChao.em(h.criatura.modelo)
	h._arrumar_rotina(true)
	return h


func especie() -> StringName:
	return RegrasPosto.CRAGUIL


func marca() -> StringName:
	return RegrasPosto.VIRADA_CRAGUIL


func em_virada() -> bool:
	return passo in [Passo.INDO, Passo.QUEBRANDO, Passo.COMENDO]


func _interrompivel() -> bool:
	return passo in [Passo.LIVRE, Passo.MORDENDO]


func _contar(delta: float) -> void:
	match passo:
		Passo.LIVRE:
			_livre(delta)
		Passo.MORDENDO:
			_mordendo()
		Passo.INDO:
			if _chegou(posto.frente_da_porta()):
				_quebrar()
		Passo.QUEBRANDO:
			_quebrando()
		Passo.COMENDO:
			_comendo()
		Passo.INDO_DORMIR:
			if _seguir_rota():
				_deitar()
		Passo.SAINDO:
			if _seguir_rota():
				_soltar()
				_arrumar_rotina(false)


# --- Perdido ---------------------------------------------------------------------------------------------------

func _livre(delta: float) -> void:
	var f := fase()
	if _cuidar_da_virada():
		return
	_pausa -= delta
	if _pausa > 0.0 or dormindo() or not criatura.cerebro.esperando() or not _calma():
		return
	if f == RegrasPosto.Fase.VIDA_NOVA:
		# Come o veio inteiro que achou; o resto do tempo, só passeia.
		if _comer_veio():
			_pausa = PAUSA
		return
	_ir(Passo.MORDENDO)
	_cuspiu = false
	criatura.conduzir(true)
	criatura.gesto(&"atacar", CUSPIDA)


func _mordendo() -> void:
	if not _cuspiu and _t >= CUSPIDA:
		_cuspiu = true
		criatura.gesto(&"espera_sacudir", MORDIDA - CUSPIDA)
		_cuspir()
		if _longe_do_jogador() <= VER:
			falas.dizer(&"morde")
	if _t >= MORDIDA:
		_soltar()


## A pedra mordida voa da boca e rola.
func _cuspir() -> void:
	var p := VeioMinerio.pedrinha()
	mundo.add_child(p)
	var frente := -criatura.global_basis.z
	var de := criatura.global_position + frente * 0.9 + Vector3.UP * 0.7
	var ate := de + frente.rotated(Vector3.UP, 0.7) * 1.5
	ate.y = mundo.altura_chao(ate.x, ate.z) + 0.06
	p.global_position = de
	var t := p.create_tween()
	t.tween_method(func(u: float) -> void:
		p.global_position = de.lerp(ate, u) + Vector3.UP * sin(PI * u) * 0.5
		p.rotation.x = u * 9.0, 0.0, 1.0, 0.55)
	t.tween_interval(14.0)
	t.tween_property(p, ^"scale", Vector3.ONE * 0.01, 0.4)
	t.tween_callback(p.queue_free)


# --- Virada ----------------------------------------------------------------------------------------------------

func _partir() -> void:
	_conduzir(Passo.INDO)
	criatura.ir_para(posto.frente_da_porta())
	falas.dizer(&"craguil_vai", true)


func _quebrar() -> void:
	criatura.parar()
	criatura.olhar_para(posto.porta())
	_vezes = 0
	_ir(Passo.QUEBRANDO)
	# Alguém já abriu com um eco: ele só come o que ficou no chão.
	if posto.aberto():
		_comecar_a_comer()


func _quebrando() -> void:
	if _t < TEMPO_GOLPE:
		return
	_t = 0.0
	_vezes += 1
	criatura.gesto(&"atacar", TEMPO_GOLPE * 0.8)
	Som.tocar(&"impacto_area_pedra", posto.porta())
	if _vezes < GOLPES:
		posto.entulho.tremer()
		return
	posto.entulho.abrir(true, 0.35)
	falas.dizer(&"abriu", true)
	_comecar_a_comer()


## O minério que caiu fica na frente dele, e ele baixa a cabeça.
func _comecar_a_comer() -> void:
	_vezes = 0
	_ir(Passo.COMENDO)
	var frente := criatura.global_position.direction_to(posto.porta())
	frente = Vector3(frente.x, 0, frente.z).normalized()
	for i in BOCADOS:
		var p := VeioMinerio.pedrinha(true)
		mundo.add_child(p)
		var lado := frente.cross(Vector3.UP) * (0.28 * (i - 1))
		p.global_position = criatura.global_position + frente * (FOCINHO + 0.1 * (i % 2)) + lado + Vector3.UP * 0.1
		p.rotation.y = i * 2.1
		_comida.append(p)
	_baixar_cabeca(1.0, 0.8)


func _baixar_cabeca(quanto: float, espera := 0.0) -> void:
	if _cabeca != null:
		create_tween().tween_property(_cabeca, ^"forca", quanto, BAIXAR).set_delay(espera).set_trans(Tween.TRANS_SINE)


## Uma pedra some a cada bocado; a última, e ele levanta a cabeça.
func _comendo() -> void:
	if _t < TEMPO_BOCADO:
		return
	_t = 0.0
	_vezes += 1
	if not _comida.is_empty():
		Som.tocar(&"impacto_area_pedra", _comida[-1].global_position, 0.0, -12.0)
		(_comida.pop_back() as Node3D).queue_free()
		if _comida.is_empty():
			_baixar_cabeca(0.0, 0.3)
		return
	_concluir_virada()


# --- Vida nova -------------------------------------------------------------------------------------------------

## Pontos de passeio do período: de dia, os de sempre e os dois veios; à noite, a palha do Posto. `de_uma_vez` = na chegada ao
## mundo, ele já está no lugar.
func _arrumar_rotina(de_uma_vez: bool) -> void:
	_montar_veios()
	if fase() != RegrasPosto.Fase.VIDA_NOVA or criatura.perdida:
		return
	if not dormindo():
		if posto.dentro(criatura.global_position):
			_entrar_na_rota(Passo.SAINDO, [posto.sala(), posto.frente_da_porta()])
			criatura.ir_reto(_rota[0])
			return
		var pontos := _pontos.duplicate()
		for v in _veios:
			pontos.append(v.global_position)
		criatura.cerebro.trocar_pontos(pontos)
		return
	if de_uma_vez:
		_por_em(posto.palha())
		_deitar()
		return
	_entrar_na_rota(Passo.INDO_DORMIR, [posto.frente_da_porta(), posto.sala(), posto.palha()])
	criatura.ir_para(_rota[0])


func _deitar() -> void:
	criatura.cerebro.trocar_pontos(PackedVector3Array([posto.palha()]))
	_soltar()


func _montar_veios() -> void:
	for v in _veios:
		v.queue_free()
	_veios.clear()
	if fase() != RegrasPosto.Fase.VIDA_NOVA:
		return
	var quais := RegrasPosto.veios(Jogo.estado.viradas)
	for i in 2:
		var p := RegrasPosto.VEIOS[quais[i]]
		var v := VeioMinerio.criar(i == 1)
		mundo.add_child(v)
		v.global_position = Vector3(p.x, mundo.altura_chao(p.x, p.y), p.y)
		_veios.append(v)


func _comer_veio() -> bool:
	for v in _veios:
		var d := v.global_position - criatura.global_position
		if v.comido or Vector2(d.x, d.z).length() > 2.4:
			continue
		criatura.olhar_para(v.global_position)
		_baixar_cabeca(1.0)
		_baixar_cabeca(0.0, 2.2)
		v.comer(1.4)
		return true
	return false
