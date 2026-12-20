extends GdUnitTestSuite
## Dados de travessia (travessia-e-bloqueios.md, regras 1, 8–9, 18–19; revisão de 2026-12-20): toda espécie ensina uma
## das 4 chaves, cada chave tem ao menos uma espécie, o Bosque ensina Queimar e Quebrar antes da Grota e o catálogo
## de bloqueios e peças tem uma chave por tipo.


func test_toda_especie_ensina_uma_chave() -> void:
	var n := 0
	for id: String in Dados.monstros:
		n += 1
		var el := RegrasChaves.elemento_da_especie(Dados.monstros[id])
		assert_bool(RegrasChaves.ELEMENTOS.has(el)).override_failure_message("%s sem chave (%s)" % [id, el]).is_true()
	assert_int(n).is_greater(0)


func test_cada_chave_tem_ao_menos_uma_especie() -> void:
	var achadas := {}
	for id: String in Dados.monstros:
		achadas[RegrasChaves.elemento_da_especie(Dados.monstros[id])] = true
	for el: StringName in RegrasChaves.ELEMENTOS:
		assert_bool(achadas.has(el)).override_failure_message("ninguém ensina %s" % el).is_true()


func test_bosque_ensina_queimar_e_quebrar_antes_da_grota() -> void:
	# Regra 13 / AC 10: o Fumarel e o Craguil do Bosque dão a chave do espinheiro obrigatório (e a do mirante).
	assert_str(String(RegrasChaves.elemento_da_especie(Dados.monstro(&"fumarel")))).is_equal("brasa")
	assert_str(String(RegrasChaves.elemento_da_especie(Dados.monstro(&"craguil")))).is_equal("pedra")


func test_catalogo_de_bloqueios_e_pecas() -> void:
	var esperado := {&"espinheiro_seco": &"incendiar", &"rocha_rachada": &"quebrar", &"poco_seco": &"encharcar",
		&"nevoa_densa": &"soprar", &"corrente_vento": &"soprar", &"pilastra_rachada": &"quebrar",
		&"tronco_corda": &"incendiar"}
	for id: StringName in esperado:
		var d := load("res://dados/bloqueios/%s.tres" % id) as BloqueioDados
		assert_object(d).is_not_null()
		assert_str(String(d.efeito_principal)).is_equal(String(esperado[id]))
		assert_str(String(d.efeito_alternativo)).override_failure_message("%s com alternativa" % id).is_equal("")
		assert_bool(RegrasTravessia.TERRENO.has(d.efeito_principal)).is_true()


func test_dados_de_movimento_sairam() -> void:
	for id: String in ["borda_alta", "vao", "agua_funda"]:
		assert_bool(ResourceLoader.exists("res://dados/bloqueios/%s.tres" % id)).is_false()
