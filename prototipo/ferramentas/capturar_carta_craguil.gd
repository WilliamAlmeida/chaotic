extends Node
## Evidência da frente H5: a carta do Craguil (CartaVisual de monstro) ao lado de uma de outra espécie, em 1920x1080.
##   godot --path prototipo --resolution 1920x1080 res://ferramentas/capturar_carta_craguil.tscn -- --saida=C:/.../v1-h5-carta-craguil.png


func _ready() -> void:
	var saida := ProjectSettings.globalize_path("res://capturas/carta-craguil.png")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--saida="):
			saida = arg.get_slice("=", 1)
	var fundo := ColorRect.new()
	fundo.color = Color("#0b111a")
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)
	var ids: Array[StringName] = [&"craguil", &"fumarel", &"dunamonte"]
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--ids="):
			ids.assign(Array(arg.get_slice("=", 1).split(",")).map(func(t: String) -> StringName: return StringName(t)))
	var i := 0
	for id: StringName in ids:
		var m := Dados.monstro(id)
		var s := ScanDados.new()
		s.especie_id = id
		s.estado = &"normal"
		s.agilidade = m.agilidade
		s.forca = m.forca
		s.mente = m.mente
		s.animo = m.animo
		s.energia = m.energia
		var c: CartaVisual = (load("res://cenas/ui/carta.tscn") as PackedScene).instantiate()
		c.position = Vector2(120 + i * 400, 120)
		c.size = Vector2(360, 540)
		fundo.add_child(c)
		c.scan = s
		c.definir("monstro", m)
		i += 1
	for n in 30:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	print(saida, " ", error_string(get_viewport().get_texture().get_image().save_webp(Captura.webp(saida), true, 0.9)))
	get_tree().quit()
