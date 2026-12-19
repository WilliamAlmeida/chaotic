class_name BalaoAviso
extends PanelContainer
## Balão curto sobre um item da Tela da pasta (cena balao_aviso.tscn), para dizer por que uma ação não vale, como
## pôr a habilidade inata da criatura no deck (playtest de 2026-12-19). Aparece em cima do alvo (ou embaixo, sem
## espaço), fica `DURACAO` segundos e some sozinho. Não pega foco nem clique.

## Segundos visível antes de sumir.
const DURACAO := 2.6
## Distância entre o balão e o alvo (px).
const FOLGA := 10.0

var _tween: Tween


func _ready() -> void:
	add_theme_stylebox_override(&"panel", EstiloPasta.painel(Color(0.2, 0.07, 0.06, 0.96),
		Color(EstiloPasta.COR_ERRO, 0.9), 2, 10, 16, 10))


## Mostra `titulo` e `texto` junto de `alvo` e recomeça a contagem para sumir.
func mostrar(titulo: String, texto: String, alvo: Control) -> void:
	%Titulo.text = titulo
	%Texto.text = texto
	visible = true
	reset_size()
	var tela := get_viewport_rect().size
	var r := alvo.get_global_rect()
	var pos := Vector2(r.position.x + (r.size.x - size.x) / 2.0, r.position.y - size.y - FOLGA)
	if pos.y < 0.0:
		pos.y = r.end.y + FOLGA
	pos.x = clampf(pos.x, 8.0, maxf(8.0, tela.x - size.x - 8.0))
	global_position = pos
	if _tween != null:
		_tween.kill()
	modulate.a = 0.0
	_tween = create_tween()
	_tween.tween_property(self, ^"modulate:a", 1.0, 0.12)
	_tween.tween_interval(DURACAO)
	_tween.tween_property(self, ^"modulate:a", 0.0, 0.3)
	_tween.tween_callback(hide)


## Texto mostrado agora (para testes).
func texto() -> String:
	return %Texto.text
