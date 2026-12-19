extends Node
## Ferramenta de evidência do juice da interface (etapa 4). Salva em production/qa/evidence/:
## - juice-interface-cartas.webp: três cartas interativas, a do meio em destaque (subiu, inclinou, cresceu);
## - juice-interface-rastro.webp: o painel de Energia numa luta, logo depois de um golpe (rastro parado e branco,
##   número contando);
## - juice-interface-pausa.webp: o menu de pausa com a opção "Tremor e flash".
## Rodar sem --headless: godot --path prototipo res://ferramentas/capturar_juice_interface.tscn

const CENA_CARTA := preload("res://cenas/ui/carta.tscn")
const CENA_PAINEL := preload("res://cenas/ui/painel_lutador.tscn")
const CENA_PAUSA := preload("res://cenas/ui/menu_pausa.tscn")

var _camada: CanvasLayer


func _ready() -> void:
	get_tree().create_timer(40.0).timeout.connect(func() -> void: get_tree().quit(1))
	_camada = CanvasLayer.new()
	add_child(_camada)
	_fundo()
	await _cartas()
	await _limpar()
	await _rastro()
	await _limpar()
	await _pausa()
	get_tree().quit()


func _fundo() -> void:
	var f := ColorRect.new()
	f.color = Color(0.06, 0.07, 0.1)
	f.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_camada.add_child(f)


func _limpar() -> void:
	for c in _camada.get_children():
		c.queue_free()
	await get_tree().process_frame
	_fundo()


func _cartas() -> void:
	var ids := Dados.monstros.keys().slice(0, 3)
	var cartas: Array[CartaVisual] = []
	for i in 3:
		var c := CENA_CARTA.instantiate() as CartaVisual
		_camada.add_child(c)
		c.definir("monstro", Dados.monstro(StringName(ids[i])))
		c.interativa = true
		c.size = Vector2(280, 420)
		c.position = Vector2(220 + i * 330, 160)
		cartas.append(c)
	await get_tree().process_frame
	cartas[1].grab_focus()
	await _ate(func() -> bool: return cartas[1].destaque() >= 1.0)
	print("destaque da carta do meio: ", cartas[1].destaque(), " (vizinhas: ", cartas[0].destaque(), ")")
	await _foto("juice-interface-cartas.png")


func _rastro() -> void:
	# Luta de verdade (sem simulação), como em capturar_juice_luta: o painel do topo lê o Lutador.
	var cat := Dados.para_pasta()
	var colecao := Colecao.new()
	Pasta.aplicar_kit_inicial(colecao, cat)
	var montagem := Montagem.new()
	montagem.scan = ConfigLutador.scan_da_especie(Dados.monstro(&"fumarel"))
	montagem.poderes.assign(colecao.poderes_registrados)
	montagem.equipamento_id = colecao.equipamentos[0]
	montagem.local_id = &"central_da_rede"
	var cfg := Pasta.montar_config(montagem, Dados.npc(&"novato"), Sorteio.gerador(5, &"captura"), cat)
	var aj := (Dados.ajustes(&"combate") as AjustesCombate).duplicate() as AjustesCombate
	aj.intro_local = 0.2
	aj.intro_iniciativa = 0.2
	aj.intro_equipamentos = 0.2
	Preferencias.caminho = "user://preferencias_captura.cfg"
	Preferencias.marcar_guia_visto(&"luta")
	_camada.visible = false
	var b := (load("res://cenas/batalha.tscn") as PackedScene).instantiate() as Batalha
	b.config = cfg
	b.ajustes = aj
	add_child(b)
	await b.round_iniciado
	b.inimigo.controles_ativos = false
	await _quadros(10)
	b.jogador.receber_dano(90.0, b.inimigo)
	await _quadros(5)
	var p := b.hud.get_node("%PainelJogador") as PainelLutador if b.hud.has_node("%PainelJogador") else null
	if p == null:
		for n in b.hud.find_children("*", "PainelLutador", true, false):
			if (n as PainelLutador).lutador == b.jogador:
				p = n
	print("rastro: ", p._energia_rastro, " energia: ", b.jogador.energia / b.jogador.energia_max, " mostrada: ",
			p._energia_mostrada, " flash: ", p._flash_dano)
	await _foto("juice-interface-rastro.png")
	b.queue_free()
	await _quadros(2)
	_camada.visible = true


func _pausa() -> void:
	var m := CENA_PAUSA.instantiate() as MenuPausa
	_camada.add_child(m)
	m.abrir(&"luta")
	await _quadros(5)
	print("tremor e flash: ", m.abrir_opcoes().texto_efeitos_tela())
	await _foto("juice-interface-pausa.png")


func _quadros(n: int) -> void:
	for k in n:
		await get_tree().process_frame


func _ate(condicao: Callable, limite := 240) -> void:
	for k in limite:
		if condicao.call():
			return
		await get_tree().process_frame
	push_warning("condição não chegou em %d quadros" % limite)


func _foto(nome: String) -> void:
	await RenderingServer.frame_post_draw
	var caminho := ProjectSettings.globalize_path("res://").path_join("../production/qa/evidence/" + nome)
	print("foto ", nome, ": ", get_viewport().get_texture().get_image().save_webp(Captura.webp(caminho), true,
			Captura.QUALIDADE))
