class_name TelaInicial
extends Control
## Tela inicial (salvar-e-carregar.md, "Tela inicial"): Continuar (só com save legível), Novo jogo (pede
## confirmação se já existe save), Opções (painel PainelOpcoes, o mesmo da Pausa) e Sair. Só apresentação: emite pedidos e a raiz (main.gd) decide.
## Visual do conceito docs/gui-conceito/telas-novas/inicio.webp (2026-12-23): arena do jogo ao fundo (FundoTitulo) à
## vista no meio da tela, título centrado em cima e o menu numa linha embaixo (LinhaMenu com ItemInicio), sem molduras
## nem ícones; a data do save fica debaixo do Continuar. A confirmação de Novo jogo é uma janela de ouro.

## Carregar o save e seguir para o Salão.
signal continuar_pedido
## Começar um jogo novo (já confirmado quando havia save).
signal novo_jogo_pedido
signal sair_pedido

@onready var _continuar: Button = %Continuar
@onready var _novo_jogo: Button = %NovoJogo
@onready var _opcoes_botao: Button = %Opcoes
@onready var _opcoes: PainelOpcoes = %PainelOpcoes
@onready var _sair: Button = %Sair
@onready var _info_save: Label = %InfoSave
@onready var _aviso: Label = %Aviso
@onready var _moldura: Control = %Moldura
@onready var _coluna: Control = %Coluna
@onready var _linha: LinhaMenu = %Botoes
@onready var _confirmacao: Control = %Confirmacao
@onready var _confirmar: Button = %Confirmar
@onready var _voltar: Button = %Voltar
@onready var _veu: Control = $Veu

## Tempo (ms) em que o A/Enter fica sem efeito logo depois de abrir a confirmação. O foco já abre no Voltar (pedido
## de 2026-12-20), e a carência ainda segura um A repetido que, com o foco movido, apagaria o progresso.
const CARENCIA_CONFIRMAR_MS := 400

## Entrada: o título desce e o menu sobe até o lugar (px e s).
const DESLIZE_ENTRADA := 36.0
const DURACAO_ENTRADA := 0.7

var _tem_save := false
var _aberta_em := -100000


func _ready() -> void:
	add_to_group(Fluxo.GRUPO_FOCO)
	_continuar.pressed.connect(continuar_pedido.emit)
	_novo_jogo.pressed.connect(_ao_novo_jogo)
	_sair.pressed.connect(sair_pedido.emit)
	_opcoes_botao.pressed.connect(abrir_opcoes)
	_opcoes.fechado.connect(_fechar_opcoes)
	_confirmar.pressed.connect(novo_jogo_pedido.emit)
	_voltar.pressed.connect(_fechar_confirmacao)
	# Tags da confirmação: B fixo no Voltar; o A aparece no botão com o foco. Os itens do menu têm a própria.
	GlifoBotao.no_botao(_voltar, &"voltar")
	for b: Button in [_confirmar, _voltar]:
		GlifoBotao.no_foco(b)
	_linha.draw.connect(_posicionar_info)
	# Versão do jogo (project.godot, application/config/version), só os dois primeiros números.
	var versao := str(ProjectSettings.get_setting("application/config/version", "1.0")).split(".")
	(%Versao as Label).text = "VERSÃO %s" % ".".join(versao.slice(0, 2))
	_confirmacao.visible = false
	_entrar()


func _entrar() -> void:
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	for par: Array in [[%Titulo, -1.0, 0.0], [_moldura, 1.0, 0.2]]:
		var no: Control = par[0]
		var y := no.position.y
		no.position.y = y + DESLIZE_ENTRADA * float(par[1])
		no.modulate.a = 0.0
		tw.tween_property(no, ^"position:y", y, DURACAO_ENTRADA).set_delay(par[2])
		tw.tween_property(no, ^"modulate:a", 1.0, DURACAO_ENTRADA).set_delay(par[2])


## A data do save acompanha o Continuar, centrada no texto dele.
func _posicionar_info() -> void:
	_info_save.position.x = _linha.position.x + _continuar.position.x + (_continuar as ItemInicio).meio_do_texto() \
			- _info_save.size.x * 0.5


## Abre o painel Opções por cima do menu (B ou Voltar fecham e devolvem o foco ao botão Opções).
func abrir_opcoes() -> PainelOpcoes:
	if _opcoes.aberto():
		return _opcoes
	_coluna.visible = false # título e menu saem de baixo: o painel ocupa a tela sozinho
	_opcoes.abrir()
	return _opcoes


## O painel Opções (aberto ou não; testes).
func painel_opcoes() -> PainelOpcoes:
	return _opcoes


func _fechar_opcoes() -> void:
	_coluna.visible = true
	_opcoes_botao.grab_focus()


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
	_linha.ligar_vizinhos()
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
	# O menu some junto e o foco do controle não escapa da janela. O véu também some: o escurecer da janela cobre a
	# tela inteira por igual (pedido de 2026-12-20).
	_moldura.visible = false
	_veu.visible = false
	_confirmacao.visible = true
	_aberta_em = Time.get_ticks_msec()
	# Foco no Voltar: apagar o progresso pede mover o foco de propósito.
	_voltar.grab_focus()


func _fechar_confirmacao() -> void:
	_confirmacao.visible = false
	_moldura.visible = true
	_veu.visible = true
	if _continuar.visible:
		_continuar.grab_focus()
	else:
		_novo_jogo.grab_focus()


## Foco no botão certo do momento: Voltar na confirmação; senão Continuar (ou Novo jogo, sem jogo salvo)
## (Fluxo.GRUPO_FOCO).
func foco_inicial() -> void:
	if _opcoes.aberto():
		_opcoes.foco_inicial()
	elif _confirmacao.visible:
		_voltar.grab_focus()
	elif _continuar.visible:
		_continuar.grab_focus()
	else:
		_novo_jogo.grab_focus()
