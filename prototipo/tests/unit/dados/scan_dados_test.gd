extends GdUnitTestSuite
## ScanDados e NpcDados: atributos, espécie indisponível e cópias independentes (AC 2; ADR-0003).


func _scan(especie: StringName, estado: StringName, forca: int) -> ScanDados:
	var s := ScanDados.new()
	s.especie_id = especie
	s.estado = estado
	s.forca = forca
	s.tracos = [&"noite"] as Array[StringName]
	return s


func test_atributo_le_o_valor_da_scan_e_limita_a_0_100() -> void:
	var s := _scan(&"cindravil", &"normal", 70)
	s.agilidade = 130
	s.mente = -5
	assert_float(s.atributo("forca")).is_equal(70.0)
	assert_float(s.atributo("agilidade")).is_equal(100.0)
	assert_float(s.atributo("mente")).is_equal(0.0)


func test_atributo_com_chave_invalida_devolve_zero() -> void:
	assert_float(_scan(&"x", &"normal", 50).atributo("sorte")).is_equal(0.0)


func test_especie_removida_do_catalogo_vira_null_sem_quebrar() -> void:
	var s := _scan(&"especie_que_nao_existe", &"normal", 50)
	assert_object(Dados.monstro(s.especie_id)).is_null()
	assert_object(s.especie()).is_null()


func test_especie_existente_e_resolvida_por_id() -> void:
	var primeira: MonstroDados = Dados.catalogo.monstros[0]
	var s := _scan(StringName(primeira.id), &"normal", 50)
	assert_object(s.especie()).is_same(primeira)


func test_duas_scans_da_mesma_especie_com_estados_diferentes_convivem() -> void:
	var ferida := _scan(&"cindravil", &"ferida", 30)
	var auge := _scan(&"cindravil", &"auge", 90)
	assert_str(String(ferida.estado)).is_not_equal(String(auge.estado))
	assert_float(ferida.atributo("forca")).is_equal(30.0)
	assert_float(auge.atributo("forca")).is_equal(90.0)


func test_duplicate_deep_da_scan_e_independente() -> void:
	var original := _scan(&"cindravil", &"normal", 60)
	var copia: ScanDados = original.duplicate_deep()
	copia.forca = 10
	copia.tracos.append(&"calejada")
	assert_int(original.forca).is_equal(60)
	assert_int(original.tracos.size()).is_equal(1)


func test_duplicate_deep_do_npc_copia_a_scan_aninhada() -> void:
	var npc := NpcDados.new()
	npc.nome = "Novato"
	npc.monstro = _scan(&"cindravil", &"normal", 60)
	var copia: NpcDados = npc.duplicate_deep()
	assert_object(copia.monstro).is_not_same(npc.monstro)
	copia.monstro.forca = 5
	copia.monstro.tracos.append(&"calejada")
	assert_int(npc.monstro.forca).is_equal(60)
	assert_int(npc.monstro.tracos.size()).is_equal(1)
