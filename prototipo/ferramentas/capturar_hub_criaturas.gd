extends Control
## Cada espécie no centro do hub da Formação (HubCriatura), para conferir se fica em pé no meio da base. Grava
## hub-<id>.png (uma por espécie). Rodar sem --headless:
##   godot --path prototipo res://ferramentas/capturar_hub_criaturas.tscn -- --saida=C:/pasta

var _pasta := ""


func _ready() -> void:
	_pasta = ProjectSettings.globalize_path("res://capturas/hub_criaturas")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--saida="):
			_pasta = arg.get_slice("=", 1)
	DirAccess.make_dir_recursive_absolute(_pasta)
	get_window().size = Vector2i(640, 620)
	var fundo := ColorRect.new()
	fundo.color = Tema.CARVAO
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)
	var hub := HubCriatura.new()
	hub.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(hub)
	var ids: Array = Dados.monstros.keys()
	ids.sort()
	for id: Variant in ids:
		hub.mostrar(Dados.monstros[id])
		for i in 20:
			await get_tree().process_frame
		var img := get_viewport().get_texture().get_image()
		img.save_png(_pasta.path_join("hub-%s.png" % id))
		print("Captura: hub-%s.png" % id)
	get_tree().quit()
