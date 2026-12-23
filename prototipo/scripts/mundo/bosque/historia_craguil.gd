class_name HistoriaCraguil
extends Node
## A história do Craguil do Bosque (design/conteudo/roteiro-bosque.md). Perdido, ele morde pedra comum e cospe: tem fome e
## não lembra do que come. Lido, vai sozinho até o Posto, quebra o entulho da porta e come o minério. Dali em diante, de dia
## procura veios pelo Bosque, cada vez num lugar, e à noite dorme na palha do Posto.

## A virada acabou (a porta está aberta e ele comeu).
signal virou

enum Passo {LIVRE, MORDENDO, INDO, QUEBRANDO, COMENDO, INDO_DORMIR, SAINDO}

const NOME := ^"Bosque_Craguil"
## Mordida na pedra comum: quanto dura, quando ele cospe e a pausa até a próxima (s).
const MORDIDA := 2.8
const CUSPIDA := 1.0
const ENTRE_MORDIDAS := 7.0
## Virada: espera antes de sair andando, distância máxima (m) do jogador para começar, velocidade (m/s), golpes no
## entulho e o tempo de cada um. Sem conseguir chegar em LIMITE_IDA s, ele chega assim mesmo.
const ESPERA_VIRADA := 7.0
const PERTO := 48.0
const VELOCIDADE := 3.4
const GOLPES := 3
const TEMPO_GOLPE := 1.3
const BOCADOS := 3
const TEMPO_BOCADO := 1.7
## Focinho no chão (m à frente do corpo) e quanto (s) ele leva para baixar e levantar a cabeça.
const FOCINHO := 1.25
const BAIXAR := 0.45
const LIMITE_IDA := 40.0
## Distância (m) em que ele chegou aonde ia.
const CHEGADA := 0.7
## Distância (m) em que o Lume comenta a mordida e a fita da perna.
const VER := 14.0
const VER_FITA := 5.0
const OSSO_FITA := "Forearm.L"

var mundo: MundoTeralume
var posto: PostoLeitores
var criatura: Criatura
var falas: FalasBosque
var passo := Passo.LIVRE

var _t := 0.0
var _pausa := 3.0
var _vezes := 0
var _cuspiu := false
var _lida_agora := false
var _pontos: PackedVector3Array
var _veios: Array[VeioMinerio] = []
## Pontos que faltam no caminho por dentro da casa (em linha reta: a malha de navegação não entra lá).
var _rota: Array[Vector3] = []
var _cabeca: CabecaNoChao
var _comida: Array[Node3D] = []


## null = a criatura ou o Posto não existem nesta cena.
static func criar(p_mundo: MundoTeralume, p_posto: PostoLeitores, p_falas: FalasBosque) -> HistoriaCraguil:
	var c := p_mundo.criaturas.get_node_or_null(NOME) as Criatura
	if c == null or p_posto == null or Jogo.estado == null:
		return null
	var h := HistoriaCraguil.new()
	h.name = "HistoriaCraguil"
	h.mundo = p_mundo
	h.posto = p_posto
	h.criatura = c
	h.falas = p_falas
	h._pontos = c.cerebro.pontos.duplicate()
	p_mundo.add_child(h)
	h._por_fita()
	h._cabeca = CabecaNoChao.em(c.modelo)
	p_mundo.scan.carta_concluida.connect(h._ao_ler)
	if p_mundo.relogio != null:
		p_mundo.relogio.periodo_mudou.connect(h._ao_virar_periodo)
	h._montar_veios()
	h._arrumar_rotina(true)
	return h


func fase() -> RegrasPosto.Fase:
	return RegrasPosto.fase(RegrasPosto.CRAGUIL, RegrasPosto.VIRADA_CRAGUIL, Jogo.estado.cenas_vistas, Jogo.estado.colecao.scans)


func dormindo() -> bool:
	return criatura.cerebro.periodo_de_sono


func _process(delta: float) -> void:
	if not is_instance_valid(criatura) or criatura.fora_de_cena or not criatura.ativa or criatura.perdida:
		return
	_comentar()
	_t += delta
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
	# Alguém o conduz (a primeira leitura): espera.
	if criatura.conduzida:
		return
	var f := fase()
	if RegrasPosto.pode_virar(f, dormindo(), _lida_agora):
		if _t >= ESPERA_VIRADA and _livre_de_outros() and _longe_do_jogador() <= PERTO:
			_partir()
		return
	_pausa -= delta
	if _pausa > 0.0 or dormindo() or not criatura.cerebro.esperando() or not _calma():
		return
	if f == RegrasPosto.Fase.VIDA_NOVA:
		# Come o veio inteiro que achou; o resto do tempo, só passeia.
		if _comer_veio():
			_pausa = ENTRE_MORDIDAS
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
	_ir(Passo.INDO)
	criatura.conduzir(true)
	criatura.velocidade = VELOCIDADE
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
	Jogo.marcar_cena_vista(RegrasPosto.VIRADA_CRAGUIL)
	if Fluxo.cena() == mundo:
		Fluxo.autosalvar(&"cena")
	_soltar()
	_montar_veios()
	_arrumar_rotina(false)
	virou.emit()


