class_name AgendadorIA
extends Node
## Agendador da IA de criatura da Região (ADR-0010 §5; ia-de-criatura.md). Único que chama CerebroCriatura.tick().
## Cada criatura tem um acumulador defasado (fase = indice / N × periodo); a cada quadro soma delta e dá no máximo
## 1 tick por criatura, em ordem fixa por índice, sem recuperar ticks perdidos. Mede o próprio custo (ADR-0008).
## Conjunto ativo (mundo de Teralume): com uma `referencia` (o Explorador), só as criaturas a até `raio_ativo` dela
## (no máximo `max_ativas`, as mais perto) pensam e se movem; as outras ficam paradas e sem custo (sem tick e sem
## física). Quem já está ativa só sai depois de `histerese` metros a mais. Sem referencia, todas ficam ativas.

## Período do tick (s); vem de AjustesCriatura.periodo_tick em configurar().
var periodo_tick := 0.1
## Raio do conjunto ativo (m); vem de AjustesCriatura.distancia_lod em configurar() (60 m, ia-de-criatura.md).
var raio_ativo := 60.0
## Folga (m) para uma criatura ativa sair do conjunto (evita liga-desliga na borda). Origem: estimativa.
@export var histerese := 6.0
## Teto do conjunto ativo. Origem: ADR-0010 §5 (≤ 12 decidindo).
@export var max_ativas := 12
## A cada quanto tempo (s) o conjunto ativo é recalculado. Origem: estimativa (barato e sem atraso perceptível).
@export var intervalo_conjunto := 0.25
## Ponto de referência do conjunto ativo (o Explorador); null = todas ativas.
var referencia: Node3D

var _criaturas: Array[Criatura] = []
var _cerebros: Array[CerebroCriatura] = []
var _acumuladores: PackedFloat64Array = PackedFloat64Array()
var _ativa: PackedByteArray = PackedByteArray()
var _custo_ms := 0.0
var _ate_conjunto := 0.0


func _init() -> void:
	process_priority = Prioridades.IA


func configurar(ajustes: AjustesCriatura) -> void:
	periodo_tick = ajustes.periodo_tick
	raio_ativo = ajustes.distancia_lod
	_refasear()


## Registra a criatura (o índice é a ordem de registro).
func registrar(c: Criatura) -> void:
	_criaturas.append(c)
	registrar_cerebro(c.cerebro)


## Registra só o cérebro (testes); registrar() usa este.
func registrar_cerebro(cerebro: CerebroCriatura) -> void:
	_cerebros.append(cerebro)
	_ativa.append(1)
	_refasear()
	_ate_conjunto = 0.0


## Criaturas ativas (as que pensam agora), na ordem de registro. A Câmera filtra por visibilidade.
func criaturas_ativas() -> Array[Criatura]:
	var r: Array[Criatura] = []
	for i: int in _cerebros.size():
		var c: Criatura = _cerebros[i].criatura
		if _ativa[i] == 1 and c != null:
			r.append(c)
	return r


## true se a criatura está no conjunto ativo.
func esta_ativa(c: Criatura) -> bool:
	for i: int in _cerebros.size():
		if _cerebros[i].criatura == c:
			return _ativa[i] == 1
	return false


## Quantas criaturas estão no conjunto ativo.
func n_ativas() -> int:
	var n := 0
	for v: int in _ativa:
		n += v
	return n


## Custo do último avancar() em milissegundos.
func custo_ultimo_quadro_ms() -> float:
	return _custo_ms


## Recalcula agora o conjunto ativo pela distância à referência.
func atualizar_conjunto() -> void:
	_ate_conjunto = intervalo_conjunto
	if referencia == null or not is_instance_valid(referencia):
		for i: int in _ativa.size():
			_definir(i, true)
		return
	var p: Vector3 = referencia.global_position
	var candidatos: Array[Vector2] = []
	for i: int in _cerebros.size():
		var c: Criatura = _cerebros[i].criatura
		if c == null or not c.is_inside_tree():
			continue
		var d: float = Vector2(c.global_position.x - p.x, c.global_position.z - p.z).length()
		var limite: float = raio_ativo + (histerese if _ativa[i] == 1 else 0.0)
		if d <= limite:
			candidatos.append(Vector2(d, i))
	candidatos.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	var escolhidas := {}
	for k: int in mini(candidatos.size(), max_ativas):
		escolhidas[int(candidatos[k].y)] = true
	for i: int in _cerebros.size():
		if _cerebros[i].criatura != null:
			_definir(i, escolhidas.has(i))


## Avança um quadro; devolve quantos ticks foram dados.
func avancar(delta: float) -> int:
	var t0: int = Time.get_ticks_usec()
	_ate_conjunto -= delta
	if _ate_conjunto <= 0.0:
		atualizar_conjunto()
	var ticks := 0
	for i: int in _cerebros.size():
		if _ativa[i] == 0:
			continue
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


func _definir(i: int, valor: bool) -> void:
	var antes: bool = _ativa[i] == 1
	_ativa[i] = 1 if valor else 0
	var c: Criatura = _cerebros[i].criatura
	if c != null and (antes != valor or c.ativa != valor):
		c.definir_ativa(valor)


func _refasear() -> void:
	var n: int = _cerebros.size()
	_acumuladores.resize(n)
	for i: int in n:
		_acumuladores[i] = RegrasCriatura.fase_inicial(i, n, periodo_tick)
