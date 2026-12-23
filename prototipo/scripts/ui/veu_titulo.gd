class_name VeuTitulo
extends Control
## Véu da tela inicial: escurece o alto (título) e a base da tela (menu), em degradê, para o texto ler bem sobre a arena
## do fundo.


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resized.connect(queue_redraw)


func _draw() -> void:
	# Em cima, do escuro até sumir abaixo do título; embaixo, atrás do menu. O meio fica livre para a arena.
	_degrade([[0.0, 0.8], [0.2, 0.62], [0.35, 0.46], [0.52, 0.0]])
	_degrade([[0.7, 0.0], [0.88, 0.62], [1.0, 0.92]])


## Faixas de lado a lado; cada parada é [altura (0 a 1), opacidade].
func _degrade(paradas: Array) -> void:
	for i in range(1, paradas.size()):
		var de := Color(Tema.CARVAO, paradas[i - 1][1])
		var ate := Color(Tema.CARVAO, paradas[i][1])
		var y0: float = size.y * float(paradas[i - 1][0])
		var y1: float = size.y * float(paradas[i][0])
		draw_polygon(PackedVector2Array([Vector2(0, y0), Vector2(size.x, y0), Vector2(size.x, y1), Vector2(0, y1)]),
				PackedColorArray([de, de, ate, ate]))
