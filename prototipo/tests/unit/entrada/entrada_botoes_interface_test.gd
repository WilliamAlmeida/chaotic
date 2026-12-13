extends GdUnitTestSuite
## A e B do controle confirmam e voltam em todas as telas (teste no controle Xbox, 2026-12-13: "o botão A e o B não
## estão funcionando em nenhuma das interfaces"). No Godot 4.7 as ações embutidas ui_accept e ui_cancel só trazem
## teclas; a Entrada liga o A e o B do controle a elas ao abrir o jogo.


func _tem_botao(acao: StringName, botao: JoyButton) -> bool:
	for e: InputEvent in InputMap.action_get_events(acao):
		if e is InputEventJoypadButton and (e as InputEventJoypadButton).button_index == botao:
			return true
	return false


func _apertar(botao: JoyButton) -> InputEventJoypadButton:
	var e := InputEventJoypadButton.new()
	e.button_index = botao
	e.pressed = true
	return e


func test_a_do_controle_e_confirmar() -> void:
	assert_bool(_tem_botao(&"ui_accept", JOY_BUTTON_A)).is_true()
	assert_bool(_apertar(JOY_BUTTON_A).is_action_pressed(&"ui_accept")).is_true()


func test_b_do_controle_e_voltar() -> void:
	assert_bool(_tem_botao(&"ui_cancel", JOY_BUTTON_B)).is_true()
	assert_bool(_apertar(JOY_BUTTON_B).is_action_pressed(&"ui_cancel")).is_true()


func test_teclas_continuam_valendo() -> void:
	var enter := InputEventKey.new()
	enter.keycode = KEY_ENTER
	enter.pressed = true
	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.pressed = true
	assert_bool(enter.is_action_pressed(&"ui_accept")).is_true()
	assert_bool(esc.is_action_pressed(&"ui_cancel")).is_true()


func test_ligar_de_novo_nao_duplica() -> void:
	Entrada.ligar_botoes_de_interface()
	Entrada.ligar_botoes_de_interface()
	var n := 0
	for e: InputEvent in InputMap.action_get_events(&"ui_accept"):
		if e is InputEventJoypadButton and (e as InputEventJoypadButton).button_index == JOY_BUTTON_A:
			n += 1
	assert_int(n).is_equal(1)
