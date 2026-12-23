extends Node
## Evidência da Preparação (confronto): o hub pronto para lutar, o hub com o deck incompleto, a etapa Criatura e a volta
## ao hub. Rodar sem --headless:
##   godot --path prototipo res://ferramentas/capturar_preparacao.tscn -- --saida=C:/caminho
##     [--criatura=fumarel] [--local=central_da_rede] [--npc=andarilha] [--so=pronta,deck-curto,etapa]
## Grava preparacao-<situação>.webp (com --nome=x, preparacao-x-<situação>.webp).

var _pasta := ""


func _ready() -> void:
	_pasta = _opcao("saida", ProjectSettings.globalize_path("res://").path_join("../production/qa/evidence").simplify_path())
	DirAccess.make_dir_recursive_absolute(_pasta)
	get_tree().create_timer(90.0).timeout.connect(func() -> void: get_tree().quit(1))
	Jogo.novo_jogo(11)
	var primeira := StringName(_opcao("criatura", "fumarel"))
	for id: StringName in [primeira, &"craguil", &"sirocal", &"velamar"]:
		if Jogo.estado.colecao.scans.any(func(s: ScanDados) -> bool: return s.especie_id == id):
			continue
		var scan := ConfigLutador.scan_da_especie(Dados.monstro(id))
		scan.nova = false
		Jogo.registrar_scan(scan)
		var ids: Array[StringName] = []
		for p in Dados.monstro(id).poderes_assinatura:
			ids.append(StringName(p.id))
		Jogo.registrar_poderes(ids)
	Jogo.consumir_cartas_novas()
	var m := Montagem.new()
	for scan in Jogo.estado.colecao.scans:
		if scan.especie_id == primeira:
			m.scan = scan
	m.equipamento_id = Jogo.estado.colecao.equipamentos[0]
	m.local_id = StringName(_opcao("local", "central_da_rede"))
	if not Jogo.estado.colecao.locais.has(m.local_id):
		Jogo.estado.colecao.locais.append(m.local_id)
	var tela := (load("res://cenas/ui/pre_luta.tscn") as PackedScene).instantiate() as PreLuta
	var camada := CanvasLayer.new()
	add_child(camada)
	camada.add_child(tela)
	var estado := EstadoTelaPasta.new(Jogo.estado.colecao, Dados.para_pasta(), m, EstadoTelaPasta.Modo.PRE_LUTA,
			Dados.npc(StringName(_opcao("npc", "andarilha"))))
	estado.sugerir()
	tela.abrir(estado)
	if _quer("entrada"):
		for i in 9:
			await _quadros(6)
			await _foto("entrada-%d" % i)
	var antes := Time.get_ticks_usec()
	await _quadros(150)
	print("Média: %.1f ms por quadro" % ((Time.get_ticks_usec() - antes) / 150000.0))
	if _quer("pronta"):
		await _foto("pronta")
	if _quer("etapa"):
		tela.abrir_etapa(&"criatura")
		await _quadros(20)
		await _foto("etapa-criatura")
		for id: StringName in [&"equipamento", &"local", &"deck"]:
			tela.abrir_etapa(id)
			await _quadros(20)
			await _foto("etapa-%s" % id)
		tela.abrir_etapa(&"")
		await _quadros(60)
		await _foto("volta")
	if _quer("deck-curto"):
		estado.limpar()
		tela.atualizar()
		await _quadros(20)
		await _foto("deck-curto")
	get_tree().quit()


func _quer(parte: String) -> bool:
	var so := _opcao("so", "pronta,deck-curto,etapa")
	return so.split(",").has(parte)


func _quadros(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _foto(situacao: String) -> void:
	await RenderingServer.frame_post_draw
	var nome := _opcao("nome", "")
	var arquivo := "preparacao-%s%s.webp" % [nome + "-" if nome != "" else "", situacao]
	get_viewport().get_texture().get_image().save_webp(_pasta.path_join(arquivo), true, Captura.QUALIDADE)
	print("Captura: ", arquivo)


func _opcao(nome: String, padrao: String) -> String:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--%s=" % nome):
			return arg.get_slice("=", 1)
	return padrao
