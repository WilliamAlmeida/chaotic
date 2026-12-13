class_name DicaFoco
extends CanvasLayer
## Tooltip flutuante para o controle (melhorias P3, 2026-12-13). O tooltip nativo do Godot só aparece com o mouse
## parado em cima; no controle, a ajuda (ex.: o que Agilidade faz) nunca aparecia. Esta camada escuta a troca de foco
## e, quando o jogador está no controle e o elemento com foco tem `tooltip_text`, mostra a dica numa caixinha ao lado
## dele. O Fluxo cria uma só, para o jogo todo.

const LARGURA_MAX := 420.0
const MARGEM := 14.0
const TAMANHO_TEXTO := 22

## Elemento cuja dica está à vista (null = escondida).
var alvo: Control
var _caixa: PanelContainer
var _texto: Label


func _ready() -> void:
	layer = 110
	process_mode = Node.PROCESS_MODE_ALWAYS
	_caixa = PanelContainer.new()
	_caixa.name = "Caixa"
	_caixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var estilo := Tema.caixa(Color(Tema.CARVAO, 0.96), Tema.OURO, 2, 8)
	estilo = estilo.duplicate()
	estilo.content_margin_left = 14
	estilo.content_margin_right = 14
	estilo.content_margin_top = 10
	estilo.content_margin_bottom = 10
	_caixa.add_theme_stylebox_override(&"panel", estilo)
	_texto = Label.new()
	_texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_texto.custom_minimum_size.x = 0
	_texto.add_theme_font_override(&"font", Tema.fonte("texto"))
	_texto.add_theme_font_size_override(&"font_size", TAMANHO_TEXTO)
	_texto.add_theme_color_override(&"font_color", Tema.TEXTO)
	_caixa.add_child(_texto)
	add_child(_caixa)
	_caixa.visible = false
	get_viewport().gui_focus_changed.connect(_ao_mudar_foco)
	Entrada.dispositivo_mudou.connect(func(_t: StringName) -> void: _ao_mudar_foco(get_viewport().gui_get_focus_owner()))


## true se a dica está à vista.
func visivel() -> bool:
	return _caixa.visible


## Texto mostrado (testes).
func texto() -> String:
	return _texto.text


func _ao_mudar_foco(c: Control) -> void:
	if c == null or Entrada.dispositivo != Entrada.CONTROLE or c.tooltip_text.strip_edges() == "":
		_esconder()
		return
	alvo = c
	_texto.text = c.tooltip_text.strip_edges()
	# Largura: o texto numa linha se couber; senão quebra em LARGURA_MAX.
	var fonte := Tema.fonte("texto")
	var largura := fonte.get_string_size(_texto.text, HORIZONTAL_ALIGNMENT_LEFT, -1, TAMANHO_TEXTO).x
	_texto.custom_minimum_size.x = minf(largura + 2.0, LARGURA_MAX)
	_caixa.reset_size()
	_caixa.visible = true
	_posicionar()


func _esconder() -> void:
	alvo = null
	_caixa.visible = false


func _process(_delta: float) -> void:
	if not _caixa.visible:
		return
	if not is_instance_valid(alvo) or not alvo.is_visible_in_tree() \
			or get_viewport().gui_get_focus_owner() != alvo:
		_esconder()
		return
	_posicionar()


## Ao lado direito do elemento; sem espaço, à esquerda; sempre dentro da tela.
func _posicionar() -> void:
	var tela := get_viewport().get_visible_rect().size
	var r := alvo.get_global_rect()
	var tam := _caixa.get_combined_minimum_size()
	_caixa.size = tam
	var x := r.end.x + MARGEM
	if x + tam.x > tela.x - MARGEM:
		x = r.position.x - MARGEM - tam.x
	if x < MARGEM:
		# Nem à direita nem à esquerda: embaixo do elemento.
		x = clampf(r.position.x, MARGEM, tela.x - tam.x - MARGEM)
		_caixa.position = Vector2(x, minf(r.end.y + MARGEM, tela.y - tam.y - MARGEM))
		return
	var y := clampf(r.position.y + (r.size.y - tam.y) * 0.5, MARGEM, tela.y - tam.y - MARGEM)
	_caixa.position = Vector2(x, y)
