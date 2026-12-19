extends GdUnitTestSuite
## Regras puras do Bestiário (plano de finalização v1, F3): entradas, melhor carta, progresso por espécie, por região e
## de anciãs, onde aparece e pista de região. Sem cena e sem autoload além do catálogo de espécies.


func _scan(especie: StringName, agi: int, forca: int, mente: int, animo: int, estado: StringName = &"normal",
		tracos: Array[StringName] = []) -> ScanDados:
	var s := ScanDados.new()
	s.especie_id = especie
	s.agilidade = agi
	s.forca = forca
	s.mente = mente
	s.animo = animo
	s.estado = estado
	s.tracos = tracos
	return s


func _monstros() -> Array[MonstroDados]:
	var r: Array[MonstroDados] = []
	r.assign(Dados.catalogo.monstros)
	return r


func _montar(scans: Array[ScanDados], registrados: Array[StringName] = [], ancias: Array[StringName] = []) -> Array[EntradaBestiario]:
	return RegrasBestiario.montar(_monstros(), scans, registrados, ancias)


func _entrada(entradas: Array[EntradaBestiario], id: StringName) -> EntradaBestiario:
	for e: EntradaBestiario in entradas:
		if e.id == id:
			return e
	return null


func test_montar_lista_as_15_especies_sem_repetir() -> void:
	var entradas := _montar([] as Array[ScanDados])
	assert_int(entradas.size()).is_equal(15)
	var ids: Array[StringName] = []
	for e: EntradaBestiario in entradas:
		assert_bool(ids.has(e.id)).is_false()
		ids.append(e.id)


func test_montar_agrupa_por_faccao_com_as_cinzas_primeiro() -> void:
	var entradas := _montar([] as Array[ScanDados])
	var facoes: Array[String] = []
	for e: EntradaBestiario in entradas:
		var f := e.especie.faccao.id
		if facoes.is_empty() or facoes[facoes.size() - 1] != f:
			facoes.append(f)
	assert_array(facoes).contains_exactly(["cinzas", "mares", "rocha", "areia"])


func test_sem_cartas_nenhuma_especie_esta_escaneada() -> void:
	var entradas := _montar([] as Array[ScanDados])
	assert_vector(Vector2(RegrasBestiario.progresso(entradas))).is_equal(Vector2(0, 15))
	assert_bool(RegrasBestiario.completo(entradas)).is_false()
	for e: EntradaBestiario in entradas:
		assert_object(e.melhor).is_null()
		assert_bool(e.escaneada).is_false()


func test_uma_carta_marca_so_aquela_especie_como_escaneada() -> void:
	var entradas := _montar([_scan(&"fumarel", 70, 70, 40, 70)] as Array[ScanDados])
	assert_bool(_entrada(entradas, &"fumarel").escaneada).is_true()
	assert_bool(_entrada(entradas, &"craguil").escaneada).is_false()
	assert_int(RegrasBestiario.progresso(entradas).x).is_equal(1)


func test_colecao_completa_quando_as_15_tem_carta() -> void:
	var scans: Array[ScanDados] = []
	for m: MonstroDados in _monstros():
		scans.append(ConfigLutador.scan_da_especie(m))
	var entradas := _montar(scans)
	assert_bool(RegrasBestiario.completo(entradas)).is_true()
	assert_str(RegrasBestiario.texto_contador(RegrasBestiario.progresso(entradas))).is_equal("15 de 15")


func test_melhor_carta_e_a_de_maior_soma_de_atributos() -> void:
	var fraca := _scan(&"fumarel", 50, 50, 50, 50)
	var forte := _scan(&"fumarel", 80, 70, 40, 78, &"ferida")
	var outra := _scan(&"craguil", 99, 99, 99, 99)
	assert_object(RegrasBestiario.melhor_scan([fraca, forte, outra] as Array[ScanDados], &"fumarel")).is_same(forte)
	assert_object(RegrasBestiario.melhor_scan([] as Array[ScanDados], &"fumarel")).is_null()


func test_empate_na_soma_desempata_pelo_estado() -> void:
	var normal := _scan(&"fumarel", 60, 60, 60, 60, &"normal")
	var auge := _scan(&"fumarel", 60, 60, 60, 60, &"auge")
	var ferida := _scan(&"fumarel", 60, 60, 60, 60, &"ferida")
	assert_object(RegrasBestiario.melhor_scan([ferida, normal, auge] as Array[ScanDados], &"fumarel")).is_same(auge)
	assert_object(RegrasBestiario.melhor_scan([ferida, normal] as Array[ScanDados], &"fumarel")).is_same(normal)


func test_conta_quantas_cartas_a_especie_tem() -> void:
	var scans: Array[ScanDados] = [_scan(&"fumarel", 1, 1, 1, 1), _scan(&"fumarel", 2, 2, 2, 2), _scan(&"craguil", 3, 3, 3, 3)]
	var entradas := _montar(scans)
	assert_int(_entrada(entradas, &"fumarel").cartas).is_equal(2)
	assert_int(_entrada(entradas, &"velamar").cartas).is_equal(0)


