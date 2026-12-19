extends GdUnitTestSuite
## JuiceScan (juice do scan, etapa 1): a curva de entrada da carta e os socos de FOV.


func test_ease_back_comeca_em_0_e_termina_em_1() -> void:
	assert_float(JuiceScan.ease_back(0.0)).is_equal_approx(0.0, 0.0001)
	assert_float(JuiceScan.ease_back(1.0)).is_equal_approx(1.0, 0.0001)


func test_ease_back_passa_do_fim_antes_de_voltar() -> void:
	var maior := 0.0
	for i: int in range(1, 100):
		maior = maxf(maior, JuiceScan.ease_back(i / 100.0))
	assert_float(maior).is_greater(1.05)


func test_soco_de_fov_volta_a_zero_no_tempo_ajustado() -> void:
	var j: JuiceScan = auto_free(JuiceScan.new())
	j.ajustes = AjustesJuice.new()
	j.ajustes.fov_soco_volta = 0.5
	j.usar_relogio_real = false
	j._ready()
	j.socar(4.0)
	j._process(0.25)
	assert_float(j._soco).is_equal_approx(2.0, 0.01)
	j._process(0.3)
	assert_float(j._soco).is_equal(0.0)


func test_soco_menor_nao_corta_um_maior_em_curso() -> void:
	var j: JuiceScan = auto_free(JuiceScan.new())
	j.ajustes = AjustesJuice.new()
	j._ready()
	j.socar(6.0)
	j.socar(2.0)
	assert_float(j._soco).is_equal(6.0)
