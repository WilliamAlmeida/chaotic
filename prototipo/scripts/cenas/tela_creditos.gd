class_name TelaCreditos
extends Control
## Créditos do fim da história, subindo no escuro. No fim, no lugar vazio, uma luz pisca três vezes. Segurar B pula.
## Os nomes são os mesmos da TelaFinal.

signal terminada

const FIM := "Ecos de Aetheris"
## Velocidade (px/s) com que sobem e quanto a última linha espera no meio.
const VELOCIDADE := 82.0
const ESPERA_FIM := 5.2
const COR_LUZ := Color(1.0, 0.95, 0.8)

var faixa: FaixaCena

var _lista: VBoxContainer
var _musica: AudioStreamPlayer
var _fim := -1.0
var _acabou := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var fundo := ColorRect.new()
	fundo.color = Color.BLACK
	fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fundo.show_behind_parent = true
	add_child(fundo)
	_lista = VBoxContainer.new()
	_lista.add_theme_constant_override(&"separation", 6)
	_lista.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_lista)
	_linha(FIM, "titulo", 84, Tema.OURO_CLARO)
	_vao(120)
	for c: Array in TelaFinal.CREDITOS:
		_linha(c[0], "texto", 26, Tema.OURO)
		_linha(c[1], "texto_negrito", 36, Tema.PERGAMINHO)
		_vao(54)
	_lista.position.y = _altura()
	faixa = FaixaCena.new()
	add_child(faixa)
	faixa.pular_pedido.connect(encerrar)
	if Som.ativo and ResourceLoader.exists("res://audio/sfx/cena_creditos.ogg"):
		_musica = AudioStreamPlayer.new()
		_musica.stream = load("res://audio/sfx/cena_creditos.ogg") as AudioStream
		_musica.bus = Som.BUS_MUSICA
		add_child(_musica)
		_musica.play()


func _process(delta: float) -> void:
	if _acabou:
		return
	_lista.size.x = size.x
	if _fim < 0.0:
		_lista.position.y -= VELOCIDADE * delta
		if _lista.position.y + _lista.size.y < 0.0:
			_fim = 0.0
		return
	_fim += delta
	queue_redraw()
	if _fim >= ESPERA_FIM:
		encerrar()


## A luz do fim, no ritmo do sinal da ilha.
func _draw() -> void:
	var t := _fim - 1.0
	if t < 0.0 or not IlhaTelescopio.aceso_em(t):
		return
	for i in 6:
		draw_circle(size * 0.5, 4.0 + 7.0 * i, Color(COR_LUZ, 1.0 if i == 0 else 0.16 / i))


func encerrar() -> void:
	if _acabou:
		return
	_acabou = true
	if _musica != null:
		_musica.stop()
	terminada.emit()


func _altura() -> float:
	return get_viewport_rect().size.y


func _linha(texto: String, fonte: String, tamanho: int, cor: Color) -> void:
	var l := Label.new()
	l.text = texto
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_override(&"font", Tema.fonte(fonte))
	l.add_theme_font_size_override(&"font_size", tamanho)
	l.add_theme_color_override(&"font_color", cor)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lista.add_child(l)


func _vao(altura: float) -> void:
	var v := Control.new()
	v.custom_minimum_size.y = altura
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lista.add_child(v)
