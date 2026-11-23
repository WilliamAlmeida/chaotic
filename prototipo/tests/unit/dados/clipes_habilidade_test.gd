extends GdUnitTestSuite
## Clipes próprios de habilidade (design/conteudo/criaturas-modelos.md, "Clipes de habilidade"): o id gravado em
## PoderDados.clipe tem de existir no modelo da criatura de origem, e cada id pertence a uma só habilidade.


func _poderes_com_clipe() -> Array[PoderDados]:
	var saida: Array[PoderDados] = []
	for p in Dados.catalogo.poderes:
		if p.clipe != &"":
			saida.append(p)
	return saida


func test_o_piloto_tem_habilidades_com_clipe_proprio() -> void:
	assert_int(_poderes_com_clipe().size()).is_greater(0)


func test_o_clipe_existe_no_modelo_da_criatura_de_origem() -> void:
	for p in _poderes_com_clipe():
		var especie: MonstroDados = Dados.monstro(p.origem)
		assert_object(especie).override_failure_message("%s: origem sem espécie" % p.id).is_not_null()
		var modelo := especie.cena.instantiate() as ModeloGlb
		assert_object(modelo).override_failure_message("%s: %s não usa ModeloGlb" % [p.id, p.origem]).is_not_null()
		assert_bool(modelo.animacoes.has_animation(p.clipe)) \
			.override_failure_message("%s: o modelo de %s não tem o clipe %s" % [p.id, p.origem, p.clipe]).is_true()
		assert_bool(modelo.arvore.tree_root.has_node(p.clipe)) \
			.override_failure_message("%s: a árvore de %s não tem o clipe %s" % [p.id, p.origem, p.clipe]).is_true()
		modelo.free()


func test_cada_clipe_pertence_a_uma_so_habilidade() -> void:
	var donos := {}
	for p in _poderes_com_clipe():
		assert_bool(donos.has(p.clipe)) \
			.override_failure_message("%s repetido em %s e %s" % [p.clipe, donos.get(p.clipe, ""), p.id]).is_false()
		donos[p.clipe] = p.id
