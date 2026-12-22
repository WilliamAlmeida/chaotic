extends Node3D
## Folha do Lume (FiguraLume): frente, lado, costas e 3/4 em cima; as cinco expressões embaixo. Grava
## lume-modelo.webp em production/qa/evidence. Rodar sem --headless:
##   godot --path prototipo res://ferramentas/capturar_figura_lume.tscn


func _ready() -> void:
	get_tree().create_timer(30.0).timeout.connect(func() -> void: get_tree().quit(1))
	var amb := WorldEnvironment.new()
	amb.environment = Environment.new()
	amb.environment.background_mode = Environment.BG_COLOR
	amb.environment.background_color = Color("#46607a")
	amb.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	amb.environment.ambient_light_color = Color(0.7, 0.78, 0.86)
	amb.environment.ambient_light_energy = 0.5
	add_child(amb)
	var sol := DirectionalLight3D.new()
	sol.rotation = Vector3(-0.8, -0.6 + PI, 0)
	add_child(sol)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 1.12
	cam.position = Vector3(0, 0, -3)
	cam.rotation.y = PI
	add_child(cam)
	var cena := load("res://cenas/personagens/figura_lume.tscn") as PackedScene
	for k in 4:
		var f := cena.instantiate() as FiguraLume
		f.position = Vector3(0.72 - k * 0.48, 0.24, 0)
		f.rotation.y = [0.0, PI * 0.5, PI, 0.6][k]
		add_child(f)
	for k in 5:
		var f := cena.instantiate() as FiguraLume
		f.position = Vector3(0.76 - k * 0.38, -0.26, 0)
		f.scale = Vector3.ONE * 0.8
		add_child(f)
		f.mostrar(k as FiguraLume.Expressao)
		f.energia = 1.0 if k == FiguraLume.Expressao.FALANDO else 0.0
	for i in 12:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var destino := ProjectSettings.globalize_path("res://").path_join("../production/qa/evidence/lume-modelo.webp").simplify_path()
	print("foto: ", get_viewport().get_texture().get_image().save_webp(destino, true, Captura.QUALIDADE))
	get_tree().quit()
