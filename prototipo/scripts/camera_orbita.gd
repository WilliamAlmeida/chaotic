class_name CameraOrbita
extends Node3D
## Câmera em terceira pessoa (cena camera_orbita.tscn). "Travada" mantém o inimigo
## enquadrado (padrão de jogos de luta 3D); destravada, o mouse gira a câmera livremente.
## Move-se em _process (sem interpolação de física própria) seguindo a posição
## interpolada dos lutadores, que andam no passo de física: fica liso em 120/144 Hz.

@export var pitch := -0.32
@export var sensibilidade := 0.004

var alvo: Lutador
var foco: Lutador
var yaw := 0.0
var travada := true

@onready var camera: Camera3D = $Camera


func iniciar(seguir: Lutador, enquadrar: Lutador) -> void:
	alvo = seguir
	foco = enquadrar
	global_position = alvo.global_position + Vector3(0, 1.6, 0)
	var d := foco.global_position - alvo.global_position
	yaw = atan2(-d.x, -d.z)
	rotation = Vector3(pitch, yaw, 0)
	camera.make_current()


func _unhandled_input(event: InputEvent) -> void:
	var movimento := event as InputEventMouseMotion
	if movimento and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		pitch = clampf(pitch - movimento.relative.y * sensibilidade, -1.1, 0.25)
		if not travada:
			yaw -= movimento.relative.x * sensibilidade
	if event.is_action_pressed("travar_camera"):
		travada = not travada


func _process(delta: float) -> void:
	if not is_instance_valid(alvo):
		return
	var pos_alvo := alvo.get_global_transform_interpolated().origin
	var destino := pos_alvo + Vector3(0, 1.6 * alvo.escala, 0)
	global_position = global_position.lerp(destino, 1.0 - exp(-10.0 * delta))
	if travada and is_instance_valid(foco) and foco.vivo():
		var d := foco.get_global_transform_interpolated().origin - pos_alvo
		d.y = 0.0
		if d.length() > 1.0:
			yaw = lerp_angle(yaw, atan2(-d.x, -d.z), 1.0 - exp(-5.0 * delta))
	rotation = Vector3(pitch, yaw, 0)
