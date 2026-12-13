extends GdUnitTestSuite
## Tabela de aparições (ia-de-criatura.md regra 2a; plano de regiões E1): o sorteio de cada ponto segue período,
## clima e chance, e é determinístico pela semente.


func _linha(especie: StringName, periodos: Array[StringName], chance: float, pontos: Array[StringName] = []) -> AparicaoDados:
	var l := AparicaoDados.new()
	l.especie = especie
	l.periodos = periodos
	l.chance = chance
	l.pontos = pontos
	return l


func _tabela() -> TabelaAparicoes:
	var t := TabelaAparicoes.new()
	var dia: Array[StringName] = [&"dia"]
	var noite: Array[StringName] = [&"noite"]
	t.linhas = [_linha(&"cindravil", dia, 0.6), _linha(&"fumarel", noite, 0.7), _linha(&"pirocanto", [], 0.3)] \
			as Array[AparicaoDados]
	return t


func test_de_dia_so_sai_quem_vale_de_dia_ou_sempre() -> void:
	var t := _tabela()
	assert_str(String(t.escolher(&"p1", &"dia", &"limpo", 0.1))).is_equal("cindravil")
	assert_str(String(t.escolher(&"p1", &"dia", &"limpo", 0.7))).is_equal("pirocanto")
	# Acima da soma (0,6 + 0,3), o ponto fica vazio.
	assert_str(String(t.escolher(&"p1", &"dia", &"limpo", 0.95))).is_equal("")


func test_de_noite_a_especie_noturna_toma_o_lugar() -> void:
	var t := _tabela()
	assert_str(String(t.escolher(&"p1", &"noite", &"limpo", 0.1))).is_equal("fumarel")
	assert_array(t.fora_de_hora(&"noite", &"limpo")).contains_exactly([&"cindravil"])


func test_linha_presa_a_um_ponto_nao_sai_em_outro() -> void:
	var t := TabelaAparicoes.new()
	var todos: Array[StringName] = []
	var so_a: Array[StringName] = [&"a"]
	t.linhas = [_linha(&"nacarim", todos, 1.0, so_a)] as Array[AparicaoDados]
	assert_str(String(t.escolher(&"a", &"dia", &"limpo", 0.5))).is_equal("nacarim")
	assert_str(String(t.escolher(&"b", &"dia", &"limpo", 0.5))).is_equal("")


func test_mesma_semente_mesmo_resultado() -> void:
	var t := _tabela()
	var pontos: Array[StringName] = [&"p1", &"p2", &"p3", &"p4", &"p5", &"p6"]
	assert_dict(t.sortear(pontos, &"dia", &"limpo", 42)).is_equal(t.sortear(pontos, &"dia", &"limpo", 42))
