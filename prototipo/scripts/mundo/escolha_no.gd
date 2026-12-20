class_name EscolhaNo
extends Control
## Escolha do Nó da Rede no mundo de Teralume (tempo-e-clima.md, regra 4 e UI Requirements; fluxo-de-cenas.md):
## "Voltar ao Salão", "Descansar até o próximo período" (com a previsão dos climas da região, já com a não
## repetição) e "Cancelar". Camada de interface aberta pelo MundoTeralume (via Fluxo quando há moldura), navegável
## por teclado e controle com as ações padrão de UI (ui_up/ui_down/ui_accept/ui_cancel): nenhuma ação nova.
## O momento atual e a previsão aparecem com os ícones de período, clima e região (playtest 2026-12-19): o
## momento numa faixa de três selos e a previsão em cartões por clima, com o mais provável destacado.

## O jogador escolheu: &"salao", &"descansar" ou &"cancelar".
signal escolhido(acao: StringName)

const SALAO: StringName = &"salao"
const DESCANSAR: StringName = &"descansar"
const CANCELAR: StringName = &"cancelar"
const LARGURA := 680.0
const COR_PREVISAO := Color(0.7, 0.93, 1.0)

var _painel: PanelContainer
var _icone_regiao: Icone
var _titulo: Label
var _agora: HBoxContainer
var _rotulo_proximo: HBoxContainer
var _previsao: HBoxContainer
var _texto_previsao := ""
var _botoes: Array[Button] = []
var _fechada := false


func _ready() -> void:
	add_to_group(Fluxo.GRUPO_FOCO)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_montar()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		escolher(CANCELAR)


## Preenche a tela: nome do Nó, momento agora (período, clima e região) e previsão do próximo período
## ({clima: chance}). `id_regiao` escolhe o ícone e a cor da região (vazio = marcador genérico).
func mostrar(nome_no: String, regiao: String, periodo: StringName, clima: StringName, proximo: StringName,
		previsao: Dictionary, id_regiao: StringName = &"") -> void:
	if _titulo == null:
		_montar()
	_titulo.text = nome_no
	var dados_regiao := Dados.regiao(id_regiao) if id_regiao != &"" else null
	var id_icone := StringName("regiao_%s" % id_regiao)
	_icone_regiao.id = id_icone if DesenhosIcone.existe(id_icone) else &"regiao"
	_icone_regiao.tinta = dados_regiao.cor_destaque if dados_regiao != null else Color(0, 0, 0, 0)

	_limpar(_agora)
	_agora.add_child(_selo(IconeTempo.periodo(periodo, 30), RegrasTempo.NOMES_PERIODO.get(periodo, String(periodo))))
	_agora.add_child(_selo(IconeTempo.clima(clima, 30),
			String(RegrasTempo.NOMES_CLIMA.get(clima, String(clima))).capitalize()))
	var icone := Icone.criar(_icone_regiao.id, 28)
	icone.tinta = _icone_regiao.tinta
	icone.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_agora.add_child(_selo(icone, regiao))

	var nome_proximo := String(RegrasTempo.NOMES_PERIODO.get(proximo, String(proximo)))
	_limpar(_rotulo_proximo)
	_rotulo_proximo.add_child(_rotulo("PRÓXIMO PERÍODO", 16, Tema.TEXTO_SUAVE, "texto_negrito"))
	_rotulo_proximo.add_child(IconeTempo.periodo(proximo, 26))
	_rotulo_proximo.add_child(_rotulo(nome_proximo, 20, COR_PREVISAO, "texto_negrito"))

	_limpar(_previsao)
	var partes := PackedStringArray()
	var mais_provavel := 0.0
	for c: StringName in RegrasTempo.CLIMAS:
		if previsao.has(c):
			mais_provavel = maxf(mais_provavel, float(previsao[c]))
	for c: StringName in RegrasTempo.CLIMAS:
		if not previsao.has(c):
			continue
		var chance := int(roundf(float(previsao[c]) * 100.0))
		var nome_clima := String(RegrasTempo.NOMES_CLIMA.get(c, String(c)))
		partes.append("%s %d%%" % [nome_clima, chance])
		_previsao.add_child(_cartao_clima(c, nome_clima, chance, is_equal_approx(float(previsao[c]), mais_provavel)))
	_previsao.visible = not partes.is_empty()
	_texto_previsao = "Próximo período: %s  —  %s" % [nome_proximo, "  ·  ".join(partes)]
	_botoes[1].text = "Descansar até %s" % nome_proximo.to_lower() if proximo != &"" else "Descansar"
	_botoes[0].grab_focus()


## Textos dos botões, na ordem (testes).
func opcoes() -> PackedStringArray:
	var r := PackedStringArray()
	for b: Button in _botoes:
		r.append(b.text)
	return r


## Texto da previsão (testes e capturas).
func texto_previsao() -> String:
	return _texto_previsao


