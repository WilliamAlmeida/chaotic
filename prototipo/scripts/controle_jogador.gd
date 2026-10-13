class_name ControleJogador
extends Node
## Lê o teclado/mouse/controle (ações do Mapa de Entrada) e repassa para o Lutador pai.
## O movimento é lido a cada quadro de física; as ações (golpes, cartas, Cântico) chegam
## como eventos em _unhandled_input, para a interface poder consumir cliques antes.

var camera: CameraOrbita

@onready var lutador: Lutador = get_parent()


func _init() -> void:
	# Roda antes do Lutador: a direção deste quadro já vale para o movimento dele.
	process_physics_priority = -1


func _physics_process(_delta: float) -> void:
	if lutador.cantando() or not lutador.controles_ativos:
		lutador.direcao_movimento = Vector3.ZERO
		return
	var entrada := Input.get_vector("mover_esq", "mover_dir", "mover_frente", "mover_tras")
	var frente := Vector3.FORWARD
	var direita := Vector3.RIGHT
	if camera:
		frente = -camera.camera.global_transform.basis.z
		direita = camera.camera.global_transform.basis.x
		frente.y = 0.0
		direita.y = 0.0
		frente = frente.normalized()
		direita = direita.normalized()
	lutador.direcao_movimento = (direita * entrada.x - frente * entrada.y).limit_length(1.0)


func _unhandled_input(event: InputEvent) -> void:
	if not lutador.controles_ativos:
		return
	if lutador.cantando():
		# Durante o Cântico, WASD/setas viram as "notas" da sequência.
		for tecla in Cantico.TECLAS:
			if event.is_action_pressed(tecla):
				lutador.cantico_tecla(tecla)
		return
	if event.is_action_pressed("pular"):
		lutador.pular()
	elif event.is_action_pressed("esquivar"):
		lutador.esquivar(lutador.direcao_movimento)
	elif event.is_action_pressed("ataque_basico"):
		# Com o mouse solto, o clique é da Batalha (recaptura), não um golpe.
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or not event is InputEventMouseButton:
			lutador.ataque_basico()
	elif event.is_action_pressed("cantico"):
		lutador.iniciar_cantico()
	else:
		for i in MaoCartas.TAMANHO:
			if event.is_action_pressed("carta_%d" % (i + 1)):
				lutador.usar_carta(i)
