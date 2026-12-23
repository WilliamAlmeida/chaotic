class_name LinhaBotao
extends LinhaOpcao
## Linha de uma opção de botão do painel Opções: rótulo e o estado em texto ("Ligado", "Ombro direito").
## O A (ou o clique em qualquer ponto da linha) aperta o botão; quem ouve `apertado` muda a opção e chama `mostrar`.

## O botão foi apertado.
signal apertado

@onready var _botao: Button = %Botao


func _ready() -> void:
	super()
	_botao.pressed.connect(apertado.emit)


func controle() -> Control:
	return %Botao


func _textos() -> Array[Control]:
	return [_rotulo, %Botao]


func _gui_input(event: InputEvent) -> void:
	var clique := event as InputEventMouseButton
	if clique != null and clique.pressed and clique.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		_botao.pressed.emit()


## Texto do estado no botão.
func mostrar(texto: String) -> void:
	_botao.text = texto


## Texto do estado (testes).
func texto() -> String:
	return _botao.text


## O botão (foco e testes).
func botao() -> Button:
	return _botao
