extends Node
## Capturas das cartas redesenhadas (prefixo carta-v2-): a mão na luta em 1280x720 e 1920x1080 nos estados
## (três prontas com uma condição acesa e outra apagada; uma recarregando; bloqueada; teclado e controle), um
## mostruário de cartas da mão (um poder de cada arquétipo e elemento, e os estados), as 8 cartas de Local
## lado a lado (inteiras e em miniatura), as cartas de monstro (normal, auge, ferida) e de equipamento, o espaço
## que recarrega sem saber a carta que volta (descarte a embaralhar) e a luta de treino com o log aberto.
## Rodar com janela (sem --headless):
##   godot --path prototipo res://ferramentas/capturar_cartas.tscn -- --saida=C:/pasta

const BASE := Vector2i(1280, 720)
const GRANDE := Vector2i(1920, 1080)
const SAIDA_PADRAO := "C:/wamp/www/claude/projects/chaotic/production/qa/evidence"
const FUNDO := Color("#0b111a")
## Região da mão na tela 1920x1080 (para o recorte ampliado).
const REGIAO_MAO := Rect2(370, 790, 1180, 290)

var _pasta := SAIDA_PADRAO
var _camada: CanvasLayer
var _temporarios: Array[Node] = []


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--saida="):
			_pasta = arg.get_slice("=", 1)
	DirAccess.make_dir_recursive_absolute(_pasta)
	_camada = CanvasLayer.new()
	add_child(_camada)
	await _redimensionar(BASE)
	await _mostruario_mao()
	await _locais()
	await _monstros()
	await _luta()
	await _treino()
	for n in _temporarios:
		if is_instance_valid(n):
			n.free()
	get_tree().quit()


# ---------------------------------------------------------------------
# Mostruários (sem luta)
# ---------------------------------------------------------------------

func _tela() -> Control:
	for filho in _camada.get_children():
		filho.free()
	var raiz := Control.new()
	raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	_camada.add_child(raiz)
	var fundo := ColorRect.new()
	fundo.color = FUNDO
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	raiz.add_child(fundo)
	return raiz


func _titulo(raiz: Control, texto: String, pos: Vector2, tamanho := 30) -> void:
	var l := Label.new()
	l.text = texto
	l.position = pos
	l.add_theme_font_override(&"font", Tema.fonte("titulo"))
	l.add_theme_font_size_override(&"font_size", tamanho)
	l.add_theme_color_override(&"font_color", Tema.OURO_CLARO)
	raiz.add_child(l)


func _lutador_falso(elementos: Array[String], forca: float, agilidade: float) -> Lutador:
	var l := Lutador.new()
	l.atributos = {"agilidade": agilidade, "forca": forca, "mente": 60.0, "animo": 50.0}
	l.elementos = elementos
	_temporarios.append(l)
	return l


func _carta_mao(raiz: Control, pos: Vector2, p: PoderDados, estado: int, dono: Lutador, alvo: Lutador, tecla: String,
		restante := 0.0, progresso := 1.0) -> CartaMao:
	var c: CartaMao = (load("res://cenas/ui/cartas/carta_mao.tscn") as PackedScene).instantiate()
	c.position = pos
	c.size = CartaMao.BASE
	c.dono = dono
	c.alvo = alvo
	c.tecla = tecla
	raiz.add_child(c)
	c.atualizar(p, estado, restante, progresso, "ATORDOADO")
	return c


## Um poder de cada arquétipo e de cada elemento (os primeiros que cobrem uma combinação nova).
func _poderes_variados() -> Array[PoderDados]:
	var escolhidos: Array[PoderDados] = []
	var arquetipos: Dictionary = {}
	var elementos: Dictionary = {}
	for p: PoderDados in Dados.catalogo.poderes:
		var el := p.elemento_principal()
		if not arquetipos.has(p.arquetipo) or not elementos.has(el):
			arquetipos[p.arquetipo] = true
			elementos[el] = true
			escolhidos.append(p)
		if escolhidos.size() >= 8:
			break
	return escolhidos


