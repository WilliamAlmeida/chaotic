extends Control
## Galeria do guia de interface (design/ux/guia-de-interface.md): cada componente do tema global em cada estado,
## para comparar com a referência (docs/gui-conceito/06-guia-de-interface.jpg). Grava galeria-interface.webp e
## fecha; com --ficar, fica aberta para mexer no mouse e no controle.
##   godot --path prototipo res://ferramentas/galeria_interface.tscn

var _pasta := ""
var _ficar := false


func _ready() -> void:
	_pasta = ProjectSettings.globalize_path("res://").path_join("../production/qa/evidence").simplify_path()
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--saida="):
			_pasta = arg.get_slice("=", 1)
		if arg == "--ficar":
			_ficar = true
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var fundo := ColorRect.new()
	fundo.color = Tema.CARVAO
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)
	var margem := MarginContainer.new()
	margem.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for lado: String in ["left", "right", "top", "bottom"]:
		margem.add_theme_constant_override("margin_" + lado, 32)
	add_child(margem)
	var raiz := VBoxContainer.new()
	raiz.add_theme_constant_override(&"separation", 18)
	margem.add_child(raiz)
	var titulo := Label.new()
	titulo.theme_type_variation = &"TituloTela"
	titulo.text = "ECOS DE AETHERIS · GUIA DE INTERFACE"
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	raiz.add_child(titulo)
	var colunas := HBoxContainer.new()
	colunas.add_theme_constant_override(&"separation", 18)
	colunas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	raiz.add_child(colunas)
	var c1 := _coluna(colunas)
	var c2 := _coluna(colunas)
	var c3 := _coluna(colunas)
	_secao_botoes(c1)
	_secao_selecao(c1)
	_secao_barras(c2)
	_secao_paineis(c2)
	_secao_glifos(c3)
	_secao_textos(c3)
	if not _ficar:
		_capturar()


func _coluna(pai: Control) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override(&"separation", 18)
	pai.add_child(v)
	return v


func _secao(pai: Control, nome: String) -> VBoxContainer:
	var p := PanelContainer.new()
	p.theme_type_variation = &"PainelOuro"
	pai.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override(&"separation", 12)
	p.add_child(v)
	var t := Label.new()
	t.theme_type_variation = &"TituloPainel"
	t.text = nome
	v.add_child(t)
	return v


func _linha(pai: Control) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override(&"separation", 10)
	pai.add_child(h)
	return h


func _botao(pai: Control, texto: String, variacao: StringName = &"") -> Button:
	var b := Button.new()
	b.text = texto
	b.theme_type_variation = variacao
	pai.add_child(b)
	return b


## Mostra o estilo de `estado` como se fosse o normal (para a galeria exibir hover e pressionado parados).
func _como(b: Button, estado: StringName) -> void:
	var tipo := b.theme_type_variation if b.theme_type_variation != &"" else &"Button"
	b.add_theme_stylebox_override(&"normal", b.get_theme_stylebox(estado, tipo))
	b.add_theme_color_override(&"font_color", b.get_theme_color(
			&"font_hover_color" if estado == &"hover" else &"font_pressed_color", tipo))


func _secao_botoes(pai: Control) -> void:
	var v := _secao(pai, "Botões e estados")
	var l := _linha(v)
	_botao(l, "Normal")
	var foco := _botao(l, "Foco (controle)")
	foco.call_deferred(&"grab_focus")
	_como(_botao(l, "Hover"), &"hover")
	_como(_botao(l, "Pressionado"), &"pressed")
	var d := _botao(l, "Desativado")
	d.disabled = true
	var l2 := _linha(v)
	var lutar := _botao(l2, "LUTAR", &"BotaoLutar")
	lutar.custom_minimum_size = Vector2(260, 76)
	var voltar := _botao(l2, "Voltar", &"BotaoSecundario")
	voltar.custom_minimum_size = Vector2(160, 0)
	_botao(l2, "Sair do jogo", &"BotaoPerigo")
	var abas := _linha(v)
	for i: int in 5:
		var a := _botao(abas, ["Todos", "Projétil", "Área", "Investida", "Salto"][i], &"Aba")
		a.toggle_mode = true
		a.button_pressed = i == 0


func _secao_selecao(pai: Control) -> void:
	var v := _secao(pai, "Seleção")
	var l := _linha(v)
	var ch := CheckButton.new()
	ch.text = "Vida infinita"
	ch.button_pressed = true
	l.add_child(ch)
	var ch2 := CheckButton.new()
	ch2.text = "Câmera lenta"
	l.add_child(ch2)
	var cb := CheckBox.new()
	cb.text = "Legendas"
	cb.button_pressed = true
	l.add_child(cb)
	var cb2 := CheckBox.new()
	cb2.text = "Vibração"
	l.add_child(cb2)
	var l2 := _linha(v)
	var rot := Label.new()
	rot.text = "Música"
	l2.add_child(rot)
	var s := HSlider.new()
	s.value = 80
	s.custom_minimum_size = Vector2(260, 24)
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	l2.add_child(s)
	var pct := Label.new()
	pct.theme_type_variation = &"Numero"
	pct.text = "80%"
	l2.add_child(pct)
	var op := OptionButton.new()
	for item: String in ["Ombro direito", "Ombro esquerdo"]:
		op.add_item(item)
	l2.add_child(op)
	var tabs := TabBar.new()
	for item: String in ["Luta de treino", "Criatura no mundo", "Opções"]:
		tabs.add_tab(item)
	v.add_child(tabs)


