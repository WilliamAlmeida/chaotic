class_name LinhaMenu
extends HBoxContainer
## Itens do menu da tela inicial numa linha só, com um losango pequeno entre um e outro.

const RAIO := 5.0


func _ready() -> void:
	sort_children.connect(queue_redraw)


## Itens à vista, da esquerda para a direita.
func itens() -> Array[Button]:
	var lista: Array[Button] = []
	for no in get_children():
		if no is Button and (no as Button).visible:
			lista.append(no)
	return lista


## Esquerda e direita (e cima e baixo) andam pela linha; das pontas, dá a volta.
func ligar_vizinhos() -> void:
	var lista := itens()
	for i in lista.size():
		var antes := lista[i].get_path_to(lista[posmod(i - 1, lista.size())])
		var depois := lista[i].get_path_to(lista[(i + 1) % lista.size()])
		for lado: Side in [SIDE_LEFT, SIDE_TOP]:
			lista[i].set_focus_neighbor(lado, antes)
		for lado: Side in [SIDE_RIGHT, SIDE_BOTTOM]:
			lista[i].set_focus_neighbor(lado, depois)
		lista[i].focus_previous = antes
		lista[i].focus_next = depois


func _draw() -> void:
	var lista := itens()
	for i in range(1, lista.size()):
		var c := Vector2((lista[i - 1].get_rect().end.x + lista[i].position.x) * 0.5, size.y * 0.5)
		for par: Array in [[RAIO + 2.0, Color(0.03, 0.04, 0.07, 0.6)], [RAIO, Tema.OURO]]:
			var r: float = par[0]
			draw_colored_polygon(PackedVector2Array([c - Vector2(0, r), c + Vector2(r, 0), c + Vector2(0, r), c - Vector2(r, 0)]),
					par[1])
