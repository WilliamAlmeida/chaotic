extends Node
## HUD da luta no meio de uma rodada (IA x IA), com e sem a HUD (base para os conceitos gerados por IA do guia de
## interface, item 4). Rodar sem --headless:
##   godot --path prototipo res://ferramentas/capturar_hud_luta.tscn -- --saida=C:/caminho/production/qa/evidence
## Grava hud-luta-atual.webp (= hud-luta-01-meio-da-rodada.webp), hud-luta-02-vida-baixa.webp,
## hud-luta-03-banner-rodada.webp e hud-luta-base-sem-hud.webp.


func _ready() -> void:
	var pasta := ProjectSettings.globalize_path("res://").path_join("../production/qa/evidence").simplify_path()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--saida="):
			pasta = arg.get_slice("=", 1)
	get_tree().create_timer(120.0).timeout.connect(func() -> void: get_tree().quit(1))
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
	if OS.get_cmdline_user_args().has("--listar"):
		for l: Lutador in [batalha.jogador, batalha.inimigo]:
			print("LUTADOR ", l.nome, " | ", l.dados.id if l.dados else "")
			for p: PoderDados in l.assinaturas:
				print("  INATA ", p.id, " | ", p.nome, " | ", p.elemento_principal(), " | ", p.arquetipo, " | ", p.efeito_movimento)
			for p: PoderDados in l.mao._deck:
				print("  CARTA ", p.id, " | ", p.nome, " | ", p.elemento_principal(), " | ", p.arquetipo, " | ", p.efeito_movimento)
			if l.equipamento:
				print("  EQUIP ", l.equipamento.nome, " | ", l.equipamento.modelo)
		get_tree().quit()
		return
	batalha.inimigo.receber_dano(60.0)
	batalha.jogador.receber_dano(35.0)
	for i in 300:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_webp(Captura.webp(pasta.path_join("hud-luta-atual.png")), true, Captura.QUALIDADE)
	get_viewport().get_texture().get_image().save_webp(Captura.webp(pasta.path_join("hud-luta-01-meio-da-rodada.png")), true, Captura.QUALIDADE)
	# Vida baixa do jogador (vinheta e barra vermelhas).
	batalha.jogador.receber_dano(batalha.jogador.energia - batalha.jogador.energia_max * 0.15)
	for i in 30:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_webp(Captura.webp(pasta.path_join("hud-luta-02-vida-baixa.png")), true, Captura.QUALIDADE)
	# Banner de início de rodada com o placar.
	batalha.hud.atualizar_placar(1, 0, 2, 2)
	batalha.hud.banner("RODADA 2", 3.0)
	for i in 20:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_webp(Captura.webp(pasta.path_join("hud-luta-03-banner-rodada.png")), true, Captura.QUALIDADE)
	for c in batalha.find_children("*", "CanvasLayer", true, false):
		(c as CanvasLayer).visible = false
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_webp(Captura.webp(pasta.path_join("hud-luta-base-sem-hud.png")), true, Captura.QUALIDADE)
	get_tree().quit()
