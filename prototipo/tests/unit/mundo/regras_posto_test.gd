extends GdUnitTestSuite
## Fases da história das criaturas do Bosque.


func _scan(id: StringName) -> Array[ScanDados]:
	var s := ScanDados.new()
	s.especie_id = id
	return [s]


func test_fase_segue_a_leitura_e_a_virada() -> void:
	var nada: Array[ScanDados] = []
	var f := func(vistas: Array[StringName], scans: Array[ScanDados]) -> int:
		return RegrasPosto.fase(RegrasPosto.CRAGUIL, RegrasPosto.VIRADA_CRAGUIL, vistas, scans)
	assert_int(f.call([] as Array[StringName], nada)).is_equal(RegrasPosto.Fase.PERDIDA)
	assert_int(f.call([] as Array[StringName], _scan(&"fumarel"))).is_equal(RegrasPosto.Fase.PERDIDA)
	assert_int(f.call([] as Array[StringName], _scan(&"craguil"))).is_equal(RegrasPosto.Fase.LIDA)
	assert_int(f.call([RegrasPosto.VIRADA_CRAGUIL] as Array[StringName], nada)).is_equal(RegrasPosto.Fase.VIDA_NOVA)


func test_virada_espera_estar_acordada_e_nao_ser_na_mesma_hora_da_leitura() -> void:
	assert_bool(RegrasPosto.pode_virar(RegrasPosto.Fase.LIDA, false, false)).is_true()
	assert_bool(RegrasPosto.pode_virar(RegrasPosto.Fase.LIDA, true, false)).is_false()
	assert_bool(RegrasPosto.pode_virar(RegrasPosto.Fase.LIDA, false, true)).is_false()
	assert_bool(RegrasPosto.pode_virar(RegrasPosto.Fase.PERDIDA, false, false)).is_false()
	assert_bool(RegrasPosto.pode_virar(RegrasPosto.Fase.VIDA_NOVA, false, false)).is_false()


func test_veios_mudam_a_cada_periodo_e_o_comido_era_o_inteiro_de_antes() -> void:
	for v in 12:
		var agora := RegrasPosto.veios(v)
		assert_int(agora[0]).is_not_equal(agora[1])
		assert_int(RegrasPosto.veios(v + 1)[1]).is_equal(agora[0])


func test_posto_e_veios_ficam_fora_da_trilha() -> void:
	assert_float(TrilhasTeralume.distancia_trilha(PostoLeitores.LUGAR.x, PostoLeitores.LUGAR.y)).is_greater(7.0)
	for v in RegrasPosto.VEIOS:
		assert_float(TrilhasTeralume.distancia_trilha(v.x, v.y)).is_greater(1.5)
