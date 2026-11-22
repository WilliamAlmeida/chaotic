extends GdUnitTestSuite
## Contrato das cenas de arena (cenário v2): todo Local do catálogo carrega uma cena com raiz Arena,
## com Obstaculos e Perigos, o resumo() da carta funciona fora da árvore e o cenário novo
## (paisagem, borda, clima) não põe corpo de colisão perto da luta: a câmera esmaece o que o
## raio dela acerta e os projéteis batem em corpos.

## Distância mínima (m) do centro para qualquer corpo de colisão que não seja chão, obstáculo ou perigo.
const RAIO_LIVRE := 24.0
## Medidas do obstáculo de prova.
const RAIO_PROVA := 1.1
const ALTURA_PROVA := 3.0
## Folga do visual além do raio de colisão (pedras amassadas passam um pouco).
const FOLGA_VISUAL := 1.16


func _arena_na_arvore(l: LocalDados) -> Arena:
	var arena: Arena = auto_free(l.carregar_arena().instantiate())
	add_child(arena)
	return arena


func test_catalogo_tem_os_oito_locais() -> void:
	assert_int(Dados.catalogo.locais.size()).is_greater_equal(8)


func test_todo_local_carrega_cena_com_raiz_arena() -> void:
	for l: LocalDados in Dados.catalogo.locais:
		var cena := l.carregar_arena()
		assert_object(cena).override_failure_message("%s: cena_arena não carrega (%s)" % [l.id, l.cena_arena]).is_not_null()
		if cena == null:
			continue
		var no: Node = auto_free(cena.instantiate())
		assert_bool(no is Arena).override_failure_message("%s: a raiz não é Arena" % l.id).is_true()
		assert_object(no.get_node_or_null(^"Obstaculos")).override_failure_message("%s: falta $Obstaculos" % l.id).is_not_null()
		assert_object(no.get_node_or_null(^"Perigos")).override_failure_message("%s: falta $Perigos" % l.id).is_not_null()
		assert_object(no.get_node_or_null(^"Chao/Colisao")).override_failure_message("%s: falta a colisão do chão" % l.id).is_not_null()


func test_resumo_fora_da_arvore_devolve_as_listas() -> void:
	for l: LocalDados in Dados.catalogo.locais:
		var resumo := l.resumo_arena()
		assert_bool(resumo.get("obstaculos") is Array).override_failure_message("%s: resumo sem obstaculos" % l.id).is_true()
		assert_bool(resumo.get("perigos") is Array).override_failure_message("%s: resumo sem perigos" % l.id).is_true()
		assert_int((resumo["obstaculos"] as Array).size()).override_failure_message("%s: arena sem obstáculo" % l.id).is_greater(0)
		for o: Dictionary in resumo["obstaculos"]:
			assert_bool(FormasCenario.ESTILOS_OBSTACULO.has(str(o["estilo"]))).override_failure_message(
				"%s: estilo de obstáculo desconhecido (%s)" % [l.id, o["estilo"]]).is_true()
			assert_float((o["posicao"] as Vector2).length() + float(o["raio"])).override_failure_message(
				"%s: obstáculo fora do raio da arena" % l.id).is_less_equal(Arena.RAIO)


func test_cenario_sem_colisao_perto_da_luta() -> void:
	for l: LocalDados in Dados.catalogo.locais:
		var arena := _arena_na_arvore(l)
		var obstaculos := arena.get_node(^"Obstaculos")
		var perigos := arena.get_node(^"Perigos")
		var chao := arena.get_node(^"Chao")
		for no in arena.find_children("*", "CollisionObject3D", true, false):
			var corpo := no as CollisionObject3D
			if corpo == chao or obstaculos.is_ancestor_of(corpo) or perigos.is_ancestor_of(corpo):
				continue
			var distancia := Vector2(corpo.global_position.x, corpo.global_position.z).length()
			assert_float(distancia).override_failure_message(
				"%s: %s tem colisão a %.1f m do centro" % [l.id, arena.get_path_to(corpo), distancia]).is_greater_equal(RAIO_LIVRE)


