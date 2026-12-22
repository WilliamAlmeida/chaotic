class_name TelaFinal
extends Control
## Tela "Campeão da Rede" (plano de finalização v1, F1): aparece uma vez, no Salão, depois da 1ª vitória sobre o
## último degrau da escada (RegrasFinal.deve_mostrar). Mostra as estatísticas do jogo (RegrasFinal.estatisticas) e os
## créditos; fechar (A no botão ou B) volta ao Salão em jogo livre. Camada do Fluxo (ADR-0004), operável só com o
## controle (Fluxo.GRUPO_FOCO + foco_inicial). Só mostra: quem abriu marca o final como visto ao receber `fechado`.
## À esquerda, a figura viva do último rival da escada (a Campeã; VistaDuelista, plano de finalização v1, G1), que
## aponta para o jogador ao abrir.

## O jogador fechou a tela.
signal fechado

## Cena desta tela.
const CENA := "res://cenas/ui/final/tela_final.tscn"
const TITULO := "CAMPEÃO DA REDE"
const SUBTITULO := "Você venceu os %d duelistas da escada. A Rede inteira conhece o seu nome."
const JOGO_LIVRE := "O jogo continua: revanches na Arena de Desafios e espécies que faltam na Região."
const TEXTO_BOTAO := "Voltar ao Salão"
## Créditos: [papel, quem].
const CREDITOS: Array = [
	["Criação e direção", "William Almeida"],
	["Desenvolvimento", "Claude (Anthropic), com o Claude Code Game Studios"],
	["Motor", "Godot Engine 4.7 (licença MIT)"],
	["Fontes (SIL Open Font License 1.1)", "Cinzel · Exo 2 · Rajdhani"],
	["Criaturas, arenas, sons e música", "feitos por código para este jogo"],
	["Obrigado", "por jogar Ecos de Aetheris!"],
]
## Faíscas douradas que sobem atrás do painel.
const FAISCAS := 36
## Entrada: o painel desce e aparece (s, px).
const DURACAO_ENTRADA := 0.6
const DESCIDA_ENTRADA := 40.0

var _botao: Button
var _painel: PanelContainer
var _centro: CenterContainer
var _subtitulo: Label
var _linhas: VBoxContainer
var _fundo: Control
var _fechou := false
## Figura viva do último rival (a Campeã).
var vista_campea: VistaDuelista
var _palco: Control
var _cor_campea := Tema.OURO
var _t := 0.0


func _ready() -> void:
	add_to_group(Fluxo.GRUPO_FOCO)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_montar()
	_entrar()
	if Som.tem(&"ui_carta_nova"):
		Som.tocar(&"ui_carta_nova")


func _process(delta: float) -> void:
	_t += delta
	_fundo.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		fechar()


## Preenche as estatísticas (dicionário de RegrasFinal.estatisticas).
func mostrar(estatisticas: Dictionary) -> void:
	_subtitulo.text = SUBTITULO % int(estatisticas.get(RegrasFinal.RIVAIS_TOTAL, 6))
	for filho in _linhas.get_children():
		_linhas.remove_child(filho)
		filho.queue_free()
	for l in RegrasFinal.linhas(estatisticas):
		_linhas.add_child(_linha_estatistica(l[0], l[1], l[2]))


## Fecha a tela (o mesmo que o botão ou o B). Emite `fechado` uma vez só.
func fechar() -> void:
	if _fechou:
		return
	_fechou = true
	fechado.emit()


## Texto das estatísticas à vista, uma linha por item ("Rivais vencidos: 6 de 6 (...)"; testes e capturas).
func texto_estatisticas() -> PackedStringArray:
	var lista: PackedStringArray = []
	for linha in _linhas.get_children():
		var partes: PackedStringArray = []
		for l in linha.find_children("*", "Label", true, false):
			partes.append((l as Label).text)
		lista.append(" | ".join(partes))
	return lista


## Texto dos créditos (testes).
func texto_creditos() -> String:
	var partes: PackedStringArray = []
	for c in CREDITOS:
		partes.append("%s: %s" % [c[0], c[1]])
	return "\n".join(partes)


## Botão que fecha (testes e capturas).
func botao() -> Button:
	return _botao


## Foco no botão (Fluxo.GRUPO_FOCO: o controle sem foco volta para cá).
func foco_inicial() -> void:
	if _botao != null:
		_botao.grab_focus()


