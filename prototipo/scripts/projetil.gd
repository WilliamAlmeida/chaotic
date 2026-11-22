class_name Projetil
extends Node3D
## Projétil (cena projetil.tscn). Sai reto; se o poder é teleguiado (PoderDados.teleguiado, graus/s), corrige
## a trajetória enquanto o alvo está dentro de raio_teleguiado e do cone à frente (Combate.guiar).
## Atravessa quem estiver esquivando, perde o alvo escondido e é bloqueado (e danifica) obstáculos.
## Deixa um rastro de partículas na cor do elemento.

var dono: Lutador
var alvo: Lutador
var ataque: PoderDados
var local: LocalDados
var direcao := Vector3.FORWARD
var velocidade := 22.0
var raio := 0.35
var cor := Color.WHITE
## Meio-ângulo do cone do teleguiado (graus); o Lutador passa o valor dos AjustesCombate.
var cone_graus := 55.0

var _vida := 2.5
var _desviado := false
## Já avisou (uma vez) que o teleguiado corrigiu a rota.
var _corrigiu := false
var _arena: Arena

@onready var _malha: MeshInstance3D = $Malha


func _ready() -> void:
	add_to_group("projeteis")
	_arena = get_tree().get_first_node_in_group("arena")
	# O núcleo é emissivo e sem luz própria: uma OmniLight por projétil custaria uma
	# passada extra do shader toon em cada objeto iluminado (renderer Compatibility).
	var esfera := _malha.mesh.duplicate() as SphereMesh
	esfera.radius = raio
	esfera.height = raio * 2.0
	_malha.mesh = esfera
	var nucleo := Efeitos.material(cor.lightened(0.35), 3.0, 1.0, true)
	nucleo.next_pass = Efeitos.material_contorno(2.5)
	_malha.material_override = nucleo
	Efeitos.rastro(self, cor, raio * 0.75)


func _physics_process(delta: float) -> void:
	_vida -= delta
	if _vida <= 0.0:
		queue_free()
		return
	var alvo_valido := is_instance_valid(alvo) and alvo.vivo()
	if alvo_valido and not _desviado and alvo.miragem_t <= 0.0 and not alvo.escondido and ataque != null:
		var antes: Vector3 = direcao
		direcao = Combate.guiar(direcao, alvo.centro() - global_position, ataque.teleguiado,
			ataque.raio_teleguiado, cone_graus, delta)
		if not _corrigiu and antes.angle_to(direcao) > 0.0005 and is_instance_valid(dono):
			_corrigiu = true
			dono.rota_corrigida.emit(ataque)
	global_position += direcao * velocidade * delta

	if alvo_valido and not _desviado \
			and global_position.distance_to(alvo.centro()) <= alvo.raio_acerto() + raio:
		if alvo.invulneravel():
			_desviado = true
			alvo.registrar_desvio()
		else:
			Combate.aplicar_ataque(ataque, dono, alvo, local)
			Efeitos.explosao(get_parent(), global_position, cor, 1.4)
			queue_free()
			return
	if _arena:
		var obstaculo := _arena.obstaculo_em(global_position)
		if obstaculo:
			obstaculo.danificar(ataque.dano_base * 1.5)
			Efeitos.explosao(get_parent(), global_position, cor, 1.0)
			Efeitos.faiscas(get_parent(), global_position, cor, 8, 5.0, 0.35)
			queue_free()
			return
	if global_position.y < 0.0:
		Efeitos.explosao(get_parent(), global_position, cor, 0.8)
		queue_free()
