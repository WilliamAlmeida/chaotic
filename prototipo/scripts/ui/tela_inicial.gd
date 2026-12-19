class_name TelaInicial
extends Control
## Tela inicial (salvar-e-carregar.md, "Tela inicial"): Continuar (só com save legível), Novo jogo (pede
## confirmação se já existe save) e Sair. Só apresentação: emite pedidos e a raiz (main.gd) decide.
## Visual pelo guia de interface (design/ux/guia-de-interface.md): arena do jogo ao fundo (FundoTitulo), título e
## botões à esquerda sobre um véu escuro (Continuar dourado, com uma luz passando), a tag do
## A/B dentro de cada botão (sem barra de dicas no canto) e a confirmação como janela de ouro.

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
@onready var _moldura: Control = %Moldura
@onready var _confirmacao: Control = %Confirmacao
@onready var _confirmar: Button = %Confirmar
@onready var _voltar: Button = %Voltar

## Tempo (ms) em que o A/Enter fica sem efeito logo depois de abrir a confirmação: o foco abre no "Começar jogo
## novo", e um A apertado duas vezes sem querer (o do "Novo jogo" e mais um) não pode apagar o progresso.
const CARENCIA_CONFIRMAR_MS := 400

var _tem_save := false
var _aberta_em := -100000


func _ready() -> void:
	add_to_group(Fluxo.GRUPO_FOCO)
	_continuar.pressed.connect(continuar_pedido.emit)
	_novo_jogo.pressed.connect(_ao_novo_jogo)
	_sair.pressed.connect(sair_pedido.emit)
	_confirmar.pressed.connect(novo_jogo_pedido.emit)
	_voltar.pressed.connect(_fechar_confirmacao)
	# Tags (padrão do GlifoBotao): B fixo no Voltar da confirmação; o A aparece no botão com o foco. Cada botão
	# mostra a própria tag, então a tela não tem barra de dicas no canto.
	GlifoBotao.no_botao(_voltar, &"voltar")
	for b: Button in [_continuar, _novo_jogo, _sair, _confirmar, _voltar]:
		GlifoBotao.no_foco(b)
	_confirmacao.visible = false
	# Luz passando no Continuar: o shader precisa do tamanho do botão.
	var brilho := _continuar.material as ShaderMaterial
	_continuar.resized.connect(func() -> void: brilho.set_shader_parameter(&"tamanho", _continuar.size))


## Item do menu com o foco (para teste).
func item_em_foco() -> Control:
	var c := get_viewport().gui_get_focus_owner()
	return c if c is Button and is_ancestor_of(c) else null


## B/Esc (ui_cancel) com a confirmação de "Novo jogo" aberta vale o Voltar. Sem ela, a tela não tem para onde voltar.
func _input(event: InputEvent) -> void:
	if _confirmacao.visible and event.is_action_pressed(&"ui_accept") \
			and Time.get_ticks_msec() - _aberta_em < CARENCIA_CONFIRMAR_MS:
		get_viewport().set_input_as_handled()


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
	# O painel do menu some junto (não sobra moldura vazia) e o foco do controle não escapa da janela.
	_moldura.visible = false
	_confirmacao.visible = true
	_aberta_em = Time.get_ticks_msec()
	_confirmar.grab_focus()


func _fechar_confirmacao() -> void:
	_confirmacao.visible = false
	_moldura.visible = true
	if _continuar.visible:
		_continuar.grab_focus()
	else:
		_novo_jogo.grab_focus()


## Foco no botão certo do momento: Começar jogo novo na confirmação; senão Continuar (ou Novo jogo, sem jogo salvo)
## (Fluxo.GRUPO_FOCO).
func foco_inicial() -> void:
	if _confirmacao.visible:
		_confirmar.grab_focus()
	elif _continuar.visible:
		_continuar.grab_focus()
	else:
		_novo_jogo.grab_focus()
