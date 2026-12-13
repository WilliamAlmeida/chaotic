class_name MenuBestiario
extends Control
## Menu do Bestiário da Sala de Treino (cena menu_bestiario.tscn): dá ao controle o que no teclado são as teclas 1,
## 2 e L. Abre com Back (ação treino_menu; M no teclado) e lista "Forçar habilidade 1/2", "Mostrar/ocultar log" e
## "Fechar". Camada de interface (contexto Interface, o Explorador para): cima/baixo movem o foco, A usa e o menu
## continua aberto para repetir; B ou Back fecham. Só apresentação: emite pedidos e a SalaBestiario executa.

## Forçar a habilidade inata `indice` (0 ou 1) da criatura.
signal forcar_pedido(indice: int)
## Mostrar ou ocultar o painel do log.
signal log_pedido
signal fechar_pedido

var _coluna: VBoxContainer
var _botoes: Array[Button] = []


func _ready() -> void:
	add_to_group(Fluxo.GRUPO_FOCO)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_montar()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"treino_menu"):
		get_viewport().set_input_as_handled()
		fechar_pedido.emit()


## Monta os botões: uma linha por habilidade inata (`nomes`), o log e o Fechar; o foco vai para a primeira.
func mostrar(nomes: Array[String]) -> void:
	if _coluna == null:
		_montar()
	for b in _botoes:
		_coluna.remove_child(b)
		b.queue_free()
	_botoes.clear()
	for i in nomes.size():
		_adicionar("Forçar habilidade %d · %s" % [i + 1, nomes[i]], forcar_pedido.emit.bind(i))
	_adicionar("Mostrar/ocultar log", log_pedido.emit)
	_adicionar("Fechar", fechar_pedido.emit)
	for i in _botoes.size():
		var b := _botoes[i]
		b.focus_neighbor_top = b.get_path_to(_botoes[(i - 1 + _botoes.size()) % _botoes.size()])
		b.focus_neighbor_bottom = b.get_path_to(_botoes[(i + 1) % _botoes.size()])
		b.focus_neighbor_left = b.get_path_to(b)
		b.focus_neighbor_right = b.get_path_to(b)
	if is_inside_tree():
		_botoes[0].grab_focus()
	else:
		_botoes[0].grab_focus.call_deferred()


## Botões na ordem da tela (testes).
func botoes() -> Array[Button]:
	return _botoes


func _montar() -> void:
	var caixa := PanelContainer.new()
	caixa.name = "Caixa"
	caixa.anchor_left = 1.0
	caixa.anchor_right = 1.0
	caixa.offset_left = -560.0
	caixa.offset_right = -16.0
	caixa.offset_top = 250.0
	caixa.add_theme_stylebox_override(&"panel", Tema.caixa(Color(Tema.PAINEL, 0.94), Color(Tema.OURO, 0.8), 2, 12))
	add_child(caixa)
	_coluna = VBoxContainer.new()
	_coluna.add_theme_constant_override(&"separation", 8)
	caixa.add_child(_coluna)
	var titulo := Label.new()
	titulo.text = "TREINO"
	titulo.add_theme_font_size_override(&"font_size", 20)
	titulo.add_theme_color_override(&"font_color", Tema.OURO_CLARO)
	_coluna.add_child(titulo)
	var dicas := BarraGlifos.criar([[&"confirmar", "usar"], [&"voltar", "fechar"]], 24.0, 17)
	dicas.alignment = BoxContainer.ALIGNMENT_BEGIN
	_coluna.add_child(dicas)


func _adicionar(texto: String, acao: Callable) -> void:
	var b := Button.new()
	b.text = texto
	b.focus_mode = Control.FOCUS_ALL
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = Vector2(0, 44)
	# Nome longo termina em "…" em vez de alargar o painel para fora da tela.
	b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	b.clip_text = true
	b.add_theme_font_size_override(&"font_size", 20)
	b.add_theme_stylebox_override(&"normal", Tema.caixa(Color(Tema.PAINEL, 0.95), Color(Tema.MEDIO, 1.0), 1, 8))
	b.add_theme_stylebox_override(&"hover", Tema.caixa(Color(Tema.MEDIO, 0.95), Tema.OURO, 2, 8))
	b.add_theme_stylebox_override(&"focus", Tema.caixa(Color(Tema.MEDIO, 0.95), Tema.OURO_CLARO, 3, 8))
	b.add_theme_stylebox_override(&"pressed", Tema.caixa(Color(Tema.OURO_ESCURO, 0.95), Tema.OURO_CLARO, 2, 8))
	b.pressed.connect(acao)
	_coluna.add_child(b)
	_botoes.append(b)


## Foco no primeiro botão (Fluxo.GRUPO_FOCO).
func foco_inicial() -> void:
	if not _botoes.is_empty():
		_botoes[0].grab_focus()
