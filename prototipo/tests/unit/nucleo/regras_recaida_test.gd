extends GdUnitTestSuite
## RegrasRecaida: quando uma criatura do Bosque esquece de novo e qual delas; e o objetivo do guia enquanto isso.


func _ids(lista: Array) -> Array[StringName]:
	var r: Array[StringName] = []
	r.assign(lista)
	return r


func _scans(ids: Array) -> Array[ScanDados]:
	var r: Array[ScanDados] = []
	for id: StringName in ids:
		var s := ScanDados.new()
		s.especie_id = id
		r.append(s)
	return r


func test_vale_entre_a_andarilha_e_o_vigia_ate_ser_lida() -> void:
	assert_bool(RegrasRecaida.pendente(_ids([]), _ids([&"novato", &"duelista"]))).is_false()
	assert_bool(RegrasRecaida.pendente(_ids([]), _ids([&"duelista", &"andarilha"]))).is_true()
	assert_bool(RegrasRecaida.pendente(_ids([RegrasRecaida.VISTA]), _ids([&"andarilha"]))).is_false()
	# Save que já venceu o Vigia não volta atrás.
	assert_bool(RegrasRecaida.pendente(_ids([]), _ids([&"andarilha", &"vigia"]))).is_false()


func test_recai_uma_que_ja_foi_lida_de_preferencia_o_craguil() -> void:
	assert_str(String(RegrasRecaida.especie(_scans([&"fumarel", &"craguil"])))).is_equal("craguil")
	assert_str(String(RegrasRecaida.especie(_scans([&"sirocal", &"fumarel"])))).is_equal("fumarel")
	assert_str(String(RegrasRecaida.especie(_scans([&"sirocal"])))).is_equal("craguil")


func test_guia_manda_voltar_ao_bosque_e_achar_a_criatura() -> void:
	var e := {"cena": RegrasGuia.SALAO, "cartas": 3, "pasta_vista_cartas": 3, "recaida": "Craguil", "oponente_onde": "no Bosque"}
	assert_str(String(RegrasGuia.objetivo(e))).is_equal(String(RegrasGuia.RECAIDA))
	e["cena"] = RegrasGuia.REGIAO
	e["regiao_atual"] = &"dunas"
	assert_str(RegrasGuia.molde_texto(RegrasGuia.objetivo(e), e)).starts_with("Volte ao Bosque, ")
	e["regiao_atual"] = &"bosque"
	assert_str(RegrasGuia.molde_texto(RegrasGuia.objetivo(e), e)).is_equal("Encontre o Craguil perdido")
	e.erase("recaida")
	assert_str(String(RegrasGuia.objetivo(e))).is_not_equal(String(RegrasGuia.RECAIDA))
