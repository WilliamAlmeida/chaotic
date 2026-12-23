class_name ItemInicio
extends Button
## Item do menu da tela inicial (docs/gui-conceito/telas-novas/inicio.webp, 2026-12-23): só texto, sem moldura. Com o
## foco, vira título dourado em maiúsculas, com a tag do Enter/A à esquerda e uma linha de luz embaixo. A largura
## acompanha a troca, para a linha de itens não ficar com buracos. O mouse por cima dá o foco: nunca há dois acesos.

const SHADER := preload("res://shaders/logo_ouro.gdshader")
const FONTE := 30
const FONTE_FOCO := 36
const GAP_TAG := 14.0
const RAPIDEZ := 7.0
## Quanto a linha de luz passa do texto para cada lado (px) e a distância dela até a base do item.
const SOBRA_LINHA := 34.0
const BASE_LINHA := 4.0

var _tag: GlifoBotao
var _titulo := Label.new()
## 0 = apagado, 1 = com o foco.
var _aceso := 0.0


func _ready() -> void:
	focus_mode = Control.FOCUS_ALL
	for caixa: StringName in [&"normal", &"hover", &"pressed", &"focus", &"disabled", &"hover_pressed"]:
		add_theme_stylebox_override(caixa, StyleBoxEmpty.new())
	# O texto é desenhado aqui; o do Button fica transparente (continua valendo para leitura e testes).
	for cor: StringName in [&"font_color", &"font_hover_color", &"font_pressed_color", &"font_focus_color",
			&"font_disabled_color", &"font_hover_pressed_color", &"font_outline_color"]:
		add_theme_color_override(cor, Color(0, 0, 0, 0))
	_montar_titulo()
	_tag = GlifoBotao.criar(&"confirmar", 30.0)
	_tag.name = "GlifoFoco"
	add_child(_tag)
	_tag.minimum_size_changed.connect(_arrumar)
	resized.connect(_arrumar)
	mouse_entered.connect(grab_focus)
	focus_entered.connect(_ao_mudar_foco)
	focus_exited.connect(_ao_mudar_foco)
	_ao_mudar_foco()


func _montar_titulo() -> void:
	var fonte := Tema.fonte("titulo")
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	_titulo.text = text.to_upper()
	_titulo.material = mat
	_titulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_titulo.add_theme_font_override(&"font", fonte)
	_titulo.add_theme_font_size_override(&"font_size", FONTE_FOCO)
	_titulo.add_theme_constant_override(&"outline_size", 8)
	_titulo.add_theme_color_override(&"font_color", Color.WHITE)
	_titulo.add_theme_color_override(&"font_outline_color", Color("#2a1606"))
	_titulo.size = Vector2(_largura_titulo(), fonte.get_height(FONTE_FOCO))
	mat.set_shader_parameter(&"altura", _titulo.size.y)
	mat.set_shader_parameter(&"largura", _titulo.size.x)
	add_child(_titulo)


func _process(delta: float) -> void:
	var alvo := 1.0 if has_focus() else 0.0
	if is_equal_approx(_aceso, alvo):
		return
	_aceso = move_toward(_aceso, alvo, RAPIDEZ * delta)
	_arrumar()


## Meio do texto (x, no espaço do item): a linha do save fica centrada nele.
func meio_do_texto() -> float:
	return size.x - _largura_do_texto() * 0.5


func _ao_mudar_foco() -> void:
	_tag.visible = has_focus()
	_arrumar()


func _largura_titulo() -> float:
	return Tema.fonte("titulo").get_string_size(text.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, FONTE_FOCO).x


func _largura_simples() -> float:
	return Tema.fonte("texto_negrito").get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONTE).x


func _largura_do_texto() -> float:
	return lerpf(_largura_simples(), _largura_titulo(), smoothstep(0.0, 1.0, _aceso))


func _arrumar() -> void:
	var k := smoothstep(0.0, 1.0, _aceso)
	var t := _tag.get_combined_minimum_size()
	custom_minimum_size.x = _largura_do_texto() + (t.x + GAP_TAG) * k
	_tag.size = t
	_tag.modulate.a = k
	_tag.position = Vector2(size.x - _largura_do_texto() - GAP_TAG - t.x, (size.y - t.y) * 0.5)
	_titulo.modulate.a = k
	_titulo.position = Vector2(meio_do_texto() - _titulo.size.x * 0.5, (size.y - _titulo.size.y) * 0.5)
	queue_redraw()


func _draw() -> void:
	var k := smoothstep(0.0, 1.0, _aceso)
	var meio := meio_do_texto()
	if k < 1.0:
		var fonte := Tema.fonte("texto_negrito")
		var pos := Vector2(meio - _largura_simples() * 0.5,
				(size.y + fonte.get_ascent(FONTE) - fonte.get_descent(FONTE)) * 0.5)
		draw_string_outline(fonte, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONTE, 9, Color(0.03, 0.04, 0.07, 0.75 * (1.0 - k)))
		draw_string(fonte, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONTE, Color(Tema.TEXTO, 1.0 - k))
	if k > 0.0:
		_linha_de_luz(Vector2(meio, size.y - BASE_LINHA), (_largura_titulo() * 0.5 + SOBRA_LINHA) * k, k)


## Linha dourada que some nas pontas, com um brilho no meio.
func _linha_de_luz(c: Vector2, meia: float, k: float) -> void:
	for par: Array in [[1.2, 1.0, 1.0], [5.0, 0.3, 0.55]]:
		var alto: float = par[0]
		var cor := Color(Tema.OURO_CLARO, float(par[1]) * k)
		var x: float = meia * float(par[2])
		var some := Color(Tema.OURO, 0.0)
		draw_polygon(PackedVector2Array([c - Vector2(x, 0), c - Vector2(0, alto), c + Vector2(x, 0), c + Vector2(0, alto)]),
				PackedColorArray([some, cor, some, cor]))
	draw_circle(c, 2.4, Color(1.0, 0.98, 0.88, k), true, -1.0, true)
