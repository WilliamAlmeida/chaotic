extends GdUnitTestSuite
## Bestiário da Sala de Treino pelo controle: Back (treino_menu) abre o MenuBestiario como camada do Fluxo (contexto
## Interface), A força as habilidades e alterna o log, o D-pad anda pelos botões e B fecha, voltando à Exploração.

var _raiz: Node


func before_test() -> void:
	Jogo.novo_jogo(42)
	_raiz = Node.new()
	var cena_atual := Node.new()
	var interface := CanvasLayer.new()
	var pausa := CanvasLayer.new()
	pausa.process_mode = Node.PROCESS_MODE_WHEN_PAUSED
	var transicao := CanvasLayer.new()
	transicao.process_mode = Node.PROCESS_MODE_ALWAYS
	for n: Node in [cena_atual, interface, pausa, transicao]:
		_raiz.add_child(n)
	add_child(_raiz)
	Fluxo.registrar_moldura(cena_atual, interface, pausa, transicao)
	Fluxo.fades_zero = true


func after_test() -> void:
	Fluxo.limpar_moldura()
	Fluxo.fades_zero = false
	_raiz.free()
	Entrada.definir_contexto(Entrada.Contexto.INTERFACE)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Jogo.novo_jogo(0)


func _acao(nome: StringName) -> InputEventAction:
	var ev := InputEventAction.new()
	ev.action = nome
	ev.pressed = true
	return ev


func _esperar_ocioso() -> void:
	for i in 600:
		await get_tree().process_frame
		if Fluxo.etapa == Fluxo.Etapa.OCIOSO:
			break
	await get_tree().process_frame


func test_back_abre_o_menu_a_forca_habilidade_e_log_b_fecha() -> void:
	Fluxo.ir_para_treino_mundo(&"fumarel")
	await _esperar_ocioso()
	var sala := Fluxo.cena() as SalaBestiario
	assert_object(sala).is_not_null()
	assert_bool(Entrada.em(Entrada.Contexto.EXPLORACAO)).is_true()
	# Back (treino_menu) só no contexto de Exploração.
	sala._unhandled_input(_acao(&"treino_menu"))
	var menu := sala.menu_aberto()
	assert_object(menu).is_not_null()
	assert_bool(Entrada.em(Entrada.Contexto.INTERFACE)).is_true()
	var botoes := menu.botoes()
	var habilidades := sala.criatura.executor.assinaturas().size()
	assert_int(botoes.size()).is_equal(habilidades + 2)
	await get_tree().process_frame
	assert_object(get_viewport().gui_get_focus_owner()).is_same(botoes[0])
	# D-pad: desce e dá a volta.
	assert_object(botoes[0].find_valid_focus_neighbor(SIDE_BOTTOM)).is_same(botoes[1])
	assert_object(botoes[0].find_valid_focus_neighbor(SIDE_TOP)).is_same(botoes[botoes.size() - 1])
	# A no 1º botão força a habilidade 1 (o menu continua aberto).
	botoes[0].pressed.emit()
	assert_bool(sala.criatura.executor.ocupado()).is_true()
	assert_str("\n".join(sala.log_combate.linhas)).contains("forçou a habilidade 1")
	assert_object(sala.menu_aberto()).is_same(menu)
	# A no log alterna o painel.
	var visivel := sala.painel.visible
	botoes[habilidades].pressed.emit()
	assert_bool(sala.painel.visible).is_not_equal(visivel)
	# Com o menu aberto, Back na sala não reabre (o contexto é Interface); B no menu fecha.
	menu._unhandled_input(_acao(&"ui_cancel"))
	assert_object(sala.menu_aberto()).is_null()
	assert_bool(Entrada.em(Entrada.Contexto.EXPLORACAO)).is_true()
	# Back de novo abre; Back com o menu aberto fecha.
	sala._unhandled_input(_acao(&"treino_menu"))
	menu = sala.menu_aberto()
	assert_object(menu).is_not_null()
	menu._unhandled_input(_acao(&"treino_menu"))
	assert_object(sala.menu_aberto()).is_null()
	assert_bool(Entrada.em(Entrada.Contexto.EXPLORACAO)).is_true()


func test_acao_treino_menu_esta_no_back_e_nao_colide_com_a_exploracao() -> void:
	# O RB troca o eco desde 2026-12-12. O Back também é do Ecodex (expl_ecodex), que ainda não existe no jogo.
	var back := InputEventJoypadButton.new()
	back.button_index = JOY_BUTTON_BACK
	back.pressed = true
	assert_bool(InputMap.event_is_action(back, &"treino_menu")).is_true()
	for acao: StringName in InputMap.get_actions():
		if acao == &"expl_ecodex":
			continue
		if String(acao).begins_with("expl_") or String(acao).begins_with("mover_") or acao == &"pausa":
			assert_bool(InputMap.event_is_action(back, acao)).override_failure_message(String(acao)).is_false()
