extends GdUnitTestSuite
## O Bestiário abre pelo botão "Bestiário" da Pausa (Salão e Região), por cima do menu; B fecha só ele e o foco volta
## ao botão. Na luta e no treino o botão não aparece.

var _telas: Array[Node] = []


func after_test() -> void:
	for t in _telas:
		if is_instance_valid(t):
			t.free()
	_telas.clear()


func _pausa(tipo: StringName, treino := false) -> MenuPausa:
	var m := (load("res://cenas/ui/menu_pausa.tscn") as PackedScene).instantiate() as MenuPausa
	add_child(m)
	_telas.append(m)
	m.abrir(tipo, treino)
	return m


func _b() -> InputEventAction:
	var e := InputEventAction.new()
	e.action = &"ui_cancel"
	e.pressed = true
	return e


func test_botao_abre_o_bestiario_e_esconde_o_menu() -> void:
	var m := _pausa(&"salao")
	var botao := m.get_node("%Bestiario") as Button
	assert_bool(botao.visible).is_true()

	botao.pressed.emit()

	assert_object(m.bestiario_aberto()).is_not_null()
	assert_bool(m.menu_visivel()).is_false()


func test_b_fecha_so_o_bestiario_e_o_foco_volta_ao_botao() -> void:
	var m := _pausa(&"regiao")
	var retomou: Array[int] = []
	m.continuar_pedido.connect(func() -> void: retomou.append(1))
	var tela := m.abrir_bestiario()
	await get_tree().process_frame

	tela._unhandled_input(_b())
	await get_tree().process_frame

	assert_object(m.bestiario_aberto()).is_null()
	assert_bool(m.menu_visivel()).is_true()
	assert_object(get_viewport().gui_get_focus_owner()).is_same(m.get_node("%Bestiario"))
	assert_array(retomou).is_empty()


func test_botao_nao_aparece_na_luta_nem_no_treino() -> void:
	assert_bool((_pausa(&"luta").get_node("%Bestiario") as Button).visible).is_false()
	assert_bool((_pausa(&"regiao", true).get_node("%Bestiario") as Button).visible).is_false()


func test_foco_perdido_volta_para_o_bestiario_aberto() -> void:
	var m := _pausa(&"salao")
	var tela := m.abrir_bestiario()
	await get_tree().process_frame
	get_viewport().gui_release_focus()

	m.foco_inicial()

	var foco := get_viewport().gui_get_focus_owner()
	assert_object(foco).is_not_null()
	assert_bool(tela.is_ancestor_of(foco)).is_true()
