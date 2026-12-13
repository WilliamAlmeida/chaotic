extends Node
## Evidência do plano de regiões (E4, 2026-12-13): a cena própria da Costa das Marés e a enseada de Teralume.
## Grava mares-*.webp e teralume-enseada.webp. Rodar sem --headless:
##   godot --path prototipo res://ferramentas/capturar_mares.tscn

var _pasta := ""


func _ready() -> void:
	_pasta = ProjectSettings.globalize_path("res://").path_join("../production/qa/evidence").simplify_path()
	Preferencias.caminho = "user://captura_mares.cfg"
	Preferencias.recarregar()
	for id: StringName in [&"mover", &"camera", &"pular", &"correr", &"interagir", &"agachar"]:
		Preferencias.marcar_licao(id)
	get_tree().create_timer(150.0).timeout.connect(func() -> void: get_tree().quit(1))
	Jogo.novo_jogo(11)
	var mundo := (load("res://cenas/mundo/mares.tscn") as PackedScene).instantiate() as MundoTeralume
	add_child(mundo)
	Entrada.definir_contexto(Entrada.Contexto.EXPLORACAO)
	(mundo.get_node(^"Explorador/Controle") as Node).set_physics_process(false)
	await _fisica(40)
	print("criaturas: ", mundo.lista_criaturas().map(func(c: Criatura) -> String: return String(c.name)))
	# 1) Chegada pela passagem do Bosque, olhando para o mar (Sul).
	await _ir(mundo, Vector2(0, -100), PI, -0.12)
	await _foto("mares-chegada.png")
	# 2) A lagoa com a ilhota da anciã e o píer.
	await _ir(mundo, Vector2(-40, 20), PI * 0.75, -0.16)
	await _foto("mares-ilhota.png")
	# 3) O recife com as poças de maré e o farol ao fundo.
	await _ir(mundo, Vector2(20, 55), PI, -0.12)
	await _foto("mares-recife.png")
	mundo.queue_free()
	await _fisica(5)
	# 4) Teralume: a enseada do Sul com a passagem para as Marés, vista do Bosque.
	var teralume := (load("res://cenas/mundo/teralume.tscn") as PackedScene).instantiate() as MundoTeralume
	add_child(teralume)
	(teralume.get_node(^"Explorador/Controle") as Node).set_physics_process(false)
	await _fisica(40)
	await _ir(teralume, Vector2(0, 45), PI, -0.1)
	await _foto("teralume-enseada.png")
	get_tree().quit()


func _ir(m: MundoTeralume, xz: Vector2, yaw: float, pitch: float) -> void:
	var p := Vector3(xz.x, m.altura_chao(xz.x, xz.y) + 0.05, xz.y)
	m.explorador.teleportar(Transform3D(Basis(Vector3.UP, yaw), p))
	m.camera.yaw = yaw
	m.camera.pitch = pitch
	await _fisica(40)


func _fisica(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _foto(nome: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	print("foto ", nome, ": ", img.save_webp(Captura.webp(_pasta.path_join(nome)), true, Captura.QUALIDADE))
