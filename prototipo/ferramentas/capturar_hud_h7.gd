extends Node
## Capturas da frente H7 (HUD da luta): cartas no começo sem relógio, o saque da mão saindo do deck (quadros e
## folha), o letreiro com o texto mais longo (antes: moldura fixa de 1200 px e fonte cheia, reproduzidos; depois: a
## faixa que acompanha o texto) e o medalhão da esquiva pronto e em recarga. Luta de verdade (sem simulação).
##   godot --path prototipo res://ferramentas/capturar_hud_h7.tscn -- --saida=C:/pasta [--prefixo=v1-h7]
##     [--rival-primeiro]  (só o saque, com o rival ganhando a iniciativa: a mão sai recarregando)

## Instantes do saque (s desde a saída da primeira carta) para os quadros da folha.
const QUADROS_SAQUE := [["1-saindo", 0.06], ["2-arco", 0.2], ["3-segunda", 0.34], ["4-pousando", 0.5], ["5-assentada", 0.8]]

var _pasta := ""
var _prefixo := "v1-h7"
var _rival_primeiro := false


func _ready() -> void:
	_pasta = ProjectSettings.globalize_path("res://capturas")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--saida="):
			_pasta = arg.get_slice("=", 1)
		elif arg.begins_with("--prefixo="):
			_prefixo = arg.get_slice("=", 1)
		elif arg == "--rival-primeiro":
			_rival_primeiro = true
	DirAccess.make_dir_recursive_absolute(_pasta)
	get_tree().create_timer(180.0).timeout.connect(func() -> void: get_tree().quit(1))
	await _rodar()
	get_tree().quit()


func _rodar() -> void:
	var aj := (Dados.ajustes(&"combate") as AjustesCombate).duplicate() as AjustesCombate
	aj.intro_local = 2.2
	aj.intro_iniciativa = 6.0
	aj.intro_equipamentos = 0.5
	var batalha := (load("res://cenas/batalha.tscn") as PackedScene).instantiate() as Batalha
	batalha.config = _config_rival()
	batalha.ajustes = aj
	add_child(batalha)
	var hud := batalha.hud
	# O jogador ganha a iniciativa: a mão sai pronta (sem a recarga de quem joga depois).
	if not _rival_primeiro:
		batalha.inimigo.atributos[batalha.config.local.iniciativa] = 0.0
	else:
		batalha.jogador.atributos[batalha.config.local.iniciativa] = 0.0
	var sufixo := "-recarregando" if _rival_primeiro else ""
	# 1) Começo da luta, antes da mão: espaços vazios, sem "0,0".
	await _esperar(1.0)
	if not _rival_primeiro:
		await _capturar("%s-cartas-comeco" % _prefixo)
		await _recorte("%s-cartas-comeco-zoom" % _prefixo, Rect2i(0, 680, 1920, 400))
	# 2) Saque: espera a mão ser preenchida e congela o relógio do saque em cada quadro.
	var saque := hud.get_node_or_null(^"SaqueInicial") as SaqueInicial
	if saque == null:
		push_error("saque não criado")
		return
	while not saque.comecou():
		await get_tree().process_frame
	saque.velocidade = 0.0
	var arquivos: Array[String] = []
	for q: Array in QUADROS_SAQUE:
		saque.ir_para(float(q[1]))
		await get_tree().process_frame
		arquivos.append(await _capturar("%s-saque%s-%s" % [_prefixo, sufixo, q[0]]))
		if not is_instance_valid(saque):
			break
	_folha(arquivos, "%s-saque-folha%s" % [_prefixo, sufixo])
	if is_instance_valid(saque):
		saque.terminar()
	if _rival_primeiro:
		batalha.queue_free()
		return
	# 3) Letreiro com o texto mais longo: antes (reprodução da moldura fixa) e depois.
	var mais_longo := _texto_mais_longo(hud.get_node(^"%Banner") as Label)
	print("texto mais longo: ", mais_longo)
	var moldura := hud.get_node(^"%FundoBanner") as MolduraBanner
	var banner := hud.get_node(^"%Banner") as Label
	hud.banner(mais_longo, 60.0)
	banner.text = mais_longo
	banner.add_theme_font_size_override(&"font_size", MolduraBanner.TAMANHO_CHEIO)
	banner.add_theme_constant_override(&"outline_size", MolduraBanner.CONTORNO_CHEIO)
	moldura.largura = 1200.0
	moldura.largura_alvo = 1200.0
	await _esperar(0.1)
	await _capturar("%s-letreiro-longo-antes" % _prefixo)
	banner.modulate.a = 0.0
	hud.banner(mais_longo, 60.0)
	await _esperar(0.3)
	await _capturar("%s-letreiro-longo-depois" % _prefixo)
	hud.banner("Jardim dos Condutores (sorteado)", 60.0)
	await _esperar(0.4)
	await _capturar("%s-letreiro-local-depois" % _prefixo)
	hud.banner("LUTEM!", 60.0)
	await _esperar(0.4)
	await _capturar("%s-letreiro-curto-depois" % _prefixo)
	banner.modulate.a = 0.0
	hud.banner("", 0.0)
	# 4) Esquiva: espera a luta começar (controle liberado), pronta e em recarga.
	# O guia de controles da primeira luta (se aparecer) é fechado aqui para a luta começar.
	while not batalha.em_andamento:
		for g in hud.find_children("*", "", true, false):
			if g is GuiaControles:
				(g as GuiaControles).fechado.emit()
		await get_tree().process_frame
	await _esperar(0.6)
	batalha.jogador.esquiva_recarga = 0.0
	await _esperar(0.2)
	await _capturar("%s-esquiva-pronta" % _prefixo)
	await _recorte("%s-esquiva-pronta-zoom" % _prefixo, Rect2i(1420, 580, 500, 500))
	batalha.jogador.esquiva_recarga = batalha.jogador.recarga_esquiva() * 0.6
	await get_tree().process_frame
	await _recorte("%s-esquiva-recarga-zoom" % _prefixo, Rect2i(1420, 580, 500, 500))
	await _capturar("%s-esquiva-recarga" % _prefixo)
	batalha.queue_free()
	await get_tree().process_frame
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


