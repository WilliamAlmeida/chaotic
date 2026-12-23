class_name AbasTexto
extends HBoxContainer
## Abas só de texto, sem caixa (Opções, 2026-12-22): a ativa fica dourada com um filete embaixo; as tags de LB/RB (Q/E)
## ficam nas pontas. Só apresentação: quem troca a página é a tela, ouvindo `escolhida`.

## Clicou na aba `i`.
signal escolhida(i: int)

const FONTE := 30

@export var textos: PackedStringArray = []

var _botoes: Array[Button] = []
var _ativa := 0


func _ready() -> void:
	add_theme_constant_override(&"separation", 34)
	add_child(_glifo(&"interface_montagem_ant"))
	for i in textos.size():
		var b := Button.new()
		b.text = textos[i]
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_override(&"font", Tema.fonte("texto_negrito"))
		b.add_theme_font_size_override(&"font_size", FONTE)
		for caixa: StringName in [&"normal", &"hover", &"pressed", &"hover_pressed", &"focus", &"disabled"]:
			b.add_theme_stylebox_override(caixa, StyleBoxEmpty.new())
		b.pressed.connect(func() -> void: escolhida.emit(i))
		b.draw.connect(_desenhar_filete.bind(i))
		add_child(b)
		_botoes.append(b)
	add_child(_glifo(&"interface_montagem_prox"))
	marcar(_ativa)


## Acende a aba `i`.
func marcar(i: int) -> void:
	_ativa = i
	for j in _botoes.size():
		var cor := Tema.OURO_CLARO if j == i else Tema.TEXTO_SUAVE
		_botoes[j].add_theme_color_override(&"font_color", cor)
		_botoes[j].add_theme_color_override(&"font_pressed_color", cor)
		_botoes[j].add_theme_color_override(&"font_hover_color", Tema.OURO_CLARO if j == i else Tema.TEXTO)
		_botoes[j].queue_redraw()


## Aba ativa.
func ativa() -> int:
	return _ativa


func _glifo(acao: StringName) -> GlifoBotao:
	var g := GlifoBotao.criar(acao, 32.0)
	g.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return g


func _desenhar_filete(i: int) -> void:
	if i == _ativa:
		var b := _botoes[i]
		b.draw_rect(Rect2(-6.0, b.size.y - 3.0, b.size.x + 12.0, 3.0), Tema.OURO)
