# PROTOTYPE - NOT FOR PRODUCTION
# Question: escanear por observação (aproximar, provocar, ver os poderes) é divertido ou vira espera?
# Date: 2026-11-15
extends CharacterBody3D

const V_AGACHADO := 1.8
const V_ANDAR := 3.5
const V_CORRER := 6.0
const RAIO_BASE := 16.0
const GRAVIDADE := 24.0

var main: Node
var agachado := false
var correr_fixo := false
var correndo := false
var folego := 100.0
var t_sem_dano := 99.0
var revelado_t := 0.0
var _passo_t := 0.0
var _malha: MeshInstance3D
var yaw_camera := 0.0
var entrada_toque := Vector2.ZERO


func _ready() -> void:
	collision_mask = 3
	var forma := CollisionShape3D.new()
	var capsula := CapsuleShape3D.new()
	capsula.radius = 0.35
	capsula.height = 1.7
	forma.shape = capsula
	forma.position.y = 0.85
	add_child(forma)
	_malha = MeshInstance3D.new()
	var m := CapsuleMesh.new()
	m.radius = 0.35
	m.height = 1.7
	_malha.mesh = m
	_malha.position.y = 0.85
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#3fa7ff")
	_malha.material_override = mat
	add_child(_malha)
	var visor := MeshInstance3D.new()
	var vb := BoxMesh.new()
	vb.size = Vector3(0.5, 0.15, 0.2)
	visor.mesh = vb
	visor.position = Vector3(0, 1.45, -0.3)
	var vm := StandardMaterial3D.new()
	vm.albedo_color = Color("#e8b75a")
	visor.material_override = vm
	_malha.add_child(visor)
	visor.position = Vector3(0, 0.6, -0.3)


func escondido() -> bool:
	if revelado_t > 0.0:
		return false
	return agachado and main.em_capim(global_position)


func movendo() -> bool:
	return Vector2(velocity.x, velocity.z).length() > 0.3


func _physics_process(delta: float) -> void:
	revelado_t = maxf(0.0, revelado_t - delta)
	t_sem_dano += delta
	if t_sem_dano >= 4.0 and folego < 100.0:
		folego = minf(100.0, folego + 20.0 * delta)

	var entrada := Input.get_vector("mover_esq", "mover_dir", "mover_frente", "mover_tras")
	if entrada_toque.length() > 0.05:
		entrada = entrada_toque
	var intensidade := clampf(entrada.length(), 0.0, 1.0)
	correndo = (Input.is_action_pressed("correr") or correr_fixo or intensidade >= 0.95) and not agachado and intensidade > 0.1
	var v := V_AGACHADO if agachado else (V_CORRER if correndo else V_ANDAR)
	var base := Basis(Vector3.UP, yaw_camera)
	var dir := (base * Vector3(entrada.x, 0, entrada.y))
	dir.y = 0
	if dir.length() > 1.0:
		dir = dir.normalized()
	var alvo_vel := dir * v
	velocity.x = move_toward(velocity.x, alvo_vel.x, 40.0 * delta)
	velocity.z = move_toward(velocity.z, alvo_vel.z, 40.0 * delta)
	if not is_on_floor():
		velocity.y -= GRAVIDADE * delta
	else:
		velocity.y = 0.0
	move_and_slide()
	if dir.length() > 0.1:
		rotation.y = lerp_angle(rotation.y, atan2(-dir.x, -dir.z), 12.0 * delta)
	_malha.scale.y = 0.6 if agachado else 1.0
	_malha.position.y = 0.55 if agachado else 0.85

	# Passos: cada passo é um evento de ruído (movimento-do-explorador.md).
	if movendo():
		var freq := 1.4 if agachado else (3.0 if correndo else 2.0)
		_passo_t -= delta
		if _passo_t <= 0.0:
			_passo_t = 1.0 / freq
			var nivel := 0.15 if agachado else (1.0 if correndo else 0.45)
			main.ruido(global_position, RAIO_BASE * nivel, nivel >= 1.0)
	else:
		_passo_t = 0.0


func sofrer(dano: float) -> void:
	folego -= dano
	t_sem_dano = 0.0
	main.texto_flutuante(global_position + Vector3(0, 2.2, 0), "-%d" % roundi(dano), Color(1, 0.4, 0.3))
	if folego <= 0.0:
		folego = 0.0
		main.derrota()
