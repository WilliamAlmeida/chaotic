extends GdUnitTestSuite
## Regra pura da transformação na entrada da luta (H6): quando roda, quanto dura (nunca passa da espera da
## abertura), o pular e o que cada peça mostra em cada fase.

const M := RegrasTransformacao.Modo


func _aj() -> AjustesTransformacao:
	return AjustesTransformacao.new()


func test_simulacao_e_headless_desligam_o_efeito() -> void:
	assert_int(RegrasTransformacao.modo(true, false, false, _aj())).is_equal(M.DESLIGADA)
	assert_int(RegrasTransformacao.modo(false, true, false, _aj())).is_equal(M.DESLIGADA)
	assert_int(RegrasTransformacao.modo(false, true, true, _aj())).is_equal(M.DESLIGADA)


func test_luta_normal_e_completa_e_treino_e_rapida() -> void:
	assert_int(RegrasTransformacao.modo(false, false, false, _aj())).is_equal(M.COMPLETA)
	assert_int(RegrasTransformacao.modo(false, false, true, _aj())).is_equal(M.RAPIDA)


func test_reentrada_dos_rounds_seguintes_e_sempre_rapida() -> void:
	assert_int(RegrasTransformacao.modo(false, false, false, _aj(), true)).is_equal(M.RAPIDA)
	assert_int(RegrasTransformacao.modo(false, false, true, _aj(), true)).is_equal(M.RAPIDA)
	assert_int(RegrasTransformacao.modo(true, false, false, _aj(), true)).is_equal(M.DESLIGADA)
	assert_int(RegrasTransformacao.modo(false, true, false, _aj(), true)).is_equal(M.DESLIGADA)


func test_duracao_zerada_desliga() -> void:
	var aj := _aj()
	aj.duracao_completa = 0.0
	aj.duracao_rapida = 0.0
	assert_int(RegrasTransformacao.modo(false, false, false, aj)).is_equal(M.DESLIGADA)
	assert_int(RegrasTransformacao.modo(false, false, true, aj)).is_equal(M.DESLIGADA)


func test_duracoes_padrao_dentro_do_pedido() -> void:
	var aj := AjustesTransformacao.padrao()
	assert_float(aj.duracao_completa).is_between(1.5, 2.0)
	assert_float(aj.duracao_rapida).is_between(0.1, 0.6)


func test_duracao_nunca_passa_da_espera_da_abertura() -> void:
	var aj := _aj()
	assert_float(RegrasTransformacao.duracao(M.COMPLETA, aj, 2.2)).is_equal_approx(aj.duracao_completa, 0.0001)
	assert_float(RegrasTransformacao.duracao(M.COMPLETA, aj, 0.3)).is_equal_approx(0.3, 0.0001)
	assert_float(RegrasTransformacao.duracao(M.RAPIDA, aj, 0.2)).is_equal_approx(0.2, 0.0001)
	assert_float(RegrasTransformacao.duracao(M.DESLIGADA, aj, 2.2)).is_equal(0.0)


func test_fracao_avanca_e_pular_leva_ao_fim() -> void:
	assert_float(RegrasTransformacao.fracao(0.9, 1.8, false)).is_equal_approx(0.5, 0.0001)
	assert_float(RegrasTransformacao.fracao(5.0, 1.8, false)).is_equal(1.0)
	assert_float(RegrasTransformacao.fracao(0.1, 1.8, true)).is_equal(1.0)


func test_pular_so_depois_da_carencia_e_antes_do_fim() -> void:
	var aj := _aj()
	assert_bool(RegrasTransformacao.pode_pular(0.0, aj, false)).is_false()
	assert_bool(RegrasTransformacao.pode_pular(aj.carencia_pular, aj, false)).is_true()
	assert_bool(RegrasTransformacao.pode_pular(1.0, aj, true)).is_false()


func test_espera_acaba_no_tempo_ou_ao_pular() -> void:
	assert_bool(RegrasTransformacao.espera_acabou(0.5, false)).is_false()
	assert_bool(RegrasTransformacao.espera_acabou(0.0, false)).is_true()
	assert_bool(RegrasTransformacao.espera_acabou(0.5, true)).is_true()


