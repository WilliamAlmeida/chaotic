class_name LinhaSlider
extends HBoxContainer
## Linha de um deslizante do painel Opções: rótulo, deslizante e o valor em porcentagem. Esquerda/direita (teclado e
## controle) mudam o valor; o mouse arrasta. Só apresenta: quem ouve o sinal aplica e grava (PainelOpcoes).

## O valor mudou por quem joga. `arrastando` é verdadeiro enquanto o mouse segura o puxador (grava-se ao soltar).
signal valor_mudou(valor: float, arrastando: bool)
## O mouse soltou o puxador.
signal soltou

@export var rotulo := "":
	set(v):
		rotulo = v
		if is_node_ready():
			_rotulo.text = v
## Ícone da linha (biblioteca de ícones); "" = sem ícone.
@export var icone: StringName = &""
@export var minimo := 0.0
@export var maximo := 1.0
@export var passo := 0.05

@onready var _rotulo: Label = %Rotulo
@onready var _slider: HSlider = %Slider
@onready var _valor: Label = %Valor

var _arrastando := false
var _icone: Icone


func _ready() -> void:
	_rotulo.text = rotulo
	_icone = Icone.criar(icone, 30)
	_icone.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	add_child(_icone)
	move_child(_icone, 0)
	_slider.min_value = minimo
	_slider.max_value = maximo
	_slider.step = passo
	_mostrar(_slider.value)
	_slider.value_changed.connect(_ao_mudar)
	_slider.drag_started.connect(func() -> void: _arrastando = true)
	_slider.drag_ended.connect(_ao_soltar)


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


## O ícone da linha (testes).
func icone_no() -> Icone:
	return _icone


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
