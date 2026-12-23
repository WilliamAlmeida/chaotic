extends GdUnitTestSuite
## Sorteio da vida de todo dia do Bosque (RegrasMomentos).

const TODAS: Array[StringName] = [&"craguil", &"fumarel", &"velamar"]


func test_so_entra_quem_ja_vive_a_vida_nova() -> void:
	assert_array(RegrasMomentos.possiveis(&"noite", &"chuva", [], &"")).is_empty()
	assert_array(RegrasMomentos.possiveis(&"noite", &"chuva", [&"craguil"], &"")).is_equal([RegrasMomentos.RONCA])
	assert_array(RegrasMomentos.possiveis(&"amanhecer", &"limpo", [&"fumarel"], &"")).is_empty()


func test_periodo_e_clima_escolhem_o_momento() -> void:
	assert_array(RegrasMomentos.possiveis(&"dia", &"limpo", TODAS, &"")).is_equal([RegrasMomentos.CHEIRA])
	assert_array(RegrasMomentos.possiveis(&"dia", &"chuva", TODAS, &"")).contains_exactly([RegrasMomentos.ESCORREGA, RegrasMomentos.CHEIRA])
	assert_array(RegrasMomentos.possiveis(&"noite", &"chuva", TODAS, &"")).contains([RegrasMomentos.OS_TRES])


func test_o_mesmo_nao_se_repete_no_periodo_seguinte() -> void:
	assert_array(RegrasMomentos.possiveis(&"dia", &"limpo", TODAS, RegrasMomentos.CHEIRA)).is_empty()
	assert_array(RegrasMomentos.possiveis(&"noite", &"limpo", TODAS, RegrasMomentos.RONCA)).is_equal([RegrasMomentos.ATRAVESSA])


func test_sorteio_e_o_mesmo_para_a_mesma_semente_e_alcanca_todos() -> void:
	var ids := RegrasMomentos.possiveis(&"noite", &"chuva", TODAS, &"")
	var saiu := {}
	for s in 200:
		var id := RegrasMomentos.sortear(ids, s)
		assert_str(String(RegrasMomentos.sortear(ids, s))).is_equal(String(id))
		saiu[id] = true
	assert_int(saiu.size()).is_equal(ids.size())
	assert_str(String(RegrasMomentos.sortear([], 1))).is_empty()