func test_chao_e_raio_da_arena_nao_mudaram() -> void:
	assert_float(Arena.RAIO).is_equal(20.0)
	for l: LocalDados in Dados.catalogo.locais:
		var arena := _arena_na_arvore(l)
		var forma := (arena.get_node(^"Chao/Colisao") as CollisionShape3D).shape as CylinderShape3D
		assert_object(forma).override_failure_message("%s: a colisão do chão não é um cilindro" % l.id).is_not_null()
		assert_float(forma.radius).override_failure_message("%s: raio do chão mudou" % l.id).is_equal(21.5)
		assert_float(forma.height).is_equal(1.0)


func test_central_da_rede_tem_o_layout_do_patio() -> void:
	var central := Dados.local(&"central_da_rede").resumo_arena()
	var patio := Dados.local(&"patio_primeiro_eco").resumo_arena()
	assert_str(Dados.local(&"central_da_rede").cena_arena).is_equal("res://cenas/arenas/central_da_rede.tscn")
	assert_int((central["obstaculos"] as Array).size()).is_equal((patio["obstaculos"] as Array).size())
	assert_int((central["perigos"] as Array).size()).is_equal((patio["perigos"] as Array).size())
	for i in (patio["obstaculos"] as Array).size():
		var a: Dictionary = central["obstaculos"][i]
		var b: Dictionary = patio["obstaculos"][i]
		assert_vector(a["posicao"] as Vector2).is_equal(b["posicao"] as Vector2)
		assert_float(float(a["raio"])).is_equal(float(b["raio"]))
		assert_float(float(a["altura"])).is_equal(float(b["altura"]))


func test_obstaculo_monta_cilindro_de_colisao_em_todo_estilo() -> void:
	for estilo in FormasCenario.ESTILOS_OBSTACULO:
		var o: Obstaculo = auto_free((load("res://cenas/cenario/obstaculo.tscn") as PackedScene).instantiate())
		o.estilo = estilo
		o.raio = RAIO_PROVA
		o.altura = ALTURA_PROVA
		add_child(o)
		var formas := o.find_children("*", "CollisionShape3D", false, false)
		assert_int(formas.size()).override_failure_message("%s: deveria ter uma forma de colisão" % estilo).is_equal(1)
		var cilindro := (formas[0] as CollisionShape3D).shape as CylinderShape3D
		assert_float(cilindro.radius).is_equal_approx(RAIO_PROVA, 0.001)
		assert_float(cilindro.height).is_equal_approx(ALTURA_PROVA, 0.001)
		var malha := (o.find_children("*", "MeshInstance3D", false, false)[0] as MeshInstance3D).mesh
		assert_int(malha.get_surface_count()).override_failure_message("%s: malha vazia" % estilo).is_greater(0)
		# O visual cabe na colisão (a copa da árvore é a exceção, por cima das cabeças).
		if estilo != "arvore":
			var caixa := malha.get_aabb()
			var largura := maxf(maxf(absf(caixa.position.x), caixa.end.x), maxf(absf(caixa.position.z), caixa.end.z))
			assert_float(caixa.end.y).override_failure_message("%s: visual mais alto que a colisão" % estilo).is_less_equal(ALTURA_PROVA + 0.05)
			assert_float(largura).override_failure_message("%s: visual mais largo que a colisão" % estilo).is_less_equal(RAIO_PROVA * FOLGA_VISUAL)


func test_formas_do_cenario_geram_malha() -> void:
	for forma in FormasCenario.FORMAS:
		var malha := FormasCenario.malha(forma, Color(0.5, 0.5, 0.5), Color(0.3, 0.5, 0.3), Color(1, 0.9, 0.5), 1)
		assert_int(malha.get_surface_count()).override_failure_message("%s: forma sem malha" % forma).is_equal(1)
