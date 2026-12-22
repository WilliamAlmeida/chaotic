class_name PassosFala
extends Control
## Quantas falas a conversa tem e em qual ela está: um losango por fala, no desenho das pontas do kit dourado. As já
## ditas ficam cheias, a de agora brilha e as que faltam são só o contorno.

const RAIO := 9.0
const RAIO_ATUAL := 12.0
const PASSO := 34.0

var total := 0
var atual := 0


## Mostra `p_atual` (a partir de 0) de `p_total`.
func definir(p_atual: int, p_total: int) -> void:
	atual = p_atual
	total = p_total
	queue_redraw()


func _draw() -> void:
	var y := size.y * 0.5
	if total > 1:
		draw_line(Vector2(RAIO_ATUAL, y), Vector2(RAIO_ATUAL + PASSO * (total - 1), y), Tema.OURO_ESCURO, 2.0)
	for i in total:
		var c := Vector2(RAIO_ATUAL + PASSO * i, y)
		if i == atual:
			Tema.brilho_radial(self, c, RAIO_ATUAL * 2.0, Color(Tema.OURO, 0.35))
			_losango(c, RAIO_ATUAL, Tema.OURO_CLARO, Tema.OURO)
		else:
			_losango(c, RAIO, Tema.OURO if i < atual else Tema.CARVAO, Tema.OURO_ESCURO)


func _losango(c: Vector2, r: float, dentro: Color, borda: Color) -> void:
	var p := PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)])
	draw_colored_polygon(p, dentro)
	p.append(p[0])
	draw_polyline(p, borda, 2.0, true)
