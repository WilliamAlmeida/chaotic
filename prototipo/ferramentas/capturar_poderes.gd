extends Node
## Capturas do visual das skills (prefixo poder-v2-): para cada poder do catálogo, numa luta de treino (boneco
## parado, Energia infinita, recarga instantânea, HUD escondido), salva o aviso, o golpe em andamento e o impacto;
## no fim monta uma folha de contato por facção (as assinaturas lado a lado no impacto) e uma das cartas comuns.
## Rodar com janela (sem --headless):
##   godot --path prototipo res://ferramentas/capturar_poderes.tscn -- --saida=C:/pasta [--poder=<id>]
##     [--local=<id do Local>] [--so_impacto] [--so_assinaturas] [--so_folhas] [--camera=luta] [--quem=oponente]
## --so_folhas remonta as folhas de contato com as capturas que já estão na pasta.
## --camera=luta usa a câmera do jogo (atrás do jogador) e põe "-luta" no nome; --quem=oponente faz o boneco usar a
## skill contra o jogador ("-oponente" no nome): é assim que o jogador lê o golpe para esquivar. Com a câmera do jogo
## as folhas de contato saem do aviso e do impacto.
## Fora da Central (--local) o Local vai no nome (poder-v2-<id>-impacto-<local>.webp); use --so_impacto para só o impacto.

const LOCAL_PADRAO := &"central_da_rede"
const MONSTRO := &"craguil"
const ALVO := &"fumarel"
## Distância entre os dois (m) para cada tipo de golpe; Área em volta precisa do alvo dentro do raio.
const DISTANCIA := {"projetil": 9.0, "investida": 8.0, "salto": 7.0, "area_lancada": 8.0, "area": 2.2}
## Espera (s) entre um poder e outro, para o efeito anterior sumir.
const PAUSA := 2.6

var _pasta := ""
var _local: StringName = LOCAL_PADRAO
var _so_impacto := false
var _so_assinaturas := false
var _filtro := ""
var _so_folhas := false
var _batalha: Batalha
var _acertou := false
## Tempo de jogo acumulado (delta já escalado pelo Engine.time_scale).
var _relogio := 0.0
## --camera=luta usa a câmera do jogo (atrás do jogador); o padrão é uma câmera lateral fixa, que mostra o
## caminho inteiro do golpe.
var _camera_luta := false
var _oponente := false


func _ready() -> void:
	_pasta = ProjectSettings.globalize_path("res://capturas")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--saida="):
			_pasta = arg.get_slice("=", 1)
		elif arg.begins_with("--poder="):
			_filtro = arg.get_slice("=", 1)
		elif arg.begins_with("--local="):
			_local = StringName(arg.get_slice("=", 1))
		elif arg == "--so_impacto":
			_so_impacto = true
		elif arg == "--quem=oponente":
			_oponente = true
		elif arg == "--camera=luta":
			_camera_luta = true
		elif arg == "--so_folhas":
			_so_folhas = true
		elif arg == "--so_assinaturas":
			_so_assinaturas = true
	DirAccess.make_dir_recursive_absolute(_pasta)
	await _montar_luta()
	var poderes: Array[PoderDados] = []
	for p in Dados.catalogo.poderes:
		var pd := p as PoderDados
		if _filtro != "" and pd.id != _filtro:
			continue
		if _so_assinaturas and pd.origem == &"rede":
			continue
		poderes.append(pd)
	if not _so_folhas:
		for p in poderes:
			await _capturar_poder(p)
	if _filtro == "":
		await _folhas(poderes)
	get_tree().quit()


func _montar_luta() -> void:
	var t := ConfigTreino.new()
	t.monstro_id = MONSTRO
	t.oponente_id = ALVO
	t.local_id = _local
	t.comportamento = ConfigTreino.Comportamento.PARADO
	t.energia_infinita = true
	t.recargas_instantaneas = true
	t.trocar_assinaturas = true
	var primeiros: Array[StringName] = []
	for p in Dados.catalogo.poderes:
		primeiros.append(StringName((p as PoderDados).id))
	t.assinatura_ids = [primeiros[0], primeiros[1]]
	t.deck_ids = [primeiros[0], primeiros[1], primeiros[2], primeiros[3], primeiros[4], primeiros[5]]
	var cfg := t.montar_partida(7)
	var aj := (Dados.ajustes(&"combate") as AjustesCombate).duplicate() as AjustesCombate
	aj.intro_local = 0.1
	aj.intro_iniciativa = 0.1
	aj.intro_equipamentos = 0.1
	_batalha = (load("res://cenas/batalha.tscn") as PackedScene).instantiate() as Batalha
	_batalha.config = cfg
	_batalha.ajustes = aj
	_batalha.caminho_log_treino = ""
	add_child(_batalha)
	await _batalha.round_iniciado
	await _segundos(0.6)
	_esconder_interface(_batalha)
	if not _camera_luta:
		var cam := Camera3D.new()
		cam.name = "CameraCaptura"
		cam.fov = 52.0
		_batalha.add_child(cam)
		cam.global_position = Vector3(10.5, 7.0, 3.5)
		cam.look_at(Vector3(0.0, 1.0, -0.8))
		cam.make_current()
	_batalha.jogador.mostra_nome_golpe = false
	_batalha.inimigo.mostra_nome_golpe = false
	_batalha.inimigo.atingido.connect(func(_l: Lutador, _d: float, _c: bool) -> void: _acertou = true)
	_batalha.jogador.atingido.connect(func(_l: Lutador, _d: float, _c: bool) -> void: _acertou = true)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


