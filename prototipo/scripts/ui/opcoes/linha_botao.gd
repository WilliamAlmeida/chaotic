class_name LinhaBotao
extends HBoxContainer
## Linha de uma opção de botão do painel Opções: rótulo e um botão que mostra o estado ("Ligado", "Ombro direito").
## O A (ou o clique) aperta o botão; quem ouve `apertado` muda a opção e chama `mostrar`.

## O botão foi apertado.
signal apertado

@export var rotulo := "":
	set(v):
		rotulo = v
		if is_node_ready():
			_rotulo.text = v

## Ícone da linha (biblioteca de ícones); "" = sem ícone.
@export var icone: StringName = &""

@onready var _rotulo: Label = %Rotulo
@onready var _botao: Button = %Botao

var _icone: Icone


func _ready() -> void:
	_rotulo.text = rotulo
	_icone = Icone.criar(icone, 30)
	_icone.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	add_child(_icone)
	move_child(_icone, 0)
	_botao.pressed.connect(apertado.emit)


## Troca o ícone da linha (o que mostra o estado, ex.: tela cheia ou janela).
func definir_icone(id: StringName) -> void:
	icone = id
	if _icone != null:
		_icone.id = id


## O ícone da linha (testes).
func icone_no() -> Icone:
	return _icone


## Texto do estado no botão.
func mostrar(texto: String) -> void:
	_botao.text = texto


## Texto do estado (testes).
func texto() -> String:
	return _botao.text


## O botão (foco e testes).
func botao() -> Button:
	return _botao
