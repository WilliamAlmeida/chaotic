extends GdUnitTestSuite
## Arrumação sorteada da arena (SorteioArrumacao, Arena.arrumar): regras de justiça em muitas sementes, repetível pela
## semente e fiel à carta de Local.

const SEMENTES := 150


func _locais() -> Array[LocalDados]:
	var lista: Array[LocalDados] = []
	for l: LocalDados in Dados.catalogo.locais:
		if l.arrumacao != null:
			lista.append(l)
	return lista


func _plano(l: LocalDados, semente: int) -> Dictionary:
	return SorteioArrumacao.sortear(l.arrumacao, Sorteio.gerador(semente, &"arrumacao"))


func test_so_a_central_da_rede_e_fixa() -> void:
	for l: LocalDados in Dados.catalogo.locais:
		assert_bool(l.arrumacao == null).override_failure_message(l.id).is_equal(l.id == "central_da_rede")


func test_mesma_semente_mesma_arena_e_sementes_diferentes_variam() -> void:
	for l: LocalDados in _locais():
		assert_dict(_plano(l, 5)).is_equal(_plano(l, 5))
		assert_bool(_plano(l, 5) == _plano(l, 6)).override_failure_message(l.id).is_false()


func test_quantidades_dentro_do_pedido_e_variam() -> void:
	for l: LocalDados in _locais():
		var vistas := {}
		for s: int in SEMENTES:
			var plano := _plano(l, s)
			assert_bool(plano.is_empty()).override_failure_message("%s: não coube na semente %d" % [l.id, s]).is_false()
			var n: int = plano["obstaculos"].size()
			vistas[n] = true
			assert_int(n).is_between(l.arrumacao.quantidade_obstaculos.x, l.arrumacao.quantidade_obstaculos.y)
			for peca: PecaArrumacao in l.arrumacao.perigos:
				var q: int = plano["perigos"].filter(func(p: Dictionary) -> bool: return p["tipo"] == peca.forma).size()
				assert_int(q).is_between(peca.quantidade.x, peca.quantidade.y)
			for peca: PecaArrumacao in l.arrumacao.armadilhas:
				assert_int(plano["armadilhas"].size()).is_between(peca.quantidade.x, peca.quantidade.y)
		assert_int(vistas.size()).override_failure_message("%s: quantidade quase não varia" % l.id).is_greater_equal(3)


func test_inicio_livre_passagem_e_borda() -> void:
	for l: LocalDados in _locais():
		for s: int in SEMENTES:
			var plano := _plano(l, s)
			var o: Array = plano["obstaculos"]
			var todas: Array = o + plano["perigos"] + plano["armadilhas"]
			for peca: Dictionary in todas:
				var pos: Vector2 = peca["posicao"]
				assert_float(pos.length() + float(peca["raio"])).is_less_equal(SorteioArrumacao.RAIO_UTIL)
				for inicio: Vector2 in SorteioArrumacao.INICIOS:
					assert_float(pos.distance_to(inicio) - float(peca["raio"])).is_greater_equal(SorteioArrumacao.FOLGA_INICIO - 0.001)
			for i: int in o.size():
				for j: int in i:
					var vao: float = (o[i]["posicao"] as Vector2).distance_to(o[j]["posicao"]) - float(o[i]["raio"]) - float(o[j]["raio"])
					assert_float(vao).is_greater_equal(SorteioArrumacao.PASSAGEM - 0.001)


func test_cada_peca_tem_par_do_outro_lado_ou_fica_no_meio() -> void:
	for l: LocalDados in _locais():
		for s: int in SEMENTES:
			var plano := _plano(l, s)
			for lista: String in ["obstaculos", "perigos", "armadilhas"]:
				for a: Dictionary in plano[lista]:
					var pos: Vector2 = a["posicao"]
					var justa := absf(pos.y) <= SorteioArrumacao.FAIXA_MEIO
					for b: Dictionary in plano[lista]:
						justa = justa or (b != a and b["raio"] == a["raio"] and b.get("estilo") == a.get("estilo") \
								and b.get("tipo") == a.get("tipo") and b.get("altura") == a.get("altura") \
								and pos.distance_to(-(b["posicao"] as Vector2)) <= SorteioArrumacao.DESVIO_PAR + 0.001)
					assert_bool(justa).override_failure_message("%s, semente %d: %s sem par" % [l.id, s, a]).is_true()


func test_inicios_sao_os_da_cena_de_batalha() -> void:
	var batalha: Node = auto_free((load("res://cenas/batalha.tscn") as PackedScene).instantiate())
	var i := 0
	for nome: String in ["InicioJogador", "InicioInimigo"]:
		var pos := (batalha.get_node(nome) as Node3D).position
		assert_vector(Vector2(pos.x, pos.z)).is_equal(SorteioArrumacao.INICIOS[i])
		i += 1


func test_perigos_sao_os_mesmos_tipos_que_a_carta_mostra() -> void:
	for l: LocalDados in _locais():
		var na_carta := {}
		for p: Dictionary in l.resumo_arena()["perigos"]:
			na_carta[p["tipo"]] = true
		var no_sorteio := {}
		for peca: PecaArrumacao in l.arrumacao.perigos:
			no_sorteio[peca.forma] = true
			assert_int(peca.quantidade.x).is_greater(0)
		assert_array(no_sorteio.keys()).override_failure_message(l.id).contains_exactly_in_any_order(na_carta.keys())


func test_arena_monta_o_plano() -> void:
	for l: LocalDados in _locais():
		var plano := _plano(l, 3)
		var arena: Arena = auto_free(l.carregar_arena().instantiate())
		arena.arrumar(plano)
		add_child(arena)
		# O pilar instável e a torre de choque também entram como obstáculo, depois dos sorteados.
		var pilares: int = plano["armadilhas"].filter(func(a: Dictionary) -> bool: return a["forma"] in ["pilar_instavel", "torre_choque"]).size()
		assert_int(arena.obstaculos().size()).is_equal(plano["obstaculos"].size() + pilares)
		assert_int(arena.perigos().size()).is_equal(plano["perigos"].size())
		assert_int(arena.armadilhas().size()).is_equal(plano["armadilhas"].size())
		for i: int in plano["obstaculos"].size():
			var o := arena.obstaculos()[i]
			assert_vector(o.centro()).is_equal_approx(plano["obstaculos"][i]["posicao"], Vector2.ONE * 0.001)
			assert_str(o.estilo).is_equal(plano["obstaculos"][i]["estilo"])


func test_plano_vazio_deixa_a_cena_como_esta() -> void:
	var arena: Arena = auto_free(_locais()[0].carregar_arena().instantiate())
	var antes := arena.resumo()
	arena.arrumar({})
	assert_dict(arena.resumo()).is_equal(antes)
