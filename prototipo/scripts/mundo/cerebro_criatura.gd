class_name CerebroCriatura
extends Node
## Cérebro da criatura (ADR-0010 §2–3; ia-de-criatura.md). Máquina de estados por prioridade, reavaliada no tick de
## 10 Hz que só o AgendadorIA chama: fica no primeiro comportamento da tabela PRIORIDADE que se aplica.
## Rotina (passeio entre pontos de interesse), Reagindo (travado enquanto prepara e anuncia um poder, espontâneo ou
## em resposta a um estímulo) e Investigando (vai até o ponto de um estímulo médio). Consome os estímulos da
## Provocação (provocacao-e-estimulos.md, regras 3, 4 e 16): atenua pela distância e pela habituação e reage pela
## faixa. Dormindo e Alerta já estão na tabela e entram no Marco B (Percepção).

enum Comportamento { DORMINDO, ALERTA, REAGINDO, INVESTIGANDO, ROTINA }

## Ordem de avaliação, da maior para a menor prioridade.
const PRIORIDADE: Array[Comportamento] = [
	Comportamento.DORMINDO, Comportamento.ALERTA, Comportamento.REAGINDO, Comportamento.INVESTIGANDO,
	Comportamento.ROTINA,
]
const NOMES: Dictionary = {
	Comportamento.DORMINDO: &"dormindo", Comportamento.ALERTA: &"alerta", Comportamento.REAGINDO: &"reagindo",
	Comportamento.INVESTIGANDO: &"investigando", Comportamento.ROTINA: &"rotina",
}

signal comportamento_mudou(novo: StringName)
## Um estímulo foi avaliado: intensidade percebida e faixa (RegrasProvocacao.NOTAR/INVESTIGAR/REAGIR/DESCARTADO).
signal estimulo_avaliado(tipo: StringName, percebida: float, faixa: StringName)
## A criatura vai usar um poder em `segundos` (reação a um estímulo, ou aviso antes do poder espontâneo).
signal preparando_poder(segundos: float)

var criatura: Criatura
var executor: ExecutorPoder
var ajustes: AjustesCriatura
var rng: RandomNumberGenerator
var pontos: PackedVector3Array = PackedVector3Array()
var comportamento: Comportamento = Comportamento.ROTINA
## Tempo de jogo somado pelos ticks (s).
var tempo_total := 0.0
## Primeiro intervalo espontâneo sorteado ao nascer (renascimento semeado).
var primeiro_intervalo := 0.0
## Ponto de interesse atual.
var destino := Vector3.ZERO
## Modificadores (Marco B: fúria e auge pelo relógio).
var enfurecida := false
var auge := false

var _espontaneo_restante := 0.0
var _indice_ponto := -1
var _esperando := false
var _espera := 0.0
var _trajeto := 0.0
var _retomar := false
## Habituação: tipo do estímulo -> tempos (tempo_total) dos estímulos recebidos na janela.
var _habito: Dictionary = {}
var _reacao_pendente := false
var _reacao_restante := 0.0
var _reacao_poder: PoderDados
var _reacao_ponto := Vector3.ZERO
var _investigar_restante := 0.0
var _investigar_ponto := Vector3.ZERO
var _investigar_andando := false
var _avisou_espontaneo := false


## Chamado por Criatura.configurar(). c pode ser null nos testes de regra.
func configurar(c: Criatura, p_executor: ExecutorPoder, p_ajustes: AjustesCriatura, p_rng: RandomNumberGenerator,
		p_pontos: PackedVector3Array) -> void:
	criatura = c
	executor = p_executor
	ajustes = p_ajustes
	rng = p_rng
	pontos = p_pontos
	comportamento = Comportamento.ROTINA
	tempo_total = 0.0
	primeiro_intervalo = RegrasCriatura.primeiro_intervalo(ajustes, rng)
	_espontaneo_restante = primeiro_intervalo
	_indice_ponto = -1
	_esperando = false
	_retomar = false
	_habito.clear()
	_reacao_pendente = false
	_reacao_poder = null
	_investigar_restante = 0.0
	_avisou_espontaneo = false
	_ir_para_proximo()


