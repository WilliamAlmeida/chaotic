extends Node
## Evidência do protótipo do companheiro (design/conteudo/narrativa-exploracao.md): abre o mundo de Teralume, espera a
## fala de chegada do Lume e fotografa; depois força uma fala de criatura perto de uma criatura e fotografa de novo.
## Grava lume-chegada.webp e lume-criatura.webp. Rodar sem --headless:
##   godot --path prototipo res://ferramentas/capturar_lume.tscn -- --saida=C:/caminho/production/qa/evidence

var _pasta := ""


func _ready() -> void:
	_pasta = ProjectSettings.globalize_path("res://").path_join("../production/qa/evidence").simplify_path()
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--saida="):
			_pasta = arg.get_slice("=", 1)
	DirAccess.make_dir_recursive_absolute(_pasta)
	Preferencias.caminho = "user://captura_lume.cfg"
	Preferencias.recarregar()
	for id: StringName in [&"mover", &"camera", &"pular", &"correr", &"interagir", &"agachar"]:
		Preferencias.marcar_licao(id)
	get_tree().create_timer(90.0).timeout.connect(func() -> void: get_tree().quit(1))
	Jogo.novo_jogo(11)
	var mundo := (load("res://cenas/mundo/teralume.tscn") as PackedScene).instantiate() as MundoTeralume
	add_child(mundo)
	Entrada.definir_contexto(Entrada.Contexto.EXPLORACAO)
	mundo.configurar({"no": Jogo.NO_INICIAL})
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	(mundo.get_node(^"Explorador/Controle") as Node).set_physics_process(false)
	var ouvinte := mundo.ouvinte_lume
	print("ouvinte: ", ouvinte != null)
	var falas: Array[String] = []
	ouvinte.falou.connect(func(g: StringName, t: String) -> void:
		falas.append(t)
		print("fala ", g, ": ", t))
	# 1) Chegada: a fala sai 1,5 s depois de entrar; a foto pega o texto já escrito.
	await _segundos(3.2)
	await _foto("lume-chegada.png")
	# 2) Perto de uma criatura, com a fala de espécie nova (forçada: o ritmo segura 8 s entre falas).
	var criaturas := mundo.lista_criaturas()
	if not criaturas.is_empty():
		var c: Criatura = criaturas[0]
		var p := c.global_position + Vector3(0, 0, 6)
		mundo.explorador.teleportar(Transform3D(Basis.IDENTITY, Vector3(p.x, mundo.altura_chao(p.x, p.z) + 0.05, p.z)))
		mundo.camera.yaw = 0.0
		mundo.camera.pitch = -0.15
	ouvinte.ritmo.intervalo_minimo = 0.0
	ouvinte.dizer(&"especie_nova", {"especie": "?"})
	await _segundos(3.0)
	await _foto("lume-criatura.png")
	print("falas: ", falas.size())
	get_tree().quit()


func _segundos(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _foto(nome: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	print("foto ", nome, ": ", img.save_webp(Captura.webp(_pasta.path_join(nome)), true, Captura.QUALIDADE))
