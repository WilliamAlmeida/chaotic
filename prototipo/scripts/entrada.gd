extends Node
## Autoload "Entrada": contexto de entrada ativo e último dispositivo usado (ADR-0006).
## Não lê movimento nem ações de jogo: os consumidores leem o Input direto, filtrando pelo contexto.

enum Contexto { EXPLORACAO, REDE, INTERFACE }

## Emitido quando o Fluxo troca o contexto.
signal contexto_mudou(novo: Contexto)
## Emitido quando o tipo de dispositivo do último evento relevante muda.
signal dispositivo_mudou(tipo: StringName)
## Emitido quando o controle em uso desconecta durante a Rede ou a Exploração.
signal controle_desconectado()

const TECLADO_MOUSE: StringName = &"teclado_mouse"
const CONTROLE: StringName = &"controle"

## Contexto ativo; leitura livre, escrita só por definir_contexto.
var contexto: Contexto = Contexto.INTERFACE
## Tipo do último dispositivo usado; leitura livre.
var dispositivo: StringName = TECLADO_MOUSE

var _id_controle_ativo: int = -1


func _ready() -> void:
	Input.joy_connection_changed.connect(_on_joy_connection_changed)
	ligar_botoes_de_interface()


## Liga o A do controle a ui_accept e o B a ui_cancel. No Godot 4.7 essas ações embutidas só trazem teclas, e todas
## as telas confirmam e voltam por elas (teste no controle Xbox, 2026-12-13: A e B não respondiam em nenhuma tela).
## Pode ser chamada de novo: não duplica.
func ligar_botoes_de_interface() -> void:
	for par: Array in [[&"ui_accept", JOY_BUTTON_A], [&"ui_cancel", JOY_BUTTON_B]]:
		var acao: StringName = par[0]
		var botao: JoyButton = par[1]
		var tem := false
		for e: InputEvent in InputMap.action_get_events(acao):
			if e is InputEventJoypadButton and (e as InputEventJoypadButton).button_index == botao:
				tem = true
		if not tem:
			var b := InputEventJoypadButton.new()
			b.device = -1
			b.button_index = botao
			InputMap.action_add_event(acao, b)


## Liga `f` a dispositivo_mudou só enquanto `dono` está na árvore: desliga quando ele sai (e religa se voltar).
## Para funções anônimas, que ficariam ligadas depois de a tela ser liberada e quebrariam na próxima troca.
func ligar_enquanto(dono: Node, f: Callable) -> void:
	var ligar := func() -> void:
		if not dispositivo_mudou.is_connected(f):
			dispositivo_mudou.connect(f)
	var desligar := func() -> void:
		if dispositivo_mudou.is_connected(f):
			dispositivo_mudou.disconnect(f)
	dono.tree_entered.connect(ligar)
	dono.tree_exiting.connect(desligar)
	if dono.is_inside_tree():
		ligar.call()


func _input(event: InputEvent) -> void:
	# Nunca marca o evento como tratado: só observa.
	var tipo := _classificar(event)
	if tipo == &"":
		return
	if tipo == CONTROLE:
		_id_controle_ativo = event.device
	if tipo != dispositivo:
		dispositivo = tipo
		dispositivo_mudou.emit(tipo)


## Troca o contexto de entrada. Invariante de API: só o Fluxo chama.
func definir_contexto(c: Contexto) -> void:
	if c == contexto:
		return
	contexto = c
	contexto_mudou.emit(c)


## true se o contexto ativo é c.
func em(c: Contexto) -> bool:
	return contexto == c


## Tipo do dispositivo de um evento, ou &"" se ele não conta (drift do analógico, outros eventos).
func _classificar(event: InputEvent) -> StringName:
	if event is InputEventKey or event is InputEventMouseButton or event is InputEventMouseMotion:
		return TECLADO_MOUSE
	if event is InputEventJoypadButton:
		return CONTROLE
	if event is InputEventJoypadMotion:
		var ajustes: AjustesEntrada = Dados.ajustes(&"entrada")
		if absf(event.axis_value) >= ajustes.zona_morta_dispositivo:
			return CONTROLE
	return &""


func _on_joy_connection_changed(device: int, conectado: bool) -> void:
	if conectado or device != _id_controle_ativo:
		return
	if contexto == Contexto.REDE or contexto == Contexto.EXPLORACAO:
		controle_desconectado.emit()