func _mostruario_mao() -> void:
	var raiz := _tela()
	var dono := _lutador_falso(["brasa", "pedra"], 78.0, 70.0)
	var alvo := _lutador_falso(["mare"], 50.0, 50.0)
	_titulo(raiz, "Cartas da mão — um poder de cada arquétipo e elemento", Vector2(60, 30))
	var lista := _poderes_variados()
	for i in lista.size():
		var pos := Vector2(60 + (i % 4) * 300, 100 + (i / 4) * 180)
		_carta_mao(raiz, pos, lista[i], LeituraCarta.Estado.PRONTA, dono, alvo, str(i % 3 + 1))
	_titulo(raiz, "Estados", Vector2(60, 470))
	var com_cond := _com_condicao(dono, alvo, 1)
	var sem_cond := _com_condicao(dono, alvo, 0)
	var estados := [
		[com_cond, LeituraCarta.Estado.PRONTA, "1", 0.0, 1.0],
		[sem_cond, LeituraCarta.Estado.PRONTA, "2", 0.0, 1.0],
		[lista[0], LeituraCarta.Estado.RECARREGANDO, "3", 2.4, 0.45],
		[lista[1], LeituraCarta.Estado.BLOQUEADA, "LB", 0.0, 1.0],
		[null, LeituraCarta.Estado.RECARREGANDO, "Y", 0.8, 0.85],
	]
	for i in estados.size():
		var e: Array = estados[i]
		_carta_mao(raiz, Vector2(60 + (i % 4) * 300, 530 + (i / 4) * 180), e[0], e[1], dono, alvo, e[2], e[3], e[4])
	# Chips de assinatura (pronta e recarregando).
	var sig := Dados.monstro(&"fumarel").poderes_assinatura
	for i in mini(2, sig.size()):
		var chip: ChipAssinatura = (load("res://cenas/ui/cartas/chip_assinatura.tscn") as PackedScene).instantiate()
		chip.position = Vector2(1300, 100 + i * 90)
		chip.size = ChipAssinatura.BASE
		chip.dono = dono
		chip.alvo = alvo
		chip.tecla = ["E", "F"][i]
		raiz.add_child(chip)
		chip.atualizar(sig[i], i == 0, false, 0.0 if i == 0 else 3.2, 1.0 if i == 0 else 0.4)
	await _quadros(10)
	await _foto("carta-v2-mostruario-720.png")
	await _redimensionar(GRANDE)
	await _foto("carta-v2-mostruario-1080.png")
	await _redimensionar(BASE)


## Um poder cuja condição está acesa (1) ou apagada (0) para o par dono/alvo.
func _com_condicao(dono: Lutador, alvo: Lutador, ativa: int) -> PoderDados:
	for p: PoderDados in Dados.catalogo.poderes:
		if LeituraCarta.condicao_ativa(p, dono, alvo, false) == ativa:
			return p
	return Dados.catalogo.poderes[0]


func _locais() -> void:
	var raiz := _tela()
	_titulo(raiz, "Cartas de Local", Vector2(20, 14), 26)
	var locais: Array[LocalDados] = []
	locais.assign(Dados.catalogo.locais)
	for i in locais.size():
		var c: CartaVisual = (load("res://cenas/ui/carta.tscn") as PackedScene).instantiate()
		c.position = Vector2(16 + i * 237, 60)
		c.size = Vector2(228, 342)
		raiz.add_child(c)
		c.definir("local", locais[i])
		var m: CartaVisual = (load("res://cenas/ui/carta.tscn") as PackedScene).instantiate()
		m.miniatura = true
		m.position = Vector2(16 + i * 237, 430)
		m.size = Vector2(228, 143)
		raiz.add_child(m)
		m.definir("local", locais[i])
		var p: CartaVisual = (load("res://cenas/ui/carta.tscn") as PackedScene).instantiate()
		p.miniatura = true
		p.position = Vector2(16 + i * 237 + 40, 600)
		p.size = Vector2(150, 94)
		raiz.add_child(p)
		p.definir("local", locais[i])
	await _quadros(10)
	await _foto("carta-v2-locais-720.png")
	await _redimensionar(GRANDE)
	await _foto("carta-v2-locais-1080.png")
	await _redimensionar(BASE)