func test_onde_aparece_segue_a_tabela_de_regioes_do_mapa() -> void:
	var entradas := _montar([] as Array[ScanDados])
	# O Fumarel está no Bosque e nas Cinzas; o Prismolito só na Colmeia de Rocha.
	assert_array(_entrada(entradas, &"fumarel").regioes).contains_exactly([&"bosque", &"cinzas"])
	assert_array(_entrada(entradas, &"prismolito").regioes).contains_exactly([&"rocha"])
	for e: EntradaBestiario in entradas:
		assert_bool(e.regioes.is_empty()).is_false()


func test_pista_e_a_regiao_da_faccao_quando_a_especie_aparece_la() -> void:
	var entradas := _montar([] as Array[ScanDados])
	assert_str(String(_entrada(entradas, &"fumarel").regiao_pista)).is_equal("cinzas")
	assert_str(String(_entrada(entradas, &"velamar").regiao_pista)).is_equal("mares")
	assert_str(String(_entrada(entradas, &"sirocal").regiao_pista)).is_equal("dunas")
	assert_str(String(_entrada(entradas, &"craguil").regiao_pista)).is_equal("rocha")


func test_pista_sem_regiao_fica_vazia() -> void:
	var vazia: Array[StringName] = []
	assert_str(String(RegrasBestiario.regiao_da_pista(Dados.monstro(&"fumarel"), vazia))).is_equal("")


func test_habilidades_registradas_so_as_da_propria_especie() -> void:
	var m := Dados.monstro(&"fumarel")
	var primeira := StringName(m.poderes_assinatura[0].id)
	var alheia := StringName(Dados.monstro(&"craguil").poderes_assinatura[0].id)
	var entradas := _montar([_scan(&"fumarel", 1, 1, 1, 1)] as Array[ScanDados], [primeira, alheia] as Array[StringName])
	var e := _entrada(entradas, &"fumarel")
	assert_bool(e.poder_registrado(m.poderes_assinatura[0])).is_true()
	assert_bool(e.poder_registrado(m.poderes_assinatura[1])).is_false()
	assert_int(e.registradas.size()).is_equal(1)


func test_ancias_contam_pelo_no_e_marcam_a_especie() -> void:
	var nenhuma: Array[StringName] = []
	assert_vector(Vector2(RegrasBestiario.progresso_ancias(nenhuma))).is_equal(Vector2(0, 2))
	var vistas: Array[StringName] = [&"Mares_Abissarca_Ancia", &"qualquer_outro_no"]
	assert_vector(Vector2(RegrasBestiario.progresso_ancias(vistas))).is_equal(Vector2(1, 2))
	var entradas := _montar([] as Array[ScanDados], [] as Array[StringName], vistas)
	assert_bool(_entrada(entradas, &"abissarca").ancia_vista).is_true()
	assert_bool(_entrada(entradas, &"braseonte").ancia_vista).is_false()


func test_ancias_apontam_para_nos_que_existem_nas_cenas_das_regioes() -> void:
	var nos: Array[StringName] = []
	for caminho: String in ["res://cenas/mundo/cinzas.tscn", "res://cenas/mundo/mares.tscn"]:
		var estado := (load(caminho) as PackedScene).get_state()
		for i: int in estado.get_node_count():
			nos.append(estado.get_node_name(i))
	for no: StringName in RegrasBestiario.ANCIAS:
		assert_bool(nos.has(no)).is_true()
		assert_object(Dados.monstro(RegrasBestiario.ANCIAS[no])).is_not_null()


func test_progresso_por_regiao_usa_a_mesma_conta_do_mapa() -> void:
	var tracos: Array[StringName] = [&"dia", &"cinzas"]
	var scans: Array[ScanDados] = [_scan(&"fumarel", 70, 70, 40, 70, &"normal", tracos)]
	var linhas := RegrasBestiario.progresso_regioes(scans)
	assert_int(linhas.size()).is_equal(5)
	for l: Dictionary in linhas:
		if l["regiao"] == &"cinzas":
			assert_int(l["vistas"]).is_equal(1)
			assert_int(l["total"]).is_equal(5)
			assert_int(l["vistas"]).is_equal(RegrasViagem.especies_escaneadas(&"cinzas", scans))
		elif l["regiao"] == &"bosque":
			assert_int(l["vistas"]).is_equal(0)
			assert_int(l["total"]).is_equal(3)


func test_lista_texto_junta_com_virgula_e_e() -> void:
	var nomes := {&"noite": "Noite", &"dia": "Dia", &"amanhecer": "Amanhecer"}
	assert_str(RegrasBestiario.lista_texto([&"noite"], nomes)).is_equal("Noite")
	assert_str(RegrasBestiario.lista_texto([&"noite", &"dia"], nomes)).is_equal("Noite e Dia")
	assert_str(RegrasBestiario.lista_texto([&"noite", &"dia", &"amanhecer"], nomes)).is_equal("Noite, Dia e Amanhecer")
	assert_str(RegrasBestiario.lista_texto([&"noite", &"dia"], nomes, true)).is_equal("Noite e dia")
	assert_str(RegrasBestiario.lista_texto([], nomes)).is_equal("—")


func test_texto_estado_conhece_os_tres_estados() -> void:
	assert_str(RegrasBestiario.texto_estado(&"auge")).is_equal("NO AUGE")
	assert_str(RegrasBestiario.texto_estado(&"ferida")).is_equal("FERIDA")
	assert_str(RegrasBestiario.texto_estado(&"qualquer")).is_equal("NORMAL")