# --- Vida nova -------------------------------------------------------------------------------------------------

## Pontos de passeio do período: de dia, os de sempre e os dois veios; à noite, a palha do Posto. `de_uma_vez` = na chegada ao
## mundo, ele já está no lugar.
func _arrumar_rotina(de_uma_vez: bool) -> void:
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
		criatura.global_position = posto.palha()
		criatura.reset_physics_interpolation()
		_deitar()
		return
	_entrar_na_rota(Passo.INDO_DORMIR, [posto.frente_da_porta(), posto.sala(), posto.palha()])
	criatura.ir_para(_rota[0])


func _entrar_na_rota(novo: Passo, rota: Array[Vector3]) -> void:
	_ir(novo)
	_rota = rota
	criatura.conduzir(true)
	criatura.velocidade = VELOCIDADE * 0.6


## Passa de ponto em ponto. true = chegou ao último.
func _seguir_rota() -> bool:
	if not _chegou(_rota[0]):
		return false
	if _rota.size() == 1:
		return true
	_rota.pop_front()
	_t = 0.0
	criatura.ir_reto(_rota[0])
	return false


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


# --- Comum -----------------------------------------------------------------------------------------------------

func _ao_ler(_s: ScanDados) -> void:
	if mundo.scan.ultima_escaneada != criatura or fase() == RegrasPosto.Fase.VIDA_NOVA:
		return
	_lida_agora = true
	if passo == Passo.MORDENDO:
		_soltar()
	# Na primeira carta do jogo quem fala é a PrimeiraLeitura.
	if criatura.conduzida or mundo.get_node_or_null(^"PrimeiraLeitura") != null:
		FalasBosque.calar(&"craguil_leu")
		return
	criatura.reconhecer(mundo.explorador, 4.0, false)
	falas.dizer(&"craguil_leu", true)


func _ao_virar_periodo(_periodo: StringName) -> void:
	_lida_agora = false
	if passo != Passo.LIVRE and passo != Passo.MORDENDO:
		return
	if passo == Passo.MORDENDO:
		_soltar()
	_t = 0.0
	_montar_veios()
	# O cérebro só sabe do período novo depois deste sinal.
	_arrumar_rotina.call_deferred(false)


func _comentar() -> void:
	if criatura.conduzida and passo != Passo.MORDENDO:
		return
	if _longe_do_jogador() <= VER_FITA:
		falas.dizer(&"fita")


func _ir(novo: Passo) -> void:
	passo = novo
	_t = 0.0


func _soltar() -> void:
	_ir(Passo.LIVRE)
	_pausa = ENTRE_MORDIDAS
	criatura.conduzir(false)


## Chegou a `lugar`? Preso no caminho por tempo demais, conta como chegada (e vai para lá, se ninguém está olhando).
func _chegou(lugar: Vector3) -> bool:
	var d := lugar - criatura.global_position
	if Vector2(d.x, d.z).length() <= CHEGADA:
		return true
	if _t < LIMITE_IDA:
		return false
	if _longe_do_jogador() > 18.0:
		criatura.global_position = lugar
		criatura.reset_physics_interpolation()
	return true


func _calma() -> bool:
	return criatura.estado_percepcao() == RegrasPercepcao.CALMA and _livre_de_outros()


## Não está usando um poder nem marcada pelo scanner. Ter visto o jogador não segura a virada: curioso, ele o seguiria
## para sempre.
func _livre_de_outros() -> bool:
	return not criatura.executor.ocupado() and mundo.scan.marcada != criatura


func _longe_do_jogador() -> float:
	return criatura.global_position.distance_to(mundo.explorador.global_position)


## Fita gasta na perna, com um número: ele já foi lido no Posto.
func _por_fita() -> void:
	var esqueletos := criatura.modelo.find_children("*", "Skeleton3D", true, false)
	if esqueletos.is_empty() or (esqueletos[0] as Skeleton3D).find_bone(OSSO_FITA) < 0:
		return
	var preso := BoneAttachment3D.new()
	preso.name = "Fita"
	preso.bone_name = OSSO_FITA
	esqueletos[0].add_child(preso)
	preso.add_child(VeioMinerio.fita("3"))
