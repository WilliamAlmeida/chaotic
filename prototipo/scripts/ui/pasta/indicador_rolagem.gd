class_name IndicadorRolagem
extends Control
## Indicador fino de rolagem ao lado de um ScrollContainer ou de um RichTextLabel (trilho e polegar dourado),
## desenhado fora da área rolada: a grade não perde largura quando há mais itens do que cabem. Some quando não
## há o que rolar. Como irmão livre (fora de containers) ele se alinha sozinho à borda direita da rolagem;
## dentro de um container, desligue `alinhar` e deixe o container posicioná-lo.

## Rolagem acompanhada: qualquer Control com get_v_scroll_bar() (ScrollContainer, RichTextLabel).
@export var rolagem: Control
## Alinha-se sozinho à direita da rolagem (para uso fora de containers).
@export var alinhar := true
## Distância (px) entre a borda direita da rolagem e o indicador.
@export var afastamento := 7.0
@export var largura := 6.0

var _barra: VScrollBar


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if rolagem == null:
		return
	_barra = rolagem.call(&"get_v_scroll_bar") as VScrollBar
	if _barra == null:
		return
	_barra.value_changed.connect(func(_valor: float) -> void: queue_redraw())
	_barra.changed.connect(queue_redraw)
	if alinhar:
		rolagem.item_rect_changed.connect(_alinhar)
		_alinhar()
	else:
		custom_minimum_size.x = largura


## Há conteúdo fora da vista.
func rolavel() -> bool:
	return _barra != null and _barra.max_value - _barra.min_value > _barra.page + 0.5


func _alinhar() -> void:
	if not rolagem.is_inside_tree():
		return
	global_position = rolagem.global_position + Vector2(rolagem.size.x + afastamento, 0)
	size = Vector2(largura, rolagem.size.y)
	queue_redraw()


func _draw() -> void:
	if not rolavel():
		return
	var trilho := Rect2(Vector2.ZERO, size)
	draw_style_box(Tema.caixa(Color(0.04, 0.06, 0.09, 0.9), Color(0, 0, 0, 0), 0, 3), trilho)
	var total := _barra.max_value - _barra.min_value
	var altura := maxf(28.0, size.y * _barra.page / total)
	var curso := size.y - altura
	var fracao := clampf((_barra.value - _barra.min_value) / maxf(1.0, total - _barra.page), 0.0, 1.0)
	draw_style_box(Tema.caixa(Color(Tema.OURO, 0.85), Color(0, 0, 0, 0), 0, 3), Rect2(0, curso * fracao, size.x, altura))
