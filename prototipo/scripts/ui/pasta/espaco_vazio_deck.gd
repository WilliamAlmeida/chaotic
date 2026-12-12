class_name EspacoVazioDeck
extends Control
## Espaço vazio do deck (cena espaco_vazio_deck.tscn): retângulo tracejado com "+". Os que faltam para o mínimo
## aparecem em vermelho, com "Falta uma habilidade"; os demais, discretos, com "Espaço livre".
## Clicar, ou A/Enter com o foco (controle e teclado, ADR-0006), emite `clicado` (a Tela leva o foco para a
## coleção). O foco é desenhado como nas fichas: contorno dourado.

signal clicado

## O espaço faz parte do mínimo do deck e ainda não foi preenchido.
var obrigatorio := false:
	set(valor):
		obrigatorio = valor
		queue_redraw()

var _hover := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)
	mouse_entered.connect(func() -> void:
		_hover = true
		queue_redraw())
	mouse_exited.connect(func() -> void:
		_hover = false
		queue_redraw())


func _gui_input(event: InputEvent) -> void:
	var botao := event as InputEventMouseButton
	if botao != null and botao.pressed and botao.button_index == MOUSE_BUTTON_LEFT:
		clicado.emit()
		accept_event()
	elif has_focus() and event.is_action_pressed(&"ui_accept"):
		clicado.emit()
		accept_event()


func _draw() -> void:
	var cor := Color(EstiloPasta.COR_ERRO, 0.85) if obrigatorio else Color(Tema.TEXTO_SUAVE, 0.45)
	if _hover or has_focus():
		cor = cor.lightened(0.3)
	var r := Rect2(Vector2.ZERO, size).grow(-2)
	draw_style_box(Tema.caixa(Color(0.04, 0.06, 0.09, 0.35), Color(0, 0, 0, 0), 0, 10), r)
	if has_focus():
		# Foco do controle (tela-da-pasta regra 3): contorno dourado, como nas fichas.
		draw_style_box(Tema.caixa(Color(0, 0, 0, 0), Tema.OURO_CLARO, 4, 10), r)
	EstiloPasta.tracejado(self, r.grow(-1), cor, 2.0, 9.0)
	var texto := "Falta uma habilidade" if obrigatorio else "Espaço livre"
	var f := Tema.fonte("texto")
	var largura := f.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x
	var x := (size.x - largura - 34.0) / 2.0
	var meio := size.y / 2.0
	draw_line(Vector2(x, meio), Vector2(x + 22, meio), cor, 3.0, true)
	draw_line(Vector2(x + 11, meio - 11), Vector2(x + 11, meio + 11), cor, 3.0, true)
	Tema.texto(self, f, Vector2(x + 34, meio + 7), texto, 21, cor)
