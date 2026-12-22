extends Node
## Painel de carta nova (PainelCartaNova) aberto no Salão com uma carta (só o Fechar) e com duas (Próxima e Fechar tudo),
## e a revelação no meio. Grava carta-nova-1-uma.png, carta-nova-2-varias.png e carta-nova-3-revelando.png. Rodar sem
## --headless:
##   godot --path prototipo res://ferramentas/capturar_carta_nova.tscn -- --saida=C:/pasta [--especies=craguil,fumarel]

var _pasta := ""


func _ready() -> void:
	_pasta = ProjectSettings.globalize_path("res://capturas/carta_nova")
	var especies := PackedStringArray(["craguil", "fumarel"])
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--saida="):
			_pasta = arg.get_slice("=", 1)
		elif arg.begins_with("--especies="):
			especies = arg.get_slice("=", 1).split(",")
	DirAccess.make_dir_recursive_absolute(_pasta)
	get_tree().create_timer(80.0).timeout.connect(func() -> void: get_tree().quit(1))
	Fluxo.fades_zero = true
	Jogo.novo_jogo(11)
	add_child((load("res://main.tscn") as PackedScene).instantiate())
	await Fluxo.cena_trocada
	await _quadros(20)
	var cartas: Array[ScanDados] = []
	for i in especies.size():
		var s := ConfigLutador.scan_da_especie(Dados.monstro(StringName(especies[i])))
		s.estado = &"auge" if i == 0 else &"normal"
		cartas.append(s)
	var cena := load("res://cenas/ui/painel_carta_nova.tscn") as PackedScene
	for caso: Array in [["carta-nova-1-uma.png", 1, 150], ["carta-nova-2-varias.png", cartas.size(), 150],
			["carta-nova-3-revelando.png", cartas.size(), 62]]:
		var painel := Fluxo.abrir_camada(cena) as PainelCartaNova
		var lista: Array[ScanDados] = []
		lista.assign(cartas.slice(0, caso[1]))
		painel.mostrar(lista)
		await _quadros(caso[2])
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(_pasta.path_join(caso[0]))
		print("Captura: ", caso[0])
		Fluxo.fechar_camada(painel)
		await _quadros(2)
	get_tree().quit()


func _quadros(n: int) -> void:
	for i in n:
		await get_tree().process_frame
