extends Node
## Evidência do playtest de 2026-12-12 (orientação e conforto no Salão): o rastro de passos até a Saída, o guia de
## controles, o Explorador sentado no banco, a Pausa com "Guia de controles" e o ombro da mira, e a mira sobre o
## ombro esquerdo. Grava orientacao-*.webp. Rodar sem --headless:
##   godot --path prototipo res://ferramentas/capturar_orientacao.tscn -- --saida=C:/caminho/production/qa/evidence
## Usa um arquivo de preferências próprio (não mexe no do jogador).

var _pasta: String = ""
var _salao: Salao
var _hud: CanvasLayer


func _ready() -> void:
	_pasta = ProjectSettings.globalize_path("res://").path_join("../production/qa/evidence").simplify_path()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--saida="):
			_pasta = arg.get_slice("=", 1)
	DirAccess.make_dir_recursive_absolute(_pasta)
	Preferencias.caminho = "user://captura_orientacao.cfg"
	Preferencias.recarregar()
	Preferencias.definir_lado_mira(Preferencias.LADO_DIREITO)
	get_tree().create_timer(120.0).timeout.connect(func() -> void: get_tree().quit(1))
	Jogo.novo_jogo(11)
	_rodar()


func _rodar() -> void:
	_salao = (load("res://cenas/salao.tscn") as PackedScene).instantiate() as Salao
	add_child(_salao)
	Entrada.definir_contexto(Entrada.Contexto.EXPLORACAO)
	(_salao.get_node(^"Explorador/Controle") as Node).set_physics_process(false)
	_hud = CanvasLayer.new()
	_hud.layer = 20
	add_child(_hud)
	var inicio := (_salao.get_node(^"Spawns/Inicio") as Marker3D).global_transform
	var saida := _salao.estacao(Salao.ESTACAO_SAIDA) as Node3D

	# 1. Rastro: da chegada até a Saída, com a câmera atrás do Explorador olhando para lá.
	var d := saida.global_position - inicio.origin
	var rumo := atan2(-d.x, -d.z)
	_salao.explorador.teleportar(Transform3D(Basis(Vector3.UP, rumo), inicio.origin))
	# Câmera um pouco de lado e mais alta: de trás, o boneco e o feixe do centro cobrem a linha reta até o portal.
	_salao.camera.yaw = rumo + 0.55
	_salao.camera.pitch = -0.62
	await _fisica(80)
	print("rastro ativo=", _salao.rastro.ativo(), " pegadas=", _salao.rastro.n_pegadas())
	await _foto("orientacao-01-rastro-ate-saida.png")

	# 2. Guia de controles (primeira chegada).
	var guia := GuiaControles.criar(&"salao")
	_hud.add_child(guia)
	await _fisica(10)
	await _foto("orientacao-02-guia-controles.png")
	guia.queue_free()

	# 3. Sentado no banco.
	_salao.sentar(0)
	var assento: Transform3D = _salao.assentos[0]["sentar"]
	var frente := -assento.basis.z
	_salao.camera.yaw = atan2(frente.x, frente.z) + 0.5
	_salao.camera.pitch = -0.2
	await _fisica(60)
	await _foto("orientacao-03-sentado-no-banco.png")
	_salao.levantar()

	# 4. Pausa com o guia e o ombro da mira.
	var menu := (load("res://cenas/ui/menu_pausa.tscn") as PackedScene).instantiate() as MenuPausa
	_hud.add_child(menu)
	menu.abrir(&"salao")
	await _fisica(10)
	await _foto("orientacao-04-pausa.png")
	menu.queue_free()

	# 5. Mirando sobre o ombro direito e depois sobre o esquerdo.
	_salao.explorador.teleportar(Transform3D(Basis(Vector3.UP, rumo), inicio.origin))
	_salao.camera.yaw = rumo
	_salao.camera.pitch = -0.15
	_salao.explorador.mirando = true
	_salao.camera.definir_modo(CameraOrbita.Modo.MIRAR)
	await _fisica(60)
	await _foto("orientacao-05-mira-ombro-direito.png")
	Preferencias.definir_lado_mira(Preferencias.LADO_ESQUERDO)
	await _fisica(60)
	await _foto("orientacao-06-mira-ombro-esquerdo.png")
	Preferencias.definir_lado_mira(Preferencias.LADO_DIREITO)
	get_tree().quit(0)


func _fisica(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _foto(nome: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	print("foto ", nome, ": ", img.save_webp(Captura.webp(_pasta.path_join(nome)), true, Captura.QUALIDADE))
