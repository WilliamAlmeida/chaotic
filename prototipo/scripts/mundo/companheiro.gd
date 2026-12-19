class_name Companheiro
extends Node3D
## O Lume no mundo (cena companheiro.tscn; narrativa-exploracao.md): uma luz pequena que flutua acima do ombro do
## Leitor, do lado direito da câmera, com o anel girando. Quando fala, pulsa (maior e mais claro). Só visual: não
## colide, não faz ruído e não é percebido pelas criaturas.

## Posição em relação ao Leitor, nos eixos da câmera: x = direita, y = altura, z = para trás.
@export var deslocamento := Vector3(0.75, 1.9, 0.25)
## Rapidez com que alcança o lugar (1/s; maior = mais grudado).
@export var seguimento := 4.0
## Altura (m) e velocidade (rad/s) do balanço.
@export var balanco := 0.08
@export var velocidade_balanco := 2.2

## Quem o Lume segue.
var alvo: Node3D
## Câmera que define o lado direito (null = os eixos do próprio alvo).
var camera: Camera3D

var _tempo := 0.0
var _pulso := 0.0


## Começa ao lado de `p_alvo` (sem vir voando do zero).
func seguir(p_alvo: Node3D, p_camera: Camera3D = null) -> void:
	alvo = p_alvo
	camera = p_camera
	if alvo != null and is_inside_tree():
		global_position = lugar()


## Pulso de fala.
func falar() -> void:
	_pulso = 1.0


## Onde o Lume quer estar agora.
func lugar() -> Vector3:
	var base := camera.global_basis if camera != null else alvo.global_basis
	var direita := Vector3(base.x.x, 0.0, base.x.z).normalized()
	var tras := Vector3(base.z.x, 0.0, base.z.z).normalized()
	return alvo.global_position + direita * deslocamento.x + Vector3.UP * deslocamento.y + tras * deslocamento.z


func _process(delta: float) -> void:
	if alvo == null or not is_instance_valid(alvo):
		return
	_tempo += delta
	_pulso = move_toward(_pulso, 0.0, delta * 1.6)
	var destino := lugar() + Vector3.UP * sin(_tempo * velocidade_balanco) * balanco
	global_position = global_position.lerp(destino, clampf(seguimento * delta, 0.0, 1.0))
	%Anel.rotate_y(delta * 1.5)
	%Corpo.scale = Vector3.ONE * (1.0 + _pulso * 0.45)
	%Luz.light_energy = 0.6 + _pulso * 1.4