func _montar() -> void:
	var veu := ColorRect.new()
	veu.color = Color(0.02, 0.03, 0.06, 0.86)
	veu.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(veu)
	_fundo = Control.new()
	_fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fundo.draw.connect(_desenhar_faiscas)
	add_child(_fundo)
	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(centro)
	_centro = centro
	_painel = PanelContainer.new()
	_painel.theme_type_variation = &"PainelOuro"
	_painel.custom_minimum_size = Vector2(1740, 0)
	centro.add_child(_painel)
	var margem := MarginContainer.new()
	for lado: String in ["left", "right"]:
		margem.add_theme_constant_override("margin_" + lado, 36)
	for lado: String in ["top", "bottom"]:
		margem.add_theme_constant_override("margin_" + lado, 26)
	_painel.add_child(margem)
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", 18)
	margem.add_child(col)

	col.add_child(_rotulo(TITULO, "titulo", 56, Tema.OURO_CLARO, HORIZONTAL_ALIGNMENT_CENTER))
	_subtitulo = _rotulo(SUBTITULO % 6, "texto", 24, Tema.TEXTO, HORIZONTAL_ALIGNMENT_CENTER)
	col.add_child(_subtitulo)
	col.add_child(_separador())

	var colunas := HBoxContainer.new()
	colunas.add_theme_constant_override(&"separation", 40)
	col.add_child(colunas)
	_montar_campea(colunas)
	var esquerda := VBoxContainer.new()
	esquerda.custom_minimum_size = Vector2(700, 0)
	esquerda.add_theme_constant_override(&"separation", 10)
	colunas.add_child(esquerda)
	esquerda.add_child(_rotulo("SUA JORNADA", "titulo", 26, Tema.OURO))
	_linhas = VBoxContainer.new()
	_linhas.add_theme_constant_override(&"separation", 12)
	esquerda.add_child(_linhas)

	var direita := VBoxContainer.new()
	direita.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	direita.add_theme_constant_override(&"separation", 10)
	colunas.add_child(direita)
	direita.add_child(_rotulo("CRÉDITOS", "titulo", 26, Tema.OURO))
	for c in CREDITOS:
		var bloco := VBoxContainer.new()
		bloco.add_theme_constant_override(&"separation", 0)
		bloco.add_child(_rotulo(c[0], "texto", 20, Tema.TEXTO_SUAVE))
		bloco.add_child(_rotulo(c[1], "texto_negrito", 24, Tema.TEXTO))
		direita.add_child(bloco)

	col.add_child(_separador())
	col.add_child(_rotulo(JOGO_LIVRE, "texto", 22, Tema.TEXTO_SUAVE, HORIZONTAL_ALIGNMENT_CENTER))
	var rodape := CenterContainer.new()
	col.add_child(rodape)
	_botao = Button.new()
	_botao.text = TEXTO_BOTAO
	# Momento de ouro do jogo: a mesma variação do "Continuar" da tela inicial e da Pausa. Largura folgada para a tag
	# (Esc/Enter são largas) ficar colada ao texto, longe da borda.
	_botao.theme_type_variation = &"BotaoOuro"
	_botao.add_theme_font_size_override(&"font_size", 26)
	_botao.custom_minimum_size = Vector2(460, 64)
	_botao.focus_mode = Control.FOCUS_ALL
	_botao.pressed.connect(fechar)
	rodape.add_child(_botao)
	GlifoBotao.no_botao(_botao, &"voltar")
	_botao.grab_focus.call_deferred()


## Palco com a figura viva do último rival da escada (a Campeã), na cor dela, ao lado das estatísticas.
func _montar_campea(colunas: HBoxContainer) -> void:
	var ordem := Dados.npcs_em_ordem()
	var campea := EscadaNpcs.ultimo(ordem)
	if campea == null or VisualDuelista.do_npc(campea) == null:
		return
	_cor_campea = VisualDuelista.cor_do_npc(campea, VisualDuelista.do_npc(campea))
	_palco = Control.new()
	_palco.custom_minimum_size = Vector2(270, 0)
	_palco.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_palco.clip_contents = true
	_palco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_palco.draw.connect(_desenhar_palco)
	colunas.add_child(_palco)
	vista_campea = VistaDuelista.new()
	vista_campea.set_anchors_preset(Control.PRESET_FULL_RECT)
	vista_campea.giro_graus = -18.0
	_palco.add_child(vista_campea)
	vista_campea.mostrar(campea)
	vista_campea.gesto.call_deferred()


