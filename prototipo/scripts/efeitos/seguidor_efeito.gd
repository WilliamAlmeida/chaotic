class_name SeguidorEfeito
extends Node3D
## Peça que acompanha um nó por um tempo (punho de magma à frente da investida, âncora sob o salto, pedras
## em órbita): fica no mundo (top_level), copia a posição do alvo mais um deslocamento no rumo dado e, no fim
## ou quando o alvo some, encolhe e se libera.

var alvo: Node3D
## Deslocamento no referencial do rumo: x = lado, y = altura, z = para trás (-z = à frente).
var deslocamento := Vector3.ZERO
## Rumo fixo (plano) que orienta a peça; zero = não gira.
var rumo := Vector3.ZERO
var vida := 0.5
## Giro contínuo em torno de Y (rad/s), para órbitas e redemoinhos.
var giro := 0.0

var _t := 0.0
var _saindo := false


## Cria o seguidor em `pai` acompanhando `alvo_` por `vida_` segundos.
static func criar(pai: Node, alvo_: Node3D, vida_: float, deslocamento_ := Vector3.ZERO, rumo_ := Vector3.ZERO) -> SeguidorEfeito:
	var s := SeguidorEfeito.new()
	s.alvo = alvo_
	s.vida = vida_
	s.deslocamento = deslocamento_
	s.rumo = rumo_
	pai.add_child(s)
	s._seguir()
	return s


func _ready() -> void:
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func _process(delta: float) -> void:
	_t += delta
	if not _saindo and (_t >= vida or not is_instance_valid(alvo) or not alvo.is_inside_tree()):
		_saindo = true
		var tw := create_tween()
		tw.tween_property(self, "scale", Vector3.ONE * 0.05, 0.12)
		tw.tween_callback(queue_free)
	if not _saindo:
		_seguir()
	if giro != 0.0:
		rotate_y(giro * delta)


func _seguir() -> void:
	if not is_instance_valid(alvo) or not alvo.is_inside_tree():
		return
	var b := Basis.IDENTITY
	if rumo.length() > 0.01:
		var r := Vector3(rumo.x, 0.0, rumo.z).normalized()
		b = Basis.looking_at(r, Vector3.UP)
	var pos: Vector3 = alvo.global_position + b * deslocamento
	if giro != 0.0:
		global_position = pos
	else:
		global_transform = Transform3D(b.scaled(scale), pos)
