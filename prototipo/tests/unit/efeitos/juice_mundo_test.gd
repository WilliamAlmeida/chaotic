extends GdUnitTestSuite
## Juice do mundo (etapa 3): Fôlego baixo (filtro e respiração) e o som gerado da respiração.


func test_folego_no_limiar_ou_acima_nao_tem_perigo() -> void:
	var aj := AjustesJuice.new()
	assert_float(JuiceMundo.perigo_do_folego(aj.folego_limiar, aj)).is_equal(0.0)
	assert_float(JuiceMundo.perigo_do_folego(1.0, aj)).is_equal(0.0)


func test_folego_zerado_e_perigo_maximo() -> void:
	assert_float(JuiceMundo.perigo_do_folego(0.0, AjustesJuice.new())).is_equal(1.0)


func test_perigo_cresce_conforme_o_folego_cai() -> void:
	var aj := AjustesJuice.new()
	assert_float(JuiceMundo.perigo_do_folego(0.1, aj)).is_greater(JuiceMundo.perigo_do_folego(0.25, aj))


func test_limiar_zero_desliga_o_efeito() -> void:
	var aj := AjustesJuice.new()
	aj.folego_limiar = 0.0
	assert_float(JuiceMundo.perigo_do_folego(0.0, aj)).is_equal(0.0)


func test_respiracao_tem_duracao_e_som() -> void:
	var w := JuiceMundo.criar_som_respiracao()
	assert_float(w.get_length()).is_greater(0.8)
	var maior := 0
	for i: int in range(0, w.data.size(), 2):
		maior = maxi(maior, absi(w.data.decode_s16(i)))
	assert_int(maior).is_greater(3000)


func test_respiracao_e_sempre_o_mesmo_som() -> void:
	assert_bool(JuiceMundo.criar_som_respiracao().data == JuiceMundo.criar_som_respiracao().data).is_true()


func test_respiracao_tem_pausa_entre_puxar_e_soltar() -> void:
	assert_float(JuiceMundo._envelope_respiracao(0.42)).is_equal(0.0)
	assert_float(JuiceMundo._envelope_respiracao(0.2)).is_greater(0.5)
