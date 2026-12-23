class_name LinhaOpcao
extends HBoxContainer
## Base das linhas do painel Opções (2026-12-22): o rótulo à esquerda e um controle à direita, sem moldura. A linha com o
## foco ganha a mesma faixa azul dos itens da Pausa (ItemMenu). O mouse por cima dá o foco.

@export var rotulo := "":
	set(v):
		rotulo = v
		if is_node_ready():
			_rotulo.text = v

@onready var _rotulo: Label = %Rotulo

var _aceso := 0.0


func _ready() -> void:
	_rotulo.text = rotulo
	mouse_filter = Control.MOUSE_FILTER_PASS
	var focar := func() -> void: controle().grab_focus()
	mouse_entered.connect(focar)
	controle().mouse_entered.connect(focar)
	_pintar()


## O controle da linha, que recebe o foco.
func controle() -> Control:
	return null


## Textos da linha que ficam dourados com o foco.
func _textos() -> Array[Control]:
	return [_rotulo]


func _process(delta: float) -> void:
	var alvo := 1.0 if controle().has_focus() else 0.0
	if is_equal_approx(_aceso, alvo):
		return
	_aceso = move_toward(_aceso, alvo, ItemMenu.RAPIDEZ * delta)
	_pintar()


func _pintar() -> void:
	var cor := Tema.TEXTO.lerp(Tema.OURO_CLARO, _aceso)
	for no in _textos():
		for nome: StringName in [&"font_color", &"font_focus_color", &"font_hover_color", &"font_pressed_color"]:
			no.add_theme_color_override(nome, cor)
	queue_redraw()


func _draw() -> void:
	ItemMenu.desenhar_faixa(self, Rect2(-130.0, 0.0, size.x + 190.0, size.y), smoothstep(0.0, 1.0, _aceso))
