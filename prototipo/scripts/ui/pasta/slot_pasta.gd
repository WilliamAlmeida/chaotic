class_name SlotPasta
extends PanelContainer
## Slot compacto de Equipamento, Local ou Cântico na Tela da pasta (cena slot_pasta.tscn): miniatura da carta,
## nome e o efeito em uma linha, com setas para trocar entre as cartas da coleção. Com o foco, A/Enter passa
## para a próxima. O texto completo fica no painel de detalhe.

## Pediu a carta anterior (-1) ou a próxima (+1).
signal mudou(passo: int)
## Ganhou o foco ou o mouse: a Tela mostra a carta no painel de detalhe.
signal focado

const TITULOS := {"equipamento": "EQUIPAMENTO", "cantico": "CÂNTICO", "local": "CENÁRIO"}

@export_enum("equipamento", "cantico", "local") var tipo := "equipamento"

## Carta mostrada (null com o slot bloqueado).
var recurso: Resource

var _hover := false
var _total := 0


func _ready() -> void:
	focus_mode = Control.FOCUS_ALL
	mouse_filter = Control.MOUSE_FILTER_STOP
	%Titulo.text = TITULOS[tipo]
	%Titulo.add_theme_color_override(&"font_color", _cor().lightened(0.25))
	%Icone.draw.connect(_desenhar_icone)
	%SetaEsquerda.pressed.connect(_pedir.bind(-1))
	%SetaDireita.pressed.connect(_pedir.bind(1))
	mouse_entered.connect(func() -> void:
		_hover = true
		_estilo()
		focado.emit())
	mouse_exited.connect(func() -> void:
		_hover = false
		_estilo())
	focus_entered.connect(func() -> void:
		_estilo()
		focado.emit())
	focus_exited.connect(_estilo)
	_estilo()


## Mostra a carta `novo` com o efeito resumido; `indice` e `total` alimentam o contador e as setas.
func mostrar(novo: Resource, efeito: String, indice: int, total: int) -> void:
	recurso = novo
	_total = total
	%Miniatura.visible = true
	%Miniatura.definir(tipo, novo)
	%Nome.text = str(novo.get("nome"))
	%Efeito.text = efeito
	%Contador.text = "%d de %d" % [indice + 1, total] if total > 1 else ""
	_mostrar_setas(total > 1)


## Slot sem carta (Cântico "em breve", jogador sem equipamento): só o aviso.
func bloquear(texto: String) -> void:
	recurso = null
	_total = 0
	%Miniatura.visible = false
	%Nome.text = texto
	%Efeito.text = ""
	%Contador.text = ""
	_mostrar_setas(false)


## Efeito do equipamento em uma linha: "+10 Ânimo · Brasa".
static func resumo_equipamento(e: EquipamentoDados) -> String:
	var partes := PackedStringArray()
	for chave: String in e.bonus_atributos:
		partes.append("%+d %s" % [e.bonus_atributos[chave], str(Regras.ATRIBUTOS.get(chave, chave))])
	if e.elemento != "" and Regras.ELEMENTOS.has(e.elemento):
		partes.append("elemento %s" % str(Regras.ELEMENTOS[e.elemento]["nome"]))
	return " · ".join(partes) if not partes.is_empty() else "Sem bônus"


## Bônus do equipamento como ícones (playtest de 2026-12-19): cada atributo vira o ícone dele com o valor ("+10"),
## e o elemento vira o ícone do elemento, sem as palavras. Para CartaoArte.icones.
static func icones_equipamento(e: EquipamentoDados) -> Array[Dictionary]:
	var r: Array[Dictionary] = []
	for chave: String in e.bonus_atributos:
		r.append({"tipo": &"atributo", "chave": chave, "texto": "%+d" % e.bonus_atributos[chave]})
	if e.elemento != "" and Regras.ELEMENTOS.has(e.elemento):
		r.append({"tipo": &"elemento", "chave": e.elemento, "texto": ""})
	return r


## Ícones do Cenário para a linha de ícones dos cartões (CartaoArte.icones e a miniatura do treino): cada elemento
## com bônus e o valor ("+5"), e o atributo que decide quem começa (a iniciativa), por último.
static func icones_local(loc: LocalDados) -> Array[Dictionary]:
	var r: Array[Dictionary] = []
	for el: String in loc.modificadores:
		if Regras.ELEMENTOS.has(el):
			r.append({"tipo": &"elemento", "chave": el, "texto": "%+d" % loc.modificadores[el]})
	r.append({"tipo": &"atributo", "chave": loc.iniciativa, "texto": ""})
	return r


## Efeito do Local em uma linha: "Iniciativa: Ânimo · +5 Brasa".
static func resumo_local(loc: LocalDados) -> String:
	var partes := PackedStringArray()
	partes.append("Iniciativa: %s" % str(Regras.ATRIBUTOS.get(loc.iniciativa, loc.iniciativa)))
	for el: String in loc.modificadores:
		if Regras.ELEMENTOS.has(el):
			partes.append("%+d %s" % [loc.modificadores[el], str(Regras.ELEMENTOS[el]["nome"])])
	return " · ".join(partes)


## Seta clicada: o slot fica com o foco (o detalhe acompanha a carta nova) e pede a troca.
func _pedir(passo: int) -> void:
	grab_focus()
	mudou.emit(passo)


func _mostrar_setas(visiveis: bool) -> void:
	# As setas ocupam o lugar mesmo escondidas: a miniatura não muda de tamanho.
	%SetaEsquerda.disabled = not visiveis
	%SetaDireita.disabled = not visiveis
	%SetaEsquerda.modulate.a = 1.0 if visiveis else 0.0
	%SetaDireita.modulate.a = 1.0 if visiveis else 0.0


func _cor() -> Color:
	match tipo:
		"equipamento":
			return Tema.MOLDURA_EQUIPAMENTO[1]
		"local":
			return Tema.OURO
	return Tema.MOLDURA_NEUTRA[1]


func _gui_input(event: InputEvent) -> void:
	var botao := event as InputEventMouseButton
	if botao != null and botao.pressed and botao.button_index == MOUSE_BUTTON_LEFT:
		grab_focus()
		accept_event()
	elif has_focus() and event.is_action_pressed(&"ui_accept"):
		if _total > 1:
			mudou.emit(1)
		accept_event()


func _estilo() -> void:
	var borda := Color(_cor(), 0.6)
	var largura := 2
	if has_focus():
		borda = Tema.OURO_CLARO
		largura = 4
	elif _hover:
		borda = _cor().lightened(0.3)
	add_theme_stylebox_override(&"panel", EstiloPasta.painel(EstiloPasta.FUNDO_PAINEL, borda, largura, 12, 14, 12))


func _desenhar_icone() -> void:
	var ci: Control = %Icone
	var c := ci.size / 2.0
	var r := minf(ci.size.x, ci.size.y) / 2.0 - 2.0
	match tipo:
		"equipamento":
			Icones.chip(ci, c, r, Tema.MOLDURA_EQUIPAMENTO[1])
			Icones.espada(ci, c, r * 0.62, Tema.MOLDURA_EQUIPAMENTO[2])
		"local":
			Icones.chip(ci, c, r, Tema.OURO)
			Icones.castelo(ci, c, r * 0.58, Tema.OURO_CLARO)
		_:
			Icones.chip(ci, c, r, Tema.MOLDURA_NEUTRA[1])
			Icones.nota(ci, c, r * 0.55, Tema.MOLDURA_NEUTRA[2])
