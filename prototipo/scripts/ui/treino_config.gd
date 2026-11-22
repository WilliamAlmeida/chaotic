class_name TreinoConfig
extends Control
## Tela de configuração da Sala de Treino (camada aberta pela estação Treino do Salão ou por F2). Listas simples,
## montadas em código, fonte de 18–20 px na base 1920×1080. Ignora a coleção: qualquer monstro, poder e Local.
## Emite entrar_pedido (a raiz monta a partida) ou bestiario_pedido (Criatura no mundo).

signal entrar_pedido(cfg: ConfigTreino)
signal bestiario_pedido(especie_id: StringName)
signal fechar_pedido

## Últimas escolhas (a tela reabre com elas, inclusive pelo "Voltar à configuração" da Pausa).
static var ultima: ConfigTreino

## Escolhas atuais.
var config: ConfigTreino

var _aj: AjustesFluxo
var _monstros: Array[MonstroDados] = []
var _poderes: Array[PoderDados] = []
var _locais: Array[LocalDados] = []
var _com_assinatura: Array[MonstroDados] = []

var _lista_monstro: ItemList
var _lista_oponente: ItemList
var _lista_deck: ItemList
var _rotulo_deck: Label
var _rotulo_assinaturas: Label
var _trocar: CheckBox
var _opcao_e: OptionButton
var _opcao_f: OptionButton
var _opcao_local: OptionButton
var _opcao_comportamento: OptionButton
var _energia: CheckBox
var _recargas: CheckBox
var _lenta: CheckBox
var _lista_criatura: ItemList
var _motivo: Label
var _entrar: Button


func _init() -> void:
	name = "TreinoConfig"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP


func _ready() -> void:
	_aj = Dados.ajustes(&"fluxo") as AjustesFluxo
	_monstros.assign(Dados.catalogo.monstros)
	_poderes.assign(Dados.catalogo.poderes)
	_poderes.sort_custom(func(a: PoderDados, b: PoderDados) -> bool: return a.nome < b.nome)
	_locais.assign(Dados.catalogo.locais)
	for m in _monstros:
		if not m.poderes_assinatura.is_empty():
			_com_assinatura.append(m)
	theme = _tema()
	_montar()
	if config == null:
		abrir(ultima)


## Mostra as escolhas de `anterior` (cópia) ou as padrão.
func abrir(anterior: ConfigTreino) -> void:
	config = anterior.duplicate() as ConfigTreino if anterior != null else padrao()
	if is_node_ready():
		_atualizar_widgets()


## Escolhas padrão: o Fumarel (ou o 1º) contra o 2º monstro, deck sugerido (3 a 8), Local Central, boneco parado.
func padrao() -> ConfigTreino:
	var c := ConfigTreino.new()
	var aj: AjustesFluxo = _aj if _aj else Dados.ajustes(&"fluxo") as AjustesFluxo
	var monstros: Array = Dados.catalogo.monstros
	var m: MonstroDados = Dados.monstro(&"fumarel") if Dados.monstro(&"fumarel") else monstros[0] as MonstroDados
	c.monstro_id = StringName(m.id)
	var outro: MonstroDados = monstros[1] as MonstroDados if monstros.size() > 1 and monstros[0] == m else monstros[0] as MonstroDados
	c.oponente_id = StringName(outro.id)
	for p: PoderDados in Dados.deck_sugerido(m):
		if c.deck_ids.size() < aj.deck_treino_max:
			c.deck_ids.append(StringName(p.id))
	for p: PoderDados in Dados.catalogo.poderes:
		if c.deck_ids.size() >= aj.deck_treino_min:
			break
		if not c.deck_ids.has(StringName(p.id)):
			c.deck_ids.append(StringName(p.id))
	var central: LocalDados = Dados.local(&"central_da_rede")
	c.local_id = StringName(central.id if central else (Dados.catalogo.locais[0] as LocalDados).id)
	c.especie_mundo_id = c.monstro_id if not m.poderes_assinatura.is_empty() else &""
	return c


## Motivo de não poder entrar ("" = pode).
func motivo() -> String:
	return config.validar(_aj)


