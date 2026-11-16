class_name Reticulo
extends Control
## Retículo do visor do scanner (camera-terceira-pessoa.md regra 9; HUD de exploração).
## Desenhado no mesmo ponto que CameraOrbita.raio_visor() usa: centro horizontal, visor_y da altura.

@export var cor := Color(1, 1, 1, 0.85)
@export var raio := 10.0

var _aj: AjustesExploracao


func _ready() -> void:
	_aj = Dados.ajustes(&"exploracao") as AjustesExploracao
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


## Ponto do visor na viewport.
func ponto() -> Vector2:
	return RegrasCamera.ponto_visor(get_viewport_rect().size, _aj.visor_y)


func _draw() -> void:
	var p := ponto() - global_position
	draw_arc(p, raio, 0.0, TAU, 32, cor, 2.0, true)
	draw_circle(p, 2.0, cor)
