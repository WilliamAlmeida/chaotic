extends GdUnitTestSuite
## Correr alternado (playtest do Marco A, 2026-11-21: "Shift para correr deveria ser de alternar"): Shift e o
## clique do analógico esquerdo (L3) ligam e desligam a corrida.

const CENA_EXPLORADOR := "res://cenas/mundo/explorador.tscn"


func _tecla(codigo: Key, apertada: bool, eco: bool = false) -> InputEventKey:
	var ev := InputEventKey.new()
	ev.physical_keycode = codigo
	ev.pressed = apertada
	ev.echo = eco
	return ev


func _botao(indice: JoyButton, apertado: bool) -> InputEventJoypadButton:
	var ev := InputEventJoypadButton.new()
	ev.button_index = indice
	ev.pressed = apertado
	return ev


func test_shift_apertado_alterna_e_soltar_ou_repetir_nao() -> void:
	assert_bool(ControleExplorador.eh_alternar_correr(_tecla(KEY_SHIFT, true))).is_true()
	assert_bool(ControleExplorador.eh_alternar_correr(_tecla(KEY_SHIFT, false))).is_false()
	assert_bool(ControleExplorador.eh_alternar_correr(_tecla(KEY_SHIFT, true, true))).is_false()
	assert_bool(ControleExplorador.eh_alternar_correr(_tecla(KEY_W, true))).is_false()


func test_l3_apertado_alterna_e_outros_botoes_nao() -> void:
	assert_bool(ControleExplorador.eh_alternar_correr(_botao(JOY_BUTTON_LEFT_STICK, true))).is_true()
	assert_bool(ControleExplorador.eh_alternar_correr(_botao(JOY_BUTTON_LEFT_STICK, false))).is_false()
	assert_bool(ControleExplorador.eh_alternar_correr(_botao(JOY_BUTTON_A, true))).is_false()


func test_dois_toques_ligam_e_desligam_a_corrida_do_explorador() -> void:
	var contexto_antes: Entrada.Contexto = Entrada.contexto
	Entrada.definir_contexto(Entrada.Contexto.INTERFACE)
	var expl: Explorador = auto_free((load(CENA_EXPLORADOR) as PackedScene).instantiate()) as Explorador
	add_child(expl)
	var controle := expl.get_node(^"Controle") as ControleExplorador
	assert_bool(expl.corrida_ligada).is_false()
	controle._unhandled_input(_tecla(KEY_SHIFT, true))
	assert_bool(expl.corrida_ligada).is_true()
	# Soltar o Shift não desliga: a corrida fica ligada.
	controle._unhandled_input(_tecla(KEY_SHIFT, false))
	assert_bool(expl.corrida_ligada).is_true()
	assert_bool(RegrasMovimento.quer_correr(1.0, expl.corrida_ligada, false, 0.9)).is_true()
	controle._unhandled_input(_botao(JOY_BUTTON_LEFT_STICK, true))
	assert_bool(expl.corrida_ligada).is_false()
	remove_child(expl)
	Entrada.definir_contexto(contexto_antes)
