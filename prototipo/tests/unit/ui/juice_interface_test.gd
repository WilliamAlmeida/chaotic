extends GdUnitTestSuite
## Juice da interface (etapa 4): rastro de dano, números que contam e o destaque das cartas.


func test_rastro_fica_parado_durante_a_espera() -> void:
	var r := PainelLutador.avancar_rastro(0.8, 0.5, 0.3, 0.1, 0.6)
	assert_float(r.x).is_equal_approx(0.8, 0.0001)
	assert_float(r.y).is_equal_approx(0.2, 0.0001)


func test_rastro_desce_depois_da_espera() -> void:
	var r := PainelLutador.avancar_rastro(0.8, 0.5, 0.0, 0.1, 0.6)
	assert_float(r.x).is_equal_approx(0.74, 0.0001)


func test_rastro_nunca_fica_abaixo_da_energia() -> void:
	assert_float(PainelLutador.avancar_rastro(0.52, 0.5, 0.0, 0.5, 0.6).x).is_equal(0.5)


func test_cura_leva_o_rastro_junto() -> void:
	var r := PainelLutador.avancar_rastro(0.4, 0.7, 0.3, 0.1, 0.6)
	assert_vector(r).is_equal(Vector2(0.7, 0.0))


func test_numero_conta_ate_o_valor_real() -> void:
	var v := 200.0
	var passos := 0
	while v != 150.0 and passos < 200:
		v = PainelLutador.contar(v, 150.0, 10.0, 1.0 / 60.0)
		passos += 1
	assert_float(v).is_equal(150.0)
	assert_int(passos).is_greater(5)
	assert_int(passos).is_less(60)


func test_numero_nao_salta_no_primeiro_quadro() -> void:
	assert_float(PainelLutador.contar(200.0, 150.0, 10.0, 1.0 / 60.0)).is_greater(190.0)


func test_carta_sem_destaque_nem_clique_fica_parada() -> void:
	assert_vector(CartaVisual.pose(0.0, 0.0, AjustesJuice.new())).is_equal(Vector3(1.0, 0.0, 0.0))


func test_carta_em_destaque_sobe_inclina_e_cresce() -> void:
	var aj := AjustesJuice.new()
	var p := CartaVisual.pose(1.0, 0.0, aj)
	assert_float(p.x).is_equal_approx(1.0 + aj.carta_crescer, 0.0001)
	assert_float(p.y).is_less(0.0)
	assert_float(p.z).is_equal_approx(-aj.carta_subir, 0.0001)


func test_clique_afunda_a_carta_no_meio_e_volta() -> void:
	var aj := AjustesJuice.new()
	assert_float(CartaVisual.pose(0.0, 0.5, aj).x).is_equal_approx(1.0 - aj.clique_afundar, 0.0001)
	assert_float(CartaVisual.pose(0.0, 1.0, aj).x).is_equal_approx(1.0, 0.0001)


func test_aproximar_encosta_no_alvo() -> void:
	var v := 0.0
	for i: int in 120:
		v = CartaVisual.aproximar(v, 1.0, 14.0, 1.0 / 60.0)
	assert_float(v).is_equal(1.0)
