extends Node
## Guia de controles aberto pela Pausa no Salão, no teclado e no controle (guia de interface, item 2). Rodar sem
## --headless:
##   godot --path prototipo res://ferramentas/capturar_guia.tscn -- --saida=C:/caminho/production/qa/evidence
## Grava guia-controles-teclado.webp e guia-controles-controle.webp.


func _ready() -> void:
	var pasta := ProjectSettings.globalize_path("res://").path_join("../production/qa/evidence").simplify_path()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--saida="):
			pasta = arg.get_slice("=", 1)
	get_tree().create_timer(90.0).timeout.connect(func() -> void: get_tree().quit(1))
	var main: Node = (load("res://main.tscn") as PackedScene).instantiate()
	add_child(main)
	await Fluxo.cena_trocada
	for i in 15:
		await get_tree().process_frame
	Fluxo.pausar()
	for i in 5:
		await get_tree().process_frame
	var guia := Fluxo.menu_pausa().abrir_guia()
	for disp: StringName in [Entrada.TECLADO_MOUSE, Entrada.CONTROLE]:
		Entrada.dispositivo = disp
		Entrada.dispositivo_mudou.emit(disp)
		guia.mostrar(&"regiao")
		for i in 10:
			await get_tree().process_frame
		var nome := "guia-controles-%s.png" % ("teclado" if disp == Entrada.TECLADO_MOUSE else "controle")
		get_viewport().get_texture().get_image().save_webp(Captura.webp(pasta.path_join(nome)), true, Captura.QUALIDADE)
	get_tree().quit()
