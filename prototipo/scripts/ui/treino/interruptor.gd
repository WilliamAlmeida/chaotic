class_name InterruptorTreino
extends PanelContainer
## Interruptor de verdade (cena interruptor.tscn): rótulo à esquerda e uma chave liga/desliga à direita, com o
## botão deslizando e o trilho ficando verde quando ligado (Tema.interruptor, desenhado em código).
## A linha inteira é clicável; com foco, A/Enter/Espaço alterna.

## O jogador ligou ou desligou (definir() não emite).
signal alternado(ligado: bool)

## Texto do rótulo.
@export var texto := "":
	set(valor):
		texto = valor
		if is_node_ready():
			%Rotulo.text = valor

## Estado atual.
var ligado := false

var _t := 0.0
var _mouse := false
var _animacao: Tween


func _ready() -> void:
	%Rotulo.text = texto
	%Chave.draw.connect(func() -> void:
		Tema.interruptor(%Chave, Rect2(Vector2.ZERO, %Chave.size), _t, has_focus()))
	mouse_entered.connect(func() -> void:
		_mouse = true
		_estilo())
	mouse_exited.connect(func() -> void:
		_mouse = false
		_estilo())
	focus_entered.connect(_estilo)
	focus_exited.connect(_estilo)
	_estilo()


## Põe o interruptor no estado `valor` sem emitir sinal.
func definir(valor: bool) -> void:
	if valor == ligado and is_equal_approx(_t, 1.0 if valor else 0.0):
		return
	ligado = valor
	_animar()


## Troca o estado e emite `alternado`.
func alternar() -> void:
	ligado = not ligado
	_animar()
	alternado.emit(ligado)


func _gui_input(event: InputEvent) -> void:
	var botao := event as InputEventMouseButton
	if botao != null and botao.pressed and botao.button_index == MOUSE_BUTTON_LEFT:
		grab_focus()
		alternar()
		accept_event()
	elif event.is_action_pressed(&"ui_accept"):
		alternar()
		accept_event()


func _animar() -> void:
	var alvo := 1.0 if ligado else 0.0
	if _animacao != null:
		_animacao.kill()
	if is_inside_tree():
		_animacao = create_tween()
		_animacao.tween_method(_passo, _t, alvo, 0.12)
	else:
		_passo(alvo)
	if is_node_ready():
		%Rotulo.add_theme_color_override(&"font_color", Tema.TEXTO if ligado else EstiloTreino.TEXTO_SECUNDARIO)


func _passo(t: float) -> void:
	_t = t
	if is_node_ready():
		%Chave.queue_redraw()


func _estilo() -> void:
	var fundo := Color(1, 1, 1, 0.06) if _mouse or has_focus() else Color(0, 0, 0, 0)
	var borda := Tema.OURO_CLARO if has_focus() else Color(0, 0, 0, 0)
	add_theme_stylebox_override(&"panel", EstiloTreino.moldura(fundo, borda, 3, 8, 8, 4))
	%Chave.queue_redraw()
