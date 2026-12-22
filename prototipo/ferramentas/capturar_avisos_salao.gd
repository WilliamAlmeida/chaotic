extends Node
## Evidência do pedido de 2026-12-20 (avisos do Salão): perto de uma estação travada o aviso mostra só a ação
## ("[E]  Abrir o Acervo"); ao apertar, a mensagem em vermelho diz o que falta e some. O objetivo do início diz
## "Vá até o Portal". Grava avisos-salao-*.webp. Rodar sem --headless:
##   godot --path prototipo res://ferramentas/capturar_avisos_salao.tscn -- --saida=C:/caminho/production/qa/evidence

var _pasta: String = ""


func _ready() -> void:
	_pasta = ProjectSettings.globalize_path("res://").path_join("../production/qa/evidence").simplify_path()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--saida="):
			_pasta = arg.get_slice("=", 1)
	DirAccess.make_dir_recursive_absolute(_pasta)
	get_tree().create_timer(60.0).timeout.connect(func() -> void: get_tree().quit(1))
	Jogo.novo_jogo(11)
	_rodar()


func _rodar() -> void:
	var salao := (load("res://cenas/salao.tscn") as PackedScene).instantiate() as Salao
	add_child(salao)
	Entrada.definir_contexto(Entrada.Contexto.EXPLORACAO)
	(salao.get_node(^"Explorador/Controle") as Node).set_physics_process(false)
	await _fisica(30)
	await _foto("avisos-salao-01-inicio.png")

	var pasta := salao.estacao(Salao.ESTACAO_PASTA) as Node3D
	var inicio := (salao.get_node(^"Spawns/Inicio") as Marker3D).global_position
	var d := pasta.global_position - inicio
	d.y = 0.0
	var rumo := atan2(-d.x, -d.z)
	var perto := pasta.global_position - d.normalized() * 1.6
	perto.y = inicio.y
	salao.explorador.teleportar(Transform3D(Basis(Vector3.UP, rumo), perto))
	salao.camera.yaw = rumo
	await _fisica(40)
	await _foto("avisos-salao-02-perto-do-acervo.png")

	salao.interagir(Salao.ESTACAO_PASTA)
	await _fisica(10)
	await _foto("avisos-salao-03-apertou-travado.png")
	get_tree().quit(0)


func _fisica(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _foto(nome: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	print("foto ", nome, ": ", img.save_webp(Captura.webp(_pasta.path_join(nome)), true, Captura.QUALIDADE))
