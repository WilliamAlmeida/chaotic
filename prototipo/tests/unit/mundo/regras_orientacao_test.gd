extends GdUnitTestSuite
## RegrasOrientacao (2026-12-23): para que lado fica cada região, o nome na bússola e as visitadas de um save antigo.


func test_os_lados_batem_com_o_mapa_do_bosque() -> void:
	# Norte = -Z e Leste = +X (MapaTeralume): o texto não pode mandar o jogador para o lado errado.
	var pontos := {&"cinzas": MapaTeralume.PASSAGEM_CINZAS, &"mares": MapaTeralume.PASSAGEM_MARES,
		&"dunas": MapaTeralume.PASSAGEM_DUNAS,
		&"rocha": Vector2(MapaTeralume.NOS[&"rocha"].x, MapaTeralume.NOS[&"rocha"].z)}
	for id: StringName in pontos:
		var p: Vector2 = pontos[id]
		var lado := ("Leste" if p.x > 0.0 else "Oeste") if absf(p.x) > absf(p.y) else ("Sul" if p.y > 0.0 else "Norte")
		assert_str(RegrasOrientacao.LADOS[id][1]).is_equal(lado)


func test_toda_regiao_fora_do_bosque_tem_lado_e_volta() -> void:
	for id: StringName in RegrasViagem.REGIOES:
		if id == RegrasOrientacao.CENTRO:
			assert_str(RegrasOrientacao.onde_fica(id)).is_empty()
			continue
		assert_str(RegrasOrientacao.onde_fica(id)).ends_with("do Bosque")
		assert_str(RegrasOrientacao.lado(id, RegrasOrientacao.CENTRO)).is_not_empty()


func test_o_lado_depende_de_onde_se_esta() -> void:
	assert_str(RegrasOrientacao.lado(&"bosque", &"dunas")).is_equal("a Leste")
	assert_str(RegrasOrientacao.lado(&"dunas", &"dunas")).is_empty()
	# Das Cinzas para as Dunas: primeiro a volta ao Bosque.
	assert_str(RegrasOrientacao.lado(&"cinzas", &"dunas")).is_equal("ao Sul")
	assert_bool(RegrasOrientacao.passa_pelo_bosque(&"cinzas", &"dunas")).is_true()
	assert_bool(RegrasOrientacao.passa_pelo_bosque(&"cinzas", &"bosque")).is_false()


func test_nome_na_bussola_so_depois_de_visitar() -> void:
	var visitadas: Array[StringName] = [&"mares"]
	assert_str(RegrasOrientacao.nome_na_bussola(&"mares", "Costa das Marés", visitadas)).is_equal("Costa das Marés")
	assert_str(RegrasOrientacao.nome_na_bussola(&"dunas", "Mar de Dunas", visitadas)).is_equal("???")
	assert_str(RegrasOrientacao.nome_na_bussola(&"bosque", "Bosque Sussurrante", [])).is_equal("Bosque Sussurrante")


func test_save_antigo_deduz_as_visitadas() -> void:
	var liberados: Array[StringName] = [&"dunas"]
	var cenas: Array[StringName] = [&"chegada_bosque", &"encontro_vigia", &"chegada_mares"]
	assert_array(RegrasOrientacao.deduzir_visitadas(liberados, cenas)).contains_exactly([&"bosque", &"mares", &"dunas"])
