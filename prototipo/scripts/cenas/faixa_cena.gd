class_name FaixaCena
extends Control
## Moldura das cenas de câmera: faixas pretas em cima e embaixo, a legenda com o nome de quem fala, dentro da
## faixa de baixo para não cobrir a imagem, e o aviso de pular.
## Camada do Fluxo (o contexto vira INTERFACE: o Leitor não anda). A passa a fala; segurar B pula a cena inteira.

signal avancar_pedido
signal pular_pedido

## Altura das faixas (fração da tela) e tempo para entrarem (s).
const ALTURA := 0.115
const ENTRADA := 0.45
## Largura (px) da legenda: a fala mais comprida quebra em duas linhas antes do aviso de pular.
const LARGURA_LEGENDA := 1320.0
## Segundos segurando B/Esc para pular.
const SEGURAR := 0.6

## false = só as faixas (a conversa do rival já tem caixa, botões e o B dela).
var com_controles := true

var _faixas: Array[ColorRect] = []
var _nome: Label
var _texto: Label
var _legenda: VBoxContainer
var _pular: Control
var _barra: ColorRect
var _segurando := 0.0
var _pediu := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for baixo: bool in [false, true]:
		var f := ColorRect.new()
		f.color = Color.BLACK
		f.mouse_filter = Control.MOUSE_FILTER_IGNORE
		f.anchor_right = 1.0
		f.anchor_top = 1.0 if baixo else 0.0
		f.anchor_bottom = f.anchor_top
		add_child(f)
		_faixas.append(f)
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(_faixas[0], ^"anchor_bottom", ALTURA, ENTRADA)
	tw.tween_property(_faixas[1], ^"anchor_top", 1.0 - ALTURA, ENTRADA)
	if com_controles:
		_montar_legenda()
		_montar_pular()


## Mostra a legenda da fala (null = apaga).
func legendar(fala: FalaCenaDados) -> void:
	if _legenda == null:
		return
	_legenda.visible = fala != null
	if fala != null:
		_nome.text = fala.quem.to_upper()
		_nome.visible = fala.quem != ""
		_texto.text = fala.texto


## Texto da legenda à vista ("" = nenhuma).
func texto() -> String:
	return _texto.text if _legenda != null and _legenda.visible else ""


func _process(delta: float) -> void:
	if not com_controles or _pediu:
		return
	_segurando = _segurando + delta if Input.is_action_pressed(&"ui_cancel") else 0.0
	_barra.scale.x = clampf(_segurando / SEGURAR, 0.0, 1.0)
	if _segurando >= SEGURAR:
		_pediu = true
		pular_pedido.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not com_controles:
		return
	if event.is_action_pressed(&"ui_accept"):
		get_viewport().set_input_as_handled()
		avancar_pedido.emit()
	elif event.is_action_pressed(&"ui_cancel"):
		# O Esc também é a Pausa: na cena ele pula.
		get_viewport().set_input_as_handled()


func _montar_legenda() -> void:
	_legenda = VBoxContainer.new()
	_legenda.anchor_left = 0.5
	_legenda.anchor_right = 0.5
	_legenda.offset_left = -LARGURA_LEGENDA * 0.5
	_legenda.offset_right = LARGURA_LEGENDA * 0.5
	_legenda.anchor_top = 1.0 - ALTURA
	_legenda.anchor_bottom = 1.0
	_legenda.alignment = BoxContainer.ALIGNMENT_CENTER
	_legenda.add_theme_constant_override(&"separation", -2)
	_legenda.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_legenda)
	_nome = _rotulo("texto_negrito", 22, BalaoCompanheiro.COR)
	_texto = _rotulo("texto_negrito", 30, Tema.PERGAMINHO)
	_texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_texto.add_theme_constant_override(&"line_spacing", -4)
	_legenda.visible = false


func _montar_pular() -> void:
	var caixa := HBoxContainer.new()
	caixa.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	caixa.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	caixa.grow_vertical = Control.GROW_DIRECTION_BEGIN
	caixa.offset_right = -36.0
	caixa.offset_bottom = -22.0
	caixa.offset_left = -36.0
	caixa.offset_top = -22.0
	caixa.add_theme_constant_override(&"separation", 8)
	caixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(caixa)
	var g := GlifoBotao.criar(&"voltar", 30.0)
	g.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	caixa.add_child(g)
	var l := Label.new()
	l.text = "Segure para pular"
	l.add_theme_font_override(&"font", Tema.fonte("texto"))
	l.add_theme_font_size_override(&"font_size", 22)
	l.add_theme_color_override(&"font_color", Tema.TEXTO_SUAVE)
	caixa.add_child(l)
	_pular = caixa
	_barra = ColorRect.new()
	_barra.color = Tema.OURO_CLARO
	_barra.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_barra.offset_left = -236.0
	_barra.offset_right = -36.0
	_barra.offset_top = -16.0
	_barra.offset_bottom = -12.0
	_barra.scale.x = 0.0
	_barra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_barra)


func _rotulo(fonte: String, tamanho: int, cor: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_override(&"font", Tema.fonte(fonte))
	l.add_theme_font_size_override(&"font_size", tamanho)
	l.add_theme_color_override(&"font_color", cor)
	l.add_theme_color_override(&"font_outline_color", Color(0, 0, 0, 0.9))
	l.add_theme_constant_override(&"outline_size", 8)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_legenda.add_child(l)
	return l
