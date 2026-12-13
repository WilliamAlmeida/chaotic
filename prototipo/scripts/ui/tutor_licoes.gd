class_name TutorLicoes
extends Control
## Lições "faça para aprender" (playtest de 2026-12-12: "ensinar os comandos na primeira vez, de maneira intuitiva,
## pedindo para executar"). Mostra uma lição por vez, embaixo do centro, quando a situação pede (as condições vêm do
## estado da cena: `fonte.estado_licoes()`), e some quando o jogador faz a ação. Quem já fez a ação sozinho não vê a
## lição; aprendida, ela nunca volta (Preferencias). As lições são dados (CatalogoLicoes) e os botões vêm do Input Map
## (NomesBotoes). Não consome entrada.

## Uma lição foi aprendida (mostrada ou não).
signal aprendida(id: StringName)

## Liga as lições também em headless (testes do tutor; o jogo em headless é teste/simulação e não mostra lições).
static var forcar := false

## &"regiao" ou &"salao".
var cena: StringName = &"regiao"
## Raiz da cena, com estado_licoes() -> Dictionary.
var fonte: Node
var catalogo: CatalogoLicoes
## Lição na tela (null = nenhuma).
var atual: LicaoDados
## Ids aprendidas (cópia de Preferencias).
var aprendidas: Array[StringName] = []
## false = não lê Input (testes chamam acao_feita/notificar).
var usar_entrada := true

var _espera := 0.0
var _candidata: LicaoDados
var _mostrando := 0.0
var _feito := -1.0
var _pausa := 0.0
var _painel: PanelContainer
var _texto: RichTextLabel
var _mouse := 0.0


## Cria o tutor por código.
static func criar(p_cena: StringName, p_fonte: Node, p_catalogo: CatalogoLicoes = null) -> TutorLicoes:
	var t := TutorLicoes.new()
	t.name = "TutorLicoes"
	t.cena = p_cena
	t.fonte = p_fonte
	t.catalogo = p_catalogo if p_catalogo != null else CatalogoLicoes.padrao()
	return t


## true se as lições devem rodar (o jogo tem tela, ou forcar).
static func ligado() -> bool:
	return forcar or DisplayServer.get_name() != "headless"


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	aprendidas = Preferencias.licoes_aprendidas()
	_montar()
	set_process(ligado())
	set_process_input(ligado())


## O jogador fez a ação: aprende as lições que ela completa.
func acao_feita(acao: StringName) -> void:
	if catalogo == null:
		return
	for id: StringName in RegrasLicoes.completadas_por_acao(catalogo.licoes, aprendidas, acao):
		_aprender(id)


## Evento de jogo (ex.: &"roda_aberta", &"camera"): aprende as lições que ele completa.
func notificar(evento: StringName) -> void:
	if catalogo == null:
		return
	for id: StringName in RegrasLicoes.completadas_por_evento(catalogo.licoes, aprendidas, evento):
		_aprender(id)


## Texto da lição na tela, sem BBCode ("" se nenhuma).
func texto_atual() -> String:
	return _texto.get_parsed_text() if atual != null and _painel.visible else ""


## Avança o tutor `delta` segundos (o _process chama; os testes também).
func passo(delta: float) -> void:
	if catalogo == null or fonte == null:
		return
	if _feito >= 0.0:
		_feito += delta
		_painel.modulate.a = clampf(1.0 - (_feito - 0.7) / 0.35, 0.0, 1.0)
		if _feito >= 1.05:
			_feito = -1.0
			atual = null
			_painel.visible = false
			_pausa = 1.5
		return
	_pausa = maxf(0.0, _pausa - delta)
	var estado: Dictionary = fonte.call(&"estado_licoes") if fonte.has_method(&"estado_licoes") else {}
	var livre := Entrada.em(Entrada.Contexto.EXPLORACAO) or not usar_entrada
	if atual != null:
		if not livre or not RegrasLicoes.pode_aparecer(atual, cena, aprendidas, estado):
			_esconder()
		else:
			_mostrando += delta
			_painel.modulate.a = minf(1.0, _mostrando / 0.25)
			_atualizar_texto()
		return
	if _pausa > 0.0 or not livre:
		return
	var l := RegrasLicoes.proxima(catalogo.licoes, cena, aprendidas, estado)
	if l != _candidata:
		_candidata = l
		_espera = 0.0
	if l == null:
		return
	_espera += delta
	if _espera >= l.atraso:
		_mostrar(l)