## Esconde HUD, log do treino e qualquer outra camada 2D: a foto é só do golpe.
func _esconder_interface(no: Node) -> void:
	for c in no.get_children():
		if c is CanvasLayer:
			(c as CanvasLayer).visible = false
		else:
			_esconder_interface(c)


func _tipo(p: PoderDados) -> String:
	if p.arquetipo == "area":
		return "area_lancada" if p.area_lancada() else "area"
	return p.arquetipo


func _posicionar(p: PoderDados) -> void:
	var j := _batalha.jogador
	var i := _batalha.inimigo
	var d: float = DISTANCIA.get(_tipo(p), 8.0)
	j.global_position = Vector3(0, 0.05, d * 0.5)
	i.global_position = Vector3(0, 0.05, -d * 0.5)
	j.velocity = Vector3.ZERO
	i.velocity = Vector3.ZERO
	j.encarar_alvo()
	i.encarar_alvo()
	j.reset_physics_interpolation()
	i.reset_physics_interpolation()


## Sufixo do nome dos arquivos: câmera e quem usa a skill.
func _tag() -> String:
	var t := ""
	if _camera_luta:
		t += "-luta"
	if _oponente:
		t += "-oponente"
	return t


## Nome do momento no arquivo; fora da Central leva o Local no nome (o impacto fica "impacto-<local>").
func _momento(base: String) -> String:
	if _local != LOCAL_PADRAO:
		var curto := String(_local).get_slice("_", 0)
		if base == "3-impacto":
			return "impacto-" + curto + _tag()
		return base + "-" + curto + _tag()
	return base + _tag()


func _capturar_poder(p: PoderDados) -> void:
	# Quem usa a skill: o jogador (de costas para a câmera) ou o boneco, contra o jogador.
	var j := _batalha.inimigo if _oponente else _batalha.jogador
	_posicionar(p)
	await _segundos(0.5)
	_posicionar(p)
	await get_tree().physics_frame
	j.assinaturas[0] = p
	j.recarga_assinatura[0] = 0.0
	_acertou = false
	var inicio: float = _relogio
	if not j.usar_assinatura(0):
		push_warning("capturar_poderes: %s não saiu (lutador ocupado)" % p.id)
		await _segundos(1.0)
		return
	var preparo: float = j.tempo_preparo(p)
	var voo: float = j.ajustes.duracao_salto
	var tipo := _tipo(p)
	# 1. Aviso no chão enchendo.
	if not _so_impacto:
		var t_aviso: float = preparo * 0.55 if tipo != "salto" else (preparo + voo) * 0.35
		await _ate(inicio, t_aviso)
		await _foto(p, _momento("1-aviso"))
	# 2. Golpe em andamento e 3. impacto.
	match tipo:
		"projetil":
			var proj: Projetil = null
			var limite := Time.get_ticks_msec() + 2500
			while Time.get_ticks_msec() < limite:
				await get_tree().process_frame
				for no in get_tree().get_nodes_in_group("projeteis"):
					var pr := no as Projetil
					if pr != null and is_instance_valid(pr) and pr.dono == j:
						proj = pr
				if proj != null and proj.global_position.distance_to(j.centro()) > 3.5:
					break
			if not _so_impacto:
				await _foto(p, _momento("2-golpe"))
			while is_instance_valid(proj) and Time.get_ticks_msec() < limite + 1500:
				await get_tree().process_frame
			await _segundos(0.07)
		"investida":
			var dur: float = p.duracao_investida(Lutador.DURACAO_INVESTIDA)
			if not _so_impacto:
				await _ate(inicio, preparo + dur * 0.35)
				await _foto(p, _momento("2-golpe"))
			while not _acertou and _relogio - inicio < preparo + dur + 0.3:
				await get_tree().process_frame
			await _segundos(0.08)
		"salto":
			if not _so_impacto:
				await _ate(inicio, preparo + voo * 0.6)
				await _foto(p, _momento("2-golpe"))
			await _ate(inicio, preparo + voo + 0.1)
		"area_lancada":
			if not _so_impacto:
				await _ate(inicio, preparo * 0.85)
				await _foto(p, _momento("2-golpe"))
			await _ate(inicio, preparo + 0.13)
		_:
			if not _so_impacto:
				await _ate(inicio, preparo + 0.05)
				await _foto(p, _momento("2-golpe"))
			await _ate(inicio, preparo + 0.2)
	await _foto(p, _momento("3-impacto"))
	await _segundos(PAUSA)


