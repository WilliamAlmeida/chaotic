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
			[&"Aba", &"Button"], [&"AbaTrapezio", &"Button"], [&"PainelOuro", &"PanelContainer"],
			[&"PainelVerde", &"PanelContainer"],
			[&"PainelHUD", &"PanelContainer"],
			[&"TituloTela", &"Label"], [&"TituloPainel", &"Label"], [&"TextoSuave", &"Label"], [&"Numero", &"Label"]]:
		assert_str(String(t.get_type_variation_base(par[0]))).override_failure_message(String(par[0])) \
				.is_equal(String(par[1]))


func test_foco_ciano_e_molduras_do_kit_dourado() -> void:
	var t := load(TEMA) as Theme
	# Foco dos botões: o anel no contorno da moldura (ui/kit_dourado/botao_foco.png), em ciano.
	var foco := t.get_stylebox(&"focus", &"Button") as StyleBoxTexture
	assert_bool(foco.modulate_color.is_equal_approx(ConstrutorTema.CIANO)).is_true()
	assert_str(foco.texture.resource_path).ends_with("botao_foco.png")
	assert_float(foco.expand_margin_left).is_equal(ConstrutorTema.FOLGA_FOCO)
	# Botões e painéis usam o kit dourado pintado (ui/kit_dourado/), fatiado em 9.
	for par: Array in [[&"normal", &"Button"], [&"panel", &"PanelContainer"], [&"panel", &"PainelOuro"]]:
		var s := t.get_stylebox(par[0], par[1]) as StyleBoxTexture
		assert_object(s).override_failure_message("%s/%s" % par).is_not_null()
		assert_str(s.texture.resource_path).starts_with("res://ui/kit_dourado/")
		assert_float(s.texture_margin_left).is_greater(0.0)


func test_glifo_le_o_botao_do_input_map() -> void:
	var g := GlifoBotao.criar(&"expl_agachar")
	g.dispositivo = Entrada.CONTROLE
	add_child(g)
	auto_free(g)
	assert_str(g.nome()).is_equal("B")
	g.dispositivo = Entrada.TECLADO_MOUSE
	assert_str(g.nome()).is_equal("C")
