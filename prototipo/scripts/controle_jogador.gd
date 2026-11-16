class_name ControleJogador
extends Node
## Lê o teclado/mouse/controle (ações do Mapa de Entrada) e repassa para o Lutador pai.
## O movimento é lido a cada quadro de física; as ações (golpes, cartas, Cântico) chegam
## como eventos em _unhandled_input, para a interface poder consumir cliques antes.

var camera: CameraOrbita

## Quadro de processo em que o contexto virou REDE: botão ainda apertado desse quadro não vira golpe.
var _quadro_troca: int = -1

@onready var lutador: Lutador = get_parent()


func _init() -> void:
	# Roda antes do Lutador: a direção deste quadro já vale para o movimento dele.
	process_physics_priority = -1


func _ready() -> void:
	Entrada.contexto_mudou.connect(_on_contexto_mudou)


func _physics_process(_delta: float) -> void:
	if lutador.cantando() or not lutador.controles_ativos or not Entrada.em(Entrada.Contexto.REDE):
		lutador.direcao_movimento = Vector3.ZERO
		return
	var entrada := Input.get_vector(&"mover_esq", &"mover_dir", &"mover_frente", &"mover_tras")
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
	if not aceita_entrada():
		return
	if lutador.cantando():
		# Durante o Cântico, WASD/setas viram as "notas" da sequência.
		for tecla in Cantico.TECLAS:
			if event.is_action_pressed(tecla):
				lutador.cantico_tecla(tecla)
		return
	if event.is_action_pressed(&"rede_pular"):
		lutador.pular()
	elif event.is_action_pressed(&"rede_esquivar"):
		lutador.esquivar(lutador.direcao_movimento)
	elif event.is_action_pressed(&"rede_basico"):
		if golpe_permitido(event):
			lutador.ataque_basico()
	elif event.is_action_pressed(&"rede_cantico"):
		# A4: sem Cântico no MVP (cantico_habilitado nos AjustesCombate).
		if lutador.ajustes != null and lutador.ajustes.cantico_habilitado:
			lutador.iniciar_cantico()
	else:
		for i in MaoCartas.TAMANHO:
			if event.is_action_pressed(StringName("rede_carta_%d" % (i + 1))):
				lutador.usar_carta(i)


## true se este controle deve reagir à entrada agora: contexto REDE, luta ativa e fora do quadro da troca.
func aceita_entrada() -> bool:
	return lutador.controles_ativos and Entrada.em(Entrada.Contexto.REDE) and Engine.get_process_frames() != _quadro_troca


## Com o mouse solto, o clique é da Batalha (recaptura), não um golpe.
func golpe_permitido(event: InputEvent) -> bool:
	return Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or not event is InputEventMouseButton


func _on_contexto_mudou(novo: Entrada.Contexto) -> void:
	if novo == Entrada.Contexto.REDE:
		_quadro_troca = Engine.get_process_frames()
