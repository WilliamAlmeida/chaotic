extends GdUnitTestSuite
## RegrasEstadoCarta: o estado da carta em estrelas (Ferida 1, Normal 2, No Auge 3), o nome da tooltip e os estados
## que o jogador já tem de uma espécie (aviso de carta repetida da HUD).


func _scan(especie: StringName, estado: StringName) -> ScanDados:
	var s := ScanDados.new()
	s.especie_id = especie
	s.estado = estado
	return s


func test_estrelas_de_cada_estado() -> void:
	assert_int(RegrasEstadoCarta.estrelas(&"ferida")).is_equal(1)
	assert_int(RegrasEstadoCarta.estrelas(&"normal")).is_equal(2)
	assert_int(RegrasEstadoCarta.estrelas(&"auge")).is_equal(3)
	assert_int(RegrasEstadoCarta.MAXIMO).is_equal(3)


func test_estado_desconhecido_conta_como_normal() -> void:
	assert_int(RegrasEstadoCarta.estrelas(&"qualquer")).is_equal(2)
	assert_str(RegrasEstadoCarta.nome(&"qualquer")).is_equal("Normal")


func test_nomes_da_tooltip() -> void:
	assert_str(RegrasEstadoCarta.nome(&"auge")).is_equal("No Auge")
	assert_str(RegrasEstadoCarta.nome(&"normal")).is_equal("Normal")
	assert_str(RegrasEstadoCarta.nome(&"ferida")).is_equal("Ferida")


func test_estados_da_especie_na_ordem_e_sem_repetir() -> void:
	var scans: Array[ScanDados] = [_scan(&"fumarel", &"auge"), _scan(&"craguil", &"normal"),
		_scan(&"fumarel", &"ferida"), _scan(&"fumarel", &"auge")]
	assert_array(RegrasEstadoCarta.estados_da_especie(scans, &"fumarel")).contains_exactly([&"ferida", &"auge"])
	assert_array(RegrasEstadoCarta.estados_da_especie(scans, &"velamar")).is_empty()


func test_controle_mostra_o_nome_na_tooltip() -> void:
	var e: EstrelasEstado = auto_free(EstrelasEstado.new())
	e.estado = &"auge"
	assert_str(e.tooltip_text).is_equal("No Auge")
	e.estado = &""
	assert_str(e.tooltip_text).is_empty()
