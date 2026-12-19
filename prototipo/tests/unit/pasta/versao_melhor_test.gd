extends GdUnitTestSuite
## Versão melhor de uma carta (juice do scan, etapa 1): o selo "+" aparece quando a carta nova de uma espécie que
## já estava na coleção soma mais números que todas as outras dela. A primeira carta da espécie é só "nova".


func _carta(especie: StringName, estado: StringName, valor: int, data := 0) -> ScanDados:
	var s := ScanDados.new()
	s.especie_id = especie
	s.estado = estado
	s.agilidade = valor
	s.forca = valor
	s.mente = valor
	s.animo = valor
	s.energia = valor * 4
	s.data_scan = data
	return s


func _colecao(cartas: Array[ScanDados]) -> Colecao:
	var c := Colecao.new()
	c.scans = cartas
	return c


func test_primeira_carta_da_especie_nao_e_melhor() -> void:
	var nova := _carta(&"fumarel", &"normal", 50, 1)
	assert_bool(Pasta.versao_melhor(_colecao([nova] as Array[ScanDados]), nova)).is_false()


func test_soma_maior_que_a_anterior_e_melhor() -> void:
	var velha := _carta(&"fumarel", &"ferida", 30, 1)
	var nova := _carta(&"fumarel", &"auge", 70, 2)
	assert_bool(Pasta.versao_melhor(_colecao([velha, nova] as Array[ScanDados]), nova)).is_true()


func test_soma_menor_ou_igual_nao_e_melhor() -> void:
	var velha := _carta(&"fumarel", &"auge", 70, 1)
	var pior := _carta(&"fumarel", &"ferida", 30, 2)
	assert_bool(Pasta.versao_melhor(_colecao([velha, pior] as Array[ScanDados]), pior)).is_false()


func test_compara_com_a_maior_da_especie() -> void:
	var a := _carta(&"fumarel", &"ferida", 30, 1)
	var b := _carta(&"fumarel", &"auge", 80, 2)
	var meio := _carta(&"fumarel", &"normal", 50, 3)
	assert_bool(Pasta.versao_melhor(_colecao([a, b, meio] as Array[ScanDados]), meio)).is_false()


func test_outras_especies_nao_contam() -> void:
	var outra := _carta(&"craguil", &"ferida", 10, 1)
	var nova := _carta(&"fumarel", &"normal", 50, 2)
	assert_bool(Pasta.versao_melhor(_colecao([outra, nova] as Array[ScanDados]), nova)).is_false()


func test_carta_escaneada_depois_nao_conta() -> void:
	var velha := _carta(&"fumarel", &"ferida", 30, 1)
	var nova := _carta(&"fumarel", &"normal", 50, 2)
	var depois := _carta(&"fumarel", &"auge", 80, 3)
	assert_bool(Pasta.versao_melhor(_colecao([velha, nova, depois] as Array[ScanDados]), nova)).is_true()


func test_copia_da_propria_carta_e_ignorada() -> void:
	# O Jogo guarda uma cópia (duplicate_deep) na coleção; a original não pode se comparar com ela.
	var velha := _carta(&"fumarel", &"ferida", 30, 1)
	var nova := _carta(&"fumarel", &"auge", 70, 2)
	var copia: ScanDados = nova.duplicate_deep()
	assert_bool(Pasta.versao_melhor(_colecao([velha, copia] as Array[ScanDados]), nova)).is_true()


func test_soma_atributos_soma_os_cinco_numeros() -> void:
	assert_int(Pasta.soma_atributos(_carta(&"fumarel", &"normal", 10))).is_equal(80)
