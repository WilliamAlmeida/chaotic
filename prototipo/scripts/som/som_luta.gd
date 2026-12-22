class_name SomLuta
extends Node
## Som da luta (filho da Batalha, criado por ela). Só ouve: sinais dos dois Lutador e da Batalha; não muda nada
## da luta e não usa o Sorteio (ADR-0005, ADR-0011). Lançamento e impacto de cada poder vêm da tabela por
## arquétipo × elemento (Som.id_lancamento / id_impacto).

## Dano final a partir do qual o golpe básico soa "pesado".
const DANO_PESADO := 12.0
## Fração da Energia do jogador abaixo da qual toca o aviso de energia baixa.
const ENERGIA_BAIXA := 0.25
## Poderes com aviso (preparo) menor que isto não tocam o som de aviso (s).
const PREPARO_MINIMO_AVISO := 0.2

## Defina antes de adicionar à árvore.
var batalha: Batalha

var _t := 0.0
## Lançamentos agendados para depois do preparo: {"t": float, "poder": PoderDados, "lutador": Lutador}.
var _agenda: Array[Dictionary] = []
var _energia_baixa_tocada := false
var _prontas: Array[bool] = []
var _mao_cheia: Array[bool] = []
var _esquivando: Dictionary = {}


func _ready() -> void:
	Som.trocar_musica(&"musica_luta", 0.8)
	for l: Lutador in [batalha.jogador, batalha.inimigo]:
		l.poder_usado.connect(_ao_poder_usado.bind(l))
		l.golpe_calculado.connect(_ao_golpe.bind(l))
		l.desviou.connect(_ao_desviou)
		l.empurrado.connect(_ao_empurrado.bind(l))
		l.atordoamento_aplicado.connect(_ao_atordoado.bind(l))
		l.derrotado.connect(_ao_derrotado)
		_esquivando[l] = false
	for a: Armadilha in batalha.arena.armadilhas():
		a.mudou.connect(_ao_armadilha.bind(a))
	batalha.round_iniciado.connect(_ao_round_iniciado)
	batalha.round_terminou.connect(_ao_round_terminou)
	_guardar_recargas()


func _physics_process(delta: float) -> void:
	_t += delta
	for i in range(_agenda.size() - 1, -1, -1):
		var item := _agenda[i]
		if _t >= float(item["t"]):
			_agenda.remove_at(i)
			var l := item["lutador"] as Lutador
			if is_instance_valid(l):
				Som.tocar_lancamento(item["poder"] as PoderDados, l.centro())
	if not batalha.em_andamento:
		return
	for l: Lutador in [batalha.jogador, batalha.inimigo]:
		var esq := l.esquivando()
		if esq and not _esquivando[l]:
			Som.tocar(&"esquiva", l.global_position)
		_esquivando[l] = esq
	var j := batalha.jogador
	if j.vivo() and j.energia_max > 0.0:
		var fracao := j.energia / j.energia_max
		if fracao < ENERGIA_BAIXA and not _energia_baixa_tocada:
			_energia_baixa_tocada = true
			Som.tocar(&"energia_baixa")
		elif fracao > ENERGIA_BAIXA + 0.1:
			_energia_baixa_tocada = false
	_comparar_recargas()


func _guardar_recargas() -> void:
	var j := batalha.jogador
	_prontas.clear()
	for i in j.assinaturas.size():
		_prontas.append(j.assinatura_pronta(i))
	_mao_cheia.clear()
	for i in j.mao.slots.size():
		_mao_cheia.append(j.mao.slots[i] != null)


## Recarga pronta do jogador: assinatura que ficou pronta ou carta que voltou à mão.
func _comparar_recargas() -> void:
	var j := batalha.jogador
	for i in j.assinaturas.size():
		var pronta := j.assinatura_pronta(i)
		if i < _prontas.size() and pronta and not _prontas[i]:
			Som.tocar(&"recarga_pronta")
		if i < _prontas.size():
			_prontas[i] = pronta
	for i in j.mao.slots.size():
		var cheia := j.mao.slots[i] != null
		if i < _mao_cheia.size() and cheia and not _mao_cheia[i]:
			Som.tocar(&"recarga_pronta")
		if i < _mao_cheia.size():
			_mao_cheia[i] = cheia