func _barra(pai: Control, rotulo: String, valor: float, cor: Color) -> void:
	var l := _linha(pai)
	var r := Label.new()
	r.text = rotulo
	r.custom_minimum_size = Vector2(90, 0)
	l.add_child(r)
	var b := ProgressBar.new()
	b.value = valor
	b.show_percentage = false
	b.custom_minimum_size = Vector2(300, 22)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if cor != Tema.OURO:
		var f := (b.get_theme_stylebox(&"fill") as StyleBoxFlat).duplicate() as StyleBoxFlat
		f.bg_color = cor
		b.add_theme_stylebox_override(&"fill", f)
	l.add_child(b)
	var n := Label.new()
	n.theme_type_variation = &"Numero"
	n.text = "%d / 100" % int(valor)
	l.add_child(n)


func _secao_barras(pai: Control) -> void:
	var v := _secao(pai, "Barras e medidores")
	_barra(v, "Vida", 72, ConstrutorTema.VIDA)
	_barra(v, "Energia", 45, ConstrutorTema.CIANO)
	_barra(v, "Custo", 100, Tema.OURO)
	_barra(v, "Alerta", 30, ConstrutorTema.ALERTA)


func _secao_paineis(pai: Control) -> void:
	var v := _secao(pai, "Painéis")
	var l := _linha(v)
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(200, 110)
	l.add_child(p)
	var pt := Label.new()
	pt.text = "  Painel padrão"
	p.add_child(pt)
	var hud := PanelContainer.new()
	hud.theme_type_variation = &"PainelHUD"
	l.add_child(hud)
	var hv := VBoxContainer.new()
	hud.add_child(hv)
	var ho := Label.new()
	ho.theme_type_variation = &"TextoSuave"
	ho.text = "OBJETIVO"
	hv.add_child(ho)
	var ht := Label.new()
	ht.text = "Encontre uma criatura"
	hv.add_child(ht)
	var dica := _linha(hv)
	dica.add_child(GlifoBotao.criar(&"expl_agachar", 26))
	var dt := Label.new()
	dt.theme_type_variation = &"TextoSuave"
	dt.text = "Agachar"
	dica.add_child(dt)
	var dialogo := PanelContainer.new()
	dialogo.theme_type_variation = &"PainelOuro"
	v.add_child(dialogo)
	var dv := VBoxContainer.new()
	dialogo.add_child(dv)
	var dq := Label.new()
	dq.text = "Começar um novo jogo? O jogo salvo será apagado."
	dv.add_child(dq)
	var db := _linha(dv)
	db.alignment = BoxContainer.ALIGNMENT_END
	_botao(db, "Cancelar", &"BotaoSecundario")
	_botao(db, "Apagar e começar", &"BotaoPerigo")


func _secao_glifos(pai: Control) -> void:
	var v := _secao(pai, "Botões do controle e teclas")
	var l := _linha(v)
	for a: StringName in [&"expl_pular", &"expl_agachar", &"expl_interagir", &"expl_provocar", &"expl_eco",
			&"expl_eco_trocar", &"expl_mirar", &"expl_escanear", &"expl_correr", &"pausa"]:
		var g := GlifoBotao.criar(a, 34)
		g.dispositivo = Entrada.CONTROLE
		l.add_child(g)
	var l2 := _linha(v)
	for a: StringName in [&"expl_pular", &"expl_agachar", &"expl_interagir", &"expl_provocar", &"expl_eco",
			&"expl_correr", &"pausa", &"expl_mirar"]:
		var g := GlifoBotao.criar(a, 34)
		g.dispositivo = Entrada.TECLADO_MOUSE
		l2.add_child(g)


func _secao_textos(pai: Control) -> void:
	var v := _secao(pai, "Textos")
	for par: Array in [[&"TituloPainel", "Título de painel"], [&"", "Texto do corpo, legível em 720p."],
			[&"TextoSuave", "Texto suave de apoio"], [&"Numero", "235 / 280   ·   01:29"]]:
		var t := Label.new()
		t.theme_type_variation = par[0]
		t.text = par[1]
		v.add_child(t)


func _capturar() -> void:
	for i in 8:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(_pasta)
	var img := get_viewport().get_texture().get_image()
	print("galeria: ", img.save_webp(Captura.webp(_pasta.path_join("galeria-interface.png")), true, Captura.QUALIDADE))
	get_tree().quit()
