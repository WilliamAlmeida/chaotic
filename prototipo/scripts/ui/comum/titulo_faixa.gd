class_name TituloFaixa
extends Control
## Título grande das telas cheias (visual do Resultado, 2026-12-22): a faixa diagonal que nasce na borda esquerda da
## tela e o texto em degradê metálico dentro dela, na mesma inclinação. A faixa ganha a espessura e o comprimento de
## que o texto precisa. Montado em código: basta pôr o nó encostado na borda esquerda, com `texto` e `escala`. Uma
## quebra de linha no texto vira duas linhas de título.

const SHADER := preload("res://shaders/logo_ouro.gdshader")
const TAMANHO_FAIXA := Vector2(1010.0, 470.0)
## Onde o texto começa e a largura máxima dele (px, na escala 1).
const INICIO_TEXTO := 130.0
const LARGURA_MAX := 730.0
const FONTE_MAX := 144
const FONTE_DUAS_LINHAS := 104
## Medidas em relação ao tamanho da fonte: altura das maiúsculas, folga em cima e embaixo delas (cabem o acento, a
## cedilha e o filete), distância entre linhas e folga entre o fim do texto e a ponta.
const MAIUSCULA := 0.7
const FOLGA := 0.4
const ENTRELINHA := 1.0
const FOLGA_PONTA := 0.75
const DESLIZE := 420.0
const DURACAO_ENTRADA := 0.4
## Topo, meio e base do degradê, e o contorno: ouro e, na derrota, prata avermelhada.
const METAL_OURO: Array[Color] = [Color("#fff2b8"), Color("#f3c25a"), Color("#a8641f"), Color("#2a1606")]
const METAL_DERROTA: Array[Color] = [Color("#f6dcd8"), Color("#d58f8c"), Color("#8f3a40"), Color("#2a070c")]

@export var texto := "":
	set(v):
		texto = v
		_atualizar()
@export var escala := 1.0:
	set(v):
		escala = v
		_atualizar()
## Faixa e texto na horizontal, para telas com pouco espaço no alto (Acervo).
@export var reta := false:
	set(v):
		reta = v
		_atualizar()
## Desliza da borda ao aparecer pela primeira vez.
@export var animar := true

## Falso = faixa vinho e texto prateado (derrota).
var vitoria := true:
	set(v):
		vitoria = v
		_atualizar()
## Escala só do texto, a partir do meio dele (o Resultado entra com o título encolhendo).
var zoom := 1.0:
	set(v):
		zoom = v
		_giro.scale = Vector2.ONE * v

var _faixa := FaixaTitulo.new()
var _textos := Control.new()
## Inclinado como a faixa, girando no meio do texto.
var _giro := Control.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_faixa.size = TAMANHO_FAIXA
	for no: Control in [_faixa, _textos, _giro]:
		no.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_faixa)
	add_child(_textos)
	_textos.add_child(_giro)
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


## Faixa atrás do texto e linhas de texto (testes).
func faixa() -> FaixaTitulo:
	return _faixa


func linhas() -> Array[Label]:
	var l: Array[Label] = []
	l.assign(_giro.get_children())
	return l


func _atualizar() -> void:
	if _textos.get_parent() == null:
		return
	custom_minimum_size = TAMANHO_FAIXA * escala
	for filho in _giro.get_children():
		filho.free()
	var fonte := Tema.fonte("titulo")
	var partes := texto.split("\n")
	var maior := 0.0
	for l in partes:
		maior = maxf(maior, fonte.get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1, FONTE_MAX).x)
	var tamanho := minf(FONTE_MAX if partes.size() == 1 else FONTE_DUAS_LINHAS, FONTE_MAX * LARGURA_MAX / maxf(maior, 1.0))
	var largura := maior * tamanho / FONTE_MAX
	var passo := tamanho * ENTRELINHA
	var inclinacao := 0.0 if reta else FaixaTitulo.INCLINACAO
	var inclinado := sqrt(1.0 + inclinacao * inclinacao)
	_giro.rotation = -atan(inclinacao)
	_faixa.inclinacao = inclinacao
	_faixa.scale = Vector2.ONE * escala
	_faixa.vitoria = vitoria
	_faixa.espessura = (tamanho * (MAIUSCULA + FOLGA * 2.0) + passo * (partes.size() - 1)) * inclinado
	_faixa.ponta = INICIO_TEXTO + largura / inclinado + tamanho * FOLGA_PONTA
	# Gira e cresce a partir do meio do texto.
	var centro_x := INICIO_TEXTO + largura * 0.5 / inclinado
	var centro := Vector2(centro_x, _faixa.borda_cima(centro_x) + _faixa.espessura * 0.5) * escala
	_giro.pivot_offset = Vector2(largura * escala * 0.5, 0.0)
	_giro.position = centro - _giro.pivot_offset
	for i in partes.size():
		_giro.add_child(_linha(partes[i], (i - (partes.size() - 1) * 0.5) * passo * escala, largura * escala,
				maxi(1, floori(tamanho * escala))))


## Uma linha de texto com o meio das maiúsculas em `meio` (y, no espaço inclinado).
func _linha(conteudo: String, meio: float, largura: float, tamanho: int) -> Label:
	var fonte := Tema.fonte("titulo")
	var altura := fonte.get_height(tamanho)
	var metal := METAL_OURO if vitoria else METAL_DERROTA
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter(&"topo", metal[0])
	mat.set_shader_parameter(&"meio", metal[1])
	mat.set_shader_parameter(&"base", metal[2])
	mat.set_shader_parameter(&"altura", altura)
	mat.set_shader_parameter(&"largura", largura)
	var l := Label.new()
	l.material = mat
	l.text = conteudo
	l.add_theme_font_override(&"font", fonte)
	l.add_theme_font_size_override(&"font_size", tamanho)
	l.add_theme_constant_override(&"outline_size", maxi(6, roundi(12.0 * escala)))
	l.add_theme_color_override(&"font_color", Color.WHITE)
	l.add_theme_color_override(&"font_outline_color", metal[3])
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.position = Vector2(0.0, meio + tamanho * MAIUSCULA * 0.5 - fonte.get_ascent(tamanho))
	l.size = Vector2(largura, altura)
	return l