## Só o AgendadorIA chama.
func tick(dt: float) -> void:
	tempo_total += dt
	_espontaneo_restante -= dt
	_mudar_para(_avaliar())
	match comportamento:
		Comportamento.REAGINDO:
			_tick_reagindo(dt)
		Comportamento.INVESTIGANDO:
			_tick_investigando(dt)
		_:
			_tick_rotina(dt)


func comportamento_atual() -> StringName:
	return NOMES[comportamento]


## Recálculo no sinal de virada (R11): no auge, o poder espontâneo vem mais rápido (f_ritmo_auge) e a recarga do
## executor cai (ia-de-criatura.md; R8). A criatura chama com o estado do momento lido do relógio.
func recalcular_estado(no_auge: bool = false) -> void:
	auge = no_auge
	if executor:
		executor.auge = auge


## Segundos até o próximo poder espontâneo.
func espontaneo_restante() -> float:
	return _espontaneo_restante


## Recebe um estímulo da Provocação e devolve a faixa da reação (RegrasProvocacao). Fora do raio: NENHUMA, e não
## conta. Em "Reagindo": DESCARTADO, mas conta para a habituação (regra 16, A5). REAGIR prepara um poder em
## atraso_reacao segundos, virada para a origem; sem poder pronto, cai para INVESTIGAR. Nunca fere a criatura.
func receber_estimulo(e: Estimulo) -> StringName:
	if ajustes == null or e == null:
		return RegrasProvocacao.NENHUMA
	var d: float = 0.0
	if e.raio > 0.0:
		var pos: Vector3 = criatura.global_position if criatura else Vector3.ZERO
		d = pos.distance_to(e.posicao)
		if d >= e.raio:
			return RegrasProvocacao.NENHUMA
	var antigos: PackedFloat64Array = _habito.get(e.tipo, PackedFloat64Array())
	var recentes := PackedFloat64Array()
	for t: float in antigos:
		if tempo_total - t <= ajustes.habito_janela:
			recentes.append(t)
	var n: int = recentes.size()
	recentes.append(tempo_total)
	_habito[e.tipo] = recentes
	var percebida: float = RegrasProvocacao.intensidade_percebida(e.intensidade, d, e.raio, n, ajustes.habito_base)
	if _reacao_pendente or comportamento == Comportamento.REAGINDO or (executor != null and executor.ocupado()):
		estimulo_avaliado.emit(e.tipo, percebida, RegrasProvocacao.DESCARTADO)
		return RegrasProvocacao.DESCARTADO
	var faixa: StringName = RegrasProvocacao.faixa(percebida, ajustes.limiar_investigar, ajustes.limiar_reagir)
	var foco: Vector3 = e.origem if e.tem_origem else e.posicao
	if faixa == RegrasProvocacao.REAGIR:
		var poder: PoderDados = _escolher_usavel()
		if poder == null:
			faixa = RegrasProvocacao.INVESTIGAR
		else:
			_reacao_pendente = true
			_reacao_restante = ajustes.atraso_reacao
			_reacao_poder = poder
			_reacao_ponto = foco
			_investigar_restante = 0.0
			if criatura:
				criatura.parar()
				criatura.olhar_para(foco)
			_retomar = true
			_mudar_para(Comportamento.REAGINDO)
			preparando_poder.emit(ajustes.atraso_reacao)
	if faixa == RegrasProvocacao.INVESTIGAR:
		_investigar_restante = ajustes.tempo_investigar
		_investigar_ponto = foco
		# A pedra que acertou não deixa ponto para visitar: a criatura só encara de onde ela veio.
		_investigar_andando = not e.tem_origem
		if criatura:
			if _investigar_andando:
				criatura.ir_para(e.posicao)
			else:
				criatura.parar()
				criatura.olhar_para(foco)
		_retomar = true
		_mudar_para(Comportamento.INVESTIGANDO)
	elif faixa == RegrasProvocacao.NOTAR and criatura:
		criatura.olhar_para(e.posicao)
	estimulo_avaliado.emit(e.tipo, percebida, faixa)
	return faixa


