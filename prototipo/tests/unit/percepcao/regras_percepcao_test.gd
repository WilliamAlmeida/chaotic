extends GdUnitTestSuite
## RegrasPercepcao (percepcao-e-furtividade.md, Formulas; AC 2, 5, 16; regras 3, 5 e 8).

var _aj: AjustesPercepcao


func before_test() -> void:
	_aj = AjustesPercepcao.new()


func test_alcance_de_dia_limpo_e_a_visao_base() -> void:
	var a := RegrasPercepcao.alcance_visao(20.0, RegrasTempo.DIA, false, RegrasTempo.LIMPO, false, _aj)
	assert_float(a).is_equal_approx(20.0, 0.001)


func test_alcance_a_noite_cai_para_12_e_favorita_da_noite_ve_20() -> void:
	# Arrange / Act
	var sem := RegrasPercepcao.alcance_visao(20.0, RegrasTempo.NOITE, false, RegrasTempo.LIMPO, false, _aj)
	var com := RegrasPercepcao.alcance_visao(20.0, RegrasTempo.NOITE, true, RegrasTempo.LIMPO, false, _aj)
	# Assert (AC 2: a 13 m não vê sem afinidade; com afinidade vê)
	assert_float(sem).is_equal_approx(12.0, 0.001)
	assert_bool(RegrasPercepcao.visivel(13.0, sem, false, _aj)).is_false()
	assert_bool(RegrasPercepcao.visivel(13.0, com, false, _aj)).is_true()


func test_alcance_minimo_e_3m_e_noite_com_chuva_e_10_2() -> void:
	var minimo := RegrasPercepcao.alcance_visao(10.0, RegrasTempo.NOITE, false, &"nevoa", false, _aj)
	var chuva := RegrasPercepcao.alcance_visao(20.0, RegrasTempo.NOITE, false, &"chuva", false, _aj)
	assert_float(minimo).is_equal_approx(3.0, 0.001)
	assert_float(chuva).is_equal_approx(10.2, 0.001)


func test_ganho_visao_em_pe_a_10m_e_30_e_agachado_15() -> void:
	assert_float(RegrasPercepcao.ganho_visao(10.0, 20.0, false, false, false, _aj)).is_equal_approx(30.0, 0.001)
	assert_float(RegrasPercepcao.ganho_visao(10.0, 20.0, true, false, false, _aj)).is_equal_approx(15.0, 0.001)
	assert_float(RegrasPercepcao.ganho_visao(20.0, 20.0, false, false, false, _aj)).is_equal(0.0)


func test_auge_ve_37_5_por_segundo_e_dormindo_nao_ve() -> void:
	# AC 16
	assert_float(RegrasPercepcao.ganho_visao(10.0, 20.0, false, true, false, _aj)).is_equal_approx(37.5, 0.001)
	assert_float(RegrasPercepcao.ganho_visao(10.0, 20.0, false, false, true, _aj)).is_equal(0.0)


func test_dormindo_o_raio_de_um_passo_andando_cai_para_3_6() -> void:
	# AC 16: andando = 16 × 0,45 = 7,2 m
	var r := RegrasPercepcao.raio_efetivo(7.2, RegrasTempo.LIMPO, false, true, _aj)
	assert_float(r).is_equal_approx(3.6, 0.001)


func test_chuva_deixa_o_ruido_de_correr_a_5m_em_70_por_cento() -> void:
	# AC 5: raio efetivo 9,6 m contra 16 m
	var limpo := RegrasPercepcao.ganho_ruido(5.0, RegrasPercepcao.raio_efetivo(16.0, RegrasTempo.LIMPO, false, false, _aj), _aj)
	var chuva := RegrasPercepcao.ganho_ruido(5.0, RegrasPercepcao.raio_efetivo(16.0, &"chuva", false, false, _aj), _aj)
	assert_float(chuva / limpo).is_between(0.65, 0.75)
	# clima favorito ignora a penalidade (regra 8)
	assert_float(RegrasPercepcao.raio_efetivo(16.0, &"chuva", true, false, _aj)).is_equal_approx(16.0, 0.001)


func test_ruido_fora_do_raio_nao_soma() -> void:
	assert_float(RegrasPercepcao.ganho_ruido(2.4, 2.4, _aj)).is_equal(0.0)
	assert_float(RegrasPercepcao.ganho_ruido(0.0, 7.2, _aj)).is_equal_approx(12.0, 0.001)


func test_cone_de_120_graus_a_frente() -> void:
	var frente := Vector3(0, 0, -1)
	assert_bool(RegrasPercepcao.no_cone(frente, Vector3(0, 0, -5), 120.0)).is_true()
	assert_bool(RegrasPercepcao.no_cone(frente, Vector3(0, 0, 5), 120.0)).is_false()
	var a59 := Vector3(sin(deg_to_rad(59.0)), 0, -cos(deg_to_rad(59.0)))
	var a61 := Vector3(sin(deg_to_rad(61.0)), 0, -cos(deg_to_rad(61.0)))
	assert_bool(RegrasPercepcao.no_cone(frente, a59, 120.0)).is_true()
	assert_bool(RegrasPercepcao.no_cone(frente, a61, 120.0)).is_false()


func test_escondido_so_e_visto_ate_3m() -> void:
	assert_bool(RegrasPercepcao.visivel(5.0, 20.0, true, _aj)).is_false()
	assert_bool(RegrasPercepcao.visivel(2.9, 20.0, true, _aj)).is_true()


func test_escondido_parado_nao_e_sentido_pela_proximidade() -> void:
	assert_bool(RegrasPercepcao.sente_proximidade(1.0, true, true, _aj)).is_false()
	assert_bool(RegrasPercepcao.sente_proximidade(1.0, true, false, _aj)).is_true()
	assert_bool(RegrasPercepcao.sente_proximidade(1.6, false, false, _aj)).is_false()


func test_escondido_exige_agachado_no_capim_e_nao_revelado() -> void:
	var zonas: Array[Vector4] = [Vector4(0, 0, 0, 2.5)]
	var dentro := RegrasPercepcao.dentro_de_capim(Vector3(1, 0, 1), zonas)
	assert_bool(dentro).is_true()
	assert_bool(RegrasPercepcao.dentro_de_capim(Vector3(3, 0, 0), zonas)).is_false()
	assert_bool(RegrasPercepcao.escondido(true, dentro, false)).is_true()
	assert_bool(RegrasPercepcao.escondido(false, dentro, false)).is_false()
	assert_bool(RegrasPercepcao.escondido(true, dentro, true)).is_false()


func test_faixas_do_medidor() -> void:
	assert_str(RegrasPercepcao.faixa(39.9, _aj)).is_equal(RegrasPercepcao.CALMA)
	assert_str(RegrasPercepcao.faixa(40.0, _aj)).is_equal(RegrasPercepcao.DESCONFIADA)
	assert_str(RegrasPercepcao.faixa(99.9, _aj)).is_equal(RegrasPercepcao.DESCONFIADA)
	assert_str(RegrasPercepcao.faixa(100.0, _aj)).is_equal(RegrasPercepcao.ALERTA)
