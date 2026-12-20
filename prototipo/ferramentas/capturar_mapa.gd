extends Node
## Evidência do mapa "Para onde?" (plano de regiões, E3, 2026-12-13): os cartões com a origem em destaque e um
## fechado em destaque. Grava mapa-para-onde-*.webp. Rodar sem --headless:
##   godot --path prototipo --resolution 1920x1080 res://ferramentas/capturar_mapa.tscn [-- --saida=C:/pasta]
## Sem --saida, grava em production/qa/evidence do repositório.

var _pasta := ""


func _ready() -> void:
	_pasta = ProjectSettings.globalize_path("res://").path_join("../production/qa/evidence").simplify_path()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--saida="):
			_pasta = arg.get_slice("=", 1)
	DirAccess.make_dir_recursive_absolute(_pasta)
	Jogo.novo_jogo(11)
	var camada := CanvasLayer.new()
	add_child(camada)
	var mapa := (load("res://cenas/ui/mapa_destinos.tscn") as PackedScene).instantiate() as MapaDestinos
	mapa.usar_entrada = false
	camada.add_child(mapa)
	var cartas: Array[ScanDados] = []
	for par: Array in [[&"cindravil", &"cinzas"], [&"fumarel", &"cinzas"], [&"sirocal", &"dunas"]]:
		var s := ScanDados.new()
		s.especie_id = par[0]
		s.tracos = [&"dia", par[1]] as Array[StringName]
		cartas.append(s)
	mapa.mostrar([&"cinzas", &"dunas"] as Array[StringName], &"cinzas", Jogo.relogio, cartas)
	await _quadros(10)
	await _foto("mapa-para-onde-origem.png")
	mapa.destaque = MapaDestinos.ORDEM.find(&"mares")
	mapa.queue_redraw()
	await _quadros(5)
	await _foto("mapa-para-onde-fechada.png")
	get_tree().quit()


func _quadros(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _foto(nome: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	print("foto ", nome, ": ", img.save_webp(Captura.webp(_pasta.path_join(nome)), true, Captura.QUALIDADE))
