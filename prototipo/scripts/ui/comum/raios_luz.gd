class_name RaiosLuz
extends Control
## Luz dourada atrás de uma carta em destaque: um halo que respira e raios largos girando devagar. Centrado no nó.

const RAIOS := 14
const GIRO := 0.08

@export var cor := Color("#e8b75a")
## Alcance dos raios (px).
@export var alcance := 560.0

var _t := 0.0


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var c := size * 0.5
	var some := Color(cor, 0.0)
	for i in RAIOS:
		var a := TAU * i / RAIOS + _t * GIRO
		var aberto := 0.07 + 0.045 * sin(i * 2.4)
		var longe := alcance * (0.82 + 0.18 * sin(i * 1.7 + _t * 0.6))
		var claro := Color(cor.lightened(0.3), 0.3 + 0.12 * sin(i * 3.1 + _t))
		draw_polygon(PackedVector2Array([c, c + Vector2.from_angle(a - aberto) * longe,
				c + Vector2.from_angle(a + aberto) * longe]), PackedColorArray([claro, some, some]))
	var halo := Vector2.ONE * alcance * 1.7
	draw_texture_rect(TelaResultado.brilho(), Rect2(c - halo * 0.5, halo), false,
			Color(cor, 0.62 + 0.1 * sin(_t * 2.4)))
