extends GdUnitTestSuite
## Nomes de teclas e botões lidos do Input Map (playtest de 2026-12-12: trocar um botão troca os textos sozinho).

const T := Entrada.TECLADO_MOUSE
const C := Entrada.CONTROLE


func test_acoes_da_exploracao_tem_nome_no_teclado_e_no_controle() -> void:
	assert_str(NomesBotoes.nome(&"expl_agachar", T)).is_equal("C")
	assert_str(NomesBotoes.nome(&"expl_agachar", C)).is_equal("B")
	assert_str(NomesBotoes.nome(&"expl_mirar", T)).is_equal("botão direito")
	assert_str(NomesBotoes.nome(&"expl_mirar", C)).is_equal("LT")
	assert_str(NomesBotoes.nome(&"expl_correr", C)).is_equal("L3")
	assert_str(NomesBotoes.nome(&"expl_eco", C)).is_equal("LB")
	assert_str(NomesBotoes.nome(&"expl_eco_trocar", C)).is_equal("RB")
	assert_str(NomesBotoes.nome(&"expl_eco_trocar", T)).is_equal("roda do mouse")
	assert_str(NomesBotoes.nome(&"pausa", T)).is_equal("Esc")
	assert_str(NomesBotoes.nome(&"pausa", C)).is_equal("Start")


func test_grupos_e_acao_inexistente() -> void:
	assert_str(NomesBotoes.nome(&"mover", T)).is_equal("W A S D")
	assert_str(NomesBotoes.nome(&"mover", C)).is_equal("analógico esquerdo")
	assert_str(NomesBotoes.nome(&"nao_existe", T)).is_equal("")


func test_formatar_troca_os_marcadores_e_dispositivo_desconhecido_cai_no_teclado() -> void:
	assert_str(NomesBotoes.formatar("Agache ({expl_agachar}) e pule ({expl_pular})", C)).is_equal("Agache (B) e pule (A)")
	assert_str(NomesBotoes.formatar("{expl_interagir}", &"outro")).is_equal("E")
	assert_array(NomesBotoes.acoes_citadas("a {x} b {y}")).contains_exactly([&"x", &"y"])


func test_trocar_o_botao_no_input_map_troca_o_nome() -> void:
	# Arrange: guarda os eventos e troca o agachar para o Y.
	var antes := InputMap.action_get_events(&"expl_agachar")
	InputMap.action_erase_events(&"expl_agachar")
	var y := InputEventJoypadButton.new()
	y.button_index = JOY_BUTTON_Y
	InputMap.action_add_event(&"expl_agachar", y)
	# Act
	var nome := NomesBotoes.nome(&"expl_agachar", C)
	# Restaura antes de afirmar.
	InputMap.action_erase_events(&"expl_agachar")
	for e: InputEvent in antes:
		InputMap.action_add_event(&"expl_agachar", e)
	# Assert
	assert_str(nome).is_equal("Y")
