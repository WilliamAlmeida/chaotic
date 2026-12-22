class_name Projetil
extends Node3D
## Projétil (cena projetil.tscn). Sai reto; se o poder é teleguiado (PoderDados.teleguiado, graus/s), corrige
## a trajetória enquanto o alvo está dentro de raio_teleguiado e do cone à frente (Combate.guiar).
## Atravessa quem estiver esquivando, perde o alvo escondido e é bloqueado (e danifica) obstáculos.
## A forma, o rastro e o impacto vêm do VisualPoder do poder (EfeitoPoder); o acerto é sempre a esfera de `raio`.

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
## Aparência (só visual); null = padrão do arquétipo e do elemento.
var visual: VisualPoder

var _vida := 2.5
var _desviado := false
## Já avisou (uma vez) que o teleguiado corrigiu a rota.
var _corrigiu := false
var _arena: Arena

@onready var _malha: MeshInstance3D = $Malha


func _ready() -> void:
	add_to_group("projeteis")
	_arena = get_tree().get_first_node_in_group("arena")
	# Sem luz própria (uma OmniLight por projétil custaria uma passada extra do shader toon no renderer
	# Compatibility): o corpo é emissivo e o glow da arena faz o resto.
	if visual == null:
		visual = VisualPoder.de(ataque)
	_malha.visible = false
	EfeitoPoder.montar_projetil(self, visual, cor, raio)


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
			var antes: float = alvo.energia
			Combate.aplicar_ataque(ataque, dono, alvo, local)
			EfeitoPoder.impacto_projetil(get_parent(), global_position, visual, cor, direcao)
			if is_instance_valid(dono):
				EfeitoPoder.apos_acerto(self, visual, antes - alvo.energia, dono.ajustes)
			queue_free()
			return
	if _arena:
		_arena.golpe_passou(global_position, raio)
		var obstaculo := _arena.obstaculo_em(global_position)
		if obstaculo:
			obstaculo.danificar(ataque.dano_base * 1.5)
			EfeitoPoder.impacto_projetil(get_parent(), global_position, visual, cor, direcao)
			queue_free()
			return
	if global_position.y < 0.0:
		EfeitoPoder.impacto_projetil(get_parent(), global_position, visual, cor, direcao)
		queue_free()
