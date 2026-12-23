extends Node
## Evidência da tela Rivais (production/planos/tela-rivais.md), aberta pela Pausa: o menu com o botão, os degraus subindo na entrada, a escada com o
## próximo desafio, um vencido, um bloqueado, um desconhecido e a campeã. Grava rivais-*.webp. Rodar sem --headless:
##   godot --path prototipo --resolution 1920x1080 res://ferramentas/capturar_escada.tscn [-- --saida=C:/pasta]
## Sem --saida, grava em production/qa/evidence do repositório.

var _pasta := ""


func _ready() -> void:
	_pasta = ProjectSettings.globalize_path("res://").path_join("../production/qa/evidence").simplify_path()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--saida="):
			_pasta = arg.get_slice("=", 1)
	DirAccess.make_dir_recursive_absolute(_pasta)
	Jogo.novo_jogo(11)
	for id: StringName in [&"duelista", &"andarilha", &"vigia"]:
		Jogo.conhecer_rival(Dados.npc(id))
	for id: StringName in [&"novato", &"duelista"]:
		Jogo.registrar_vitoria(Dados.npc(id))
	var camada := CanvasLayer.new()
	add_child(camada)
	var menu := (load("res://cenas/ui/menu_pausa.tscn") as PackedScene).instantiate() as MenuPausa
	camada.add_child(menu)
	menu.abrir(&"salao")
	(menu.get_node(^"%Rivais") as Button).grab_focus()
	await _foto("rivais-0-menu", 20)
	var tela := menu.abrir_rivais()
	tela.usar_mouse = false
	await _foto("rivais-1-entrada", 16)
	await _foto("rivais-1-proximo-desafio", 90)
	var ordem := Dados.npcs_em_ordem()
	for par: Array in [[&"novato", "rivais-2-vencido"], [&"vigia", "rivais-3-bloqueado"], [&"mestre", "rivais-4-desconhecido"],
			[&"campeao", "rivais-5-campea"]]:
		tela.escolher(ordem.find(Dados.npc(par[0])))
		await _foto(par[1], 55)
	get_tree().quit()


func _foto(nome: String, espera: int) -> void:
	for i in espera:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_webp(Captura.webp(_pasta.path_join(nome + ".png")), true, Captura.QUALIDADE)
	print("Captura: ", nome)