func _desenhar_palco() -> void:
	var r := Rect2(Vector2.ZERO, _palco.size)
	var cor := _cor_campea
	_palco.draw_style_box(Tema.caixa(Tema.CARVAO, Color(0, 0, 0, 0), 0, 10), r)
	Tema.gradiente(_palco, r.grow(-2), Color(cor.darkened(0.35), 0.9), Color(cor.darkened(0.85), 0.95))
	var pe := Vector2(r.size.x * 0.5, r.size.y * 0.9)
	Tema.brilho_radial(_palco, pe, r.size.x * 0.6, Color(Tema.OURO, 0.45))
	_palco.draw_set_transform(pe, 0.0, Vector2(1.0, 0.22))
	_palco.draw_circle(Vector2.ZERO, r.size.x * 0.36, Color(0.03, 0.04, 0.07, 0.75), true, -1.0, true)
	_palco.draw_arc(Vector2.ZERO, r.size.x * 0.36, 0, TAU, 48, Tema.OURO, 3.0, true)
	_palco.draw_set_transform(Vector2.ZERO)
	var moldura := Tema.caixa(Color(0, 0, 0, 0), Tema.OURO, 2, 10)
	moldura.draw_center = false
	_palco.draw_style_box(moldura, r)


## Uma estatística: rótulo e detalhe à esquerda, valor grande à direita.
func _linha_estatistica(rotulo: String, valor: String, detalhe: String) -> Control:
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override(&"separation", 16)
	var textos := VBoxContainer.new()
	textos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	textos.add_theme_constant_override(&"separation", 0)
	textos.add_child(_rotulo(rotulo, "texto_negrito", 24, Tema.TEXTO))
	# Texto de apoio com 20 px (regra 9: nada abaixo de 18); sem "…": a coluna é larga para a linha inteira e, se
	# não couber, quebra em vez de cortar.
	var d := _rotulo(detalhe, "texto", 20, Tema.TEXTO_SUAVE)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.custom_minimum_size = Vector2(500, 0)
	textos.add_child(d)
	linha.add_child(textos)
	var v := _rotulo(valor, "numero", 40, Tema.OURO_CLARO, HORIZONTAL_ALIGNMENT_RIGHT)
	v.custom_minimum_size = Vector2(170, 0)
	linha.add_child(v)
	return linha


func _separador() -> Control:
	var s := ColorRect.new()
	s.color = Color(Tema.OURO, 0.45)
	s.custom_minimum_size = Vector2(0, 2)
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return s


## O painel desce e aparece (anima o CenterContainer: a posição do painel é do contêiner).
func _entrar() -> void:
	_centro.modulate.a = 0.0
	_centro.position.y = -DESCIDA_ENTRADA
	var tw := create_tween().set_parallel()
	tw.tween_property(_centro, ^"modulate:a", 1.0, DURACAO_ENTRADA)
	tw.tween_property(_centro, ^"position:y", 0.0, DURACAO_ENTRADA).set_trans(Tween.TRANS_CUBIC) \
		.set_ease(Tween.EASE_OUT)


## Faíscas douradas subindo devagar (posições derivadas do índice e do tempo: sem sorteio).
func _desenhar_faiscas() -> void:
	var tam := _fundo.size
	if tam.x <= 0.0:
		return
	for i in FAISCAS:
		var semente := float(i) * 12.9898
		var x := fposmod(sin(semente) * 43758.5453, 1.0) * tam.x
		var vel := 30.0 + fposmod(semente * 7.0, 40.0)
		var y := tam.y - fposmod(_t * vel + float(i) * 97.0, tam.y + 40.0) + 20.0
		var alfa := 0.25 + 0.35 * (0.5 + 0.5 * sin(_t * 2.0 + float(i)))
		var raio := 1.5 + fposmod(float(i) * 0.37, 2.0)
		_fundo.draw_circle(Vector2(x + sin(_t + float(i)) * 12.0, y), raio, Color(Tema.OURO_CLARO, alfa))


static func _rotulo(texto: String, fonte: String, tamanho: int, cor: Color,
		alinhamento := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = texto
	l.horizontal_alignment = alinhamento
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_override(&"font", Tema.fonte(fonte))
	l.add_theme_font_size_override(&"font_size", tamanho)
	l.add_theme_color_override(&"font_color", cor)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l
