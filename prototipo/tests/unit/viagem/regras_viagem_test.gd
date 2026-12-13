extends GdUnitTestSuite
## Viagem direta pelo Portal (fluxo-de-cenas.md regra 5a, AC 19–21; plano de regiões E1): o 1º scan numa região a
## libera; com 2+ destinos, a saída do Salão abre o mapa.


func after_test() -> void:
	Jogo.novo_jogo(0)


func test_jogo_novo_so_tem_a_inicial_e_nao_abre_o_mapa() -> void:
	var nenhum: Array[StringName] = []
	assert_array(RegrasViagem.destinos(nenhum, &"bosque")).contains_exactly([&"bosque"])
	assert_bool(RegrasViagem.precisa_mapa(nenhum, &"bosque")).is_false()


func test_sem_scan_fora_da_origem_sai_direto_mesmo_longe_do_bosque() -> void:
	var nenhum: Array[StringName] = []
	assert_bool(RegrasViagem.precisa_mapa(nenhum, &"dunas")).is_false()
	var so_a_origem: Array[StringName] = [&"dunas"]
	assert_bool(RegrasViagem.precisa_mapa(so_a_origem, &"dunas")).is_false()


func test_scan_nas_dunas_vindo_das_cinzas_abre_o_mapa_com_as_tres() -> void:
	var liberados: Array[StringName] = [&"dunas"]
	assert_array(RegrasViagem.destinos(liberados, &"cinzas")).contains_exactly([&"bosque", &"cinzas", &"dunas"])
	assert_bool(RegrasViagem.precisa_mapa(liberados, &"cinzas")).is_true()


func test_cada_regiao_chega_no_portal_dela() -> void:
	assert_array(RegrasViagem.chegada(&"cinzas")).contains_exactly([&"cinzas", &"cinzas"])
	assert_array(RegrasViagem.chegada(&"bosque")).contains_exactly([&"teralume", &"central"])
	assert_str(String(RegrasViagem.regiao_do_no(&"central"))).is_equal("bosque")


func test_liberar_destino_grava_uma_vez_e_ignora_o_que_nao_e_regiao() -> void:
	Jogo.novo_jogo(3)
	assert_bool(Jogo.liberar_destino(&"mares")).is_true()
	assert_bool(Jogo.liberar_destino(&"mares")).is_false()
	assert_bool(Jogo.liberar_destino(&"regiao_cinza")).is_false()
	assert_array(Jogo.estado.destinos_liberados).contains_exactly([&"mares"])


func test_save_antigo_deduz_os_destinos_das_cartas() -> void:
	var a := ScanDados.new()
	a.tracos = [&"dia", &"limpo", &"rocha"] as Array[StringName]
	var b := ScanDados.new()
	b.tracos = [&"noite", &"cinzas"] as Array[StringName]
	var scans: Array[ScanDados] = [a, b]
	assert_array(RegrasViagem.deduzir_das_cartas(scans)).contains_exactly([&"rocha", &"cinzas"])
