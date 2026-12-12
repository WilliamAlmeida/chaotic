class_name TelaInicial
extends Control
## Tela inicial (salvar-e-carregar.md, "Tela inicial"): Continuar (só com save legível), Novo jogo (pede
## confirmação se já existe save) e Sair. Só apresentação: emite pedidos e a raiz (main.gd) decide.
## Interface provisória; o visual será revisto com os Menus (sistema 31).

## Carregar o save e seguir para o Salão.
signal continuar_pedido
## Começar um jogo novo (já confirmado quando havia save).
signal novo_jogo_pedido
signal sair_pedido

@onready var _continuar: Button = %Continuar
@onready var _novo_jogo: Button = %NovoJogo
@onready var _sair: Button = %Sair
@onready var _info_save: Label = %InfoSave
@onready var _aviso: Label = %Aviso
@onready var _botoes: Control = %Botoes
@onready var _confirmacao: Control = %Confirmacao
@onready var _confirmar: Button = %Confirmar
@onready var _voltar: Button = %Voltar

var _tem_save := false


func _ready() -> void:
	_continuar.pressed.connect(continuar_pedido.emit)
	_novo_jogo.pressed.connect(_ao_novo_jogo)
	_sair.pressed.connect(sair_pedido.emit)
	_confirmar.pressed.connect(novo_jogo_pedido.emit)
	_voltar.pressed.connect(_fechar_confirmacao)
	_confirmacao.visible = false


## B/Esc (ui_cancel) com a confirmação de "Novo jogo" aberta vale o Voltar. Sem ela, a tela não tem para onde voltar.
func _unhandled_input(event: InputEvent) -> void:
	if _confirmacao.visible and event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		_fechar_confirmacao()


## tem_save: há um save legível (mostra Continuar). info: linha sobre o save ("" esconde). aviso: problema com o
## save (corrompido, versão nova; "" esconde).
func configurar(tem_save: bool, info: String = "", aviso: String = "") -> void:
	_tem_save = tem_save
	_continuar.visible = tem_save
	_info_save.text = info
	_info_save.visible = tem_save and info != ""
	_aviso.text = aviso
	_aviso.visible = aviso != ""
	_fechar_confirmacao()


## Continuar está visível.
func continuar_visivel() -> bool:
	return _continuar.visible


## A confirmação de jogo novo está aberta.
func confirmacao_aberta() -> bool:
	return _confirmacao.visible


## Botão com o foco (para teste).
func botao_focado() -> Control:
	return get_viewport().gui_get_focus_owner()


func _ao_novo_jogo() -> void:
	if not _tem_save:
		novo_jogo_pedido.emit()
		return
	_botoes.visible = false
	_confirmacao.visible = true
	_voltar.grab_focus()


func _fechar_confirmacao() -> void:
	_confirmacao.visible = false
	_botoes.visible = true
	if _continuar.visible:
		_continuar.grab_focus()
	else:
		_novo_jogo.grab_focus()
