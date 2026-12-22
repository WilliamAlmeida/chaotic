extends GdUnitTestSuite
## Carta nova em tela cheia (2026-12-22): nome, contagem e botões acompanham a carta mostrada.


func after_test() -> void:
	Jogo.novo_jogo(0)


func _abrir(especies: Array[StringName]) -> PainelCartaNova:
	Jogo.novo_jogo(1)
	var cartas: Array[ScanDados] = []
	for id in especies:
		cartas.append(ConfigLutador.scan_da_especie(Dados.monstro(id)))
	var painel := (load("res://cenas/ui/painel_carta_nova.tscn") as PackedScene).instantiate() as PainelCartaNova
	add_child(painel)
	auto_free(painel)
	painel.mostrar(cartas)
	return painel


func test_nome_e_contagem_seguem_a_carta() -> void:
	var painel := _abrir([&"craguil", &"fumarel"])
	assert_str((painel.get_node("%Nome") as Label).text).is_equal("Craguil")
	assert_str((painel.get_node("%Contagem") as Label).text).is_equal("1 de 2")
	assert_bool((painel.get_node("%FecharTudo") as Button).visible).is_true()
	painel.avancar()
	assert_str((painel.get_node("%Nome") as Label).text).is_equal("Fumarel")
	assert_str((painel.get_node("%Contagem") as Label).text).is_equal("2 de 2")
	assert_str((painel.get_node("%Fechar") as Button).text).is_equal("Fechar")
	assert_bool((painel.get_node("%FecharTudo") as Button).visible).is_false()


func test_uma_carta_so_nao_mostra_contagem() -> void:
	var painel := _abrir([&"craguil"])
	assert_bool((painel.get_node("%Contagem") as Label).visible).is_false()
	assert_bool((painel.get_node("%FecharTudo") as Button).visible).is_false()
