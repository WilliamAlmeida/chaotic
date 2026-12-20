extends Node
## Capturas da transformação na entrada da luta (plano v1, H6): quadros da sequência contra um rival e no Treino,
## mais uma folha com os quadros em ordem. Roda a luta de verdade (sem simulação) e põe o relógio do efeito
## devagar para acertar cada quadro.
##   godot --path prototipo res://ferramentas/capturar_transformacao.tscn -- --saida=C:/pasta [--cenario=rival|treino]
##     [--rival=duelista] [--monstro=fumarel] [--prefixo=v1-h6]
## Cenários: rival (câmera do jogo), oponente (a mesma luta vista de frente para o rival), treino e reentrada
## (versão rápida do começo dos rounds 2 e 3). Sem --cenario grava os três primeiros.

## Relógio do efeito durante a captura (fração do tempo real).
const VELOCIDADE := 0.12
const QUADROS_RIVAL := [
	["1-pessoa", 0.05], ["2-varredura", 0.31], ["3-grade", 0.53], ["4-clarao", 0.6], ["5-criatura", 0.81],
]
const QUADROS_TREINO := [["1-montagem", 0.18], ["2-varredura", 0.55], ["3-revelada", 0.8]]

var _pasta := ""
var _prefixo := "v1-h6"
var _rival := &"duelista"
var _monstro := &"fumarel"


func _ready() -> void:
	_pasta = ProjectSettings.globalize_path("res://capturas")
	var cenarios: Array[String] = ["rival", "oponente", "treino"]
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--saida="):
			_pasta = arg.get_slice("=", 1)
		elif arg.begins_with("--cenario="):
			cenarios.assign([arg.get_slice("=", 1)])
		elif arg.begins_with("--rival="):
			_rival = StringName(arg.get_slice("=", 1))
		elif arg.begins_with("--monstro="):
			_monstro = StringName(arg.get_slice("=", 1))
		elif arg.begins_with("--prefixo="):
			_prefixo = arg.get_slice("=", 1)
	DirAccess.make_dir_recursive_absolute(_pasta)
	for c in cenarios:
		await _rodar(c)
	get_tree().quit()


func _rodar(cenario: String) -> void:
	var treino := cenario == "treino"
	var cfg := _config_treino() if treino else _config_rival()
	if cenario == "oponente":
		cenario = "rival-oponente"
	var aj := (Dados.ajustes(&"combate") as AjustesCombate).duplicate() as AjustesCombate
	# Abertura longa: o efeito em câmera lenta cabe nela (a duração dele não muda: 1,8 s ou a rápida).
	aj.intro_local = 30.0
	aj.intro_iniciativa = 1.0
	aj.intro_equipamentos = 0.5
	var batalha := (load("res://cenas/batalha.tscn") as PackedScene).instantiate() as Batalha
	batalha.config = cfg
	batalha.ajustes = aj
	add_child(batalha)
	var t := batalha.get_node_or_null(^"Transformacao") as TransformacaoEntrada
	if t == null:
		push_error("transformação não criada (%s)" % cenario)
		batalha.queue_free()
		return
	if cenario == "reentrada":
		# Abertura completa rápida e, em seguida, a reentrada do começo de um round 2.
		t.velocidade = 20.0
		if t.fracao() < 1.0:
			await t.concluida
		for i in 10:
			await get_tree().process_frame
		t = TransformacaoEntrada.reentrar(batalha)
		if t == null:
			push_error("reentrada não criada")
			batalha.queue_free()
			return
		treino = true
	t.velocidade = VELOCIDADE
	var olho: Camera3D = null
	if cenario == "rival-oponente":
		olho = _camera_no_rival(batalha.inimigo)
		batalha.add_child(olho)
	var nome := "%s-%s" % [_prefixo, cenario]
	var arquivos: Array[String] = []
	for q: Array in (QUADROS_TREINO if treino else QUADROS_RIVAL):
		while t.fracao() < float(q[1]):
			if olho != null:
				olho.make_current()
			await get_tree().process_frame
		if olho != null:
			olho.make_current()
			await get_tree().process_frame
		arquivos.append(await _capturar("%s-%s" % [nome, q[0]]))
	# Fim do efeito e a luta começando (câmera da luta, criaturas de verdade).
	if olho != null:
		olho.queue_free()
	t.velocidade = 1.0
	if t.fracao() < 1.0:
		await t.concluida
	for i in 20:
		await get_tree().process_frame
	arquivos.append(await _capturar("%s-%d-luta" % [nome, arquivos.size() + 1]))
	_folha(arquivos, "%s-folha" % nome)
	batalha.queue_free()
	await get_tree().process_frame
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


## Câmera de 3/4 na frente do rival, na altura do peito.
func _camera_no_rival(rival: Node3D) -> Camera3D:
	var c := Camera3D.new()
	c.fov = 50.0
	var frente := -rival.global_basis.z
	var lado := rival.global_basis.x
	var pos := rival.global_position + frente * 3.4 + lado * 1.6 + Vector3.UP * 1.4
	c.transform = Transform3D(Basis.looking_at(rival.global_position + Vector3.UP * 0.95 - pos, Vector3.UP), pos)
	return c


func _config_rival() -> ConfigPartida:
	var cat := Dados.para_pasta()
	var colecao := Colecao.new()
	Pasta.aplicar_kit_inicial(colecao, cat)
	var montagem := Montagem.new()
	montagem.scan = ConfigLutador.scan_da_especie(Dados.monstro(_monstro))
	montagem.poderes.assign(colecao.poderes_registrados)
	montagem.equipamento_id = colecao.equipamentos[0]
	montagem.local_id = &"central_da_rede"
	var cfg := Pasta.montar_config(montagem, Dados.npc(_rival), Sorteio.gerador(7, &"captura"), cat)
	cfg.simulacao = false
	return cfg


func _config_treino() -> ConfigPartida:
	var ct := ConfigTreino.new()
	ct.monstro_id = _monstro
	ct.oponente_id = &"prismolito"
	ct.local_id = &"central_da_rede"
	return ct.montar_partida(7)


func _capturar(nome: String) -> String:
	await RenderingServer.frame_post_draw
	var caminho := Captura.webp(_pasta.path_join(nome + ".png"))
	get_viewport().get_texture().get_image().save_webp(caminho, true, Captura.QUALIDADE)
	print("captura: ", caminho)
	return caminho


## Folha com os quadros em ordem (3 por linha, metade do tamanho).
func _folha(arquivos: Array[String], nome: String) -> void:
	if arquivos.is_empty():
		return
	var primeira := Image.load_from_file(arquivos[0])
	var w := primeira.get_width() / 2
	var h := primeira.get_height() / 2
	var colunas := 3
	var linhas := ceili(arquivos.size() / float(colunas))
	var folha := Image.create(w * colunas, h * linhas, false, Image.FORMAT_RGB8)
	folha.fill(Color(0.05, 0.05, 0.08))
	for i in arquivos.size():
		var img := Image.load_from_file(arquivos[i])
		img.convert(Image.FORMAT_RGB8)
		img.resize(w, h, Image.INTERPOLATE_LANCZOS)
		folha.blit_rect(img, Rect2i(0, 0, w, h), Vector2i((i % colunas) * w, (i / colunas) * h))
	var caminho := Captura.webp(_pasta.path_join(nome + ".png"))
	folha.save_webp(caminho, true, Captura.QUALIDADE)
	print("folha: ", caminho)
