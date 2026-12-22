extends Node
## Evidência da escada com os seis rivais e do final do jogo (plano de finalização v1, F1), lançada pelo jogo
## (main.tscn): a escada com Novato e Duelista vencidos (Andarilha disponível, o resto bloqueado), a linha da Campeã
## bloqueada com o requisito, a tela "Campeão da Rede" (no controle, com a tag do B no botão) e o Salão depois dela,
## com o guia no jogo livre. Grava v1-f1-*.webp.
## Rodar sem --headless:
##   godot --path prototipo res://ferramentas/capturar_final.tscn -- --saida=C:/caminho/production/qa/evidence
## Sem --saida, grava em production/qa/evidence do repositório. --tamanho=1280x720 muda a janela (padrão 1920x1080);
## fora de 1920x1080 os arquivos levam o tamanho no nome. O final sai no teclado e no controle.

var _pasta := ""
var _tamanho := Vector2i(1920, 1080)


func _ready() -> void:
	_pasta = ProjectSettings.globalize_path("res://").path_join("../production/qa/evidence").simplify_path()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--saida=") or arg.begins_with("--pasta="):
			_pasta = arg.get_slice("=", 1)
		elif arg.begins_with("--tamanho="):
			var partes := arg.get_slice("=", 1).split("x")
			_tamanho = Vector2i(int(partes[0]), int(partes[1]))
	get_window().size = _tamanho
	# O mouse sobre a janela não pode trocar o dispositivo no meio das fotos (a ferramenta escolhe qual mostrar).
	Entrada.set_process_input(false)
	DirAccess.make_dir_recursive_absolute(_pasta)
	get_tree().create_timer(120.0).timeout.connect(func() -> void: get_tree().quit(1))
	_preparar_jogo()
	add_child((load("res://main.tscn") as PackedScene).instantiate())
	await Fluxo.cena_trocada
	await _quadros(40)
	var salao := Fluxo.cena() as Salao
	salao.fechar_camada()
	var ordem := Dados.npcs_em_ordem()

	# 1. Escada com seis rivais: Novato e Duelista vencidos, Andarilha disponível.
	var escada := (load("res://cenas/ui/rivais/tela_rivais.tscn") as PackedScene).instantiate() as TelaRivais
	var camada_rivais := CanvasLayer.new()
	add_child(camada_rivais)
	camada_rivais.add_child(escada)
	escada.abrir()
	await _quadros(30)
	await _foto("v1-f1-escada-seis-rivais.png")
	escada.escolher(ordem.size() - 1)
	await _quadros(50)
	await _foto("v1-f1-escada-campea-bloqueada.png")
	camada_rivais.free()

	# 2. Escada inteira vencida e a tela final (no controle).
	for npc in ordem:
		Jogo.registrar_vitoria(npc)
	Jogo.estado.tempo_jogo = 2.0 * 3600.0 + 17.0 * 60.0
	_dispositivo(Entrada.TECLADO_MOUSE)
	var tela := salao.abrir_final()
	await _quadros(150)
	await _foto("v1-f1-final-campeao.png")
	tela.mostrar_creditos(true)
	await _quadros(30)
	await _foto("v1-f1-final-creditos.png")
	tela.mostrar_creditos(false)
	await _quadros(20)
	_dispositivo(Entrada.CONTROLE)
	await _quadros(10)
	await _foto("v1-f1-final-campeao-controle.png")
	print("Estatísticas: ", tela.texto_estatisticas())

	# 3. Fechar volta ao Salão em jogo livre.
	_dispositivo(Entrada.TECLADO_MOUSE)
	tela.fechar()
	await _quadros(40)
	await _foto("v1-f1-salao-jogo-livre.png")
	print("Objetivo: ", salao.guia.texto_objetivo(), " | final_visto=", Jogo.estado.final_visto)
	get_tree().quit()


## Jogo com algumas espécies escaneadas, o kit da Rede montado e os dois primeiros rivais vencidos.
func _preparar_jogo() -> void:
	Jogo.novo_jogo(11)
	for id: StringName in [&"fumarel", &"craguil", &"sirocal", &"velamar", &"nacarim", &"talhuno", &"aerisca"]:
		var scan := ConfigLutador.scan_da_especie(Dados.monstro(id))
		scan.data_scan = 1
		scan.nova = false
		Jogo.registrar_scan(scan)
		var ids: Array[StringName] = []
		for p in Dados.monstro(id).poderes_assinatura:
			ids.append(StringName(p.id))
		Jogo.registrar_poderes(ids)
	Jogo.consumir_cartas_novas()
	var m := Montagem.new()
	m.scan = Jogo.estado.colecao.scans[0]
	m.poderes.assign(Jogo.estado.colecao.poderes_registrados.slice(0, 3))
	m.equipamento_id = Jogo.estado.colecao.equipamentos[0]
	m.local_id = &"central_da_rede"
	Jogo.salvar_montagem(m)
	Jogo.registrar_vitoria(Dados.npc(&"novato"))
	Jogo.registrar_vitoria(Dados.npc(&"duelista"))
	# O Acervo já foi visto com essas cartas (o guia não pede "Abra o Acervo").
	GuiaObjetivos.pasta_vista_cartas = Jogo.estado.colecao.scans.size()


func _quadros(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _dispositivo(tipo: StringName) -> void:
	Entrada.dispositivo = tipo
	Entrada.dispositivo_mudou.emit(tipo)


func _foto(nome: String) -> void:
	if _tamanho != Vector2i(1920, 1080):
		nome = "%s-%dx%d.png" % [nome.get_basename(), _tamanho.x, _tamanho.y]
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_webp(Captura.webp(_pasta.path_join(nome)), true, Captura.QUALIDADE)
	print("Captura: ", nome)
