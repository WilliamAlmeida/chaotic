class_name ControleExplorador
extends Node
## Lê a entrada da Exploração e escreve o comando do Explorador (ADR-0006; entrada-e-controle.md regras 1–3).
## Só processa com Entrada.em(EXPLORACAO): liga e desliga _physics_process/_unhandled_input em contexto_mudou.
## Roda antes do ator no quadro de física (Prioridades.CONTROLE).

## Explorador comandado (injetado na cena explorador.tscn).
@export var explorador: Explorador
## Câmera da Região (injetada pela raiz da Região em configurar/_ready).
var camera: CameraOrbita

var _aj_entrada: AjustesEntrada


func _ready() -> void:
	process_physics_priority = Prioridades.CONTROLE
	_aj_entrada = Dados.ajustes(&"entrada") as AjustesEntrada
	Entrada.contexto_mudou.connect(_ao_mudar_contexto)
	_aplicar(Entrada.em(Entrada.Contexto.EXPLORACAO))


func _ao_mudar_contexto(_c: Entrada.Contexto) -> void:
	_aplicar(Entrada.em(Entrada.Contexto.EXPLORACAO))


func _aplicar(ativo: bool) -> void:
	set_physics_process(ativo)
	set_process_unhandled_input(ativo)
	if not ativo:
		explorador.zerar_comando()
		if camera:
			camera.definir_modo(CameraOrbita.Modo.EXPLORAR)


func _unhandled_input(event: InputEvent) -> void:
	# Sentado no banco: pular ou agachar levanta (andar também, no _physics_process).
	if explorador.sentado:
		if event.is_action_pressed(&"expl_pular") or event.is_action_pressed(&"expl_agachar"):
			explorador.levantar()
			get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed(&"expl_pular"):
		explorador.pulo_pedido = true
	# Agachar alterna (C / B; entrada-e-controle.md; movimento-do-explorador.md, regra 1).
	if event.is_action_pressed(&"expl_agachar"):
		explorador.alternar_agachar()
	if eh_alternar_correr(event):
		explorador.corrida_ligada = not explorador.corrida_ligada


## true se o evento liga/desliga a corrida: a ação expl_correr (Shift) ou o clique do analógico esquerdo (L3).
## O L3 é lido direto do botão porque a ação expl_correr do Input Map só tem o Shift (pendência: acrescentar o
## evento em project.godot e tirar esta leitura crua).
static func eh_alternar_correr(event: InputEvent) -> bool:
	if event.is_action_pressed(&"expl_correr"):
		return true
	var botao: InputEventJoypadButton = event as InputEventJoypadButton
	return botao != null and botao.pressed and botao.button_index == JOY_BUTTON_LEFT_STICK


func _physics_process(_delta: float) -> void:
	var bruto := Input.get_vector(&"mover_esq", &"mover_dir", &"mover_frente", &"mover_tras", 0.0)
	var dir := RegrasMovimento.direcao_entrada(bruto, _aj_entrada.zona_morta)
	var mirar := Input.is_action_pressed(&"expl_mirar")
	if explorador.sentado:
		if dir.length() > 0.5:
			explorador.levantar()
		else:
			dir = Vector2.ZERO
			mirar = false
	explorador.direcao = dir
	explorador.mirando = mirar
	explorador.correr = RegrasMovimento.quer_correr(dir.length(), explorador.corrida_ligada,
			Entrada.dispositivo == Entrada.CONTROLE, _aj_entrada.limiar_correr)
	if camera:
		camera.definir_modo(CameraOrbita.Modo.MIRAR if mirar else CameraOrbita.Modo.EXPLORAR)
		explorador.yaw_camera = camera.yaw
