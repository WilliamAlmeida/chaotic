class_name EspacoVazioDeck
extends Control
## Espaço vazio do deck (cena espaco_vazio_deck.tscn): retângulo tracejado com "+". Os que faltam para o mínimo
## aparecem em vermelho, com "Falta uma habilidade"; os demais, discretos, com "Espaço livre".
## Só mostra o lugar: não recebe foco nem clique (playtest de 2026-12-19). O jogador escolhe nas fichas.

## O espaço faz parte do mínimo do deck e ainda não foi preenchido.
var obrigatorio := false:
	set(valor):
		obrigatorio = valor
		queue_redraw()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_NONE


func _draw() -> void:
	var cor := Color(EstiloPasta.COR_ERRO, 0.85) if obrigatorio else Color(Tema.TEXTO_SUAVE, 0.45)
	var r := Rect2(Vector2.ZERO, size).grow(-2)
	draw_style_box(Tema.caixa(Color(0.04, 0.06, 0.09, 0.35), Color(0, 0, 0, 0), 0, 10), r)
	EstiloPasta.tracejado(self, r.grow(-1), cor, 2.0, 9.0)
	var texto := "Falta uma habilidade" if obrigatorio else "Espaço livre"
	var f := Tema.fonte("texto")
	var largura := f.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x
	var x := (size.x - largura - 34.0) / 2.0
	var meio := size.y / 2.0
	draw_line(Vector2(x, meio), Vector2(x + 22, meio), cor, 3.0, true)
	draw_line(Vector2(x + 11, meio - 11), Vector2(x + 11, meio + 11), cor, 3.0, true)
	Tema.texto(self, f, Vector2(x + 34, meio + 7), texto, 21, cor)
