class_name FichaPoderTreino
extends PanelContainer
## Ficha de um poder na grade do deck da Sala de Treino (cena ficha_poder.tscn): ícone do tipo na cor do
## elemento, tipo, nome, dano, recarga e elemento. A que está no deck ganha fundo e borda verdes e o visto.
## Clique ou A/Enter emite `ativada` (a tela põe ou tira do deck); foco ou mouse emite `focada` (detalhe).

## Pediu para entrar ou sair do deck.
signal ativada(ficha: FichaPoderTreino)
## Ganhou o foco ou o mouse: a tela mostra o efeito completo no painel de detalhe.
signal focada(ficha: FichaPoderTreino)

var poder: PoderDados
## O poder está no deck.
var no_deck := false
## Deck cheio e este poder está fora: a ficha fica apagada.
var bloqueada := false

var _mouse := false


func _ready() -> void:
	mouse_entered.connect(func() -> void:
		_mouse = true
		_estilo()
		focada.emit(self))
	mouse_exited.connect(func() -> void:
		_mouse = false
		_estilo())
	focus_entered.connect(func() -> void:
		_estilo()
		focada.emit(self))
	focus_exited.connect(_estilo)
	%Icone.draw.connect(func() -> void:
		if poder != null:
			EstiloTreino.icone_poder(%Icone, poder, %Icone.size / 2.0, 18.0))
	%Marca.draw.connect(_desenhar_marca)
	%IconeDano.draw.connect(func() -> void:
		EstiloTreino.impacto(%IconeDano, %IconeDano.size / 2.0, 10.0, Tema.OURO))
	%IconeRecarga.draw.connect(func() -> void:
		EstiloTreino.relogio(%IconeRecarga, %IconeRecarga.size / 2.0, 9.0, EstiloTreino.TEXTO_SECUNDARIO))
	%Elemento.draw.connect(func() -> void:
		if poder != null and poder.elemento_principal() != "":
			Icones.elemento(%Elemento, poder.elemento_principal(), %Elemento.size / 2.0, 13.0))
	_estilo()


## Preenche a ficha com o poder `p`.
func definir(p: PoderDados) -> void:
	poder = p
	%Nome.text = p.nome
	%Tipo.text = EstiloTreino.nome_tipo(p)
	%Dano.text = str(int(p.dano_base))
	%Recarga.text = "%s s" % EstiloTreino.numero(EstiloTreino.recarga(p))
	%Icone.queue_redraw()
	%Elemento.queue_redraw()


## Marca a ficha como dentro/fora do deck e apagada (deck cheio) ou não.
func marcar(p_no_deck: bool, p_bloqueada: bool) -> void:
	no_deck = p_no_deck
	bloqueada = p_bloqueada
	_estilo()
	%Marca.queue_redraw()


func _gui_input(event: InputEvent) -> void:
	var botao := event as InputEventMouseButton
	if botao != null and botao.pressed and botao.button_index == MOUSE_BUTTON_LEFT:
		grab_focus()
		ativada.emit(self)
		accept_event()
	elif event.is_action_pressed(&"ui_accept"):
		ativada.emit(self)
		accept_event()


func _estilo() -> void:
	var borda := EstiloTreino.COR_DECK if no_deck else Color(Tema.MEDIO, 0.9)
	var fundo := EstiloTreino.FUNDO_FICHA_DECK if no_deck else EstiloTreino.FUNDO_FICHA
	var largura := 3 if no_deck else 2
	if has_focus():
		borda = Tema.OURO_CLARO
		largura = 4
		fundo = fundo.lightened(0.05)
	elif _mouse:
		borda = borda.lightened(0.35)
		fundo = fundo.lightened(0.07)
	add_theme_stylebox_override(&"panel", EstiloTreino.moldura(fundo, borda, largura, 10, 10, 6))
	var apagada := bloqueada and not has_focus() and not _mouse
	%Coluna.modulate = Color(1, 1, 1, 0.45) if apagada else Color.WHITE


func _desenhar_marca() -> void:
	var ci: Control = %Marca
	var c := ci.size / 2.0
	if no_deck:
		Tema.visto(ci, c, 12.0, EstiloTreino.COR_DECK.darkened(0.2))
	else:
		ci.draw_arc(c, 10.0, 0.0, TAU, 24, Color(Tema.MEDIO, 0.9), 2.0, true)
