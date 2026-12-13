extends Node
## Evidência do equipamento multiuso (design/gdd/equipamento-multiuso.md, AC 15): três ativos de ambiente
## acontecendo na Central da Rede, vistos pela câmera da luta. Rodar SEM --headless:
##   godot --path prototipo res://ferramentas/capturar_equipamento_ativo.tscn -- [--saida=C:/pasta]
## Grava equipamento-ativo-<nome>.webp em production/qa/evidence (padrão) ou na pasta de --saida.

## Cada captura: equipamento do jogador, onde fica o oponente, quanto esperar depois de usar (s) e o nome do arquivo.
const CENAS := [
	{"equip": "lamina_basalto", "inimigo": Vector3(0, 0.2, -3), "espera": 0.3, "arquivo": "fenda-aviso"},
	{"equip": "lamina_basalto", "inimigo": Vector3(0, 0.2, -3), "espera": 0.66, "arquivo": "fenda-pilar"},
	{"equip": "broquel_cinza", "inimigo": Vector3(2, 0.2, -3), "espera": 0.9, "arquivo": "parede"},
	{"equip": "cutelo_brasal", "inimigo": Vector3(3.5, 0.2, 1), "espera": 1.2, "arquivo": "poca-lava"},
]


func _ready() -> void:
	var saida := ProjectSettings.globalize_path("res://").path_join("../production/qa/evidence").simplify_path()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--saida="):
			saida = arg.get_slice("=", 1)
	DirAccess.make_dir_recursive_absolute(saida)
	for c: Dictionary in CENAS:
		await _capturar(c, saida)
	get_tree().quit()


func _capturar(c: Dictionary, saida: String) -> void:
	var rng := Sorteio.gerador(7, &"captura")
	var cfg := ConfigPartida.new()
	cfg.jogador = Dados.gerar_loadout_ia(Dados.monstro(&"fumarel"), rng)
	cfg.jogador.monstro = Dados.monstro(&"fumarel")
	cfg.jogador.scan = ConfigLutador.scan_da_especie(cfg.jogador.monstro)
	cfg.jogador.equipamento = Dados.equipamentos[String(c["equip"])]
	cfg.inimigo = Dados.gerar_loadout_ia(Dados.monstro(&"fumarel"), rng)
	cfg.local = Dados.local(&"central_da_rede")
	cfg.semente = 7
	cfg.simulacao = true
	var batalha := (load("res://cenas/batalha.tscn") as PackedScene).instantiate() as Batalha
	batalha.config = cfg
	add_child(batalha)
	await batalha.round_iniciado
	# Sem IA: a cena fica parada no ponto escolhido e só o ativo acontece.
	for l: Lutador in [batalha.jogador, batalha.inimigo]:
		var controle := l.get_node_or_null(^"Controle")
		if controle:
			controle.queue_free()
		l.direcao_movimento = Vector3.ZERO
	batalha.inimigo.global_position = c["inimigo"]
	batalha.inimigo.reset_physics_interpolation()
	batalha.jogador.encarar_alvo()
	await _esperar(1.0)
	if not batalha.jogador.usar_equipamento():
		push_error("capturar_equipamento_ativo: o ativo de %s não saiu." % c["equip"])
	await _esperar(float(c["espera"]))
	var arquivo := saida.path_join("equipamento-ativo-%s.png" % c["arquivo"])
	get_viewport().get_texture().get_image().save_webp(Captura.webp(arquivo), true, Captura.QUALIDADE)
	print("capturar_equipamento_ativo: " + arquivo)
	remove_child(batalha)
	batalha.queue_free()
	await get_tree().process_frame


func _esperar(segundos: float) -> void:
	await get_tree().create_timer(segundos, false, true).timeout
