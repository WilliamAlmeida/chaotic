extends GdUnitTestSuite
## RegrasEcos (design/gdd/poderes-assinatura.md, regras 14–15): até 3 ecos entre as habilidades registradas, a
## habilidade recém-registrada entra como eco e a troca do eco ativo.

const MAX := 3


func _ids(lista: Array) -> Array[StringName]:
	var r: Array[StringName] = []
	for x: Variant in lista:
		r.append(StringName(x))
	return r


func test_equipa_ate_3_ecos() -> void:
	var registrados := _ids(["a", "b", "c", "d"])
	var ecos := _ids([])
	for id: StringName in registrados:
		RegrasEcos.equipar(ecos, id, registrados, MAX)
	assert_array(ecos).contains_exactly(_ids(["a", "b", "c"]))
	assert_bool(RegrasEcos.equipar(ecos, &"d", registrados, MAX)).is_false()


func test_nao_equipa_repetido_nem_habilidade_nao_registrada() -> void:
	var registrados := _ids(["a"])
	var ecos := _ids(["a"])
	assert_bool(RegrasEcos.equipar(ecos, &"a", registrados, MAX)).is_false()
	assert_bool(RegrasEcos.equipar(ecos, &"x", registrados, MAX)).is_false()
	assert_int(ecos.size()).is_equal(1)


func test_desequipar_tira_da_lista() -> void:
	var ecos := _ids(["a", "b"])
	assert_bool(RegrasEcos.desequipar(ecos, &"a")).is_true()
	assert_array(ecos).contains_exactly(_ids(["b"]))
	assert_bool(RegrasEcos.desequipar(ecos, &"a")).is_false()


func test_registro_novo_entra_no_lugar_vago() -> void:
	var r := RegrasEcos.com_novos(_ids(["a"]), _ids(["b"]), MAX)
	assert_array(r).contains_exactly(_ids(["a", "b"]))


func test_registro_novo_com_ecos_cheios_nao_tira_nenhum() -> void:
	var r := RegrasEcos.com_novos(_ids(["a", "b", "c"]), _ids(["d", "e"]), MAX)
	assert_array(r).contains_exactly(_ids(["a", "b", "c"]))


func test_registro_novo_preenche_so_o_que_cabe() -> void:
	var r := RegrasEcos.com_novos(_ids(["a", "b"]), _ids(["c", "d"]), MAX)
	assert_array(r).contains_exactly(_ids(["a", "b", "c"]))


func test_fora_lista_os_disponiveis_nao_equipados_na_ordem() -> void:
	assert_array(RegrasEcos.fora(_ids(["b"]), _ids(["a", "b", "c"]))).contains_exactly(_ids(["a", "c"]))


func test_escolher_ja_equipado_so_muda_o_ativo() -> void:
	var r := RegrasEcos.escolher(_ids(["a", "b", "c"]), 0, &"c", MAX)
	assert_array(r["ecos"]).contains_exactly(_ids(["a", "b", "c"]))
	assert_int(r["ativo"]).is_equal(2)


func test_escolher_com_lugar_entra_no_fim_e_vira_ativo() -> void:
	var r := RegrasEcos.escolher(_ids(["a"]), 0, &"d", MAX)
	assert_array(r["ecos"]).contains_exactly(_ids(["a", "d"]))
	assert_int(r["ativo"]).is_equal(1)


func test_escolher_com_ecos_cheios_troca_o_ativo() -> void:
	var r := RegrasEcos.escolher(_ids(["a", "b", "c"]), 1, &"d", MAX)
	assert_array(r["ecos"]).contains_exactly(_ids(["a", "d", "c"]))
	assert_int(r["ativo"]).is_equal(1)


func test_registro_ja_equipado_nao_duplica() -> void:
	var r := RegrasEcos.com_novos(_ids(["a", "b"]), _ids(["a"]), MAX)
	assert_array(r).contains_exactly(_ids(["a", "b"]))


func test_trocar_ativo_cicla_entre_os_equipados() -> void:
	assert_int(RegrasEcos.proximo(0, 3)).is_equal(1)
	assert_int(RegrasEcos.proximo(2, 3)).is_equal(0)
	assert_int(RegrasEcos.proximo(0, 0)).is_equal(0)
	assert_int(RegrasEcos.ativo_valido(5, 2)).is_equal(1)
	assert_int(RegrasEcos.ativo_valido(1, 0)).is_equal(0)


func test_so_habilidade_com_uso_de_travessia_serve_de_eco() -> void:
	var com := PoderDados.new()
	com.uso_terreno = &"quebrar"
	var sem := PoderDados.new()
	assert_bool(RegrasEcos.serve_de_eco(com)).is_true()
	assert_bool(RegrasEcos.serve_de_eco(sem)).is_false()
	assert_bool(RegrasEcos.serve_de_eco(null)).is_false()
