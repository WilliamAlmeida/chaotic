class_name CerebroCriatura
extends Node
## Cérebro da criatura (ADR-0010 §2–3; ia-de-criatura.md). Máquina de estados por prioridade, reavaliada no tick de
## 10 Hz que só o AgendadorIA chama: fica no primeiro comportamento da tabela PRIORIDADE que se aplica.
## Marco A: só Rotina (passeio entre pontos de interesse) e Reagindo (travado enquanto o ExecutorPoder anuncia o
## poder espontâneo). Dormindo, Alerta e Investigando já estão na tabela e entram no Marco B (Percepção, estímulos).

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
	_ir_para_proximo()


## Só o AgendadorIA chama.
func tick(dt: float) -> void:
	tempo_total += dt
	_espontaneo_restante -= dt
	_mudar_para(_avaliar())
	if comportamento == Comportamento.REAGINDO:
		_tick_reagindo()
	else:
		_tick_rotina(dt)


func comportamento_atual() -> StringName:
	return NOMES[comportamento]


## Recálculo no sinal de virada (R11). Marco A: estado normal fixo (sem RelogioMundo).
func recalcular_estado() -> void:
	auge = false
	if executor:
		executor.auge = auge


## Segundos até o próximo poder espontâneo.
func espontaneo_restante() -> float:
	return _espontaneo_restante


func _avaliar() -> Comportamento:
	for c: Comportamento in PRIORIDADE:
		if _aplica(c):
			return c
	return Comportamento.ROTINA


func _aplica(c: Comportamento) -> bool:
	match c:
		Comportamento.REAGINDO:
			return executor != null and executor.ocupado()
		Comportamento.ROTINA:
			return true
	# Dormindo, Alerta e Investigando: Marco B.
	return false


func _mudar_para(novo: Comportamento) -> void:
	if novo == comportamento:
		return
	comportamento = novo
	comportamento_mudou.emit(comportamento_atual())


func _tick_reagindo() -> void:
	if criatura:
		criatura.parar()
	_retomar = true


func _tick_rotina(dt: float) -> void:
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


func _tentar_poder_espontaneo() -> bool:
	if executor == null:
		return false
	var usaveis: Array = []
	for p: PoderDados in executor.assinaturas():
		if executor.pode_usar(p):
			usaveis.append(p)
	if usaveis.is_empty():
		return false
	var poder: PoderDados = Sorteio.escolher(usaveis, rng) as PoderDados
	var especie: MonstroDados = criatura.especie if criatura else null
	_espontaneo_restante = RegrasCriatura.intervalo_espontaneo(especie, enfurecida, auge, ajustes, rng)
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