func _process(delta: float) -> void:
	if usar_entrada and catalogo != null and Entrada.em(Entrada.Contexto.EXPLORACAO):
		for l: LicaoDados in catalogo.licoes:
			if aprendidas.has(l.id):
				continue
			for a: StringName in l.acoes:
				if InputMap.has_action(a) and Input.is_action_just_pressed(a):
					acao_feita(a)
					break
	passo(delta)


func _input(event: InputEvent) -> void:
	# Girar a câmera com o mouse não é uma ação do Input Map: conta o movimento.
	if usar_entrada and event is InputEventMouseMotion and Entrada.em(Entrada.Contexto.EXPLORACAO):
		_mouse += (event as InputEventMouseMotion).relative.length()
		if _mouse > 300.0:
			_mouse = 0.0
			notificar(&"camera")


func _aprender(id: StringName) -> void:
	if aprendidas.has(id):
		return
	aprendidas.append(id)
	Preferencias.marcar_licao(id)
	aprendida.emit(id)
	if atual != null and atual.id == id:
		_feito = 0.0
		_texto.text = "[center][color=#7fe08a]✓[/color]  %s[/center]" % _formatado(atual)
		_painel.modulate.a = 1.0


func _mostrar(l: LicaoDados) -> void:
	atual = l
	_mostrando = 0.0
	_painel.visible = true
	_painel.modulate.a = 0.0
	_atualizar_texto()


func _esconder() -> void:
	atual = null
	_candidata = null
	_espera = 0.0
	_painel.visible = false


func _atualizar_texto() -> void:
	var t := "[center]%s[/center]" % _formatado(atual)
	if _texto.text != t:
		_texto.text = t


func _formatado(l: LicaoDados) -> String:
	return NomesBotoes.formatar(l.texto, Entrada.dispositivo,
			"[color=#ffe3a0][b]%s[/b][/color]")


func _montar() -> void:
	_painel = PanelContainer.new()
	var estilo := ConstrutorTema.caixa(Color(ConstrutorTema.AZUL_NOITE, 0.72), Color(ConstrutorTema.CIANO, 0.55), 1,
			ConstrutorTema.CANTO_CHIP + 4, Color(0, 0, 0, 0), 0, Vector4(20, 9, 20, 9))
	_painel.add_theme_stylebox_override(&"panel", estilo)
	_painel.anchor_left = 0.5
	_painel.anchor_right = 0.5
	# No terço de baixo, abaixo da faixa da região (0,7) e acima da barra de Fôlego.
	# Layout estável: a base fica presa e a caixa cresce só para cima (com 1 ou 2 linhas, o "✓" ou a troca de
	# dispositivo, ela não se recentraliza).
	_painel.anchor_top = 0.86
	_painel.anchor_bottom = 0.86
	_painel.offset_left = -340
	_painel.offset_right = 340
	_painel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_painel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_painel.visible = false
	add_child(_painel)
	_texto = RichTextLabel.new()
	_texto.bbcode_enabled = true
	_texto.fit_content = true
	_texto.scroll_active = false
	_texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_texto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_texto.add_theme_font_size_override(&"normal_font_size", 22)
	_texto.add_theme_font_size_override(&"bold_font_size", 22)
	_texto.add_theme_color_override(&"default_color", Tema.TEXTO)
	_painel.add_child(_texto)
