extends Node
## Luta IA x IA até o round 2, com o placar de rounds na HUD (evidência da story luta-com-carta/002).
##   godot --path prototipo res://ferramentas/capturar_luta.tscn -- --saida=C:/pasta/luta-placar.webp


func _ready() -> void:
	var saida := ProjectSettings.globalize_path("res://capturas/luta-placar.png")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--saida="):
			saida = arg.get_slice("=", 1)
	var rng := Sorteio.gerador(7, &"captura")
	var cfg := ConfigPartida.new()
	cfg.jogador = Dados.gerar_loadout_ia(null, rng)
	cfg.inimigo = Dados.gerar_loadout_ia(cfg.jogador.monstro, rng)
	cfg.local = load("res://dados/locais/patio_primeiro_eco.tres") as LocalDados
	cfg.semente = 7
	cfg.simulacao = true
	var batalha := (load("res://cenas/batalha.tscn") as PackedScene).instantiate() as Batalha
	batalha.config = cfg
	add_child(batalha)
	await batalha.round_iniciado
	batalha.inimigo.receber_dano(1.0e6)
	await batalha.round_iniciado
	for i in 30:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_webp(Captura.webp(saida), true, Captura.QUALIDADE)
	get_tree().quit()
