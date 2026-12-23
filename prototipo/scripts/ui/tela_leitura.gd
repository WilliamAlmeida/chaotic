class_name TelaLeitura
extends Control
## Um papel, placa ou livro lido de perto: o título e o texto num painel do kit dourado, no meio da tela. A ou B fecham.
## Camada do Fluxo; sem a moldura dele (ferramentas e testes), fica no HUD.

signal fechada

const LARGURA := 860.0

var _fechou := false


## Abre em cima de tudo. `hud` só é usado sem a moldura do Fluxo.
static func abrir(hud: Node, titulo: String, texto: String) -> TelaLeitura:
	var t := TelaLeitura.new()
	t.name = "TelaLeitura"
	t._montar(titulo, texto)
	if not Fluxo.abrir_camada_no(t):
		hud.add_child(t)
		Entrada.definir_contexto(Entrada.Contexto.INTERFACE)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Som.tocar(&"ui_abrir")
	return t


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modulate.a = 0.0
	create_tween().tween_property(self, ^"modulate:a", 1.0, 0.18)
	(find_child("Fechar", true, false) as Button).grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		fechar()


func fechar() -> void:
	if _fechou:
		return
	_fechou = true
	Som.tocar(&"ui_fechar")
	fechada.emit()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if get_parent() is CanvasLayer and get_parent().name == "HUD":
		queue_free()
		Entrada.definir_contexto(Entrada.Contexto.EXPLORACAO)
	else:
		Fluxo.fechar_camada(self)


## Texto à vista (testes e capturas).
func texto() -> String:
	return (find_child("Texto", true, false) as Label).text


func _montar(titulo: String, corpo: String) -> void:
	var veu := ColorRect.new()
	veu.color = Color(0.02, 0.03, 0.06, 0.45)
	veu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(veu)
	var meio := CenterContainer.new()
	meio.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(meio)
	var painel := PanelContainer.new()
	painel.theme_type_variation = &"PainelOuro"
	painel.custom_minimum_size.x = LARGURA
	meio.add_child(painel)
	var margem := MarginContainer.new()
	for lado in ["left", "right"]:
		margem.add_theme_constant_override("margin_" + lado, 46)
	for lado in ["top", "bottom"]:
		margem.add_theme_constant_override("margin_" + lado, 30)
	painel.add_child(margem)
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override(&"separation", 24)
	margem.add_child(coluna)
	coluna.add_child(_rotulo("Titulo", titulo, "titulo", 34, Tema.OURO_CLARO))
	var t := _rotulo("Texto", corpo, "texto", 32, Tema.TEXTO)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.custom_minimum_size.x = LARGURA - 120.0
	coluna.add_child(t)
	var b := Button.new()
	b.name = "Fechar"
	b.text = "Fechar"
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.custom_minimum_size = Vector2(260, 64)
	b.pressed.connect(fechar)
	coluna.add_child(b)
	GlifoBotao.no_foco(b)


func _rotulo(nome: String, texto_dele: String, fonte: String, tamanho: int, cor: Color) -> Label:
	var l := Label.new()
	l.name = nome
	l.text = texto_dele
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_override(&"font", Tema.fonte(fonte))
	l.add_theme_font_size_override(&"font_size", tamanho)
	l.add_theme_color_override(&"font_color", cor)
	return l
