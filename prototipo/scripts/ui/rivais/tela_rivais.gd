class_name TelaRivais
extends Control
## Tela Rivais (cena tela_rivais.tscn; production/planos/tela-rivais.md): a escada da Rede com os rivais em 3D, um por
## degrau (PalcoRivais), e o painel do escolhido (PainelRival), de moldura verde no vencido. Só consulta, aberta pela Pausa como o Bestiário: quem
## falta, onde procurar e como cada um luta. Desafia-se falando com eles na Arena.
## Direcional ou LB/RB andam pela escada (as pontas dão a volta) e B fecha. Mouse: passar ou clicar escolhe, a rolagem
## anda. O A não faz nada aqui, então não há dica de A.
## Quem abre faz: `var tela := CENA.instantiate(); pai.add_child(tela); tela.fechado.connect(...); tela.abrir()`.

## O jogador fechou a tela (B, Esc ou o botão Voltar). Quem abriu remove a tela.
signal fechado

## Quanto o analógico precisa sair do centro para andar, e voltar para poder andar de novo.
const ANALOGICO_ANDA := 0.6
const ANALOGICO_SOLTA := 0.35

## false = não lê o mouse (testes e capturas).
var usar_mouse := true

var _ordem: Array[NpcDados] = []
var _vencidos: Array[StringName] = []
var _conhecidos: Array[StringName] = []
var _escolhido := 0
var _analogico_preso := false

@onready var _palco: PalcoRivais = %Palco
@onready var _painel: PainelRival = %Rival
@onready var _moldura: PanelContainer = %Painel
@onready var _voltar: Button = %Voltar


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_voltar.pressed.connect(fechado.emit)
	GlifoBotao.no_botao(_voltar, &"voltar")
	(%Visao as SubViewport).msaa_3d = get_viewport().msaa_3d


## A tela cobre tudo: enquanto ela está aberta, a cena atrás não é desenhada.
func _enter_tree() -> void:
	get_viewport().disable_3d = true


func _exit_tree() -> void:
	get_viewport().disable_3d = false


## Mostra a escada, com o próximo desafio escolhido. Sem argumentos, lê o jogo em andamento.
func abrir(vencidos: Variant = null, conhecidos: Variant = null) -> void:
	var estado := Jogo.estado
	_ordem = Dados.npcs_em_ordem()
	_vencidos.assign(vencidos if vencidos != null else (estado.npcs_vencidos if estado != null else []))
	_conhecidos.assign(EscadaNpcs._lista(conhecidos))
	var situacoes: Array[int] = []
	for npc in _ordem:
		situacoes.append(situacao(npc))
	_palco.montar(_ordem, situacoes)
	_mostrar(maxi(0, _ordem.find(EscadaNpcs.proximo(_ordem, _vencidos))), false)


## Situação de um rival na escada mostrada.
func situacao(npc: NpcDados) -> EscadaNpcs.Situacao:
	return EscadaNpcs.situacao(npc, _ordem, _vencidos, _conhecidos)


## Escolhe o rival `i` da escada (o mesmo que andar até ele).
func escolher(i: int) -> void:
	if i == _escolhido or i < 0 or i >= _ordem.size():
		return
	_mostrar(i, true)
	Som.tocar(&"ui_foco")


## Anda `passo` degraus (as pontas dão a volta).
func mover(passo: int) -> void:
	escolher(posmod(_escolhido + passo, _ordem.size()))


## Rival escolhido agora.
func rival() -> NpcDados:
	return _ordem[_escolhido] if _escolhido < _ordem.size() else null


func painel() -> PainelRival:
	return _painel


func palco() -> PalcoRivais:
	return _palco


## Mouse em `p`: passar por um rival escolhe.
func apontar(p: Vector2) -> void:
	var i := _palco.rival_em(p)
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if i >= 0 else Control.CURSOR_ARROW
	escolher(i)


func _mostrar(i: int, com_gesto: bool) -> void:
	_escolhido = i
	var npc := _ordem[i]
	_palco.escolher(i, com_gesto)
	# A cor da moldura diz que já foi vencido (sem texto).
	_moldura.theme_type_variation = &"PainelVerde" if situacao(npc) == EscadaNpcs.Situacao.VENCIDO else &"PainelOuro"
	_painel.mostrar(npc, situacao(npc), EscadaNpcs.requisito(npc, _ordem, _vencidos, _conhecidos))


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventJoypadMotion:
		_entrada_analogico()
	elif event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		fechado.emit()
	elif event.is_action_pressed(&"ui_left") or event.is_action_pressed(&"ui_down") \
			or event.is_action_pressed(&"interface_montagem_ant"):
		get_viewport().set_input_as_handled()
		mover(-1)
	elif event.is_action_pressed(&"ui_right") or event.is_action_pressed(&"ui_up") \
			or event.is_action_pressed(&"interface_montagem_prox"):
		get_viewport().set_input_as_handled()
		mover(1)


## O analógico manda um evento a cada tremida: um degrau por empurrão, e só de novo depois de voltar ao centro.
func _entrada_analogico() -> void:
	var v := Input.get_vector(&"ui_left", &"ui_right", &"ui_down", &"ui_up")
	if v.length() < ANALOGICO_SOLTA:
		_analogico_preso = false
	elif v.length() >= ANALOGICO_ANDA and not _analogico_preso:
		_analogico_preso = true
		get_viewport().set_input_as_handled()
		mover(1 if v.x + v.y > 0.0 else -1)


func _gui_input(event: InputEvent) -> void:
	if not usar_mouse:
		return
	if event is InputEventMouseMotion:
		apontar((event as InputEventMouseMotion).position)
	elif event is InputEventMouseButton and event.is_pressed():
		match (event as InputEventMouseButton).button_index:
			MOUSE_BUTTON_LEFT:
				apontar((event as InputEventMouseButton).position)
			MOUSE_BUTTON_WHEEL_UP:
				mover(1)
			MOUSE_BUTTON_WHEEL_DOWN:
				mover(-1)
