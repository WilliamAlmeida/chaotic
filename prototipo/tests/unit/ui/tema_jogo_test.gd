extends GdUnitTestSuite
## Tema global (design/ux/guia-de-interface.md): nenhum tipo básico de Control fica com o visual padrão do Godot,
## todo foco de controle tem estilo próprio e as variações do guia existem. O glifo lê o botão do Input Map.

const TEMA := "res://ui/tema.tres"


func test_tipos_basicos_tem_estilo_e_foco() -> void:
	var t := load(TEMA) as Theme
	var exigidos := {
		&"Button": [&"normal", &"hover", &"pressed", &"disabled", &"focus"],
		&"OptionButton": [&"normal", &"focus"],
		&"CheckButton": [&"focus"],
		&"CheckBox": [&"focus"],
		&"HSlider": [&"slider", &"grabber_area", &"focus"],
		&"ProgressBar": [&"background", &"fill"],
		&"PanelContainer": [&"panel"],
		&"TabBar": [&"tab_selected", &"tab_unselected", &"tab_focus"],
		&"LineEdit": [&"normal", &"focus"],
		&"TooltipPanel": [&"panel"],
		&"PopupMenu": [&"panel", &"hover"],
	}
	for tipo: StringName in exigidos:
		for estilo: StringName in exigidos[tipo]:
			assert_bool(t.has_stylebox(estilo, tipo)).override_failure_message("%s/%s" % [tipo, estilo]).is_true()
	for icone: Array in [[&"grabber", &"HSlider"], [&"checked", &"CheckButton"], [&"unchecked", &"CheckBox"],
			[&"arrow", &"OptionButton"]]:
		assert_bool(t.has_icon(icone[0], icone[1])).override_failure_message("%s/%s" % icone).is_true()


func test_variacoes_do_guia_existem() -> void:
	var t := load(TEMA) as Theme
	for par: Array in [[&"BotaoLutar", &"Button"], [&"BotaoSecundario", &"Button"], [&"BotaoPerigo", &"Button"],
			[&"Aba", &"Button"], [&"PainelOuro", &"PanelContainer"], [&"PainelHUD", &"PanelContainer"],
			[&"TituloTela", &"Label"], [&"TituloPainel", &"Label"], [&"TextoSuave", &"Label"], [&"Numero", &"Label"]]:
		assert_str(String(t.get_type_variation_base(par[0]))).override_failure_message(String(par[0])) \
				.is_equal(String(par[1]))


func test_foco_e_borda_ciano_e_os_cantos_sao_chanfrados() -> void:
	var t := load(TEMA) as Theme
	var foco := t.get_stylebox(&"focus", &"Button") as StyleBoxFlat
	assert_bool(foco.border_color.is_equal_approx(ConstrutorTema.CIANO)).is_true()
	assert_bool(foco.draw_center).is_false()
	assert_int((t.get_stylebox(&"normal", &"Button") as StyleBoxFlat).corner_detail).is_equal(1)


func test_glifo_le_o_botao_do_input_map() -> void:
	var g := GlifoBotao.criar(&"expl_agachar")
	g.dispositivo = Entrada.CONTROLE
	add_child(g)
	auto_free(g)
	assert_str(g.nome()).is_equal("B")
	g.dispositivo = Entrada.TECLADO_MOUSE
	assert_str(g.nome()).is_equal("C")