## O texto mais largo que a Batalha pode pôr no Banner (Locais com "(sorteado)", criaturas, atributos).
func _texto_mais_longo(rotulo: Label) -> String:
	var fonte := rotulo.get_theme_font(&"font")
	var textos: Array[String] = []
	for arq in DirAccess.get_files_at("res://dados/locais/"):
		if arq.ends_with(".tres"):
			textos.append("%s (sorteado)" % str(load("res://dados/locais/" + arq).get("nome")))
	for arq in DirAccess.get_files_at("res://dados/monstros/"):
		if not arq.ends_with(".tres"):
			continue
		var nome := str(load("res://dados/monstros/" + arq).get("nome"))
		textos.append("QUEDA! %s vence a rodada" % nome)
		for attr: String in Regras.ATRIBUTOS.values():
			textos.append("RODADA 3 · Iniciativa (%s): %s" % [attr, nome])
	var melhor := ""
	var w := 0.0
	for t in textos:
		var x := fonte.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, MolduraBanner.TAMANHO_CHEIO).x
		if x > w:
			w = x
			melhor = t
	return melhor


func _config_rival() -> ConfigPartida:
	var cat := Dados.para_pasta()
	var colecao := Colecao.new()
	Pasta.aplicar_kit_inicial(colecao, cat)
	var montagem := Montagem.new()
	montagem.scan = ConfigLutador.scan_da_especie(Dados.monstro(&"fumarel"))
	montagem.poderes.assign(colecao.poderes_registrados)
	montagem.equipamento_id = colecao.equipamentos[0]
	montagem.local_id = &"pedreira_viva"
	var cfg := Pasta.montar_config(montagem, Dados.npc(&"duelista"), Sorteio.gerador(7, &"captura"), cat)
	cfg.simulacao = false
	cfg.local_sorteado = true
	return cfg


func _esperar(segundos: float) -> void:
	await get_tree().create_timer(segundos).timeout


func _capturar(nome: String) -> String:
	await RenderingServer.frame_post_draw
	var caminho := Captura.webp(_pasta.path_join(nome + ".png"))
	get_viewport().get_texture().get_image().save_webp(caminho, true, Captura.QUALIDADE)
	print("captura: ", caminho)
	return caminho


func _recorte(nome: String, r: Rect2i) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var escala := Vector2(img.get_size()) / Vector2(1920.0, 1080.0)
	var rr := Rect2i(Vector2i(Vector2(r.position) * escala), Vector2i(Vector2(r.size) * escala))
	var caminho := Captura.webp(_pasta.path_join(nome + ".png"))
	img.get_region(rr).save_webp(caminho, true, Captura.QUALIDADE)
	print("recorte: ", caminho)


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