func _avaliar() -> Comportamento:
	for c: Comportamento in PRIORIDADE:
		if _aplica(c):
			return c
	return Comportamento.ROTINA


func _aplica(c: Comportamento) -> bool:
	match c:
		Comportamento.REAGINDO:
			return _reacao_pendente or (executor != null and executor.ocupado())
		Comportamento.INVESTIGANDO:
			return _investigar_restante > 0.0
		Comportamento.ROTINA:
			return true
	# Dormindo e Alerta: Marco B.
	return false


func _mudar_para(novo: Comportamento) -> void:
	if novo == comportamento:
		return
	comportamento = novo
	comportamento_mudou.emit(comportamento_atual())


func _tick_reagindo(dt: float) -> void:
	if criatura:
		criatura.parar()
	_retomar = true
	if not _reacao_pendente:
		return
	_reacao_restante -= dt
	if _reacao_restante > 0.0001:
		return
	_reacao_pendente = false
	if executor != null and executor.pode_usar(_reacao_poder):
		var especie: MonstroDados = criatura.especie if criatura else null
		_espontaneo_restante = RegrasCriatura.intervalo_espontaneo(especie, enfurecida, auge, ajustes, rng)
		_avisou_espontaneo = false
		executor.usar(_reacao_poder, _reacao_ponto)


func _tick_investigando(dt: float) -> void:
	_investigar_restante -= dt
	_retomar = true
	if criatura == null:
		return
	if _investigar_andando and criatura.chegou():
		_investigar_andando = false
		criatura.parar()
		criatura.olhar_para(_investigar_ponto)


func _tick_rotina(dt: float) -> void:
	if not _avisou_espontaneo and _espontaneo_restante > 0.0 \
			and _espontaneo_restante <= ajustes.aviso_previo_poder and _escolher_usavel(false) != null:
		_avisou_espontaneo = true
		preparando_poder.emit(_espontaneo_restante)
	if _espontaneo_restante <= 0.0 and _tentar_poder_espontaneo():
		return
	if criatura == null:
		return
	if _esperando:
		_espera -= dt
		if _espera <= 0.0:
			_esperando = false
			_ir_para_proximo()
		return
	if _retomar:
		_retomar = false
		criatura.ir_para(destino)
	_trajeto += dt
	if criatura.chegou() or _trajeto >= ajustes.tempo_max_trajeto:
		criatura.parar()
		_esperando = true
		_espera = rng.randf_range(ajustes.espera_ponto_min, ajustes.espera_ponto_max)


## Assinatura pronta para usar agora (null se nenhuma). sortear = false devolve a primeira, sem gastar o gerador.
func _escolher_usavel(sortear: bool = true) -> PoderDados:
	if executor == null:
		return null
	var usaveis: Array = []
	for p: PoderDados in executor.assinaturas():
		if executor.pode_usar(p):
			usaveis.append(p)
	if usaveis.is_empty():
		return null
	if not sortear:
		return usaveis[0] as PoderDados
	return Sorteio.escolher(usaveis, rng) as PoderDados


func _tentar_poder_espontaneo() -> bool:
	var poder: PoderDados = _escolher_usavel()
	if poder == null:
		return false
	var especie: MonstroDados = criatura.especie if criatura else null
	_espontaneo_restante = RegrasCriatura.intervalo_espontaneo(especie, enfurecida, auge, ajustes, rng)
	_avisou_espontaneo = false
	var mira := Vector3.ZERO
	if criatura:
		criatura.parar()
		mira = criatura.global_position - criatura.global_basis.z * ajustes.distancia_mira_poder
	executor.usar(poder, mira)
	_retomar = true
	_mudar_para(Comportamento.REAGINDO)
	return true


func _ir_para_proximo() -> void:
	_trajeto = 0.0
	if pontos.is_empty():
		return
	var i: int
	if _indice_ponto < 0 or pontos.size() == 1:
		i = rng.randi_range(0, pontos.size() - 1)
	else:
		i = rng.randi_range(0, pontos.size() - 2)
		if i >= _indice_ponto:
			i += 1
	_indice_ponto = i
	destino = pontos[i]
	if criatura:
		criatura.ir_para(destino)
