class_name Icone
extends Control
## Ícone de interface desenhado por código (plano G2; guia de interface, regra 4b). Um quadrado nítido, com contorno
## escuro, nas cores do tema e com estado desativado. Tem duas formas de uso:
## - num botão: `Icone.no_botao(botao, &"opcoes")`, a regra única de posição (abaixo);
## - solto: `Icone.criar(&"som", 30)` num contêiner (linhas e títulos das Opções, cabeçalho do Bestiário).
##
## Regra de posição no botão (junto com as tags do GlifoBotao): o ícone é permanente e fica numa coluna fixa à
## esquerda, depois da moldura (`recuo_para`: o respiro do estilo do botão, nunca menos que `RECUO`; `FOLGA` px de
## respiro à direita), do mesmo tamanho em todos os botões de mesma altura; o texto continua centralizado e a tag do
## controle continua colada à esquerda do texto, nunca por cima do ícone. O botão só ganha a largura mínima para os três caberem (nunca encolhe), então o texto não anda
## ao trocar de dispositivo nem ao ganhar foco.

## Distância (px) do ícone à borda esquerda do botão.
const RECUO := 12.0
## Respiro (px) entre o ícone e o que vem depois (tag ou texto).
const FOLGA := 10.0
const LADO_MIN := 24
const LADO_MAX := 40

const CONTORNO := Color("#10121d")
## Paletas: "a" principal, "b" acento, "c" claro, "d" neutro; `contorno` com alfa 0 = sem contorno.
const PALETAS := {
	&"normal": {&"a": Color("#e8b75a"), &"b": Color("#00d2ff"), &"c": Color("#fff3d6"), &"d": Color("#5f7fa6"),
			&"contorno": CONTORNO},
	# Botão dourado (BotaoOuro): ícone escuro, como o texto.
	&"ouro": {&"a": Color("#2a1606"), &"b": Color("#0e5a73"), &"c": Color("#f6d98a"), &"d": Color("#7a4d12"),
			&"contorno": Color(0, 0, 0, 0)},
	# Botão de perigo (BotaoPerigo): tons claros de vermelho.
	&"perigo": {&"a": Color("#ff9aa6"), &"b": Color("#ffd6a0"), &"c": Color("#fff0f0"), &"d": Color("#c9576b"),
			&"contorno": CONTORNO},
	&"desativado": {&"a": Color("#6b7686"), &"b": Color("#586476"), &"c": Color("#8791a1"), &"d": Color("#454f60"),
			&"contorno": CONTORNO, &"apagada": true},
}

## Id na biblioteca (DesenhosIcone.ids()). Desconhecido desenha o padrão e avisa.
@export var id: StringName = &"":
	set(v):
		id = v
		queue_redraw()
## Lado do quadrado (px); no botão, 0 = automático pela altura dele.
@export var lado := 28:
	set(v):
		lado = v
		custom_minimum_size = Vector2(lado, lado)
		queue_redraw()
## Paleta: &"normal", &"ouro" ou &"perigo".
@export var paleta: StringName = &"normal":
	set(v):
		paleta = v
		queue_redraw()
## Estado desativado (cinza, sem brilho).
@export var desativado := false:
	set(v):
		desativado = v
		queue_redraw()
## Cor que troca a principal ("a"), ex.: a cor da região. Alfa 0 = não troca.
@export var tinta := Color(0, 0, 0, 0):
	set(v):
		tinta = v
		queue_redraw()

var _botao: Button
var _fixo := 0


## Ícone solto (num contêiner) de `p_lado` px.
static func criar(p_id: StringName, p_lado := 28) -> Icone:
	var ic := Icone.new()
	ic.id = p_id
	ic.lado = p_lado
	return ic


## Paleta pronta de um estado; `p_tinta` (alfa > 0) troca a cor principal e o realce.
static func paleta_de(estado: StringName = &"normal", p_tinta := Color(0, 0, 0, 0)) -> Dictionary:
	var p: Dictionary = PALETAS.get(estado, PALETAS[&"normal"])
	if p_tinta.a > 0.0 and estado != &"desativado":
		p = p.duplicate()
		p[&"a"] = p_tinta
		p[&"c"] = p_tinta.lightened(0.55)
	return p