## Botão Entrar: valida e pede a luta de treino. false se inválida.
func entrar() -> bool:
	var m := motivo()
	_motivo.text = m
	if m != "":
		return false
	ultima = config.duplicate() as ConfigTreino
	entrar_pedido.emit(config.duplicate() as ConfigTreino)
	return true


## Botão "Criatura no mundo": pede o bestiário da espécie escolhida. false se nenhuma.
func abrir_bestiario() -> bool:
	var m: MonstroDados = Dados.monstro(config.especie_mundo_id)
	if m == null or m.poderes_assinatura.is_empty():
		_motivo.text = "Escolha uma criatura com poderes-assinatura."
		return false
	ultima = config.duplicate() as ConfigTreino
	bestiario_pedido.emit(config.especie_mundo_id)
	return true


# ---------------------------------------------------------------------
# Montagem
# ---------------------------------------------------------------------

func _tema() -> Theme:
	var t := Theme.new()
	t.default_font_size = 20
	for tipo: StringName in [&"Label", &"Button", &"CheckBox", &"OptionButton", &"ItemList", &"PopupMenu"]:
		t.set_font_size(&"font_size", tipo, 20)
	t.set_constant(&"v_separation", &"ItemList", 6)
	return t


func _montar() -> void:
	var fundo := ColorRect.new()
	fundo.color = Color(0.04, 0.06, 0.09, 0.97)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)
	var margem := MarginContainer.new()
	margem.set_anchors_preset(Control.PRESET_FULL_RECT)
	for lado: String in ["left", "right", "top", "bottom"]:
		margem.add_theme_constant_override("margin_" + lado, 40)
	add_child(margem)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override(&"separation", 16)
	margem.add_child(vbox)

	var titulo := Label.new()
	titulo.text = "Sala de Treino"
	titulo.add_theme_font_size_override(&"font_size", 40)
	titulo.add_theme_color_override(&"font_color", Color("#ffe3a0"))
	vbox.add_child(titulo)
	var sub := Label.new()
	sub.text = "Teste qualquer monstro, poder e Local. Nada aqui vale vitória nem muda a coleção."
	sub.add_theme_color_override(&"font_color", Color("#a9b4c4"))
	vbox.add_child(sub)

	var colunas := HBoxContainer.new()
	colunas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	colunas.add_theme_constant_override(&"separation", 28)
	vbox.add_child(colunas)

	# Coluna 1: os monstros.
	var c1 := _coluna(colunas, 340)
	_titulo(c1, "Seu monstro")
	_lista_monstro = _lista(c1, _nomes_monstros(_monstros))
	_lista_monstro.item_selected.connect(_ao_monstro)
	_titulo(c1, "Oponente")
	_lista_oponente = _lista(c1, _nomes_monstros(_monstros))
	_lista_oponente.item_selected.connect(_ao_oponente)

	# Coluna 2: o deck.
	var c2 := _coluna(colunas, 470)
	_rotulo_deck = _titulo(c2, "Deck")
	var nomes: Array[String] = []
	for p in _poderes:
		nomes.append("%s   (%s · dano %d)" % [p.nome, p.arquetipo, roundi(p.dano_base)])
	_lista_deck = _lista(c2, nomes)
	_lista_deck.select_mode = ItemList.SELECT_TOGGLE
	_lista_deck.multi_selected.connect(_ao_deck)
	var botoes_deck := HBoxContainer.new()
	c2.add_child(botoes_deck)
	_botao(botoes_deck, "Sugerido", _ao_sugerido)
	_botao(botoes_deck, "Limpar", _ao_limpar)

	# Coluna 3: assinaturas, Local, oponente e interruptores.
	var c3 := _coluna(colunas, 430)
	_titulo(c3, "Assinaturas (E / F)")
	_rotulo_assinaturas = Label.new()
	_rotulo_assinaturas.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_rotulo_assinaturas.add_theme_color_override(&"font_color", Color("#a9b4c4"))
	c3.add_child(_rotulo_assinaturas)
	_trocar = _caixa(c3, "Trocar as assinaturas por:", _ao_trocar)
	var nomes_poder: Array[String] = ["(nenhuma)"]
	for p in _poderes:
		nomes_poder.append(p.nome)
	_opcao_e = _opcao(c3, nomes_poder, _ao_assinatura.bind(0))
	_opcao_f = _opcao(c3, nomes_poder, _ao_assinatura.bind(1))
	_titulo(c3, "Local")
	var nomes_local: Array[String] = []
	for l in _locais:
		nomes_local.append(l.nome)
	_opcao_local = _opcao(c3, nomes_local, _ao_local)
	_titulo(c3, "Oponente faz")
	_opcao_comportamento = _opcao(c3, ConfigTreino.NOMES_COMPORTAMENTO, _ao_comportamento)
	_titulo(c3, "Interruptores")
	_energia = _caixa(c3, "Energia infinita (os dois)", _ao_energia)
	_recargas = _caixa(c3, "Recargas instantâneas", _ao_recargas)
	_lenta = _caixa(c3, "Câmera lenta (0,5×)", _ao_lenta)

	# Coluna 4: criatura no mundo.
	var c4 := _coluna(colunas, 360)
	_titulo(c4, "Criatura no mundo")
	var dica := Label.new()
	dica.text = "Sala cinza com a criatura: 1 e 2 forçam os poderes; o scan não entra na coleção."
	dica.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dica.add_theme_color_override(&"font_color", Color("#a9b4c4"))
	c4.add_child(dica)
	_lista_criatura = _lista(c4, _nomes_monstros(_com_assinatura))
	_lista_criatura.item_selected.connect(_ao_criatura)
	_botao(c4, "Abrir criatura no mundo", func() -> void: abrir_bestiario())

	# Rodapé.
	var rodape := HBoxContainer.new()
	rodape.add_theme_constant_override(&"separation", 20)
	vbox.add_child(rodape)
	_motivo = Label.new()
	_motivo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_motivo.add_theme_color_override(&"font_color", Color("#ff8a6b"))
	rodape.add_child(_motivo)
	_botao(rodape, "Fechar", fechar_pedido.emit)
	_entrar = _botao(rodape, "Entrar", func() -> void: entrar())
	_entrar.custom_minimum_size = Vector2(220, 56)
	if config != null:
		_atualizar_widgets()


