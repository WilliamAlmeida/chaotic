extends GdUnitTestSuite
## Tooltips dos atributos (design/glossario.md, "Textos de ajuda dos atributos"): todo atributo e a Vida têm
## texto, e as barras da tela do Acervo e do Treino mostram esse texto ao passar o mouse.


func test_todo_atributo_tem_ajuda_com_o_nome_mostrado() -> void:
	for chave: String in Regras.ATRIBUTOS:
		var ajuda := str(Regras.AJUDA_ATRIBUTOS.get(chave, ""))
		assert_str(ajuda).override_failure_message("sem ajuda: " + chave).is_not_empty()
		assert_str(ajuda).starts_with(str(Regras.ATRIBUTOS[chave]))
	assert_str(str(Regras.AJUDA_ATRIBUTOS.get("energia", ""))).starts_with("Vida")


func test_coragem_e_o_nome_do_animo() -> void:
	assert_str(str(Regras.ATRIBUTOS["animo"])).is_equal("Coragem")


func test_barra_do_acervo_recebe_o_tooltip() -> void:
	var barra: BarraAtributoPasta = auto_free(BarraAtributoPasta.new())
	barra.chave = "mente"
	add_child(barra)
	assert_str(barra.tooltip_text).is_equal(Regras.AJUDA_ATRIBUTOS["mente"])
	assert_int(barra.mouse_filter).is_not_equal(Control.MOUSE_FILTER_IGNORE)


func test_barra_do_treino_recebe_o_tooltip() -> void:
	var barra: BarraAtributoTreino = auto_free(
		(load("res://cenas/ui/treino/barra_atributo.tscn") as PackedScene).instantiate())
	add_child(barra)
	barra.definir("animo", 40.0, 100.0)
	assert_str(barra.tooltip_text).is_equal(Regras.AJUDA_ATRIBUTOS["animo"])
	assert_int(barra.mouse_filter).is_not_equal(Control.MOUSE_FILTER_IGNORE)
