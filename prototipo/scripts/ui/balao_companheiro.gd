class_name BalaoCompanheiro
extends PanelContainer
## Balão de fala do companheiro na HUD da exploração (cena balao_companheiro.tscn; narrativa-exploracao.md): retrato,
## nome e o texto escrito letra a letra. Fica o tempo de ler e some sozinho. Nunca pega foco, clique nem entrada.

## Cor do companheiro (retrato, nome e borda).
const COR := Color("#7fe8ff")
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


## Retrato do Lume: um núcleo de luz com halo, que acende quando começa a falar.
func _desenhar_retrato() -> void:
	var ci: Control = %Retrato
	var c := ci.size / 2.0
	for i in 4:
		ci.draw_circle(c, 24.0 - i * 4.0 + _brilho * 3.0, Color(COR, 0.08 + i * 0.05 + _brilho * 0.1), true, -1.0, true)
	ci.draw_circle(c, 9.0 + _brilho * 2.0, Color(1, 1, 1, 0.95), true, -1.0, true)
	ci.draw_arc(c, 17.0, 0.0, TAU, 32, Color(COR, 0.8), 2.0, true)
