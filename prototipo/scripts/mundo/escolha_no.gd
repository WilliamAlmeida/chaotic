class_name EscolhaNo
extends Control
## Escolha do Nó da Rede no mundo de Teralume (tempo-e-clima.md, regra 4 e UI Requirements; fluxo-de-cenas.md):
## "Voltar ao Salão", "Descansar até o próximo período" (com a previsão dos climas da região, já com a não
## repetição) e "Cancelar". Camada de interface aberta pelo MundoTeralume (via Fluxo quando há moldura), navegável
## por teclado e controle com as ações padrão de UI (ui_up/ui_down/ui_accept/ui_cancel): nenhuma ação nova.

## O jogador escolheu: &"salao", &"descansar" ou &"cancelar".
signal escolhido(acao: StringName)

const SALAO: StringName = &"salao"
const DESCANSAR: StringName = &"descansar"
const CANCELAR: StringName = &"cancelar"

var _painel: PanelContainer
var _titulo: Label
var _agora: Label
var _previsao: Label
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


## Preenche os textos: nome do Nó, momento agora e previsão do próximo período ({clima: chance}).
func mostrar(nome_no: String, regiao: String, periodo: StringName, clima: StringName, proximo: StringName,
		previsao: Dictionary) -> void:
	if _titulo == null:
		_montar()
	_titulo.text = nome_no
	_agora.text = "Agora: %s  ·  %s  (%s)" % [RegrasTempo.NOMES_PERIODO.get(periodo, String(periodo)),
			RegrasTempo.NOMES_CLIMA.get(clima, String(clima)), regiao]
	var partes := PackedStringArray()
	for c: StringName in RegrasTempo.CLIMAS:
		if previsao.has(c):
			partes.append("%s %d%%" % [RegrasTempo.NOMES_CLIMA.get(c, String(c)), int(roundf(float(previsao[c]) * 100.0))])
	_previsao.text = "Próximo período: %s  —  %s" % [RegrasTempo.NOMES_PERIODO.get(proximo, String(proximo)),
			"  ·  ".join(partes)]
	_botoes[1].text = "Descansar até %s" % String(RegrasTempo.NOMES_PERIODO.get(proximo, "o próximo período")).to_lower()
	_botoes[0].grab_focus()


## Textos dos botões, na ordem (testes).
func opcoes() -> PackedStringArray:
	var r := PackedStringArray()
	for b: Button in _botoes:
		r.append(b.text)
	return r


## Texto da previsão (testes e capturas).
func texto_previsao() -> String:
	return _previsao.text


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
	fundo.color = Color(0.02, 0.03, 0.06, 0.45)
	fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fundo)
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_painel = PanelContainer.new()
	_painel.add_theme_stylebox_override(&"panel", Tema.caixa(Color(Tema.CARVAO, 0.94), Tema.OURO, 2, 10,
			Color(0.3, 0.85, 1.0, 0.25), 14))
	add_child(_painel)
	_painel.anchor_left = 0.5
	_painel.anchor_right = 0.5
	_painel.anchor_top = 0.5
	_painel.anchor_bottom = 0.5
	_painel.offset_left = -330.0
	_painel.offset_right = 330.0
	_painel.offset_top = -150.0
	_painel.offset_bottom = 150.0
	_painel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_painel.grow_vertical = Control.GROW_DIRECTION_BOTH
	var margem := MarginContainer.new()
	for lado: String in ["left", "right", "top", "bottom"]:
		margem.add_theme_constant_override("margin_" + lado, 22)
	_painel.add_child(margem)
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override(&"separation", 8)
	margem.add_child(coluna)
	var rotulo := _rotulo("PORTAL DA REDE", 18, Tema.OURO)
	coluna.add_child(rotulo)
	_titulo = _rotulo("", 34, Tema.TEXTO)
	var f := Tema.fonte("titulo")
	if f != null:
		_titulo.add_theme_font_override(&"font", f)
	coluna.add_child(_titulo)
	_agora = _rotulo("", 19, Tema.TEXTO_SUAVE)
	coluna.add_child(_agora)
	_previsao = _rotulo("", 19, Color(0.7, 0.93, 1.0))
	_previsao.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	coluna.add_child(_previsao)
	var espaco := Control.new()
	espaco.custom_minimum_size = Vector2(0, 6)
	coluna.add_child(espaco)
	for par: Array in [[SALAO, "Voltar ao Salão"], [DESCANSAR, "Descansar até o próximo período"], [CANCELAR, "Cancelar"]]:
		var b := Button.new()
		b.text = String(par[1])
		b.custom_minimum_size = Vector2(0, 46)
		b.add_theme_font_size_override(&"font_size", 22)
		var fb := Tema.fonte("texto_negrito")
		if fb != null:
			b.add_theme_font_override(&"font", fb)
		b.add_theme_stylebox_override(&"normal", Tema.caixa(Color(Tema.PAINEL, 0.95), Color(Tema.MEDIO, 1.0), 1, 8))
		b.add_theme_stylebox_override(&"hover", Tema.caixa(Color(Tema.MEDIO, 0.95), Tema.OURO, 2, 8))
		b.add_theme_stylebox_override(&"focus", Tema.caixa(Color(Tema.MEDIO, 0.95), Tema.OURO_CLARO, 2, 8))
		b.add_theme_stylebox_override(&"pressed", Tema.caixa(Color(Tema.OURO_ESCURO, 0.95), Tema.OURO_CLARO, 2, 8))
		var acao: StringName = par[0]
		b.pressed.connect(func() -> void: escolher(acao))
		coluna.add_child(b)
		_botoes.append(b)
	var espaco_dicas := Control.new()
	espaco_dicas.custom_minimum_size = Vector2(0, 4)
	coluna.add_child(espaco_dicas)
	coluna.add_child(BarraGlifos.criar([[&"confirmar", "Escolher"], [&"voltar", "Cancelar"]]))
	for i: int in _botoes.size():
		# Caminho relativo: vale também quando mostrar() monta a camada antes de ela entrar na árvore.
		var b := _botoes[i]
		b.focus_neighbor_top = b.get_path_to(_botoes[(i - 1 + _botoes.size()) % _botoes.size()])
		b.focus_neighbor_bottom = b.get_path_to(_botoes[(i + 1) % _botoes.size()])
		b.focus_neighbor_left = b.get_path_to(b)
		b.focus_neighbor_right = b.get_path_to(b)


func _rotulo(texto: String, tamanho: int, cor: Color) -> Label:
	var l := Label.new()
	l.text = texto
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override(&"font_size", tamanho)
	l.add_theme_color_override(&"font_color", cor)
	return l


## Foco no primeiro botão (Fluxo.GRUPO_FOCO).
func foco_inicial() -> void:
	if not _botoes.is_empty():
		_botoes[0].grab_focus()
