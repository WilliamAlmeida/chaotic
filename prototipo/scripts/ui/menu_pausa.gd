class_name MenuPausa
extends Control
## Menu da Pausa (CamadaPausa). Navegável só com controle: o primeiro botão recebe o foco ao abrir.

signal continuar_pedido
signal voltar_salao_pedido
signal sair_pedido

@onready var _continuar: Button = %Continuar
@onready var _voltar_salao: Button = %VoltarSalao
@onready var _sair: Button = %Sair


func _ready() -> void:
	_continuar.pressed.connect(continuar_pedido.emit)
	_voltar_salao.pressed.connect(voltar_salao_pedido.emit)
	_sair.pressed.connect(sair_pedido.emit)


## Esconde "Voltar ao Salão" quando o jogador já está no Salão e dá foco ao primeiro botão.
func abrir(tipo_cena: StringName) -> void:
	_voltar_salao.visible = tipo_cena != &"salao"
	_continuar.grab_focus()


## Botão que tem o foco (para teste).
func botao_focado() -> Control:
	return get_viewport().gui_get_focus_owner()
