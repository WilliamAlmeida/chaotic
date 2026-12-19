extends Node
## Gera as miniaturas da interface a partir do jogo (playtest de 2026-12-12: a UI não deve carregar modelo 3D nem
## desenhar cenário em código só para uma imagem pequena):
##   res://ui/criaturas/<id>_corpo.webp e <id>_rosto.webp: o RetratoMonstro de cada espécie, fundo transparente;
##   res://ui/locais/<id>.webp: a arena de cada Local vista pela câmera da luta no início do round, sem lutadores
##   nem HUD, reduzida para LADO_LOCAL.
## Rodar sem --headless (o GL Compatibility precisa de janela), e depois --import:
##   godot --path prototipo res://ferramentas/gerar_miniaturas.tscn [-- --so=criaturas|locais] [--ids=fumarel,velamar]
## (--ids: só as criaturas da lista, quando só elas mudaram de aparência.)
## Rodar de novo quando um modelo ou uma arena mudar.

const CENA_RETRATO := preload("res://cenas/ui/retrato_monstro.tscn")
const LADO_CRIATURA := 384
const TAMANHO_LOCAL := Vector2i(640, 360)
const QUALIDADE := 0.86


var _ids: PackedStringArray = []


func _ready() -> void:
	var so := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--so="):
			so = arg.get_slice("=", 1)
		elif arg.begins_with("--ids="):
			_ids = arg.get_slice("=", 1).split(",")
	if so != "locais":
		await _criaturas()
	if so != "criaturas":
		await _locais()
	get_tree().quit()


func _criaturas() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(RetratoMonstro.PASTA_ASSADOS))
	for m: MonstroDados in Dados.catalogo.monstros:
		if not _ids.is_empty() and not _ids.has(String(m.id)):
			continue
		for enq: String in ["corpo", "rosto"]:
			var r: RetratoMonstro = CENA_RETRATO.instantiate()
			r.forcar_modelo = true
			r.balancar = false
			r.enquadramento = enq
			r.size = Vector2i(LADO_CRIATURA, LADO_CRIATURA)
			r.render_target_update_mode = SubViewport.UPDATE_ALWAYS
			add_child(r)
			r.definir(m)
			await _quadros(4)
			await RenderingServer.frame_post_draw
			var img := r.get_texture().get_image()
			var caminho := RetratoMonstro.caminho_assado(m.id, enq)
			print(caminho, ": ", error_string(img.save_webp(ProjectSettings.globalize_path(caminho), true, QUALIDADE)))
			r.queue_free()
			await _quadros(1)


func _locais() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(ArteLocal.PASTA_FOTOS))
	for loc: LocalDados in Dados.catalogo.locais:
		var rng := Sorteio.gerador(7, &"captura")
		var cfg := ConfigPartida.new()
		cfg.jogador = Dados.gerar_loadout_ia(null, rng)
		cfg.inimigo = Dados.gerar_loadout_ia(cfg.jogador.monstro, rng)
		cfg.local = loc
		cfg.semente = 7
		cfg.simulacao = true
		var aj := (Dados.ajustes(&"combate") as AjustesCombate).duplicate() as AjustesCombate
		aj.intro_local = 0.2
		aj.intro_iniciativa = 0.2
		aj.intro_equipamentos = 0.2
		var batalha := (load("res://cenas/batalha.tscn") as PackedScene).instantiate() as Batalha
		batalha.config = cfg
		batalha.ajustes = aj
		add_child(batalha)
		await batalha.round_iniciado
		batalha.jogador.controles_ativos = false
		batalha.inimigo.controles_ativos = false
		batalha.hud.visible = false
		await get_tree().create_timer(1.0).timeout
		# A foto é do lugar: os lutadores saem de cena.
		batalha.jogador.visible = false
		batalha.inimigo.visible = false
		await _quadros(6)
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		img.resize(TAMANHO_LOCAL.x, TAMANHO_LOCAL.y, Image.INTERPOLATE_LANCZOS)
		var caminho := ArteLocal.foto(loc.id)
		print(caminho, ": ", error_string(img.save_webp(ProjectSettings.globalize_path(caminho), true, QUALIDADE)))
		batalha.queue_free()
		await _quadros(4)


func _quadros(n: int) -> void:
	for i in n:
		await get_tree().process_frame