## Escolhe uma opção (os botões chamam; testes também). Só a primeira escolha vale.
func escolher(acao: StringName) -> void:
	if _fechada:
		return
	_fechada = true
	escolhido.emit(acao)


func _montar() -> void:
	if _painel != null:
		return
	var fundo := ColorRect.new()
	fundo.color = Color(0.02, 0.03, 0.06, 0.5)
	fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fundo)
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_painel = PanelContainer.new()
	_painel.add_theme_stylebox_override(&"panel", Tema.caixa(Color(Tema.CARVAO, 0.96), Tema.OURO, 2, 14,
			Color(0.3, 0.85, 1.0, 0.25), 16))
	add_child(_painel)
	_painel.custom_minimum_size = Vector2(LARGURA, 0)
	for lado: String in ["left", "right", "top", "bottom"]:
		_painel.set("anchor_" + lado, 0.5)
		_painel.set("offset_" + lado, 0.0)
	_painel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_painel.grow_vertical = Control.GROW_DIRECTION_BOTH
	var margem := MarginContainer.new()
	for lado: String in ["left", "right"]:
		margem.add_theme_constant_override("margin_" + lado, 26)
	margem.add_theme_constant_override(&"margin_top", 20)
	margem.add_theme_constant_override(&"margin_bottom", 18)
	_painel.add_child(margem)
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override(&"separation", 10)
	margem.add_child(coluna)

	# Cabeçalho: rótulo do Portal e, embaixo, o ícone da região ao lado do nome do Nó.
	coluna.add_child(_rotulo("PORTAL DA REDE", 16, Tema.OURO, "texto_negrito"))
	var cabecalho := HBoxContainer.new()
	cabecalho.alignment = BoxContainer.ALIGNMENT_CENTER
	cabecalho.add_theme_constant_override(&"separation", 14)
	coluna.add_child(cabecalho)
	_icone_regiao = Icone.criar(&"regiao", 38)
	_icone_regiao.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cabecalho.add_child(_icone_regiao)
	_titulo = _rotulo("", 36, Tema.TEXTO, "titulo")
	cabecalho.add_child(_titulo)
	coluna.add_child(_filete())

	# Agora: três selos (período, clima, região).
	_agora = HBoxContainer.new()
	_agora.alignment = BoxContainer.ALIGNMENT_CENTER
	_agora.add_theme_constant_override(&"separation", 12)
	coluna.add_child(_agora)

	# Próximo período: título com o ícone e os cartões de clima com a chance.
	var caixa_previsao := PanelContainer.new()
	var estilo := Tema.caixa(Color(0.06, 0.13, 0.19, 0.9), Color(COR_PREVISAO, 0.35), 1, 10).duplicate() as StyleBoxFlat
	estilo.content_margin_left = 14
	estilo.content_margin_right = 14
	estilo.content_margin_top = 10
	estilo.content_margin_bottom = 12
	caixa_previsao.add_theme_stylebox_override(&"panel", estilo)
	coluna.add_child(caixa_previsao)
	var coluna_previsao := VBoxContainer.new()
	coluna_previsao.add_theme_constant_override(&"separation", 10)
	caixa_previsao.add_child(coluna_previsao)
	_rotulo_proximo = HBoxContainer.new()
	_rotulo_proximo.alignment = BoxContainer.ALIGNMENT_CENTER
	_rotulo_proximo.add_theme_constant_override(&"separation", 10)
	coluna_previsao.add_child(_rotulo_proximo)
	_previsao = HBoxContainer.new()
	_previsao.alignment = BoxContainer.ALIGNMENT_CENTER
	_previsao.add_theme_constant_override(&"separation", 12)
	coluna_previsao.add_child(_previsao)

	var espaco := Control.new()
	espaco.custom_minimum_size = Vector2(0, 4)
	coluna.add_child(espaco)
	for trio: Array in [[SALAO, "Voltar ao Salão", &"salao"], [DESCANSAR, "Descansar até o próximo período", &"descansar"],
			[CANCELAR, "Cancelar", &"fechar"]]:
		var b := Button.new()
		b.text = String(trio[1])
		b.custom_minimum_size = Vector2(0, 48)
		b.add_theme_font_size_override(&"font_size", 22)
		var fb := Tema.fonte("texto_negrito")
		if fb != null:
			b.add_theme_font_override(&"font", fb)
		b.add_theme_stylebox_override(&"normal", Tema.caixa(Color(Tema.PAINEL, 0.95), Color(Tema.MEDIO, 1.0), 1, 8))
		b.add_theme_stylebox_override(&"hover", Tema.caixa(Color(Tema.MEDIO, 0.95), Tema.OURO, 2, 8))
		b.add_theme_stylebox_override(&"focus", Tema.caixa(Color(Tema.MEDIO, 0.95), Tema.OURO_CLARO, 2, 8))
		b.add_theme_stylebox_override(&"pressed", Tema.caixa(Color(Tema.OURO_ESCURO, 0.95), Tema.OURO_CLARO, 2, 8))
		var acao: StringName = trio[0]
		b.pressed.connect(func() -> void: escolher(acao))
		coluna.add_child(b)
		Icone.no_botao(b, trio[2])
		_botoes.append(b)
	var espaco_dicas := Control.new()
	espaco_dicas.custom_minimum_size = Vector2(0, 2)
	coluna.add_child(espaco_dicas)
	coluna.add_child(BarraGlifos.criar([[&"confirmar", "Escolher"], [&"voltar", "Cancelar"]]))
	for i: int in _botoes.size():
		# Caminho relativo: vale também quando mostrar() monta a camada antes de ela entrar na árvore.
		var b := _botoes[i]
		b.focus_neighbor_top = b.get_path_to(_botoes[(i - 1 + _botoes.size()) % _botoes.size()])
		b.focus_neighbor_bottom = b.get_path_to(_botoes[(i + 1) % _botoes.size()])
		b.focus_neighbor_left = b.get_path_to(b)
		b.focus_neighbor_right = b.get_path_to(b)