func _monstros() -> void:
	var raiz := _tela()
	_titulo(raiz, "Monstro (normal, auge, ferida), equipamento e ataque", Vector2(30, 20), 26)
	var m := Dados.monstro(&"fumarel")
	var estados: Array[StringName] = [&"normal", &"auge", &"ferida"]
	var ajuste := {&"normal": 0, &"auge": 8, &"ferida": -10}
	for i in estados.size():
		var s := ScanDados.new()
		s.especie_id = &"fumarel"
		s.estado = estados[i]
		s.agilidade = m.agilidade + ajuste[estados[i]]
		s.forca = m.forca + ajuste[estados[i]]
		s.mente = m.mente + ajuste[estados[i]]
		s.animo = m.animo + ajuste[estados[i]]
		s.energia = m.energia + ajuste[estados[i]] * 2
		var c: CartaVisual = (load("res://cenas/ui/carta.tscn") as PackedScene).instantiate()
		c.position = Vector2(30 + i * 300, 80)
		c.size = Vector2(280, 420)
		raiz.add_child(c)
		c.scan = s
		c.definir("monstro", m)
	var equipamentos: Array = Dados.catalogo.equipamentos
	for i in mini(2, equipamentos.size()):
		var e: CartaVisual = (load("res://cenas/ui/carta.tscn") as PackedScene).instantiate()
		e.position = Vector2(930 + i * 300, 80)
		e.size = Vector2(280, 420)
		raiz.add_child(e)
		e.definir("equipamento", equipamentos[i])
	var a: CartaVisual = (load("res://cenas/ui/carta.tscn") as PackedScene).instantiate()
	a.position = Vector2(1530, 80)
	a.size = Vector2(280, 350)
	a.elementos_dono = ["brasa"]
	raiz.add_child(a)
	a.definir("ataque", _com_condicao(_lutador_falso(["brasa"], 70.0, 70.0), _lutador_falso([], 50.0, 50.0), 1))
	var em: CartaVisual = (load("res://cenas/ui/carta.tscn") as PackedScene).instantiate()
	em.miniatura = true
	em.position = Vector2(930, 560)
	em.size = Vector2(280, 176)
	raiz.add_child(em)
	em.definir("equipamento", equipamentos[0])
	await _quadros(30)
	await _foto("carta-v2-monstros-720.png")
	await _redimensionar(GRANDE)
	await _quadros(10)
	await _foto("carta-v2-monstros-1080.png")
	await _redimensionar(BASE)


# ---------------------------------------------------------------------
# Luta
# ---------------------------------------------------------------------

func _luta() -> void:
	for filho in _camada.get_children():
		filho.free()
	var cat := Dados.para_pasta()
	var colecao := Colecao.new()
	Pasta.aplicar_kit_inicial(colecao, cat)
	var montagem := Montagem.new()
	montagem.scan = ConfigLutador.scan_da_especie(Dados.monstro(&"fumarel"))
	montagem.poderes.assign(colecao.poderes_registrados)
	montagem.equipamento_id = colecao.equipamentos[0]
	montagem.local_id = &"bosque_sussurrante"
	var cfg := Pasta.montar_config(montagem, Dados.npc(&"novato"), Sorteio.gerador(5, &"captura"), cat)
	var aj := (Dados.ajustes(&"combate") as AjustesCombate).duplicate() as AjustesCombate
	aj.intro_local = 0.2
	aj.intro_iniciativa = 0.2
	aj.intro_equipamentos = 0.2
	var batalha := (load("res://cenas/batalha.tscn") as PackedScene).instantiate() as Batalha
	batalha.config = cfg
	batalha.ajustes = aj
	add_child(batalha)
	await batalha.round_iniciado
	await _segundos(1.6)
	# Congela a luta e deixa só o HUD rodando: os estados da mão ficam parados para a foto.
	batalha.hud.process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = true
	var j := batalha.jogador
	var i := batalha.inimigo
	var acesa := _com_condicao(j, i, 1)
	var apagada := _com_condicao(j, i, 0)
	var outra := _sem_condicao()
	var mao := j.mao

	# 1) Três prontas: condição acesa, apagada e uma sem condição.
	_mao(mao, [acesa, apagada, outra])
	for n in j.recarga_assinatura.size():
		j.recarga_assinatura[n] = 0.0
	await _quadros(40)
	await _fotos_luta("prontas")

	# 2) Uma recarregando (mostra a carta que volta) e uma assinatura recarregando.
	_mao(mao, [acesa, null, apagada])
	mao.recarga[1] = 2.4
	mao.recarga_total[1] = 4.6
	mao.compra.append(outra)
	if j.recarga_assinatura.size() > 1:
		j.recarga_assinatura[1] = 3.2
		j.recarga_assinatura_total[1] = 6.0
	await _quadros(20)
	await _fotos_luta("recarga")

	# 2b) Monte vazio: o espaço não sabe qual carta volta (o descarte vai ser embaralhado).
	_mao(mao, [acesa, null, apagada])
	mao.recarga[1] = 1.6
	mao.recarga_total[1] = 4.6
	mao.compra.clear()
	mao.descarte.assign([outra])
	await _quadros(20)
	await _fotos_luta("embaralhando")

	# 3) Controle: rótulos LB/Y/RB e LT/L3.
	Entrada.dispositivo = Entrada.CONTROLE
	Entrada.dispositivo_mudou.emit(Entrada.CONTROLE)
	await _quadros(20)
	await _fotos_luta("controle")
	Entrada.dispositivo = Entrada.TECLADO_MOUSE
	Entrada.dispositivo_mudou.emit(Entrada.TECLADO_MOUSE)

	# 4) Bloqueada: o jogador atordoado.
	get_tree().paused = false
	_mao(mao, [acesa, apagada, outra])
	j.atordoar(30.0)
	await _quadros(2)
	get_tree().paused = true
	await _quadros(20)
	await _fotos_luta("bloqueada")
	get_tree().paused = false
	batalha.queue_free()
	await _quadros(5)


