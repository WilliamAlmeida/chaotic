class_name TelaInicial
extends Control
## Tela inicial (salvar-e-carregar.md, "Tela inicial"): Continuar (só com save legível), Novo jogo (pede
## confirmação se já existe save) e Sair. Só apresentação: emite pedidos e a raiz (main.gd) decide.
## Visual pelo guia de interface (design/ux/guia-de-interface.md): arena do jogo ao fundo (FundoTitulo), título e
## botões à esquerda sobre um véu escuro, glifos de Escolher/Voltar embaixo e a confirmação como janela de ouro.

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
@onready var _glifo_foco: GlifoBotao = %GlifoFoco

var _tem_save := false
var _alvo_foco: Control


func _ready() -> void:
	add_to_group(Fluxo.GRUPO_FOCO)
	_continuar.pressed.connect(continuar_pedido.emit)
	_novo_jogo.pressed.connect(_ao_novo_jogo)
	_sair.pressed.connect(sair_pedido.emit)
	_confirmar.pressed.connect(novo_jogo_pedido.emit)
	_voltar.pressed.connect(_fechar_confirmacao)
	_confirmacao.visible = false
	get_viewport().gui_focus_changed.connect(_ao_mudar_foco)


## Item do menu com o foco (para teste).
func item_em_foco() -> Control:
	return _alvo_foco


## Glifo de Confirmar à direita do botão com o foco (padrão do menu).
func _ao_mudar_foco(c: Control) -> void:
	_alvo_foco = c if c is Button and is_ancestor_of(c) else null
	_glifo_foco.visible = _alvo_foco != null


## O glifo segue o botão (o layout pode mudar depois do foco: janela, primeiro quadro).
func _process(_delta: float) -> void:
	if _alvo_foco == null or not is_instance_valid(_alvo_foco) or not _alvo_foco.is_visible_in_tree():
		_glifo_foco.visible = false
		return
	var r := _alvo_foco.get_global_rect()
	var inv := get_global_transform().affine_inverse()
	var p := inv * r.position
	_glifo_foco.position = p + Vector2(r.size.x - _glifo_foco.size.x - 14.0, r.size.y * 0.5 - 14.0)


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
	# Os botões de trás somem para o foco do controle não escapar da janela.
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


## Foco no botão certo do momento: Voltar na confirmação; senão Continuar (ou Novo jogo, sem jogo salvo)
## (Fluxo.GRUPO_FOCO).
func foco_inicial() -> void:
	if _confirmacao.visible:
		_voltar.grab_focus()
	elif _continuar.visible:
		_continuar.grab_focus()
	else:
		_novo_jogo.grab_focus()
