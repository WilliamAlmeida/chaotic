class_name ConversaRival
extends Control
## Conversa com um rival no acampamento dele (cena conversa_rival.tscn; plano de finalização v1, H1): caixa na parte
## de baixo da tela com o retrato do rival (MiniaturaRival), o nome, o degrau e a região, e as falas dele uma de cada
## vez, escritas letra a letra (como o balão do Lume). A confirma: completa a fala que está sendo escrita ou passa à
## próxima; na última, encerra. B encerra na hora. Camada do Fluxo (só controle basta: foco no botão Continuar).
## Layout estável: a caixa tem tamanho fixo; trocar de fala só troca o texto.

## A conversa acabou (`completa` = o jogador viu todas as falas; false = saiu com B antes).
signal terminada(npc: NpcDados, completa: bool)

## Uma fala começou a ser escrita (a cena de câmera troca de plano junto).
signal fala_mudou(indice: int)

const LARGURA := 1240.0
const ALTURA := 270.0
const LADO_RETRATO := 210.0
## Letras por segundo ao escrever (as mesmas do balão do companheiro).
const LETRAS_POR_SEGUNDO := BalaoCompanheiro.LETRAS_POR_SEGUNDO

var npc: NpcDados
## Índice da fala mostrada.
var indice := 0

var _falas: PackedStringArray = []
var _retrato: MiniaturaRival
var _nome: Label
var _sub: Label
var _texto: Label
var _contador: Label
var _continuar: Button
var _sair: Button
var _tween: Tween
var _fechada := false


func _ready() -> void:
	add_to_group(Fluxo.GRUPO_FOCO)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	if _texto == null:
		_montar()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		encerrar(false)


## Começa a conversa com o rival: as falas do acampamento dele (ou `falas`, se dadas).
func mostrar(p_npc: NpcDados, falas: PackedStringArray = PackedStringArray()) -> void:
	if _texto == null:
		_montar()
	npc = p_npc
	_falas = falas if not falas.is_empty() else (p_npc.acampamento.falas if p_npc.acampamento != null
		else PackedStringArray([p_npc.fala_apresentacao]))
	_retrato.definir(p_npc, MiniaturaRival.Estado.NEUTRO)
	_nome.text = p_npc.nome
	var nivel := String(EscadaNpcs.NIVEIS.get(p_npc.nivel, p_npc.nivel))
	var onde := p_npc.acampamento.nome_regiao() if p_npc.acampamento != null else "Salão"
	_sub.text = "Degrau %d  ·  %s  ·  %s" % [p_npc.posicao_escada, nivel, onde]
	indice = 0
	_escrever()


## A (ou clique no Continuar): completa a fala sendo escrita; senão passa à próxima; depois da última, encerra.
func avancar() -> void:
	if _fechada:
		return
	if escrevendo():
		_tween.kill()
		_texto.visible_ratio = 1.0
		return
	if indice + 1 >= _falas.size():
		encerrar(true)
		return
	indice += 1
	_escrever()


## Fecha a conversa (`completa` = viu a última fala).
func encerrar(completa: bool) -> void:
	if _fechada:
		return
	_fechada = true
	if _tween != null:
		_tween.kill()
	terminada.emit(npc, completa)


## true enquanto a fala ainda está sendo escrita.
func escrevendo() -> bool:
	return _tween != null and _tween.is_valid() and _tween.is_running()


## Fala mostrada agora (inteira, mesmo que ainda esteja sendo escrita).
func texto_atual() -> String:
	return _texto.text


## Quantas falas a conversa tem.
func total() -> int:
	return _falas.size()


## Foco no Continuar (Fluxo.GRUPO_FOCO: o controle sem foco volta para cá).
func foco_inicial() -> void:
	if _continuar != null:
		_continuar.grab_focus()


func _escrever() -> void:
	var fala := _falas[indice] if indice < _falas.size() else ""
	_texto.text = fala
	_texto.visible_ratio = 0.0
	_contador.text = "%d / %d" % [indice + 1, _falas.size()]
	var ultima := indice + 1 >= _falas.size()
	_continuar.text = "Até mais" if ultima else "Continuar"
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_texto, ^"visible_ratio", 1.0, maxf(0.15, fala.length() / LETRAS_POR_SEGUNDO))
	foco_inicial.call_deferred()
	fala_mudou.emit(indice)


func _montar() -> void:
	var veu := ColorRect.new()
	veu.color = Color(0.02, 0.03, 0.06, 0.28)
	veu.set_anchors_preset(Control.PRESET_FULL_RECT)
	veu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(veu)
	var caixa := PanelContainer.new()
	caixa.add_theme_stylebox_override(&"panel", EstiloPasta.painel(Color(0.06, 0.08, 0.12, 0.95),
		Color(Tema.OURO_ESCURO, 0.95), 2, 14, 22, 18))
	caixa.custom_minimum_size = Vector2(LARGURA, ALTURA)
	caixa.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	caixa.grow_horizontal = Control.GROW_DIRECTION_BOTH
	caixa.grow_vertical = Control.GROW_DIRECTION_BEGIN
	caixa.offset_left = -LARGURA * 0.5
	caixa.offset_right = LARGURA * 0.5
	caixa.offset_top = -ALTURA - 70.0
	caixa.offset_bottom = -70.0
	add_child(caixa)
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override(&"separation", 24)
	caixa.add_child(linha)
	_retrato = MiniaturaRival.new()
	_retrato.com_selo = false
	_retrato.borda = 3
	_retrato.chanfro = 12
	_retrato.custom_minimum_size = Vector2(LADO_RETRATO, LADO_RETRATO)
	_retrato.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_retrato.mouse_filter = Control.MOUSE_FILTER_IGNORE
	linha.add_child(_retrato)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override(&"separation", 6)
	linha.add_child(col)
	_nome = _rotulo("titulo", 32, Tema.OURO_CLARO)
	col.add_child(_nome)
	_sub = _rotulo("texto", 19, Tema.TEXTO_SUAVE)
	col.add_child(_sub)
	_texto = _rotulo("texto", 26, Tema.PERGAMINHO)
	_texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_texto.clip_text = false
	_texto.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	_texto.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_texto.custom_minimum_size = Vector2(0, 104)
	_texto.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(_texto)
	var botoes := HBoxContainer.new()
	botoes.add_theme_constant_override(&"separation", 16)
	col.add_child(botoes)
	_contador = _rotulo("texto_negrito", 19, Tema.TEXTO_SUAVE)
	_contador.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_contador.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	botoes.add_child(_contador)
	_sair = Button.new()
	_sair.text = "Sair"
	_sair.focus_mode = Control.FOCUS_NONE
	_sair.custom_minimum_size = Vector2(170, 52)
	_sair.pressed.connect(encerrar.bind(false))
	botoes.add_child(_sair)
	GlifoBotao.no_botao(_sair, &"voltar")
	_continuar = Button.new()
	_continuar.text = "Continuar"
	_continuar.custom_minimum_size = Vector2(230, 52)
	_continuar.pressed.connect(avancar)
	botoes.add_child(_continuar)
	GlifoBotao.no_foco(_continuar)


static func _rotulo(fonte: String, tamanho: int, cor: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_override(&"font", Tema.fonte(fonte))
	l.add_theme_font_size_override(&"font_size", tamanho)
	l.add_theme_color_override(&"font_color", cor)
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.clip_text = true
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l