func test_completa_comeca_com_a_pessoa_parada_e_a_criatura_escondida() -> void:
	var e := RegrasTransformacao.estado(0.0, M.COMPLETA, _aj())
	assert_bool(e["pessoa_visivel"]).is_true()
	assert_float(e["varredura_pessoa"]).is_equal(0.0)
	assert_bool(e["criatura_visivel"]).is_false()
	assert_float(e["camera"]).is_equal(0.0)


func test_fases_da_completa_em_ordem() -> void:
	var aj := _aj()
	var meio_varredura := RegrasTransformacao.estado((aj.fim_pose + aj.fim_varredura_pessoa) * 0.5, M.COMPLETA, aj)
	assert_float(meio_varredura["varredura_pessoa"]).is_between(0.4, 0.6)
	assert_float(meio_varredura["pixels_pessoa"]).is_equal(0.0)
	assert_float(meio_varredura["aneis"]).is_equal(1.0)
	var pico := RegrasTransformacao.estado(aj.pico_clarao, M.COMPLETA, aj)
	assert_float(pico["clarao"]).is_equal(1.0)
	assert_bool(pico["pessoa_visivel"]).is_false()
	assert_bool(pico["criatura_visivel"]).is_true()
	assert_float(pico["montagem"]).is_equal(0.0)
	var revelando := RegrasTransformacao.estado((aj.fim_montagem + aj.fim_revelacao) * 0.5, M.COMPLETA, aj)
	assert_float(revelando["montagem"]).is_equal(1.0)
	assert_float(revelando["revelacao"]).is_between(0.4, 0.6)
	assert_float(revelando["clarao"]).is_equal(0.0)


func test_aneis_seguem_a_linha_subindo_na_pessoa_e_descendo_na_criatura() -> void:
	var aj := _aj()
	var a := RegrasTransformacao.estado(aj.fim_pose + 0.05, M.COMPLETA, aj)
	var b := RegrasTransformacao.estado(aj.fim_varredura_pessoa - 0.05, M.COMPLETA, aj)
	assert_float(b["altura_aneis"]).is_greater(a["altura_aneis"])
	var c := RegrasTransformacao.estado(aj.fim_montagem + 0.03, M.COMPLETA, aj)
	var d := RegrasTransformacao.estado(aj.fim_revelacao - 0.03, M.COMPLETA, aj)
	assert_float(d["altura_aneis"]).is_less(c["altura_aneis"])


func test_fim_mostra_so_a_criatura_e_a_camera_da_luta() -> void:
	for m: int in [M.COMPLETA, M.RAPIDA, M.DESLIGADA]:
		var e := RegrasTransformacao.estado(1.0, m, _aj())
		assert_bool(e["concluida"]).is_true()
		assert_bool(e["pessoa_visivel"]).is_false()
		assert_bool(e["criatura_visivel"]).is_true()
		assert_float(e["revelacao"]).is_equal(1.0)
		assert_float(e["camera"]).is_equal(1.0)
		assert_float(e["aneis"]).is_equal(0.0)


func test_rapida_nao_tem_pessoa_nem_camera() -> void:
	for u: float in [0.0, 0.2, 0.5, 0.9]:
		var e := RegrasTransformacao.estado(u, M.RAPIDA, _aj())
		assert_bool(e["pessoa_visivel"]).is_false()
		assert_bool(e["criatura_visivel"]).is_true()
		assert_float(e["camera"]).is_equal(1.0)


func test_cor_digital_viva_e_neutra_para_cinza() -> void:
	var aj := _aj()
	var c := RegrasTransformacao.cor_digital(Color(0.6, 0.45, 0.35), aj)
	assert_float(c.s).is_greater_equal(0.7)
	assert_float(c.v).is_equal_approx(1.0, 0.001)
	assert_that(RegrasTransformacao.cor_digital(Color(0.5, 0.5, 0.5), aj)).is_equal(aj.cor_neutra)