## Luta da Sala de Treino (Salão -> Sala de Treino -> Entrar), com a faixa de teclas e o log abertos.
func _treino() -> void:
	Fluxo.fades_zero = true
	var main: Node = (load("res://main.tscn") as PackedScene).instantiate()
	add_child(main)
	await Fluxo.cena_trocada
	await _quadros(20)
	var salao := Fluxo.cena() as Salao
	salao.fechar_camada()
	await _quadros(5)
	var tela := salao.abrir_treino()
	await _quadros(40)
	tela.entrar()
	await Fluxo.cena_trocada
	await _segundos(10.0)
	await _foto("carta-v2-treino-log-720.png")
	await _redimensionar(GRANDE)
	await _segundos(0.5)
	await _foto("carta-v2-treino-log-1080.png")
	await _redimensionar(BASE)


func _mao(mao: MaoCartas, cartas: Array) -> void:
	for n in cartas.size():
		mao.slots[n] = cartas[n]
		mao.recarga[n] = 0.0
		mao.recarga_total[n] = 1.0


func _sem_condicao() -> PoderDados:
	for p: PoderDados in Dados.catalogo.poderes:
		if p.condicao == null and (p.teleguiado > 0.0 or p.atordoamento > 0.0 or p.empurrao > 0.0):
			return p
	return Dados.catalogo.poderes[1]


## A luta em 720p (inteira e o recorte ampliado da mão) e em 1080p.
func _fotos_luta(nome: String) -> void:
	await _foto("carta-v2-luta-%s-720.png" % nome, true)
	await _redimensionar(GRANDE)
	await _foto("carta-v2-luta-%s-1080.png" % nome)
	await _redimensionar(BASE)


# ---------------------------------------------------------------------

func _redimensionar(tamanho: Vector2i) -> void:
	var janela := get_window()
	janela.borderless = tamanho != BASE
	janela.size = tamanho
	janela.position = Vector2i.ZERO if tamanho != BASE else Vector2i(60, 60)
	await _quadros(30)


## Salva a tela; com `recorte`, também a faixa da mão ampliada 2x (carta-v2-...-recorte.webp).
func _foto(nome: String, recorte := false) -> void:
	await RenderingServer.frame_post_draw
	var imagem := get_viewport().get_texture().get_image()
	imagem.save_webp(Captura.webp(_pasta.path_join(nome)), true, Captura.QUALIDADE)
	print("Captura: ", _pasta.path_join(nome), " ", imagem.get_size())
	if recorte:
		var k := float(imagem.get_width()) / 1920.0
		var r := Rect2i(Vector2i(REGIAO_MAO.position * k), Vector2i(REGIAO_MAO.size * k))
		var parte := imagem.get_region(r)
		parte.resize(r.size.x * 2, r.size.y * 2, Image.INTERPOLATE_NEAREST)
		parte.save_webp(Captura.webp(_pasta.path_join(nome.replace(".png", "-recorte.png"))), true, Captura.QUALIDADE)


func _quadros(n: int) -> void:
	for k in n:
		await get_tree().process_frame


func _segundos(s: float) -> void:
	await get_tree().create_timer(s).timeout
