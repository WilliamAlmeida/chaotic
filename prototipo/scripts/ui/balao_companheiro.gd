class_name BalaoCompanheiro
extends PanelContainer
## Balão de fala do companheiro na HUD da exploração (cena balao_companheiro.tscn; narrativa-exploracao.md): retrato,
## nome e o texto escrito letra a letra. Fica o tempo de ler e some sozinho. Nunca pega foco, clique nem entrada.

## Cor do companheiro (retrato, nome e borda).
const COR := Color("#7fe8ff")
## Tamanho do rosto em relação ao desenho original.
const ESCALA_ROSTO := 1.25
## Letras por segundo ao escrever.
const LETRAS_POR_SEGUNDO := 45.0
## Tempo na tela depois de escrito: base + por letra (s).
const TEMPO_BASE := 2.2
const TEMPO_POR_LETRA := 0.045

var _tween: Tween
var _brilho := 0.0


func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_stylebox_override(&"panel", EstiloPasta.painel(Color(0.04, 0.08, 0.11, 0.88), Color(COR, 0.7), 2, 12,
		16, 12))
	%Retrato.draw.connect(_desenhar_retrato)


## Mostra `texto` (corta a fala anterior, se houver).
func mostrar(texto: String) -> void:
	%Texto.text = texto
	%Texto.visible_ratio = 0.0
	visible = true
	if _tween != null:
		_tween.kill()
	modulate.a = 0.0
	var escrever := texto.length() / LETRAS_POR_SEGUNDO
	_tween = create_tween()
	_tween.tween_property(self, ^"modulate:a", 1.0, 0.15)
	_tween.parallel().tween_property(%Texto, ^"visible_ratio", 1.0, escrever)
	_tween.parallel().tween_method(_pulsar, 1.0, 0.0, 0.6)
	_tween.tween_interval(BalaoCompanheiro.tempo_na_tela(texto))
	_tween.tween_property(self, ^"modulate:a", 0.0, 0.35)
	_tween.tween_callback(hide)


## Segundos que a fala fica inteira na tela depois de escrita.
static func tempo_na_tela(texto: String) -> float:
	return TEMPO_BASE + texto.length() * TEMPO_POR_LETRA


## Texto da fala atual (para testes).
func texto() -> String:
	return %Texto.text


func _pulsar(valor: float) -> void:
	_brilho = valor
	%Retrato.queue_redraw()


## Retrato do Lume (o mesmo desenho da FiguraLume, em 2D): casca facetada quebrada de um lado, uma orelha inteira e
## outra em arame, rosto claro e dois olhos; acende quando começa a falar.
func _desenhar_retrato() -> void:
	var ci: Control = %Retrato
	var meio := ci.size / 2.0
	var c := Vector2(0, 5)
	ci.draw_set_transform(meio, 0.0, Vector2.ONE * ESCALA_ROSTO)
	for i in 3:
		ci.draw_circle(c, 25.0 - i * 4.0 + _brilho * 3.0, Color(COR, 0.06 + i * 0.04 + _brilho * 0.1), true, -1.0, true)
	var casca := Color("#58cfe8").lightened(_brilho * 0.2)
	var traco := Color("#0d2a42")
	var inteira := PackedVector2Array([c + Vector2(-5, -11), c + Vector2(-16, -17), c + Vector2(-15, -28), c + Vector2(-6, -19)])
	ci.draw_colored_polygon(inteira, casca)
	ci.draw_polyline(PackedVector2Array([inteira[0], inteira[1], inteira[2], inteira[3], inteira[0]]), traco, 1.5, true)
	var arame := PackedVector2Array([c + Vector2(5, -11), c + Vector2(16, -17), c + Vector2(15, -28), c + Vector2(6, -19),
		c + Vector2(5, -11), c + Vector2(15, -28)])
	ci.draw_polyline(arame, Color("#a8f1ff"), 1.2, true)
	var corpo := PackedVector2Array()
	for i in 10:
		var a := TAU * i / 10.0 + 0.3
		corpo.append(c + Vector2(cos(a), sin(a)) * 15.0)
	ci.draw_colored_polygon(corpo, casca)
	corpo.append(corpo[0])
	ci.draw_polyline(corpo, traco, 1.5, true)
	ci.draw_circle(c + Vector2(0.5, 1), 11.0, Color("#e6fbff"), true, -1.0, true)
	for q: Vector3 in [Vector3(17, -5, 4), Vector3(19, 4, 3), Vector3(15, 11, 3.5)]:
		ci.draw_rect(Rect2(c + Vector2(q.x, q.y), Vector2(q.z, q.z)), casca)
	for lado: float in [-1.0, 1.0]:
		ci.draw_set_transform(meio + (c + Vector2(4.2 * lado + 0.5, 0.5)) * ESCALA_ROSTO, 0.0,
			Vector2(1.0, 1.55 + _brilho * 0.3) * ESCALA_ROSTO)
		ci.draw_circle(Vector2.ZERO, 2.1, Color("#14506e"), true, -1.0, true)
		ci.draw_circle(Vector2(0.5, -0.6), 0.7, Color.WHITE, true, -1.0, true)
	ci.draw_set_transform(Vector2.ZERO)