func _coluna(pai: Control, largura: float) -> VBoxContainer:
	var c := VBoxContainer.new()
	c.custom_minimum_size.x = largura
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.add_theme_constant_override(&"separation", 8)
	pai.add_child(c)
	return c


func _titulo(pai: Control, texto: String) -> Label:
	var l := Label.new()
	l.text = texto
	l.add_theme_font_size_override(&"font_size", 24)
	l.add_theme_color_override(&"font_color", Color("#e8b75a"))
	pai.add_child(l)
	return l


func _lista(pai: Control, nomes: Array[String]) -> ItemList:
	var lista := ItemList.new()
	lista.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lista.custom_minimum_size.y = 160
	for n in nomes:
		lista.add_item(n)
	pai.add_child(lista)
	return lista


func _opcao(pai: Control, nomes: Array[String], ao_mudar: Callable) -> OptionButton:
	var o := OptionButton.new()
	for n in nomes:
		o.add_item(n)
	o.item_selected.connect(ao_mudar)
	pai.add_child(o)
	return o


func _caixa(pai: Control, texto: String, ao_mudar: Callable) -> CheckBox:
	var c := CheckBox.new()
	c.text = texto
	c.toggled.connect(ao_mudar)
	pai.add_child(c)
	return c


func _botao(pai: Control, texto: String, ao_apertar: Callable) -> Button:
	var b := Button.new()
	b.text = texto
	b.custom_minimum_size.y = 48
	b.pressed.connect(ao_apertar)
	pai.add_child(b)
	return b


func _nomes_monstros(lista: Array[MonstroDados]) -> Array[String]:
	var nomes: Array[String] = []
	for m in lista:
		nomes.append("%s   (%s)" % [m.nome, ", ".join(m.elementos)])
	return nomes


# Mudanças vindas dos widgets (select(), selected e set_pressed_no_signal não emitem sinal).

func _ao_monstro(i: int) -> void:
	config.monstro_id = StringName(_monstros[i].id)
	_atualizar_widgets()


func _ao_oponente(i: int) -> void:
	config.oponente_id = StringName(_monstros[i].id)
	_atualizar_widgets()


