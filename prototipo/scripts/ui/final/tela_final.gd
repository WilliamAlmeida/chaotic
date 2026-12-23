class_name TelaFinal
extends Control
## Tela "Campeão da Rede" (plano de finalização v1, F1): aparece uma vez, no Salão, depois da 1ª vitória sobre o
## último degrau da escada (RegrasFinal.deve_mostrar). Em tela cheia (docs/gui-conceito/telas-novas/final.webp,
## 2026-12-22): à direita, em 3D, o explorador coroado no pódio com a criatura da Formação e os seis rivais atrás
## (PalcoCampeao), com raios de luz e confetes; à esquerda, os números da jornada (RegrasFinal.estatisticas), que
## entram um de cada vez. "Créditos" troca os números pelos créditos, e o mesmo botão volta.
## Fechar (Voltar ao Salão ou B) volta ao Salão em jogo livre; nos créditos, B volta aos números. Camada do Fluxo
## (ADR-0004), operável só com o controle (Fluxo.GRUPO_FOCO + foco_inicial). Só mostra: quem abriu marca o final como
## visto ao receber `fechado`.

## O jogador fechou a tela.
signal fechado

## Cena desta tela.
const CENA := "res://cenas/ui/final/tela_final.tscn"
const ARENA := &"patio_primeiro_eco"
## Créditos: [papel, quem].
const CREDITOS: Array = [
	["Criação e direção", "William Almeida"],
	["Desenvolvimento", "Claude (Anthropic), com o Claude Code Game Studios"],
	["Motor", "Godot Engine 4.7 (licença MIT)"],
	["Fontes (SIL Open Font License 1.1)", "Cinzel · Exo 2 · Rajdhani"],
	["Criaturas, arenas, sons e música", "feitos por código para este jogo"],
	["Vozes", "geradas com Fish Audio e Deepgram"],
	["Obrigado", "por jogar Ecos de Aetheris!"],
]
const TEXTO_CREDITOS := "Créditos"
const TEXTO_JORNADA := "Sua jornada"
const CORES_CONFETE: Array[Color] = [Color("#e8b75a"), Color("#d9452b"), Color("#3aa0e0"), Color("#f4efe6"),
	Color("#4fd27a")]
## Entrada dos números: cada um desliza da esquerda, um pouco depois do de cima.
const ESPERA_LINHAS := 0.5
const ATRASO_LINHA := 0.22
const DURACAO_LINHA := 0.4

var _fechou := false

@onready var _voltar: Button = %Voltar
@onready var _ver_creditos: Button = %VerCreditos
@onready var _linhas: VBoxContainer = %Linhas
@onready var _creditos: VBoxContainer = %Creditos


func _ready() -> void:
	add_to_group(Fluxo.GRUPO_FOCO)
	_voltar.pressed.connect(fechar)
	_ver_creditos.pressed.connect(func() -> void: mostrar_creditos(not _creditos.visible))
	_voltar.add_theme_stylebox_override(&"focus", ConstrutorTema.foco_moldura("botao_ouro", TelaResultado.FOCO_OURO))
	for b: Button in [_voltar, _ver_creditos]:
		GlifoBotao.no_foco(b)
	for c in CREDITOS:
		var bloco := VBoxContainer.new()
		bloco.add_theme_constant_override(&"separation", 0)
		bloco.add_child(_rotulo(c[0], "texto", 20, Tema.OURO))
		bloco.add_child(_rotulo(c[1], "texto_negrito", 25, Tema.TEXTO))
		_creditos.add_child(bloco)
	_montar_confetes()
	%Fundo.mostrar_em(Dados.local(ARENA), _criatura())
	foco_inicial.call_deferred()
	if Som.tem(&"ui_carta_nova"):
		Som.tocar(&"ui_carta_nova")


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		if _creditos.visible:
			mostrar_creditos(false)
		else:
			fechar()


## Preenche as estatísticas (dicionário de RegrasFinal.estatisticas).
func mostrar(estatisticas: Dictionary) -> void:
	for filho in _linhas.get_children():
		_linhas.remove_child(filho)
		filho.queue_free()
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	var i := 0
	for l in RegrasFinal.linhas(estatisticas):
		var conteudo := _linha_estatistica(l[0], l[1])
		var atraso := ESPERA_LINHAS + ATRASO_LINHA * i
		conteudo.modulate.a = 0.0
		tw.tween_property(conteudo, ^"modulate:a", 1.0, DURACAO_LINHA).set_delay(atraso)
		i += 1


