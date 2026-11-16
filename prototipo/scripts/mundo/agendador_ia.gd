class_name AgendadorIA
extends Node
## Agendador da IA de criatura da Região (ADR-0010 §5; ia-de-criatura.md). Único que chama CerebroCriatura.tick().
## Cada criatura tem um acumulador defasado (fase = indice / N × periodo); a cada quadro soma delta e dá no máximo
## 1 tick por criatura, em ordem fixa por índice, sem recuperar ticks perdidos. Mede o próprio custo (ADR-0008).
## Marco B: conjunto ativo (≤ 12, ≤ 60 m, histerese) e fila de consultas de fuga.

## Período do tick (s); vem de AjustesCriatura.periodo_tick em configurar().
var periodo_tick := 0.1

var _criaturas: Array[Criatura] = []
var _cerebros: Array[CerebroCriatura] = []
var _acumuladores: PackedFloat64Array = PackedFloat64Array()
var _custo_ms := 0.0


func _init() -> void:
	process_priority = Prioridades.IA


func configurar(ajustes: AjustesCriatura) -> void:
	periodo_tick = ajustes.periodo_tick
	_refasear()


## Registra a criatura (o índice é a ordem de registro).
func registrar(c: Criatura) -> void:
	_criaturas.append(c)
	registrar_cerebro(c.cerebro)


## Registra só o cérebro (testes); registrar() usa este.
func registrar_cerebro(cerebro: CerebroCriatura) -> void:
	_cerebros.append(cerebro)
	_refasear()


## Criaturas ativas (Marco A: todas; o LOD entra no Marco B). A Câmera filtra por visibilidade.
func criaturas_ativas() -> Array[Criatura]:
	return _criaturas.duplicate()


## Custo do último avancar() em milissegundos.
func custo_ultimo_quadro_ms() -> float:
	return _custo_ms


## Avança um quadro; devolve quantos ticks foram dados.
func avancar(delta: float) -> int:
	var t0: int = Time.get_ticks_usec()
	var ticks := 0
	for i: int in _cerebros.size():
		_acumuladores[i] += delta
		if _acumuladores[i] >= periodo_tick:
			# No máximo 1 tick por quadro: o excedente além de um período é descartado.
			_acumuladores[i] = fmod(_acumuladores[i] - periodo_tick, periodo_tick)
			_cerebros[i].tick(periodo_tick)
			ticks += 1
	_custo_ms = float(Time.get_ticks_usec() - t0) / 1000.0
	return ticks


func _process(delta: float) -> void:
	avancar(delta)


func _refasear() -> void:
	var n: int = _cerebros.size()
	_acumuladores.resize(n)
	for i: int in n:
		_acumuladores[i] = RegrasCriatura.fase_inicial(i, n, periodo_tick)
