extends Node
## Painel de carta nova do Salão (PainelCartaNova) com uma carta (só o Fechar) e com duas (Próxima e Fechar tudo).
## Grava carta-nova-1-uma.png e carta-nova-2-varias.png. Rodar sem --headless:
##   godot --path prototipo res://ferramentas/capturar_carta_nova.tscn -- --saida=C:/pasta

const CENA_PAINEL := preload("res://cenas/ui/painel_carta_nova.tscn")

var _pasta := ""


func _ready() -> void:
	_pasta = ProjectSettings.globalize_path("res://capturas/carta_nova")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--saida="):
			_pasta = arg.get_slice("=", 1)
	DirAccess.make_dir_recursive_absolute(_pasta)
	var camada := CanvasLayer.new()
	add_child(camada)
	var fundo := ColorRect.new()
	fundo.color = Tema.CARVAO
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	camada.add_child(fundo)
	var cartas: Array[ScanDados] = []
	for par: Array in [[&"craguil", &"auge"], [&"fumarel", &"normal"]]:
		var s := ConfigLutador.scan_da_especie(Dados.monstro(par[0]))
		s.estado = par[1]
		cartas.append(s)
	for caso: Array in [["carta-nova-1-uma.png", cartas.slice(0, 1)], ["carta-nova-2-varias.png", cartas]]:
		var painel := CENA_PAINEL.instantiate() as PainelCartaNova
		camada.add_child(painel)
		var lista: Array[ScanDados] = []
		lista.assign(caso[1])
		painel.mostrar(lista)
		for i in 90:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png(_pasta.path_join(caso[0]))
		print("Captura: ", caso[0])
		painel.queue_free()
		await get_tree().process_frame
	get_tree().quit()
