extends GdUnitTestSuite
## Melhor de 3 na Batalha (combate-na-rede.md R1, R6, R15, AC 1, 2, 5; ADR-0007): 2 rounds encerram a
## luta, o round 2 começa com Energia cheia, empate no mesmo tick refaz o round uma vez e KO + ring-out
## no mesmo tick é empate. Story luta-com-carta/002.

const SEMENTE := 7

var _batalha: Batalha
## [numero, refeito, energia_jogador, energia_inimigo] a cada round_iniciado.
var _rounds: Array = []
## [numero, vencedor, motivo] a cada round_terminou.
var _fins: Array = []
## [vitoria, detalhes] no terminou.
var _terminou: Array = []


func before_test() -> void:
	_rounds = []
	_fins = []
	_terminou = []
	var rng := Sorteio.gerador(SEMENTE, &"teste")
	var cfg := ConfigPartida.new()
	cfg.jogador = Dados.gerar_loadout_ia(null, rng)
	cfg.inimigo = Dados.gerar_loadout_ia(cfg.jogador.monstro, rng)
	cfg.local = load("res://dados/locais/patio_primeiro_eco.tres") as LocalDados
	cfg.semente = SEMENTE
	cfg.simulacao = true
	var aj := (Dados.ajustes(&"combate") as AjustesCombate).duplicate() as AjustesCombate
	aj.intro_local = 0.05
	aj.intro_iniciativa = 0.05
	aj.intro_equipamentos = 0.05
	aj.intervalo_rounds = 0.05
	_batalha = (load("res://cenas/batalha.tscn") as PackedScene).instantiate() as Batalha
	_batalha.config = cfg
	_batalha.ajustes = aj
	_batalha.round_iniciado.connect(func(n: int, refeito: bool) -> void:
		_rounds.append([n, refeito, _batalha.jogador.energia, _batalha.inimigo.energia]))
	_batalha.round_terminou.connect(func(n: int, v: int, m: StringName) -> void: _fins.append([n, v, m]))
	_batalha.terminou.connect(func(v: bool, d: Dictionary) -> void: _terminou.append([v, d]))
	add_child(_batalha)


func after_test() -> void:
	if is_instance_valid(_batalha):
		_batalha.free()


func _esperar(cond: Callable, max_quadros := 900) -> bool:
	for i in max_quadros:
		if cond.call():
			return true
		await get_tree().physics_frame
	return bool(cond.call())


func test_dois_rounds_vencidos_encerram_sem_terceiro() -> void:
	assert_bool(await _esperar(func() -> bool: return _rounds.size() >= 1)).is_true()
	_batalha.inimigo.receber_dano(1.0e6)
	assert_bool(await _esperar(func() -> bool: return _rounds.size() >= 2)).is_true()
	assert_int(_rounds[1][0]).is_equal(2)
	assert_int(_batalha.placar_a.vitorias).is_equal(1)
	# Round 2 com Energia cheia nos dois lados (R1).
	assert_float(_rounds[1][2]).is_equal(_batalha.jogador.energia_max)
	assert_float(_rounds[1][3]).is_equal(_batalha.inimigo.energia_max)
	assert_bool(_batalha.inimigo.vivo()).is_true()
	_batalha.inimigo.receber_dano(1.0e6)
	assert_bool(await _esperar(func() -> bool: return not _terminou.is_empty())).is_true()
	assert_bool(_terminou[0][0]).is_true()
	assert_str(_terminou[0][1]["rounds"]).is_equal("2-0")
	assert_int(_rounds.size()).is_equal(2)
	assert_int(_batalha.round_atual).is_equal(2)


func test_empate_refaz_o_round_uma_vez_e_o_segundo_vai_ao_desempate() -> void:
	assert_bool(await _esperar(func() -> bool: return _rounds.size() >= 1)).is_true()
	_batalha.jogador.receber_dano(1.0e6)
	_batalha.inimigo.receber_dano(1.0e6)
	assert_bool(await _esperar(func() -> bool: return _rounds.size() >= 2)).is_true()
	assert_int(_fins[0][1]).is_equal(Batalha.EMPATE)
	assert_int(_rounds[1][0]).is_equal(1)
	assert_bool(_rounds[1][1]).is_true()
	assert_int(_batalha.placar_a.vitorias + _batalha.placar_b.vitorias).is_equal(0)
	_batalha.jogador.receber_dano(1.0e6)
	_batalha.inimigo.receber_dano(1.0e6)
	assert_bool(await _esperar(func() -> bool: return _rounds.size() >= 3)).is_true()
	assert_int(_fins[1][1]).is_not_equal(Batalha.EMPATE)
	assert_int(_batalha.placar_a.vitorias + _batalha.placar_b.vitorias).is_equal(1)
	assert_int(_rounds[2][0]).is_equal(2)
	assert_bool(_rounds[2][1]).is_false()


func test_ko_e_ring_out_no_mesmo_tick_sao_empate() -> void:
	assert_bool(await _esperar(func() -> bool: return _rounds.size() >= 1)).is_true()
	_batalha.jogador.global_position = Vector3(0.0, -100.0, 0.0)
	_batalha.inimigo.receber_dano(1.0e6)
	assert_bool(await _esperar(func() -> bool: return _fins.size() >= 1)).is_true()
	assert_int(_fins[0][1]).is_equal(Batalha.EMPATE)


func test_ring_out_sozinho_perde_o_round() -> void:
	assert_bool(await _esperar(func() -> bool: return _rounds.size() >= 1)).is_true()
	_batalha.inimigo.global_position = Vector3(0.0, -100.0, 0.0)
	assert_bool(await _esperar(func() -> bool: return _fins.size() >= 1)).is_true()
	assert_int(_fins[0][1]).is_equal(Batalha.LADO_A)
	assert_str(String(_fins[0][2])).is_equal("ring_out")
