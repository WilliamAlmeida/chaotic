class_name TituloFaixa
extends Control
## Título grande das telas cheias (visual do Resultado, 2026-12-22): a faixa diagonal que nasce na borda esquerda da
## tela e o texto dourado em degradê por cima, no maior tamanho que cabe. Montado em código: basta pôr o nó encostado
## na borda esquerda, com `texto` e `escala`. Uma quebra de linha no texto vira duas linhas de título.

const SHADER := preload("res://shaders/logo_ouro.gdshader")
const TAMANHO_FAIXA := Vector2(1010.0, 470.0)
## Área do texto dentro da faixa e o maior tamanho da fonte (px, na escala 1).
const AREA_TEXTO := Rect2(130.0, 92.0, 760.0, 220.0)
const FONTE_MAX := 176
const FONTE_DUAS_LINHAS := 128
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
var _textos := Control.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_faixa.size = TAMANHO_FAIXA
	_faixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_faixa)
	_textos.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_textos)
	_atualizar()
	if animar:
		entrar()


## Entrada: a faixa e o texto deslizam da borda esquerda, o texto um instante depois.
func entrar() -> void:
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	for no: Control in [_faixa, _textos]:
		var x := 0.0
		var atraso := 0.0 if no == _faixa else 0.06
		no.position.x = x - DESLIZE
		no.modulate.a = 0.0
		tw.tween_property(no, ^"position:x", x, DURACAO_ENTRADA).set_delay(atraso)
		tw.tween_property(no, ^"modulate:a", 1.0, DURACAO_ENTRADA * 0.6).set_delay(atraso)


func _atualizar() -> void:
	if _textos.get_parent() == null:
		return
	custom_minimum_size = TAMANHO_FAIXA * escala
	_faixa.scale = Vector2.ONE * escala
	for filho in _textos.get_children():
		filho.free()
	var fonte := Tema.fonte("titulo")
	var linhas := texto.split("\n")
	var tamanho := FONTE_MAX if linhas.size() == 1 else FONTE_DUAS_LINHAS
	for l in linhas:
		var largura := fonte.get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1, FONTE_MAX).x
		tamanho = mini(tamanho, floori(FONTE_MAX * AREA_TEXTO.size.x / maxf(largura, 1.0)))
	var altura := AREA_TEXTO.size.y if linhas.size() == 1 else float(tamanho)
	var topo := AREA_TEXTO.get_center().y - altura * linhas.size() * 0.5
	for i in linhas.size():
		var area := Rect2(AREA_TEXTO.position.x, topo + altura * i, AREA_TEXTO.size.x, altura)
		_textos.add_child(_linha(linhas[i], area, tamanho))


func _linha(conteudo: String, area: Rect2, tamanho: int) -> Label:
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter(&"altura", area.size.y * escala)
	mat.set_shader_parameter(&"largura", area.size.x * escala)
	var l := Label.new()
	l.material = mat
	l.text = conteudo
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_override(&"font", Tema.fonte("titulo"))
	l.add_theme_font_size_override(&"font_size", floori(tamanho * escala))
	l.add_theme_constant_override(&"outline_size", maxi(6, roundi(14.0 * escala)))
	l.add_theme_color_override(&"font_color", Color.WHITE)
	l.add_theme_color_override(&"font_outline_color", Color("#2a1606"))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.position = area.position * escala
	l.size = area.size * escala
	return l
