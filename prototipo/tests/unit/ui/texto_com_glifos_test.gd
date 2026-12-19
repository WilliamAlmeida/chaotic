extends GdUnitTestSuite
## TextoComGlifos (auditoria de interface de 2026-12-19): cada {acao} do molde vira a tag do botão (GlifoBotao) no meio
## da frase, sem o nome da tecla escrito; texto() devolve a frase com os nomes, para testes e leitura.


func _criar(molde: String) -> TextoComGlifos:
	var t: TextoComGlifos = auto_free(TextoComGlifos.criar(20, null, Color.WHITE))
	add_child(t)
	t.molde = molde
	return t


func _glifos(t: TextoComGlifos) -> Array[GlifoBotao]:
	var r: Array[GlifoBotao] = []
	for n: Node in t.find_children("*", "GlifoBotao", true, false):
		r.append(n as GlifoBotao)
	return r


func _palavras(t: TextoComGlifos) -> PackedStringArray:
	var r := PackedStringArray()
	for n: Node in t.find_children("*", "Label", true, false):
		r.append((n as Label).text)
	return r


func test_acao_vira_tag_e_nao_nome_escrito() -> void:
	var t := _criar("Aperte {expl_pular} para pular.")
	var glifos := _glifos(t)
	assert_int(glifos.size()).is_equal(1)
	assert_str(String(glifos[0].acao)).is_equal("expl_pular")
	var nome := NomesBotoes.nome(&"expl_pular", Entrada.dispositivo)
	assert_bool(_palavras(t).has(nome)).is_false()


func test_pontuacao_fica_junto_da_tag() -> void:
	var t := _criar("Agache com {expl_agachar}: menos barulho.")
	# "Agache", "com", a peça "tag + :", "menos", "barulho." = 5 peças no fluxo.
	assert_int(t.get_child_count()).is_equal(5)
	assert_bool(_palavras(t).has(":")).is_true()


func test_texto_traz_os_nomes_das_teclas() -> void:
	var t := _criar("Aperte {expl_pular} para pular.")
	var nome := NomesBotoes.nome(&"expl_pular", Entrada.dispositivo)
	assert_str(t.texto()).is_equal("Aperte %s para pular." % nome)


func test_prefixo_entra_antes_da_frase() -> void:
	var t := _criar("Aperte {expl_pular} para pular.")
	t.prefixo = "✓"
	assert_str((t.get_child(0) as Label).text).is_equal("✓")
	assert_str(t.texto()).starts_with("✓  ")
