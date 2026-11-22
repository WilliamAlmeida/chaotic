class_name MenuPausa
extends Control
## Menu da Pausa (CamadaPausa). Navegável só com controle: o primeiro botão recebe o foco ao abrir.

signal continuar_pedido
signal voltar_salao_pedido
signal sair_pedido
## Sala de Treino: voltar à tela de configuração do treino.
signal voltar_treino_pedido

@onready var _continuar: Button = %Continuar
@onready var _voltar_salao: Button = %VoltarSalao
@onready var _sair: Button = %Sair
@onready var _voltar_treino: Button = %VoltarTreino


func _ready() -> void:
	_continuar.pressed.connect(continuar_pedido.emit)
	_voltar_salao.pressed.connect(voltar_salao_pedido.emit)
	_sair.pressed.connect(sair_pedido.emit)
	_voltar_treino.pressed.connect(voltar_treino_pedido.emit)


## Esconde "Voltar ao Salão" quando o jogador já está no Salão e dá foco ao primeiro botão.
## treino: mostra "Voltar à configuração" e troca o texto de "Voltar ao Salão" por "Sair para o Salão".
func abrir(tipo_cena: StringName, treino := false) -> void:
	_voltar_salao.visible = tipo_cena != &"salao"
	_voltar_treino.visible = treino
	_voltar_salao.text = "Sair para o Salão" if treino else "Voltar ao Salão"
	_continuar.grab_focus()


## Botão que tem o foco (para teste).
func botao_focado() -> Control:
	return get_viewport().gui_get_focus_owner()
