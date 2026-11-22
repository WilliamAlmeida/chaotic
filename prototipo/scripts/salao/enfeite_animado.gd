class_name EnfeiteAnimado
extends Node3D
## Enfeite do cenário que gira, flutua e/ou balança sozinho (cristais, cartas, anéis, estandartes, ilhas).
## Só visual: roda em _process e fica fora da interpolação de física, para andar liso em qualquer taxa de quadros.

## Giro contínuo em cada eixo (graus por segundo).
@export var giro_graus_s: Vector3 = Vector3.ZERO
## Altura (m) do sobe-e-desce em volta da posição da cena.
@export var amplitude: float = 0.0
## Duração (s) de um ciclo do sobe-e-desce e do balanço.
@export var periodo: float = 3.0
## Balanço de vai-e-vem em cada eixo (graus), no mesmo ciclo.
@export var balanco_graus: Vector3 = Vector3.ZERO
## Ponto do ciclo em que começa (0 a 1).
@export_range(0.0, 1.0) var fase: float = 0.0
## Tira a fase da posição no mundo: cópias da mesma cena não se mexem juntas.
@export var fase_pela_posicao: bool = false

var _posicao_base: Vector3 = Vector3.ZERO
var _rotacao_base: Vector3 = Vector3.ZERO
var _giro: Vector3 = Vector3.ZERO
var _t: float = 0.0


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_posicao_base = position
	_rotacao_base = rotation
	if fase_pela_posicao:
		var p: Vector3 = global_position
		fase = fposmod(p.x * 0.137 + p.y * 0.291 + p.z * 0.213, 1.0)
	_t = fase * maxf(periodo, 0.01)
	_aplicar()


func _process(delta: float) -> void:
	_t += delta
	_giro += giro_graus_s * (delta * PI / 180.0)
	_aplicar()


func _aplicar() -> void:
	var onda: float = sin(_t * TAU / maxf(periodo, 0.01))
	position = _posicao_base + Vector3(0.0, amplitude * onda, 0.0)
	rotation = _rotacao_base + _giro + balanco_graus * (onda * PI / 180.0)
