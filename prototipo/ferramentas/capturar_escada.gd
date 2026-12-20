extends Node
## Evidência da escada da Rede (ia-de-duelista.md, regra 12), lançada pelo jogo (main.tscn): o Salão com a escada
## aberta (Novato vencido, Duelista disponível, Mestre bloqueado), a escada com o Mestre destravado, a Pré-luta
## contra o Mestre e a luta contra ele (IA nos dois lados para a luta andar sozinha). Grava escada-*.webp.
## Rodar sem --headless:
##   godot --path prototipo res://ferramentas/capturar_escada.tscn -- --saida=C:/caminho/production/qa/evidence
## Sem --saida, grava em production/qa/evidence do repositório.

var _pasta := ""


func _ready() -> void:
	_pasta = ProjectSettings.globalize_path("res://").path_join("../production/qa/evidence").simplify_path()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--saida=") or arg.begins_with("--pasta="):
			_pasta = arg.get_slice("=", 1)
	DirAccess.make_dir_recursive_absolute(_pasta)
	get_tree().create_timer(180.0).timeout.connect(func() -> void: get_tree().quit(1))
	_preparar_jogo()
	add_child((load("res://main.tscn") as PackedScene).instantiate())
	await Fluxo.cena_trocada
	await _quadros(40)
	var salao := Fluxo.cena() as Salao
	salao.fechar_camada()

	# 1. Escada com o Novato vencido: Duelista disponível, Mestre bloqueado.
	var escada := salao.interagir(Salao.ESTACAO_DESAFIAR) as EscadaRede
	await _quadros(30)
	await _foto("escada-01-salao-novato-vencido.png")
	escada.botao(Dados.npc(&"mestre")).grab_focus()
	await _quadros(10)
	await _foto("escada-02-mestre-bloqueado.png")
	salao.fechar_camada()

	# 2. Depois do Duelista, da Andarilha e do Vigia (escada de 6, v1.0: cada degrau pede todos os anteriores): o
	# Mestre destravado; escolhê-lo abre a Pré-luta contra ele.
	# Rival só é desafiado depois de conhecido no acampamento dele (H1): o Mestre também precisa estar conhecido.
	for id: StringName in [&"duelista", &"andarilha", &"vigia"]:
		Jogo.conhecer_rival(Dados.npc(id))
		Jogo.registrar_vitoria(Dados.npc(id))
	Jogo.conhecer_rival(Dados.npc(&"mestre"))
	escada = salao.interagir(Salao.ESTACAO_DESAFIAR) as EscadaRede
	escada.botao(Dados.npc(&"mestre")).grab_focus()
	await _quadros(20)
	await _foto("escada-03-mestre-disponivel.png")
	salao.iniciar_luta = func(c: ConfigPartida) -> void:
		c.simulacao = true
		Fluxo.iniciar_luta(c)
	escada.escolher(Dados.npc(&"mestre"))
	await _quadros(40)
	await _foto("escada-04-pre-luta-mestre.png")
	(salao.camada_aberta() as PreLuta).lutar()
	await Fluxo.cena_trocada
	var b := Fluxo.cena() as Batalha
	print("Luta contra: ", b.config.npc.nome, " em ", b.config.local.nome)

	# 3. A luta contra o Mestre.
	await _quadros(420)
	await _foto("escada-05-luta-mestre.png")
	await _quadros(360)
	await _foto("escada-06-luta-mestre.png")
	get_tree().quit()


## Jogo com o Fumarel escaneado, o kit da Rede montado e o Novato já vencido.
func _preparar_jogo() -> void:
	Jogo.novo_jogo(11)
	var scan := ConfigLutador.scan_da_especie(Dados.monstro(&"fumarel"))
	scan.data_scan = 1
	Jogo.registrar_scan(scan)
	Jogo.consumir_cartas_novas()
	var m := Montagem.new()
	m.scan = Jogo.estado.colecao.scans[0]
	m.poderes.assign(Jogo.estado.colecao.poderes_registrados)
	m.equipamento_id = Jogo.estado.colecao.equipamentos[0]
	m.local_id = &"central_da_rede"
	Jogo.salvar_montagem(m)
	Jogo.registrar_vitoria(Dados.npc(&"novato"))


func _quadros(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _foto(nome: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_webp(Captura.webp(_pasta.path_join(nome)), true, Captura.QUALIDADE)
	print("Captura: ", nome)