## Desenha `id` em `ci` (um `_draw` qualquer), centrado em `centro`, no estado e na cor pedidos.
static func desenhar(ci: CanvasItem, p_id: StringName, centro: Vector2, p_lado: float, estado: StringName = &"normal",
		p_tinta := Color(0, 0, 0, 0)) -> void:
	DesenhosIcone.desenhar(ci, p_id, centro, p_lado, paleta_de(estado, p_tinta))


## Põe o ícone `p_id` permanente no botão, seguindo a regra de posição desta classe: devolve o ícone (nó "Icone").
## A paleta vem da variação do botão (BotaoOuro, BotaoPerigo) e o ícone esmaece sozinho com o botão desativado.
static func no_botao(botao: Button, p_id: StringName, p_lado := 0) -> Icone:
	var ic := Icone.new()
	ic.name = "Icone"
	ic.id = p_id
	ic.paleta = &"ouro" if botao.theme_type_variation == &"BotaoOuro" \
			else (&"perigo" if botao.theme_type_variation == &"BotaoPerigo" else &"normal")
	ic._botao = botao
	ic._fixo = maxi(p_lado, 0)
	ic.lado = ic.lado_para(botao)
	ic.size = Vector2(ic.lado, ic.lado)
	botao.add_child(ic)
	botao.draw.connect(ic._acompanhar)
	botao.resized.connect(ic._acompanhar)
	ic._acompanhar.call_deferred()
	return ic


## Largura (px) que o ícone reserva à esquerda do botão (do canto até o fim do respiro); 0 sem ícone visível.
## O GlifoBotao usa para não pôr a tag por cima.
static func reserva(botao: Button) -> float:
	var ic := botao.get_node_or_null(^"Icone") as Icone
	if ic == null or not ic.visible:
		return 0.0
	return recuo_para(botao) + ic.lado_para(botao) + FOLGA


## Distância (px) do ícone à borda esquerda: o respiro do estilo do botão (a moldura dourada tem a ponta com o
## losango; o ícone fica depois dela), nunca menos que RECUO.
static func recuo_para(botao: Button) -> float:
	var caixa := botao.get_theme_stylebox(&"normal")
	return maxf(RECUO, caixa.content_margin_left if caixa != null else 0.0)


## Lado automático do ícone num botão: 66% da altura, par, entre LADO_MIN e LADO_MAX.
func lado_para(botao: Button) -> int:
	if _fixo > 0:
		return _fixo
	var h := maxf(botao.size.y, botao.custom_minimum_size.y)
	return clampi(roundi(h * 0.66 * 0.5) * 2, LADO_MIN, LADO_MAX)



func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_NONE
	if _botao == null:
		custom_minimum_size = Vector2(lado, lado)


func _draw() -> void:
	var estado := &"desativado" if desativado else paleta
	DesenhosIcone.desenhar(self, id, size * 0.5, minf(size.x, size.y), paleta_de(estado, tinta))


## Mantém o ícone na coluna da esquerda do botão (tamanho, posição, estado) e garante a largura mínima do botão.
func _acompanhar() -> void:
	if not is_instance_valid(_botao):
		return
	var l := lado_para(_botao)
	if lado != l and _fixo == 0:
		lado = l
	size = Vector2(lado, lado)
	var pressionado := _botao.get_draw_mode() in [BaseButton.DRAW_PRESSED, BaseButton.DRAW_HOVER_PRESSED]
	var recuo := Icone.recuo_para(_botao)
	var pos := Vector2(recuo, floorf((_botao.size.y - lado) * 0.5) + (2.0 if pressionado else 0.0))
	if not position.is_equal_approx(pos):
		position = pos
	if desativado != _botao.disabled:
		desativado = _botao.disabled
	var fonte := _botao.get_theme_font(&"font")
	var tam := _botao.get_theme_font_size(&"font_size")
	var texto := fonte.get_string_size(_botao.text, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	var minimo := ceilf(texto + 2.0 * (recuo + lado + FOLGA))
	if _botao.custom_minimum_size.x < minimo:
		_botao.custom_minimum_size.x = minimo