## Troca os números da jornada pelos créditos, ou volta a eles.
func mostrar_creditos(sim: bool) -> void:
	_creditos.visible = sim
	_linhas.visible = not sim
	_ver_creditos.text = TEXTO_JORNADA if sim else TEXTO_CREDITOS
	var entra: Control = _creditos if sim else _linhas
	entra.modulate.a = 0.0
	create_tween().tween_property(entra, ^"modulate:a", 1.0, 0.25)


## Os créditos estão à vista.
func creditos_abertos() -> bool:
	return _creditos.visible


## Fecha a tela (o mesmo que o botão ou o B). Emite `fechado` uma vez só.
func fechar() -> void:
	if _fechou:
		return
	_fechou = true
	fechado.emit()


## Texto das estatísticas à vista, uma linha por item ("6 de 6 | Rivais vencidos"; testes e capturas).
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
	return _voltar


## Foco no Voltar ao Salão (Fluxo.GRUPO_FOCO: o controle sem foco volta para cá).
func foco_inicial() -> void:
	_voltar.grab_focus()


## A criatura da Formação do jogador (null = nenhuma: o explorador fica sozinho no pódio).
func _criatura() -> MonstroDados:
	if Jogo.estado == null:
		return null
	var m := Jogo.montagem_atual()
	if m == null or m.scan == null:
		return null
	return Dados.monstro(m.scan.especie_id)


## Uma estatística: o número grande e o que ele conta embaixo, sobre uma faixa que nasce na borda da tela.
func _linha_estatistica(rotulo: String, valor: String) -> Control:
	var faixa := FaixaEsmaecida.new()
	faixa.cor = Color(0.055, 0.09, 0.17, 0.75)
	var caixa := StyleBoxEmpty.new()
	caixa.content_margin_top = 8.0
	caixa.content_margin_bottom = 10.0
	faixa.add_theme_stylebox_override(&"panel", caixa)
	faixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_linhas.add_child(faixa)
	var textos := VBoxContainer.new()
	textos.add_theme_constant_override(&"separation", -8)
	textos.mouse_filter = Control.MOUSE_FILTER_IGNORE
	faixa.add_child(textos)
	textos.add_child(_rotulo(valor, "numero", 50, Tema.OURO_CLARO))
	textos.add_child(_rotulo(rotulo, "texto", 24, Tema.TEXTO))
	return faixa


func _montar_confetes() -> void:
	var c := %Confetes as CPUParticles2D
	var img := Image.create(10, 16, false, Image.FORMAT_RGBA8)
	img.fill(Color.WHITE)
	c.texture = ImageTexture.create_from_image(img)
	c.amount = 90
	c.lifetime = 7.0
	c.preprocess = 7.0
	c.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	c.direction = Vector2(-0.2, 1.0)
	c.spread = 25.0
	c.gravity = Vector2(0.0, 24.0)
	c.initial_velocity_min = 60.0
	c.initial_velocity_max = 140.0
	c.angular_velocity_min = -260.0
	c.angular_velocity_max = 260.0
	c.angle_max = 360.0
	c.scale_amount_min = 0.5
	c.scale_amount_max = 1.1
	var g := Gradient.new()
	g.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	g.offsets = PackedFloat32Array([0.0, 0.2, 0.4, 0.6, 0.8])
	g.colors = PackedColorArray(CORES_CONFETE)
	c.color_initial_ramp = g
	var posicionar := func() -> void:
		c.position = Vector2(size.x * 0.66, -40.0)
		c.emission_rect_extents = Vector2(size.x * 0.42, 20.0)
	resized.connect(posicionar)
	posicionar.call()


static func _rotulo(texto: String, fonte: String, tamanho: int, cor: Color) -> Label:
	var l := Label.new()
	l.text = texto
	l.add_theme_font_override(&"font", Tema.fonte(fonte))
	l.add_theme_font_size_override(&"font_size", tamanho)
	l.add_theme_color_override(&"font_color", cor)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l
