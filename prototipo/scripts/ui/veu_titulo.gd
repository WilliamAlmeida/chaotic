class_name VeuTitulo
extends Control
## Véu da tela inicial: escurece a faixa da esquerda (onde ficam o título e os botões) e a base da tela, em
## degradê, para o texto ler bem sobre a arena do fundo.


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resized.connect(queue_redraw)


func _draw() -> void:
	var w := size.x
	var h := size.y
	var escuro := Color(Tema.CARVAO, 0.92)
	var meio := Color(Tema.CARVAO, 0.55)
	var nada := Color(Tema.CARVAO, 0.0)
	# Esquerda: cheio até 30%, some até 62%.
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(w * 0.3, 0), Vector2(w * 0.3, h), Vector2(0, h)]),
			PackedColorArray([escuro, escuro, escuro, escuro]))
	draw_polygon(PackedVector2Array([Vector2(w * 0.3, 0), Vector2(w * 0.62, 0), Vector2(w * 0.62, h),
			Vector2(w * 0.3, h)]), PackedColorArray([escuro, nada, nada, escuro]))
	# Base: faixa da dica de botões.
	draw_polygon(PackedVector2Array([Vector2(0, h * 0.82), Vector2(w, h * 0.82), Vector2(w, h), Vector2(0, h)]),
			PackedColorArray([nada, nada, meio, meio]))