func _nome_arquivo(p: PoderDados, momento: String) -> String:
	return _pasta.path_join("poder-v2-%s-%s.png" % [p.id, momento])


func _foto(p: PoderDados, momento: String) -> void:
	await RenderingServer.frame_post_draw
	var imagem := get_viewport().get_texture().get_image()
	imagem.save_webp(Captura.webp(_nome_arquivo(p, momento)), true, Captura.QUALIDADE)
	print("Captura: ", _nome_arquivo(p, momento))


## Folhas de contato: assinaturas por facção (na ordem do catálogo) e as cartas comuns.
func _folhas(poderes: Array[PoderDados]) -> void:
	var grupos: Dictionary = {}
	var ordem: Array[String] = []
	for p in poderes:
		var nome := "rede"
		if p.origem != &"rede":
			var m: MonstroDados = Dados.monstro(p.origem)
			nome = m.faccao.id if m and m.faccao else "sem-faccao"
		if not grupos.has(nome):
			grupos[nome] = []
			ordem.append(nome)
		(grupos[nome] as Array).append(p)
	_batalha.queue_free()
	await _segundos(0.3)
	var momentos: Array[String] = ["3-impacto"]
	if _camera_luta and _local == LOCAL_PADRAO:
		momentos = ["1-aviso", "3-impacto"]
	for base in momentos:
		await _folhas_do_momento(grupos, ordem, base)


func _folhas_do_momento(grupos: Dictionary, ordem: Array[String], base: String) -> void:
	var momento := _momento(base)
	for nome in ordem:
		var lista: Array = grupos[nome]
		var camada := CanvasLayer.new()
		add_child(camada)
		var fundo := ColorRect.new()
		fundo.color = Color(0.08, 0.08, 0.1)
		fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
		camada.add_child(fundo)
		var tela: Vector2 = get_viewport().get_visible_rect().size
		var colunas: int = 4 if lista.size() <= 12 else 6
		var linhas: int = ceili(float(lista.size()) / colunas)
		var largura: float = tela.x / colunas
		var altura: float = minf(largura * 9.0 / 16.0, (tela.y - 30.0) / linhas - 22.0)
		largura = altura * 16.0 / 9.0
		var titulo := Label.new()
		titulo.text = "%s das %s (%s%s)" % ["Aviso" if base == "1-aviso" else "Impacto",
			"assinaturas: " + nome if nome != "rede" else "cartas comuns", _local, _tag()]
		titulo.position = Vector2(8, 4)
		titulo.add_theme_font_size_override("font_size", 18)
		camada.add_child(titulo)
		for k in lista.size():
			var p: PoderDados = lista[k]
			var img := Image.load_from_file(_nome_arquivo(p, momento))
			if img == null:
				continue
			var tr := TextureRect.new()
			tr.texture = ImageTexture.create_from_image(img)
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.stretch_mode = TextureRect.STRETCH_SCALE
			var x: float = (k % colunas) * largura
			var y: float = 30.0 + (k / colunas) * (altura + 22.0)
			tr.position = Vector2(x + 2, y)
			tr.size = Vector2(largura - 4, altura)
			camada.add_child(tr)
			var rotulo := Label.new()
			rotulo.text = p.nome
			rotulo.position = Vector2(x + 4, y + altura)
			rotulo.add_theme_font_size_override("font_size", 15)
			camada.add_child(rotulo)
		await _segundos(0.3)
		await RenderingServer.frame_post_draw
		var sufixo := "" if _local == LOCAL_PADRAO else "-" + String(_local).get_slice("_", 0)
		sufixo += _tag() + ("-aviso" if base == "1-aviso" else "")
		var caminho := _pasta.path_join("poder-v2-folha-%s%s.png" % [nome, sufixo])
		get_viewport().get_texture().get_image().save_webp(Captura.webp(caminho), true, Captura.QUALIDADE)
		print("Folha: ", caminho)
		camada.queue_free()
		await get_tree().process_frame


## Espera até `segundos` de tempo de JOGO depois de `inicio` (a pausa de impacto desacelera o relógio).
func _ate(inicio: float, segundos: float) -> void:
	while _relogio - inicio < segundos:
		await get_tree().process_frame


func _process(delta: float) -> void:
	_relogio += delta


func _segundos(s: float) -> void:
	await get_tree().create_timer(s).timeout
