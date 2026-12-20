extends Node
## Evidência da chegada pelo Portal no mundo de Teralume: abre o mundo pelo Fluxo (Nó central) e salva quadros da
## chegada com o Explorador se materializando (chegada-portal-<n>.webp). Rodar sem --headless:
##   godot --path prototipo res://ferramentas/capturar_chegada_portal.tscn -- --saida=C:/pasta

## Quadros depois do fim do fade de entrada (o Explorador se materializa em ~1,2 s).
const QUADROS := [0, 12, 24, 36, 48, 60, 90]


func _ready() -> void:
	var saida := ProjectSettings.globalize_path("res://").path_join("../production/qa/evidence").simplify_path()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--saida="):
			saida = arg.get_slice("=", 1)
	DirAccess.make_dir_recursive_absolute(saida)
	get_tree().create_timer(60.0).timeout.connect(func() -> void: get_tree().quit(1))
	var main: Node = (load("res://main.tscn") as PackedScene).instantiate()
	add_child(main)
	await Fluxo.cena_trocada
	await _esperar(5)
	Fluxo.ir_para_regiao(&"teralume", &"central")
	await Fluxo.cena_trocada
	var f := 0
	for alvo: int in QUADROS:
		await _esperar(alvo - f)
		f = alvo
		await RenderingServer.frame_post_draw
		var caminho := saida.path_join("chegada-portal-%03d.png" % alvo)
		get_viewport().get_texture().get_image().save_webp(Captura.webp(caminho), true, Captura.QUALIDADE)
		print("captura ", caminho)
	get_tree().quit()


func _esperar(n: int) -> void:
	for i in n:
		await get_tree().process_frame
