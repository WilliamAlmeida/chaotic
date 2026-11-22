class_name Flutuador
extends Node3D
## Faz este nó (e os filhos) boiar e/ou girar devagar: plataformas flutuantes, camada de nuvens,
## emblema. Só visual; parado em modo headless (testes e simulação).

## Sobe e desce esta distância (m) em torno da altura inicial.
@export var amplitude := 0.6
## Duração de um ciclo de sobe e desce (s).
@export var periodo := 6.0
## Giro em torno de Y (graus por segundo).
@export var giro := 0.0
## Defasagem do ciclo (rad), para vizinhos não boiarem juntos.
@export var fase := 0.0

var _altura_inicial := 0.0
var _tempo := 0.0


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_altura_inicial = position.y
	if DisplayServer.get_name() == "headless":
		set_process(false)


func _process(delta: float) -> void:
	_tempo += delta
	position.y = _altura_inicial + sin(_tempo * TAU / maxf(0.1, periodo) + fase) * amplitude
	if giro != 0.0:
		rotate_y(deg_to_rad(giro) * delta)
