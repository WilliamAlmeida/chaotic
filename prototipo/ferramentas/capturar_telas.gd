extends Node
## Salva capturas do loadout e de uma luta (para conferir o visual e atualizar o README).
##   godot --path prototipo res://ferramentas/capturar_telas.tscn -- --saida=C:/pasta
## Sem --saida, salva em res://capturas. --jogador=<id> e --inimigo=<id> trocam as criaturas da luta (padrão:
## Fumarel x Aerisca).

const CENA_LOADOUT := preload("res://cenas/loadout.tscn")
const CENA_BATALHA := preload("res://cenas/batalha.tscn")


func _ready() -> void:
	var saida := ProjectSettings.globalize_path("res://capturas")
	var id_jogador := "fumarel"
	var id_inimigo := "aerisca"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--saida="):
			saida = arg.get_slice("=", 1)
		elif arg.begins_with("--jogador="):
			id_jogador = arg.get_slice("=", 1)
		elif arg.begins_with("--inimigo="):
			id_inimigo = arg.get_slice("=", 1)

	var loadout: Loadout = CENA_LOADOUT.instantiate()
	add_child(loadout)
	await _quadros(20)
	_salvar(saida.path_join("loadout.png"))
	loadout.queue_free()

	var partida := ConfigPartida.new()
	partida.jogador = Dados.gerar_loadout_ia(null)
	partida.jogador.monstro = Dados.monstros[id_jogador]
	partida.inimigo = Dados.gerar_loadout_ia(partida.jogador.monstro)
	partida.inimigo.monstro = Dados.monstros[id_inimigo]
	partida.local = Dados.locais["bosque_sussurrante"]
	partida.simulacao = true
	var batalha: Batalha = CENA_BATALHA.instantiate()
	batalha.config = partida
	add_child(batalha)
	await get_tree().create_timer(9.0).timeout
	_salvar(saida.path_join("luta.png"))
	get_tree().quit()


func _quadros(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _salvar(caminho: String) -> void:
	get_viewport().get_texture().get_image().save_webp(Captura.webp(caminho), true, Captura.QUALIDADE)
	print("Captura: ", caminho)
