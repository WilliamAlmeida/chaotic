extends GdUnitTestSuite
## Busca por id no catálogo (dados-de-cartas.md AC 1; ADR-0003).


func _ids_da_pasta(pasta: String) -> Array[String]:
	var ids: Array[String] = []
	for arquivo in DirAccess.get_files_at(pasta):
		if arquivo.ends_with(".tres"):
			ids.append(arquivo.get_basename())
	return ids


func test_toda_especie_do_catalogo_e_achada_por_id() -> void:
	assert_int(Dados.catalogo.monstros.size()).is_greater(0)
	for m in Dados.catalogo.monstros:
		assert_object(Dados.monstro(StringName(m.id))).is_same(m)


func test_todo_poder_do_catalogo_e_achado_por_id() -> void:
	assert_int(Dados.catalogo.poderes.size()).is_greater(0)
	for p in Dados.catalogo.poderes:
		assert_object(Dados.poder(StringName(p.id))).is_same(p)


func test_todo_local_do_catalogo_e_achado_por_id() -> void:
	for l in Dados.catalogo.locais:
		assert_object(Dados.local(StringName(l.id))).is_same(l)


func test_id_inexistente_devolve_null() -> void:
	assert_object(Dados.monstro(&"nao_existe")).is_null()
	assert_object(Dados.poder(&"nao_existe")).is_null()
	assert_object(Dados.npc(&"nao_existe")).is_null()
	assert_object(Dados.local(&"nao_existe")).is_null()
	assert_object(Dados.ajustes(&"nao_existe")).is_null()


func test_carta_fora_do_catalogo_nao_aparece() -> void:
	# Um Resource em memória (ou um .tres solto em dados/<tipo>/) não está no índice.
	var solta := MonstroDados.new()
	assert_object(Dados.monstro(StringName(solta.id))).is_null()
	var ids_catalogo: Array[String] = []
	for m in Dados.catalogo.monstros:
		ids_catalogo.append(m.id)
	for id in _ids_da_pasta("res://dados/monstros"):
		if not ids_catalogo.has(id):
			assert_object(Dados.monstro(StringName(id))).is_null()


func test_ajustes_por_dominio_devolvem_o_tipo_certo() -> void:
	assert_object(Dados.ajustes(&"combate")).is_instanceof(AjustesCombate)
	assert_object(Dados.ajustes(&"mao")).is_instanceof(AjustesMao)
	assert_object(Dados.ajustes(&"scan")).is_instanceof(AjustesScan)
	assert_object(Dados.ajustes(&"fluxo")).is_instanceof(AjustesFluxo)
	assert_object(Dados.ajustes(&"entrada")).is_instanceof(AjustesEntrada)
	assert_object(Dados.ajustes(&"poderes")).is_instanceof(AjustesPoderes)
	assert_object(Dados.ajustes(&"criatura")).is_instanceof(AjustesCriatura)


func test_ajustes_mao_tem_deck_3_a_8_e_orcamento_20() -> void:
	var mao := Dados.ajustes(&"mao") as AjustesMao
	assert_int(mao.deck_min).is_equal(3)
	assert_int(mao.deck_max).is_equal(8)
	assert_int(mao.orcamento_deck).is_equal(20)


func test_npcs_em_ordem_segue_a_posicao_na_escada() -> void:
	var lista := Dados.npcs_em_ordem()
	for i in range(1, lista.size()):
		assert_int(lista[i].posicao_escada).is_greater_equal(lista[i - 1].posicao_escada)
