class_name LinhaSlider
extends LinhaOpcao
## Linha de um deslizante do painel Opções: rótulo, deslizante e o valor em porcentagem. Esquerda/direita (teclado e
## controle) mudam o valor; o mouse arrasta. Só apresenta: quem ouve o sinal aplica e grava (PainelOpcoes).

## O valor mudou por quem joga. `arrastando` é verdadeiro enquanto o mouse segura o puxador (grava-se ao soltar).
signal valor_mudou(valor: float, arrastando: bool)
## O mouse soltou o puxador.
signal soltou

@export var minimo := 0.0
@export var maximo := 1.0
@export var passo := 0.05

@onready var _slider: HSlider = %Slider
@onready var _valor: Label = %Valor

var _arrastando := false


func _ready() -> void:
	super()
	_slider.min_value = minimo
	_slider.max_value = maximo
	_slider.step = passo
	# O foco aparece na linha inteira: o puxador segue dourado, sem o ciano do tema.
	_slider.add_theme_icon_override(&"grabber_highlight", _slider.get_theme_icon(&"grabber"))
	_mostrar(_slider.value)
	_slider.value_changed.connect(_ao_mudar)
	_slider.drag_started.connect(func() -> void: _arrastando = true)
	_slider.drag_ended.connect(_ao_soltar)


func controle() -> Control:
	return %Slider


func _textos() -> Array[Control]:
	return [_rotulo, %Valor]


## Põe o valor sem emitir sinal (abrir o painel, desfazer).
func definir(valor: float) -> void:
	_slider.set_value_no_signal(valor)
	_mostrar(valor)


## Valor atual.
func valor() -> float:
	return _slider.value


## O deslizante (foco e testes).
func slider() -> HSlider:
	return _slider


## Texto do valor ("100%").
func texto_valor() -> String:
	return _valor.text


func _ao_mudar(v: float) -> void:
	_mostrar(v)
	valor_mudou.emit(v, _arrastando)


func _ao_soltar(_mudou: bool) -> void:
	_arrastando = false
	soltou.emit()


func _mostrar(v: float) -> void:
	_valor.text = "%d%%" % roundi(v * 100.0)
