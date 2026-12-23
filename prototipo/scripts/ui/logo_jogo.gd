class_name LogoJogo
extends VBoxContainer
## Logo do jogo (tela inicial; guia de interface): "ECOS DE" e "AETHERIS" em Cinzel com degradê dourado
## (shaders/logo_ouro.gdshader), contorno grosso e sombra, tudo centrado; embaixo, um filete com losango e o
## subtítulo. Uma luz atravessa as letras de tempos em tempos (a de "AETHERIS" logo depois da de "ECOS DE"). Feito em código: troca de texto ou cor não precisa de arte nova.

const SUBTITULO := "ESCANEIE · MONTE · DUELE"
const LARGURA_ENFEITE := 380.0

var _enfeite: Control


func _ready() -> void:
	add_theme_constant_override(&"separation", -10)
	var fonte := Tema.fonte("titulo")
	var shader := load("res://shaders/logo_ouro.gdshader") as Shader
	var atraso := 0.0
	for par: Array in [["ECOS DE", 66], ["AETHERIS", 112]]:
		var l := Label.new()
		l.text = par[0]
		l.add_theme_font_override(&"font", fonte)
		l.add_theme_font_size_override(&"font_size", par[1])
		l.add_theme_color_override(&"font_color", Color.WHITE)
		l.add_theme_color_override(&"font_outline_color", Color("#2a1606"))
		l.add_theme_constant_override(&"outline_size", 16 if par[1] > 80 else 12)
		l.add_theme_color_override(&"font_shadow_color", Color(0, 0, 0, 0.55))
		l.add_theme_constant_override(&"shadow_offset_x", 0)
		l.add_theme_constant_override(&"shadow_offset_y", 7)
		l.add_theme_constant_override(&"shadow_outline_size", 16)
		var m := ShaderMaterial.new()
		m.shader = shader
		m.set_shader_parameter(&"altura", float(par[1]) * 1.25)
		m.set_shader_parameter(&"atraso", atraso)
		atraso += 0.25
		l.material = m
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.resized.connect(func() -> void: m.set_shader_parameter(&"largura", l.size.x))
		add_child(l)
	_enfeite = Control.new()
	_enfeite.custom_minimum_size = Vector2(0, 34)
	_enfeite.draw.connect(_desenhar_enfeite)
	add_child(_enfeite)
	# Respiro entre o filete e o subtítulo (a separação do contêiner é negativa).
	var respiro := Control.new()
	respiro.custom_minimum_size = Vector2(0, 18)
	add_child(respiro)
	var sub := Label.new()
	sub.text = SUBTITULO
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_override(&"font", fonte)
	sub.add_theme_font_size_override(&"font_size", 24)
	sub.add_theme_color_override(&"font_color", Tema.OURO_CLARO)
	sub.add_theme_color_override(&"font_outline_color", Color(0.09, 0.06, 0.04, 0.85))
	sub.add_theme_constant_override(&"outline_size", 8)
	add_child(sub)


## Filete dourado que some nas pontas, com um losango vazado no meio.
func _desenhar_enfeite() -> void:
	var c := _enfeite.size * 0.5
	for lado: float in [-1.0, 1.0]:
		_enfeite.draw_polyline_colors(PackedVector2Array([c + Vector2(16.0 * lado, 0), c + Vector2(LARGURA_ENFEITE * 0.5 * lado, 0)]),
				PackedColorArray([Tema.OURO, Color(Tema.OURO, 0.0)]), 2.0, true)
	for r: float in [9.0, 4.0]:
		_enfeite.draw_polyline(PackedVector2Array([c - Vector2(0, r), c + Vector2(r, 0), c + Vector2(0, r), c - Vector2(r, 0),
				c - Vector2(0, r)]), Tema.OURO_CLARO, 1.6, true)
