extends GdUnitTestSuite
## Dados dos acampamentos dos rivais (plano de finalização v1, H1): todo rival da escada menos o 1º tem acampamento
## numa região que o jogador alcança desde o início (nenhuma passagem do Bosque é bloqueada), num ponto de chão livre e
## seguro (dentro da região, fora de líquido, fora de estrutura e com colisão), com 2 a 4 falas e objetos que o
## ConstrutorAcampamento sabe montar.

var _ordem: Array[NpcDados] = []


func before_test() -> void:
	_ordem = Dados.npcs_em_ordem()


func test_so_o_primeiro_da_escada_nao_tem_acampamento() -> void:
	assert_object(_ordem[0].acampamento).is_null()
	for npc: NpcDados in _ordem.slice(1):
		assert_object(npc.acampamento).override_failure_message(npc.id).is_not_null()


func test_acampamento_fica_numa_regiao_do_mundo_com_cena() -> void:
	var aj := load("res://dados/ajustes/fluxo.tres") as AjustesFluxo
	for npc: NpcDados in _ordem.slice(1):
		var a := npc.acampamento
		assert_bool(RegrasViagem.e_regiao(a.regiao)).override_failure_message(npc.id).is_true()
		assert_bool(ResourceLoader.exists(aj.cena_da_regiao(a.cena()))).override_failure_message(npc.id).is_true()


func test_ponto_do_acampamento_e_chao_livre_e_seguro_na_regiao_certa() -> void:
	for npc: NpcDados in _ordem.slice(1):
		var a := npc.acampamento
		var geo := GeografiaRegiao.de(a.cena())
		var p := a.posicao
		var info: Dictionary = geo.regiao_em(p.x, p.y)
		var msg := "%s em (%.0f, %.0f)" % [npc.id, p.x, p.y]
		assert_str(String(info["id"])).override_failure_message(msg).is_equal(String(a.regiao))
		assert_float(float(info["peso"])).override_failure_message(msg).is_greater_equal(0.9)
		assert_bool(geo.tem_colisao(p.x, p.y)).override_failure_message(msg).is_true()
		assert_bool(geo.em_liquido(p.x, p.y, 3.0)).override_failure_message(msg).is_false()
		assert_bool(geo.ocupado(p.x, p.y, 4.0)).override_failure_message(msg).is_false()
		# Chão quase plano sob a esteira (2,5 m x 1,7 m) e os objetos.
		var h := geo.altura(p.x, p.y)
		for o: Vector2 in [Vector2(2.5, 0), Vector2(-2.5, 0), Vector2(0, 2.5), Vector2(0, -2.5)]:
			assert_float(absf(geo.altura(p.x + o.x, p.y + o.y) - h)).override_failure_message(msg).is_less(0.6)


func test_falas_e_objetos_dentro_do_formato() -> void:
	var tipos := ConstrutorAcampamento.tipos()
	for npc: NpcDados in _ordem.slice(1):
		var a := npc.acampamento
		assert_int(a.falas.size()).override_failure_message(npc.id).is_between(2, 4)
		for f in a.falas:
			assert_int(f.length()).override_failure_message("%s: %s" % [npc.id, f]).is_between(10, 110)
		assert_int(a.objetos.size()).override_failure_message(npc.id).is_between(1, 2)
		for o in a.objetos:
			assert_bool(tipos.has(o)).override_failure_message("%s: %s" % [npc.id, o]).is_true()


func test_construtor_monta_cada_objeto_com_colisao() -> void:
	for tipo in ConstrutorAcampamento.tipos():
		var r := ConstrutorAcampamento.construir([tipo] as Array[StringName], Color.ORANGE)
		assert_int((r["malha"] as ArrayMesh).get_surface_count()).is_equal(1)
		assert_int((r["colisoes"] as Array).size()).override_failure_message(String(tipo)).is_equal(1)
	# Tipo desconhecido: só a esteira, sem colisão.
	var nada := ConstrutorAcampamento.construir([&"nao_existe"] as Array[StringName], Color.ORANGE)
	assert_int((nada["colisoes"] as Array).size()).is_equal(0)


func test_rivais_da_cena_seguem_a_ordem_da_escada() -> void:
	var teralume := RivaisNaRegiao.rivais_da_cena(&"teralume", _ordem)
	assert_array(teralume).contains_exactly([Dados.npc(&"duelista"), Dados.npc(&"vigia")])
	assert_array(RivaisNaRegiao.rivais_da_cena(&"dunas", _ordem)).contains_exactly([Dados.npc(&"andarilha")])
	assert_array(RivaisNaRegiao.rivais_da_cena(&"mares", _ordem)).contains_exactly([Dados.npc(&"mestre")])
	assert_array(RivaisNaRegiao.rivais_da_cena(&"cinzas", _ordem)).contains_exactly([Dados.npc(&"campeao")])
