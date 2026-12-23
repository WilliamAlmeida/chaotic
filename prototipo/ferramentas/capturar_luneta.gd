extends Node
## Evidência da luneta (TelaTelescopio): cada ilha centralizada, apagada como no começo e acesa, a fala do Lume na
## primeira e o sinal da ilha partida. Grava luneta-*.webp. Rodar sem --headless:
##   godot --path prototipo --resolution 1280x720 res://ferramentas/capturar_luneta.tscn -- --saida=C:/pasta

var _pasta := ""


func _ready() -> void:
	_pasta = ProjectSettings.globalize_path("res://").path_join("../production/qa/evidence").simplify_path()
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--saida="):
			_pasta = arg.get_slice("=", 1)
	get_tree().create_timer(60.0).timeout.connect(func() -> void: get_tree().quit(1))
	get_viewport().set_disable_input(true)
	Jogo.novo_jogo(11)
	var tela := (load(Salao.CENA_TELESCOPIO) as PackedScene).instantiate() as TelaTelescopio
	add_child(tela)
	tela.abrir()
	var palco := tela.palco()
	for acesa: bool in [false, true]:
		for i in palco.quantas():
			palco.ilha(i).definir_acesa(acesa)
			palco.mira = palco.direcao(i)
			await get_tree().create_timer(1.6).timeout
			await _foto("luneta-%s-%d" % ["acesa" if acesa else "apagada", i + 1])
	var partida := palco.ilha(palco.quantas() - 1)
	partida.definir_acesa(false)
	partida._t = -0.4
	while not partida.piscando():
		await get_tree().process_frame
	await get_tree().process_frame
	await _foto("luneta-sinal")
	get_tree().quit()


func _foto(nome: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_webp(_pasta.path_join(nome + ".webp"), true, Captura.QUALIDADE)
