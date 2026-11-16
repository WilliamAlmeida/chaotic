extends GdUnitTestSuite
## Resolução do fim de round e desempate único (combate-na-rede.md R6, R15, AC 5, 15; ADR-0007).
## Story luta-com-carta/002.


func _placar(fracao: float, dano_round: float, dano_luta: float) -> PlacarLutador:
	var p := PlacarLutador.new()
	p.fracao_energia = fracao
	p.dano_round = dano_round
	p.dano_luta = dano_luta
	return p


func _rng(semente: int) -> RandomNumberGenerator:
	return Sorteio.gerador(semente, &"desempate")


func test_ko_de_um_lado_da_o_round_ao_outro() -> void:
	var a := _placar(0.5, 10.0, 10.0)
	var b := _placar(0.0, 30.0, 30.0)
	assert_int(PlacarLutador.resolver_fim(a, b, false, true, false, _rng(1))).is_equal(PlacarLutador.Desfecho.VENCE_A)
	assert_int(PlacarLutador.resolver_fim(a, b, true, false, false, _rng(1))).is_equal(PlacarLutador.Desfecho.VENCE_B)


func test_empate_no_mesmo_tick_refaz_o_round_uma_vez() -> void:
	var a := _placar(0.0, 10.0, 10.0)
	var b := _placar(0.0, 10.0, 10.0)
	assert_int(PlacarLutador.resolver_fim(a, b, true, true, false, _rng(1))).is_equal(PlacarLutador.Desfecho.REFAZER)


func test_segundo_empate_vai_para_o_desempate() -> void:
	var a := _placar(0.0, 30.0, 40.0)
	var b := _placar(0.0, 10.0, 90.0)
	# Fração igual (0): decide o dano no round.
	assert_int(PlacarLutador.resolver_fim(a, b, true, true, true, _rng(1))).is_equal(PlacarLutador.Desfecho.VENCE_A)


func test_fim_por_tempo_vence_maior_fracao_de_energia() -> void:
	var a := _placar(0.3, 90.0, 90.0)
	var b := _placar(0.6, 0.0, 0.0)
	assert_int(PlacarLutador.resolver_fim(a, b, false, false, false, _rng(1))).is_equal(PlacarLutador.Desfecho.VENCE_B)


func test_tudo_igual_mesma_semente_mesmo_vencedor() -> void:
	for semente: int in [1, 7, 99, 1234]:
		var a := _placar(0.5, 20.0, 20.0)
		var b := _placar(0.5, 20.0, 20.0)
		var primeiro := PlacarLutador.resolver_fim(a, b, false, false, false, _rng(semente))
		for i in 5:
			assert_int(PlacarLutador.resolver_fim(a, b, false, false, false, _rng(semente))).is_equal(primeiro)


func test_desempatar_usa_o_criterio_do_r15() -> void:
	var a := _placar(0.4, 12.0, 50.0)
	var b := _placar(0.4, 12.0, 70.0)
	assert_bool(Combate.desempatar(a, b, _rng(3))).is_equal(
		Combate.vence_a_por_tempo(0.4, 0.4, 12.0, 12.0, 50.0, 70.0, _rng(3)))
	assert_bool(Combate.desempatar(a, b, _rng(3))).is_false()


func test_luta_acaba_com_dois_rounds() -> void:
	var a := _placar(1.0, 0.0, 0.0)
	var b := _placar(1.0, 0.0, 0.0)
	a.vitorias = 1
	b.vitorias = 1
	assert_bool(PlacarLutador.luta_acabou(a, b, 2)).is_false()
	a.vitorias = 2
	assert_bool(PlacarLutador.luta_acabou(a, b, 2)).is_true()
