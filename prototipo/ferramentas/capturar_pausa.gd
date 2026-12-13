extends Node
## Abre o Salão pelo Fluxo, abre a Pausa e salva a captura (evidência da story jogo-e-fluxo/003).
##   godot --path prototipo res://ferramentas/capturar_pausa.tscn -- --saida=C:/pasta/fluxo-pausa.webp


func _ready() -> void:
	var saida := ProjectSettings.globalize_path("res://capturas/fluxo-pausa.png")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--saida="):
			saida = arg.get_slice("=", 1)
	var main: Node = (load("res://main.tscn") as PackedScene).instantiate()
	add_child(main)
	await Fluxo.cena_trocada
	for i in 15:
		await get_tree().process_frame
	Fluxo.pausar()
	for i in 10:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_webp(Captura.webp(saida), true, Captura.QUALIDADE)
	get_tree().quit()