func _ao_deck(i: int, marcado: bool) -> void:
	var id := StringName(_poderes[i].id)
	if marcado and not config.deck_ids.has(id):
		config.deck_ids.append(id)
	elif not marcado:
		config.deck_ids.erase(id)
	_atualizar_widgets()


func _ao_sugerido() -> void:
	config.deck_ids.clear()
	for p: PoderDados in Dados.deck_sugerido(Dados.monstro(config.monstro_id)):
		if config.deck_ids.size() < _aj.deck_treino_max:
			config.deck_ids.append(StringName(p.id))
	_atualizar_widgets()


func _ao_limpar() -> void:
	config.deck_ids.clear()
	_atualizar_widgets()


func _ao_trocar(v: bool) -> void:
	config.trocar_assinaturas = v
	_atualizar_widgets()


func _ao_assinatura(i: int, vaga: int) -> void:
	config.assinatura_ids[vaga] = &"" if i == 0 else StringName(_poderes[i - 1].id)
	_atualizar_widgets()


func _ao_local(i: int) -> void:
	config.local_id = StringName(_locais[i].id)
	_atualizar_widgets()


func _ao_comportamento(i: int) -> void:
	config.comportamento = i as ConfigTreino.Comportamento
	_atualizar_widgets()


func _ao_energia(v: bool) -> void:
	config.energia_infinita = v
	_atualizar_widgets()


func _ao_recargas(v: bool) -> void:
	config.recargas_instantaneas = v
	_atualizar_widgets()


func _ao_lenta(v: bool) -> void:
	config.camera_lenta = v
	_atualizar_widgets()


func _ao_criatura(i: int) -> void:
	config.especie_mundo_id = StringName(_com_assinatura[i].id)
	_atualizar_widgets()


func _atualizar_widgets() -> void:
	_selecionar(_lista_monstro, _monstros.find(Dados.monstro(config.monstro_id)))
	_selecionar(_lista_oponente, _monstros.find(Dados.monstro(config.oponente_id)))
	_selecionar(_lista_criatura, _com_assinatura.find(Dados.monstro(config.especie_mundo_id)))
	_lista_deck.deselect_all()
	for i in _poderes.size():
		if config.deck_ids.has(StringName(_poderes[i].id)):
			_lista_deck.select(i, false)
	_rotulo_deck.text = "Deck: %d de %d a %d poderes" % [config.deck_ids.size(), _aj.deck_treino_min,
		_aj.deck_treino_max]
	var m: MonstroDados = Dados.monstro(config.monstro_id)
	var nomes: Array[String] = []
	if m != null:
		for p: PoderDados in m.poderes_assinatura.slice(0, 2):
			nomes.append(p.nome)
	_rotulo_assinaturas.text = "Da espécie: %s" % (" / ".join(nomes) if not nomes.is_empty() else "nenhuma")
	_trocar.set_pressed_no_signal(config.trocar_assinaturas)
	_opcao_e.disabled = not config.trocar_assinaturas
	_opcao_f.disabled = not config.trocar_assinaturas
	_opcao_e.selected = _poderes.find(Dados.poder(config.assinatura_ids[0])) + 1
	_opcao_f.selected = _poderes.find(Dados.poder(config.assinatura_ids[1])) + 1
	_opcao_local.selected = _locais.find(Dados.local(config.local_id))
	_opcao_comportamento.selected = int(config.comportamento)
	_energia.set_pressed_no_signal(config.energia_infinita)
	_recargas.set_pressed_no_signal(config.recargas_instantaneas)
	_lenta.set_pressed_no_signal(config.camera_lenta)
	for caixa: CheckBox in [_trocar, _energia, _recargas, _lenta]:
		_marcar(caixa)
	_motivo.text = motivo()
	_entrar.disabled = _motivo.text != ""


## Prefixo [X]/[  ] no texto: o tema do projeto desenha a CheckBox como botão, sem a marca visível.
func _marcar(caixa: CheckBox) -> void:
	var base: String = caixa.text.substr(5) if caixa.text.begins_with("[") else caixa.text
	caixa.text = ("[X]  " if caixa.button_pressed else "[  ] ") + base


func _selecionar(lista: ItemList, i: int) -> void:
	if i >= 0:
		lista.select(i)
		lista.ensure_current_is_visible()
	else:
		lista.deselect_all()
