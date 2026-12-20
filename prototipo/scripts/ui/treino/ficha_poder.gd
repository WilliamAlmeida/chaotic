class_name FichaPoderTreino
extends FichaDeck
## Ficha de um poder na grade do deck da Sala de Treino (cena ficha_poder.tscn): a mesma ficha do Acervo
## (FichaDeck: ícone do tipo, nome, dano com o bônus de elemento aceso pela criatura escolhida e recarga), sem o
## custo, porque o treino não tem orçamento (pedido de 2026-12-20: o treino com o visual do Acervo). A do deck ganha
## borda e fundo verdes; com o deck cheio, as de fora ficam apagadas (`bloqueada`).
## Clique ou A/Enter emite `ativada` (a tela põe ou tira do deck); foco ou mouse emite `focada` (detalhe).


func _ready() -> void:
	super._ready()
	%Custo.visible = false


## Preenche a ficha com o poder `p` (a recarga é a do treino, sem o bônus de Mente).
func definir_poder(p: PoderDados) -> void:
	definir(p, no_deck, elementos_dono, EstiloTreino.recarga(p), true)


## Elementos da criatura escolhida: acendem o bônus de elemento na linha de números.
func usar_elementos(elementos: Array) -> void:
	if elementos == elementos_dono:
		return
	elementos_dono = elementos
	if is_node_ready():
		%Numeros.queue_redraw()


## Marca a ficha como dentro/fora do deck e apagada (deck cheio) ou não.
func marcar(p_no_deck: bool, p_bloqueada: bool) -> void:
	no_deck = p_no_deck
	bloqueada = p_bloqueada
	_estilo()


## No treino o A/Enter ativa a ficha também sem o foco (a tela manda o evento para a ficha escolhida).
func _gui_input(event: InputEvent) -> void:
	var botao := event as InputEventMouseButton
	if botao != null and botao.pressed and botao.button_index == MOUSE_BUTTON_LEFT:
		grab_focus()
		ativada.emit(self)
		accept_event()
	elif event.is_action_pressed(&"ui_accept"):
		ativada.emit(self)
		accept_event()
