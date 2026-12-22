class_name TituloFaixa
extends Control
## Título grande das telas cheias (visual do Resultado, 2026-12-22): a faixa diagonal que nasce na borda esquerda da
## tela e o texto dourado em degradê por cima, no maior tamanho que cabe. Montado em código: basta pôr o nó encostado
## na borda esquerda, com `texto` e `escala`.

const SHADER := preload("res://shaders/logo_ouro.gdshader")
const TAMANHO_FAIXA := Vector2(1010.0, 470.0)
## Área do texto dentro da faixa e o maior tamanho da fonte (px, na escala 1).
const AREA_TEXTO := Rect2(130.0, 92.0, 760.0, 220.0)
const FONTE_MAX := 176
const DESLIZE := 420.0
const DURACAO_ENTRADA := 0.4

@export var texto := "":
	set(v):
		texto = v
		_atualizar()
@export var escala := 1.0:
	set(v):
		escala = v
		_atualizar()
## Desliza da borda ao aparecer pela primeira vez.
@export var animar := true

var _faixa := FaixaTitulo.new()
var _rotulo := Label.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_faixa.size = TAMANHO_FAIXA
	_faixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_faixa)
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	_rotulo.material = mat
	_rotulo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_rotulo.add_theme_font_override(&"font", Tema.fonte("titulo"))
	_rotulo.add_theme_color_override(&"font_color", Color.WHITE)
	_rotulo.add_theme_color_override(&"font_outline_color", Color("#2a1606"))
	_rotulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_rotulo)
	_atualizar()
	if animar:
		entrar()


## Entrada: a faixa e o texto deslizam da borda esquerda, o texto um instante depois.
func entrar() -> void:
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	for no: Control in [_faixa, _rotulo]:
		var x := 0.0 if no == _faixa else AREA_TEXTO.position.x * escala
		var atraso := 0.0 if no == _faixa else 0.06
		no.position.x = x - DESLIZE
		no.modulate.a = 0.0
		tw.tween_property(no, ^"position:x", x, DURACAO_ENTRADA).set_delay(atraso)
		tw.tween_property(no, ^"modulate:a", 1.0, DURACAO_ENTRADA * 0.6).set_delay(atraso)


func _atualizar() -> void:
	if not is_node_ready() and _rotulo.get_parent() == null:
		return
	custom_minimum_size = TAMANHO_FAIXA * escala
	_faixa.scale = Vector2.ONE * escala
	_rotulo.text = texto
	var largura := Tema.fonte("titulo").get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, FONTE_MAX).x
	var k := minf(1.0, AREA_TEXTO.size.x / maxf(largura, 1.0)) * escala
	_rotulo.add_theme_font_size_override(&"font_size", floori(FONTE_MAX * k))
	_rotulo.add_theme_constant_override(&"outline_size", maxi(6, roundi(14.0 * escala)))
	_rotulo.position = AREA_TEXTO.position * escala
	_rotulo.size = AREA_TEXTO.size * escala
	var mat := _rotulo.material as ShaderMaterial
	mat.set_shader_parameter(&"altura", AREA_TEXTO.size.y * escala)
	mat.set_shader_parameter(&"largura", AREA_TEXTO.size.x * escala)