func _ao_poder_usado(poder: PoderDados, _assinatura: bool, l: Lutador) -> void:
	if poder.arquetipo == "basico":
		Som.tocar(&"golpe_basico", l.centro())
		return
	var preparo := l.tempo_preparo(poder)
	if preparo >= PREPARO_MINIMO_AVISO:
		Som.tocar(&"aviso_golpe", l.centro(), 0.0, 0.0 if l != batalha.jogador else -4.0)
	_agenda.append({"t": _t + preparo, "poder": poder, "lutador": l})


func _ao_golpe(alvo: Lutador, poder: PoderDados, _ctx: ContextoDano, res: ResultadoDano, final: float, _autor: Lutador) -> void:
	var pos := alvo.centro()
	if poder.arquetipo == "basico":
		Som.tocar(&"impacto_pesado" if final >= DANO_PESADO else &"impacto_leve", pos)
	else:
		Som.tocar_impacto(poder, pos)
	if res.critico:
		Som.tocar(&"impacto_critico", pos)
	if res.absorvido > 0.0:
		Som.tocar(&"escudo_absorve", pos)


func _ao_desviou(quem: Lutador) -> void:
	Som.tocar(&"esquiva", quem.global_position)


func _ao_empurrado(impulso: float, l: Lutador) -> void:
	Som.tocar(&"empurrao", l.global_position, 0.0, clampf(linear_to_db(maxf(impulso, 0.1) / 6.0), -9.0, 3.0))


func _ao_atordoado(segundos: float, l: Lutador) -> void:
	if segundos > 0.0:
		Som.tocar(&"atordoado", l.global_position)


func _ao_armadilha(estado: Armadilha.Fase, a: Armadilha) -> void:
	if a is CogumeloMola and estado == Armadilha.Fase.RECARGA:
		Som.tocar(&"pulo", a.global_position, 0.0, 3.0)
	elif a is Geiser and estado == Armadilha.Fase.AVISO:
		Som.tocar(&"aviso_golpe", a.global_position)
	elif a is Geiser and estado == Armadilha.Fase.ATIVA:
		Som.tocar(&"impacto_area_brasa", a.global_position)
	elif a is Redemoinho and estado == Armadilha.Fase.AVISO:
		Som.tocar(&"aviso_golpe", a.global_position)
	elif a is Redemoinho and estado == Armadilha.Fase.ATIVA:
		Som.tocar(&"lancar_area_tempestade", a.global_position)
	elif a is TorreChoque and estado == Armadilha.Fase.AVISO:
		Som.tocar(&"aviso_golpe", a.global_position)
	elif a is TorreChoque and estado == Armadilha.Fase.ATIVA:
		Som.tocar(&"impacto_area_tempestade", a.global_position)
	elif a is JatoAgua and estado == Armadilha.Fase.ATIVA:
		Som.tocar(&"impacto_area_mare", a.global_position)
	elif a is PilarInstavel and estado == Armadilha.Fase.AVISO:
		Som.tocar(&"aviso_golpe", a.global_position)
	elif a is PilarInstavel and estado == Armadilha.Fase.RECARGA:
		Som.tocar(&"impacto_area_pedra", a.global_position)


func _ao_derrotado(l: Lutador) -> void:
	Som.tocar(&"ko", l.centro())


func _ao_round_iniciado(_numero: int, _refeito: bool) -> void:
	_energia_baixa_tocada = false
	_agenda.clear()
	_guardar_recargas()
	Som.tocar(&"luta_round_inicio")


func _ao_round_terminou(_numero: int, vencedor: int, motivo: StringName) -> void:
	_agenda.clear()
	if motivo == &"ring_out":
		Som.tocar(&"ring_out")
	var need := batalha.ajustes.rounds_para_vencer
	if vencedor == Batalha.LADO_A and batalha.placar_a.vitorias >= need:
		Som.tocar(&"luta_vitoria")
	elif vencedor == Batalha.LADO_B and batalha.placar_b.vitorias >= need:
		Som.tocar(&"luta_derrota")
	else:
		Som.tocar(&"round_fim")