## Selo do momento atual: ícone e texto numa pílula escura.
func _selo(icone: Control, texto: String) -> PanelContainer:
	var selo := PanelContainer.new()
	var estilo := Tema.caixa(Color(Tema.PAINEL, 0.9), Color(Tema.MEDIO, 1.0), 1, 18).duplicate() as StyleBoxFlat
	estilo.content_margin_left = 10
	estilo.content_margin_right = 16
	estilo.content_margin_top = 5
	estilo.content_margin_bottom = 5
	selo.add_theme_stylebox_override(&"panel", estilo)
	selo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override(&"separation", 8)
	linha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	selo.add_child(linha)
	linha.add_child(icone)
	linha.add_child(_rotulo(texto, 19, Tema.TEXTO, "texto_negrito"))
	return selo


## Cartão de um clima da previsão: ícone, chance e nome. O mais provável ganha borda e chance em destaque.
func _cartao_clima(clima: StringName, nome: String, chance: int, destaque: bool) -> PanelContainer:
	var cartao := PanelContainer.new()
	var borda := COR_PREVISAO if destaque else Color(Tema.MEDIO, 0.9)
	var estilo := Tema.caixa(Color(0.09, 0.17, 0.24, 1.0) if destaque else Color(0.07, 0.11, 0.16, 1.0), borda,
			2 if destaque else 1, 10).duplicate() as StyleBoxFlat
	estilo.content_margin_left = 12
	estilo.content_margin_right = 12
	estilo.content_margin_top = 8
	estilo.content_margin_bottom = 8
	cartao.add_theme_stylebox_override(&"panel", estilo)
	cartao.custom_minimum_size = Vector2(120, 0)
	cartao.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var linha := HBoxContainer.new()
	linha.alignment = BoxContainer.ALIGNMENT_CENTER
	linha.add_theme_constant_override(&"separation", 10)
	linha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cartao.add_child(linha)
	linha.add_child(IconeTempo.clima(clima, 34))
	var textos := VBoxContainer.new()
	textos.add_theme_constant_override(&"separation", -4)
	textos.mouse_filter = Control.MOUSE_FILTER_IGNORE
	linha.add_child(textos)
	var porcentagem := _rotulo("%d%%" % chance, 24, COR_PREVISAO if destaque else Tema.TEXTO, "texto_negrito")
	porcentagem.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	textos.add_child(porcentagem)
	var rotulo := _rotulo(nome.capitalize(), 16, Tema.TEXTO_SUAVE, "texto")
	rotulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	textos.add_child(rotulo)
	return cartao


## Filete dourado com losango no meio, separando o cabeçalho.
func _filete() -> Control:
	var f := Control.new()
	f.custom_minimum_size = Vector2(0, 12)
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	f.draw.connect(func() -> void:
		var c := f.size / 2.0
		var meia := minf(220.0, f.size.x * 0.35)
		f.draw_line(Vector2(c.x - meia, c.y), Vector2(c.x + meia, c.y), Color(Tema.OURO, 0.7), 2.0, true)
		f.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -5), c + Vector2(5, 0), c + Vector2(0, 5),
				c + Vector2(-5, 0)]), Tema.OURO))
	return f


static func _limpar(no: Node) -> void:
	for filho in no.get_children():
		no.remove_child(filho)
		filho.queue_free()


func _rotulo(texto: String, tamanho: int, cor: Color, fonte := "texto") -> Label:
	var l := Label.new()
	l.text = texto
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var f := Tema.fonte(fonte)
	if f != null:
		l.add_theme_font_override(&"font", f)
	l.add_theme_font_size_override(&"font_size", tamanho)
	l.add_theme_color_override(&"font_color", cor)
	return l


## Foco no primeiro botão (Fluxo.GRUPO_FOCO).
func foco_inicial() -> void:
	if not _botoes.is_empty():
		_botoes[0].grab_focus()
