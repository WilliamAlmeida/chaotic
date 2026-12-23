class_name ItemMenu
extends Button
## Item de menu em lista, sem moldura (Pausa, 2026-12-22): texto grande alinhado à esquerda. O item com o foco ganha uma
## faixa azul que nasce na borda da tela e some para a direita, com filetes dourados, o texto dourado avançado um
## pouco e a tag do Enter/A na margem, à esquerda do texto. O mouse por cima dá o foco: nunca há dois itens acesos.

## Quanto o texto avança com o foco (px).
const AVANCO := 16.0
const RAPIDEZ := 9.0
const FONTE := 32
const PERIGO := Color("#ff8a7a")
const GAP_TAG := 16.0

## Ação que perde algo ou encerra o jogo: texto em vermelho claro.
@export var perigo := false
## Quanto a faixa vai para a esquerda além do item, até a borda da tela (px).
@export var ate_a_borda := 130.0

var _tag: GlifoBotao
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
	_tag = GlifoBotao.criar(&"confirmar", 28.0)
	_tag.name = "GlifoFoco"
	add_child(_tag)
	_tag.minimum_size_changed.connect(_posicionar_tag)
	resized.connect(_posicionar_tag)
	mouse_entered.connect(func() -> void:
		if not disabled:
			grab_focus())
	focus_entered.connect(_ao_mudar_foco)
	focus_exited.connect(_ao_mudar_foco)
	_ao_mudar_foco()


func _process(delta: float) -> void:
	var alvo := 1.0 if has_focus() else 0.0
	if is_equal_approx(_aceso, alvo):
		return
	_aceso = move_toward(_aceso, alvo, RAPIDEZ * delta)
	queue_redraw()


func _ao_mudar_foco() -> void:
	_tag.visible = has_focus()
	_posicionar_tag()


func _posicionar_tag() -> void:
	var t := _tag.get_combined_minimum_size()
	_tag.size = t
	_tag.position = Vector2(-t.x - GAP_TAG + AVANCO, (size.y - t.y) * 0.5)


func _draw() -> void:
	var k := smoothstep(0.0, 1.0, _aceso)
	if k > 0.0:
		var inicio := -ate_a_borda
		var fim := lerpf(inicio, size.x, k)
		desenhar_faixa(self, Rect2(inicio, 0.0, fim - inicio, size.y), k)
	var base := PERIGO if perigo else Tema.TEXTO
	var cor := base.lerp(PERIGO.lightened(0.35) if perigo else Tema.OURO_CLARO, k)
	var fonte := Tema.fonte("texto_negrito")
	var y := (size.y + fonte.get_ascent(FONTE) - fonte.get_descent(FONTE)) * 0.5
	var pos := Vector2(AVANCO * k, y)
	draw_string_outline(fonte, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONTE, 8, Color(0.03, 0.04, 0.07, 0.75))
	draw_string(fonte, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONTE, cor)


## A faixa azul do foco com os filetes dourados em `r`, com a força `k` (0 a 1). Também nas linhas das Opções.
static func desenhar_faixa(ci: CanvasItem, r: Rect2, k: float) -> void:
	if k <= 0.0:
		return
	_faixa(ci, r, Color(0.11, 0.2, 0.42, 0.92 * k))
	for y: float in [r.position.y, r.end.y - 2.0]:
		_faixa(ci, Rect2(r.position.x, y, r.size.x, 2.0), Color(Tema.OURO, 0.95 * k))


## Retângulo cheio até a metade, que some até a direita.
static func _faixa(ci: CanvasItem, r: Rect2, c: Color) -> void:
	var meio := r.position.x + r.size.x * 0.5
	var some := Color(c, 0.0)
	ci.draw_rect(Rect2(r.position, Vector2(meio - r.position.x, r.size.y)), c)
	ci.draw_polygon(PackedVector2Array([Vector2(meio, r.position.y), Vector2(r.end.x, r.position.y), r.end,
			Vector2(meio, r.end.y)]), PackedColorArray([c, some, some, c]))
