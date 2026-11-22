class_name PainelLog
extends PanelContainer
## Painel lateral rolável do log da Sala de Treino (liga e desliga com L). Montado em código; fonte 18 px na
## base 1920×1080. Guarda só as últimas `max_linhas` (o arquivo guarda todas).

## Linhas mantidas no painel.
var max_linhas := 400

var _texto: RichTextLabel
var _caminho: Label
var _titulo: Label


func _init() -> void:
	name = "PainelLog"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	anchor_left = 1.0
	anchor_right = 1.0
	anchor_top = 0.0
	anchor_bottom = 1.0
	offset_left = -640.0
	offset_right = -16.0
	offset_top = 250.0
	offset_bottom = -300.0
	var caixa := StyleBoxFlat.new()
	caixa.bg_color = Color(0.05, 0.07, 0.1, 0.86)
	caixa.border_color = Color("#e8b75a")
	caixa.set_border_width_all(2)
	caixa.set_corner_radius_all(8)
	caixa.set_content_margin_all(12)
	add_theme_stylebox_override(&"panel", caixa)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override(&"separation", 6)
	add_child(vbox)
	_titulo = Label.new()
	_titulo.text = "Log de combate  ·  L esconde"
	_titulo.add_theme_font_size_override(&"font_size", 22)
	_titulo.add_theme_color_override(&"font_color", Color("#ffe3a0"))
	vbox.add_child(_titulo)
	_caminho = Label.new()
	_caminho.add_theme_font_size_override(&"font_size", 16)
	_caminho.add_theme_color_override(&"font_color", Color("#a9b4c4"))
	_caminho.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	vbox.add_child(_caminho)
	_texto = RichTextLabel.new()
	_texto.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_texto.scroll_following = true
	_texto.selection_enabled = false
	_texto.bbcode_enabled = false
	_texto.add_theme_font_size_override(&"normal_font_size", 18)
	_texto.add_theme_color_override(&"default_color", Color("#f4efe6"))
	_texto.mouse_filter = Control.MOUSE_FILTER_PASS
	vbox.add_child(_texto)


## Mostra o caminho real do arquivo do log.
func definir_caminho(caminho_real: String) -> void:
	_caminho.text = "Gravando em: %s" % caminho_real if caminho_real != "" else "Arquivo do log indisponível."


func adicionar(linha: String) -> void:
	_texto.add_text(linha + "\n")
	while _texto.get_paragraph_count() > max_linhas + 1:
		_texto.remove_paragraph(0)


## Liga/desliga o painel; devolve o novo estado.
func alternar() -> bool:
	visible = not visible
	return visible


## Texto mostrado (testes).
func texto() -> String:
	return _texto.get_parsed_text()
