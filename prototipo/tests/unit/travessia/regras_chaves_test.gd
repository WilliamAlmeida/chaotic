extends GdUnitTestSuite
## RegrasChaves (design/gdd/travessia-e-bloqueios.md, regras 1–3, revisão de 2026-12-20; AC 1–2): uma chave por
## elemento, aprendida pelo elemento principal da espécie, sem repetir, na ordem fixa; verbo e efeito de cada uma.


func test_quatro_chaves_com_verbo_e_efeito() -> void:
	assert_array(RegrasChaves.ELEMENTOS).contains_exactly([&"brasa", &"pedra", &"tempestade", &"mare"])
	assert_str(RegrasChaves.verbo(&"brasa")).is_equal("Queimar")
	assert_str(RegrasChaves.verbo(&"pedra")).is_equal("Quebrar")
	assert_str(RegrasChaves.verbo(&"tempestade")).is_equal("Soprar")
	assert_str(RegrasChaves.verbo(&"mare")).is_equal("Molhar")
	assert_str(String(RegrasChaves.efeito(&"brasa"))).is_equal("incendiar")
	assert_str(String(RegrasChaves.efeito(&"mare"))).is_equal("encharcar")
	assert_str(String(RegrasChaves.efeito(&"rede"))).is_equal("")


func test_verbo_do_efeito_e_elemento_do_efeito() -> void:
	assert_str(RegrasChaves.verbo_do_efeito(&"incendiar")).is_equal("Queimar")
	assert_str(RegrasChaves.verbo_do_efeito(&"encharcar")).is_equal("Molhar")
	assert_str(String(RegrasChaves.elemento_do_efeito(&"quebrar"))).is_equal("pedra")


func test_elemento_da_especie_e_o_principal() -> void:
	# Fumarel é Brasa + Pedra: ensina só Queimar (Edge Case: o secundário não ensina).
	assert_str(String(RegrasChaves.elemento_da_especie(Dados.monstro(&"fumarel")))).is_equal("brasa")
	assert_str(String(RegrasChaves.elemento_da_especie(Dados.monstro(&"craguil")))).is_equal("pedra")
	assert_str(String(RegrasChaves.elemento_da_especie(null))).is_equal("")


func test_aprender_nao_repete_e_mantem_a_ordem() -> void:
	var chaves: Array[StringName] = []
	assert_bool(RegrasChaves.aprender(chaves, &"mare")).is_true()
	assert_bool(RegrasChaves.aprender(chaves, &"brasa")).is_true()
	assert_bool(RegrasChaves.aprender(chaves, &"brasa")).is_false()
	assert_bool(RegrasChaves.aprender(chaves, &"rede")).is_false()
	assert_array(chaves).contains_exactly([&"brasa", &"mare"])


func test_deduzir_das_cartas_da_colecao() -> void:
	var fumarel := ScanDados.new()
	fumarel.especie_id = &"fumarel"
	var velamar := ScanDados.new()
	velamar.especie_id = &"velamar"
	var outro_fumarel := ScanDados.new()
	outro_fumarel.especie_id = &"fumarel"
	var scans: Array[ScanDados] = [velamar, fumarel, outro_fumarel]
	assert_array(RegrasChaves.deduzir(scans)).contains_exactly([&"brasa", &"mare"])


func test_proximo_e_ativo_valido() -> void:
	assert_int(RegrasChaves.proximo(0, 3)).is_equal(1)
	assert_int(RegrasChaves.proximo(2, 3)).is_equal(0)
	assert_int(RegrasChaves.proximo(0, 0)).is_equal(0)
	assert_int(RegrasChaves.ativo_valido(5, 2)).is_equal(1)
	assert_int(RegrasChaves.ativo_valido(1, 0)).is_equal(0)
