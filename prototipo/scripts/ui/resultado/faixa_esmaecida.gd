class_name FaixaEsmaecida
extends PanelContainer
## Faixa horizontal que nasce na borda esquerda da tela e some para a direita, com um filete em cima e outro embaixo
## (fala do rival e próximo rival no Resultado). O conteúdo fica nos filhos; `recuo` é quanto a faixa avança para a
## esquerda além do próprio painel, até a borda da tela.

@export var recuo := 140.0
## Nasce na borda direita e some para a esquerda (lado do oponente na Preparação).
@export var espelhada := false:
	set(v):
		espelhada = v
		queue_redraw()
@export var cor := Color(0.055, 0.09, 0.17, 0.92)
@export var filete := Color("#e8b75a"):
	set(v):
		filete = v
		queue_redraw()


func _draw() -> void:
	if espelhada:
		draw_set_transform(Vector2(size.x, 0.0), 0.0, Vector2(-1.0, 1.0))
	var r := Rect2(-recuo, 0.0, size.x + recuo, size.y)
	_degrade(r, cor)
	_degrade(Rect2(r.position, Vector2(r.size.x, 2.0)), Color(filete, 0.85))
	_degrade(Rect2(r.position + Vector2(0.0, r.size.y - 2.0), Vector2(r.size.x, 2.0)), Color(filete, 0.85))


## Retângulo cheio até a metade, que some até a direita.
func _degrade(r: Rect2, c: Color) -> void:
	var meio := r.position.x + r.size.x * 0.55
	draw_rect(Rect2(r.position, Vector2(meio - r.position.x, r.size.y)), c)
	var some := Color(c, 0.0)
	draw_polygon(PackedVector2Array([Vector2(meio, r.position.y), Vector2(r.end.x, r.position.y), r.end, Vector2(meio, r.end.y)]),
			PackedColorArray([c, some, some, c]))
