class_name RelogioMundo
extends Node
## Relógio único do mundo de Teralume (tempo-e-clima.md; ADR-0002: filho da autoload Jogo, injetado nos
## componentes e testável com dublê). Quatro períodos em ordem fixa; o relógio só anda quando um mundo o liga
## (`retomar()`) e o contexto é Exploração: para no Salão, na luta, na Pausa, em menus e na escolha do Nó (regra 2).
## Na virada (natural ou por descanso) cada região sorteia o clima pelos pesos de BiomaDados.pesos_clima, com a
## regra de não repetição (RegrasTempo). O estado mora no EstadoJogo (o Jogo liga o relógio ao estado); o sorteio
## de cada virada usa um gerador derivado da semente do mundo e do número da virada (ADR-0005, domínio "clima").
## Ordem no quadro da virada (R11): o estado lógico muda e o sinal sai na hora; quem ouve recalcula no próprio sinal.

## O período virou (o estado lógico já é o novo).
signal periodo_mudou(periodo: StringName)
## O clima de uma região foi sorteado na virada (sai para todas as regiões, mesmo que repita).
signal clima_mudou(regiao: StringName, clima: StringName)

## Ajustes do ciclo; null usa Dados.ajustes(&"tempo").
var ajustes: AjustesTempo
## true enquanto um mundo está aberto (o relógio pode andar).
var andando := false
## Exigir o contexto Exploração para andar (os testes desligam para chamar avancar() à mão).
var exigir_exploracao := true
## Regiões que sorteiam clima: {id: BiomaDados}. Padrão: as do catálogo.
var regioes: Dictionary = {}

var _estado: EstadoJogo


## Liga o relógio a um estado de jogo (o Jogo chama em novo_jogo). Estado sem climas recebe o sorteio inicial.
func ligar(estado: EstadoJogo) -> void:
	_estado = estado
	if ajustes == null:
		ajustes = Dados.ajustes(&"tempo") as AjustesTempo
	if regioes.is_empty():
		for id: String in Dados.regioes:
			regioes[StringName(id)] = Dados.regioes[id]
	if _estado != null and _estado.climas.is_empty():
		_sortear_climas()


## Começa um mundo novo: período inicial dos ajustes, 0 s decorridos e climas sorteados.
func iniciar(estado: EstadoJogo) -> void:
	_estado = estado
	if ajustes == null:
		ajustes = Dados.ajustes(&"tempo") as AjustesTempo
	_estado.periodo = ajustes.periodo_inicial if RegrasTempo.PERIODOS.has(ajustes.periodo_inicial) else RegrasTempo.DIA
	_estado.tempo_no_periodo = 0.0
	_estado.viradas = 0
	_estado.climas.clear()
	_estado.historico_climas.clear()
	ligar(estado)


## Para o relógio (Salão, luta, saída do mundo).
func pausar() -> void:
	andando = false


## Deixa o relógio andar (o mundo chama ao entrar).
func retomar() -> void:
	andando = true


## Período atual.
func periodo() -> StringName:
	return _estado.periodo if _estado != null else RegrasTempo.DIA


## Clima atual da região (limpo se ela não tiver sorteio).
func clima(regiao: StringName) -> StringName:
	if _estado == null:
		return RegrasTempo.LIMPO
	return _estado.climas.get(regiao, RegrasTempo.LIMPO)


## Segundos já passados no período.
func tempo_decorrido() -> float:
	return _estado.tempo_no_periodo if _estado != null else 0.0


## tempo_ate_virada = duração do período − tempo decorrido (Formulas).
func tempo_ate_virada() -> float:
	return maxf(0.0, ajustes.duracao(periodo()) - tempo_decorrido())


## Fração já passada do período (0..1; o HUD desenha o anel do tempo até a virada).
func fracao_periodo() -> float:
	return clampf(tempo_decorrido() / ajustes.duracao(periodo()), 0.0, 1.0)


## Índice de momento favorável (0..2) da espécie na região, agora.
func indice_momento(especie: MonstroDados, regiao: StringName) -> int:
	return RegrasTempo.indice_momento(periodo(), clima(regiao), especie)


## Chances de clima do próximo período na região (previsão do Nó; aplica a não repetição).
func previsao(regiao: StringName) -> Dictionary:
	var b: BiomaDados = regioes.get(regiao)
	if b == null:
		return {RegrasTempo.LIMPO: 1.0}
	var proximo := RegrasTempo.proximo_periodo(periodo())
	return RegrasTempo.chances(b.pesos_do_periodo(proximo), _historico(regiao))


## Avança `dt` segundos de exploração; vira quantos períodos couberem. Devolve quantas viradas houve.
func avancar(dt: float) -> int:
	if _estado == null or dt <= 0.0:
		return 0
	_estado.tempo_no_periodo += dt
	var viradas := 0
	var dur := ajustes.duracao(_estado.periodo)
	while _estado.tempo_no_periodo >= dur:
		_estado.tempo_no_periodo -= dur
		_virar()
		viradas += 1
		dur = ajustes.duracao(_estado.periodo)
	return viradas


## Descanso no Nó (regra 4): salta para o início do próximo período e sorteia os climas de novo.
func descansar() -> void:
	if _estado == null:
		return
	_estado.tempo_no_periodo = 0.0
	_virar()


func _process(delta: float) -> void:
	if not andando or _estado == null:
		return
	if exigir_exploracao and not Entrada.em(Entrada.Contexto.EXPLORACAO):
		return
	avancar(delta)


func _virar() -> void:
	_estado.periodo = RegrasTempo.proximo_periodo(_estado.periodo)
	_estado.viradas += 1
	_sortear_climas()
	periodo_mudou.emit(_estado.periodo)
	for id: StringName in _ordem_regioes():
		clima_mudou.emit(id, _estado.climas[id])


func _sortear_climas() -> void:
	for id: StringName in _ordem_regioes():
		var b: BiomaDados = regioes[id]
		var rng := Sorteio.gerador(_estado.semente_mundo, StringName("clima:%s:%d" % [id, _estado.viradas]))
		var historico := _historico(id)
		var c := RegrasTempo.sortear_clima(b.pesos_do_periodo(_estado.periodo), historico, rng)
		_estado.climas[id] = c
		historico.append(c)
		while historico.size() > RegrasTempo.REPETICOES_MAX:
			historico.pop_front()
		_estado.historico_climas[id] = historico


func _historico(id: StringName) -> Array:
	return (_estado.historico_climas.get(id, []) as Array).duplicate()


## Regiões em ordem fixa (a do MapaTeralume primeiro), para o sorteio não depender da ordem do dicionário.
func _ordem_regioes() -> Array[StringName]:
	var r: Array[StringName] = []
	for id: StringName in MapaTeralume.IDS:
		if regioes.has(id):
			r.append(id)
	var resto: Array = regioes.keys()
	resto.sort()
	for id: Variant in resto:
		if not r.has(StringName(id)):
			r.append(StringName(id))
	return r
