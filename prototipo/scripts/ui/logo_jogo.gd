class_name LogoJogo
extends VBoxContainer
## Logo do jogo (tela inicial; guia de interface): "ECOS DE" e "AETHERIS" em Cinzel com degradê dourado
## (shaders/logo_ouro.gdshader), contorno grosso e sombra; enfeite com losango embaixo e o subtítulo numa faixa;
## brilhos piscando nos cantos e uma luz que atravessa as letras de tempos em tempos (a de "AETHERIS" logo depois
## da de "ECOS DE"). Feito em código: troca de texto ou cor não precisa de arte nova.

const SUBTITULO := "ESCANEIE · MONTE · DUELE"

var _relogio := 0.0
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
		l.resized.connect(func() -> void: m.set_shader_parameter(&"largura", l.size.x))
		add_child(l)
	_enfeite = Control.new()
	_enfeite.custom_minimum_size = Vector2(0, 34)
	_enfeite.draw.connect(_desenhar_enfeite)
	add_child(_enfeite)
	# Respiro entre a linha do enfeite e a faixa do subtítulo (a separação do contêiner é negativa).
	var respiro := Control.new()
	respiro.custom_minimum_size = Vector2(0, 26)
	add_child(respiro)
	var faixa := PanelContainer.new()
	faixa.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	faixa.add_theme_stylebox_override(&"panel", ConstrutorTema.caixa(Color(Tema.CARVAO, 0.85), Tema.OURO_ESCURO,
			2, 4, Color(0, 0, 0, 0), 0, Vector4(22, 6, 22, 6)))
	var sub := Label.new()
	sub.text = SUBTITULO
	sub.add_theme_font_override(&"font", fonte)
	sub.add_theme_font_size_override(&"font_size", 24)
	sub.add_theme_color_override(&"font_color", Tema.OURO_CLARO)
	faixa.add_child(sub)
	add_child(faixa)


func _process(delta: float) -> void:
	_relogio += delta
	queue_redraw()


## Linha dourada com um losango no meio, mais curta nas pontas.
func _desenhar_enfeite() -> void:
	var w := _enfeite.size.x * 0.86
	var y := _enfeite.size.y * 0.5
	var c := Vector2(w * 0.5, y)
	_enfeite.draw_line(Vector2(0, y), c - Vector2(16, 0), Tema.OURO, 2.0, true)
	_enfeite.draw_line(c + Vector2(16, 0), Vector2(w, y), Tema.OURO, 2.0, true)
	var los := PackedVector2Array([c + Vector2(0, -9), c + Vector2(11, 0), c + Vector2(0, 9), c + Vector2(-11, 0)])
	_enfeite.draw_colored_polygon(los, Tema.OURO)
	var dentro := PackedVector2Array([c + Vector2(0, -4), c + Vector2(5, 0), c + Vector2(0, 4), c + Vector2(-5, 0)])
	_enfeite.draw_colored_polygon(dentro, ConstrutorTema.CIANO)


## Brilhos de quatro pontas piscando perto do título (desenhados no próprio contêiner, atrás das letras).
func _draw() -> void:
	var pontos := [Vector2(-18, 30), Vector2(get_child(0).size.x + 14, 14), Vector2(get_child(1).size.x + 6, 96)]
	for i: int in pontos.size():
		var k := 0.5 + 0.5 * sin(_relogio * 2.3 + i * 2.1)
		_estrela(pontos[i], 7.0 + 7.0 * k, Color(Tema.OURO_CLARO, 0.35 + 0.65 * k))


func _estrela(c: Vector2, r: float, cor: Color) -> void:
	var p := PackedVector2Array()
	for k: int in 8:
		var a := k * PI / 4.0
		var raio := r if k % 2 == 0 else r * 0.22
		p.append(c + Vector2(cos(a), sin(a)) * raio)
	draw_colored_polygon(p, cor)
