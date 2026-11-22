class_name LinhaPoder
extends PanelContainer
## Uma carta de poder do deck em linha larga (cena linha_poder.tscn), legível em 1280x720: ícone do tipo,
## nome grande, custo, dano, recarga e uma linha de efeito. A do deck ganha borda e selo verdes.
## Clique ou A/Enter emite `ativada` (a Tela da pasta move a carta de bloco); foco ou mouse emite `focada`.

## Pediu para mover a carta de bloco.
signal ativada(linha: LinhaPoder)
## Ganhou o foco ou o mouse: a Tela mostra a carta no painel de detalhe.
signal focada(linha: LinhaPoder)

const COR_DECK := Color("#4fd27a")
const COR_TEXTO_SECUNDARIO := Color("#d3dbe6")
const COR_EFEITO := Color("#c3cddb")

var poder: PoderDados
## A carta está no bloco "No deck".
var no_deck := false
## Elementos do monstro escolhido (acendem o bônus elemental).
var elementos_dono: Array = []

var _hover := false


func _ready() -> void:
	focus_mode = Control.FOCUS_ALL
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_entered.connect(func() -> void:
		_hover = true
		_estilo()
		focada.emit(self))
	mouse_exited.connect(func() -> void:
		_hover = false
		_estilo())
	focus_entered.connect(func() -> void:
		_estilo()
		focada.emit(self))
	focus_exited.connect(_estilo)
	%Icone.draw.connect(_desenhar_icone)
	%Custo.draw.connect(_desenhar_custo)
	_estilo()


## Preenche a linha. `recarga` em segundos (antes do bônus de Mente); `cantico` liga o texto das condições dele.
func definir(p: PoderDados, p_no_deck: bool, elementos: Array, recarga: float, cantico: bool) -> void:
	poder = p
	no_deck = p_no_deck
	elementos_dono = elementos
	%Nome.text = p.nome
	%Numeros.text = LinhaPoder.texto_numeros(p, elementos, recarga)
	%Efeito.text = LinhaPoder.texto_efeito(p, cantico)
	%Selo.visible = no_deck
	_estilo()
	%Icone.queue_redraw()
	%Custo.queue_redraw()


## "Projétil · Dano 8 (+6 Maré) · Recarga 4,1 s".
static func texto_numeros(p: PoderDados, elementos: Array, recarga: float) -> String:
	var partes := PackedStringArray()
	partes.append(str(PoderDados.ARQUETIPOS.get(p.arquetipo, "")))
	var dano := "Dano %d" % int(p.dano_base)
	for el: String in p.bonus_elemento:
		if elementos.has(el):
			dano += " (+%d %s)" % [p.bonus_elemento[el], str(Regras.ELEMENTOS[el]["nome"])]
	partes.append(dano)
	partes.append(("Recarga %.1f s" % recarga).replace(".", ","))
	# Espaço não separável dentro de cada parte: a quebra de linha só cai entre as partes.
	for i in partes.size():
		partes[i] = partes[i].replace(" ", " ")
	return "  ·  ".join(partes)


## Linha de efeito para o jogador (sem as condições que dependem do Cântico desligado).
static func texto_efeito(p: PoderDados, cantico: bool) -> String:
	var texto := ""
	if p.condicao != null:
		texto = p.condicao.descrever_para_jogador(cantico)
	if texto == "":
		var extras := PackedStringArray()
		if p.atordoamento > 0.0:
			extras.append(("Atordoa o alvo por %.1f s." % p.atordoamento).replace(".", ","))
		if p.empurrao > 0.0:
			extras.append("Empurra o alvo.")
		if p.teleguiado > 0.0:
			extras.append("Persegue o alvo.")
		texto = " ".join(extras) if not extras.is_empty() else "Sem efeito extra."
	return texto


func _gui_input(event: InputEvent) -> void:
	var botao := event as InputEventMouseButton
	if botao != null and botao.pressed and botao.button_index == MOUSE_BUTTON_LEFT:
		ativada.emit(self)
		accept_event()
	elif has_focus() and event.is_action_pressed(&"ui_accept"):
		ativada.emit(self)
		accept_event()


func _estilo() -> void:
	var borda := COR_DECK if no_deck else Color(Tema.MEDIO, 0.9)
	var fundo := Color("#17261e") if no_deck else Color("#151c27")
	var largura := 2
	if has_focus():
		borda = Tema.OURO_CLARO
		largura = 4
	elif _hover:
		borda = borda.lightened(0.35)
		fundo = fundo.lightened(0.06)
	var caixa := Tema.caixa(fundo, borda, largura, 10).duplicate() as StyleBoxFlat
	caixa.content_margin_left = 12
	caixa.content_margin_right = 12
	caixa.content_margin_top = 10
	caixa.content_margin_bottom = 10
	add_theme_stylebox_override(&"panel", caixa)


func _desenhar_icone() -> void:
	var ci: Control = %Icone
	if poder == null:
		return
	var c := ci.size / 2.0
	var el := poder.elemento_principal()
	var cor: Color = Regras.ELEMENTOS[el]["cor"] if el != "" else Tema.MOLDURA_NEUTRA[1]
	var clara: Color = Regras.ELEMENTOS[el]["clara"] if el != "" else Tema.MOLDURA_NEUTRA[2]
	Icones.chip(ci, c, 30, cor)
	Icones.arquetipo(ci, poder.arquetipo, c, 16, clara)
	if no_deck:
		# Selo verde de "no deck": círculo com um visto no canto.
		var s := Vector2(ci.size.x - 10, 10)
		ci.draw_circle(s, 11, Icones.CONTORNO)
		ci.draw_circle(s, 9, COR_DECK)
		ci.draw_polyline(PackedVector2Array([s + Vector2(-5, 0), s + Vector2(-1, 4), s + Vector2(5, -4)]),
			Color.WHITE, 2.5, true)


func _desenhar_custo() -> void:
	var ci: Control = %Custo
	if poder == null:
		return
	var c := ci.size / 2.0
	Icones.chip(ci, c, 26, Tema.OURO)
	Tema.texto(ci, Tema.fonte("numero"), c + Vector2(-26, 11), str(poder.custo), 32, Tema.OURO_CLARO, 52,
		HORIZONTAL_ALIGNMENT_CENTER, 3)
