class_name DesenhoEstrelas
extends RefCounted
## Desenho das estrelas do estado da carta (RegrasEstadoCarta), num lugar só: cores, proporções e o selo da carta.
## As acesas são cheias e com contorno escuro (legíveis sobre arte); as apagadas são só o contorno. Sem animação.

## Cor de cada estado: Auge dourado, Normal prata, Ferida vermelho-cobre.
const CORES := {&"auge": Color("#f5c542"), &"normal": Color("#c9d3df"), &"ferida": Color("#d8734f")}
## Fundo do selo do estado sobre a arte da carta.
const FUNDOS := {&"auge": Color("#4a3810"), &"normal": Color("#1e2936"), &"ferida": Color("#4a1a12")}
## Alfa e clareamento do contorno das estrelas apagadas (claras o bastante para ler sobre o fundo escuro do selo).
const ALFA_APAGADA := 0.75
const CLAREAR_APAGADA := 0.25
## Raio interno da estrela em relação ao externo.
const MIOLO := 0.45
## Espaço entre estrelas, em raios.
const ESPACO := 0.3


## Cor do estado (desconhecido = normal).
static func cor(estado: StringName) -> Color:
	return CORES.get(estado, CORES[&"normal"])


## Largura de `n` estrelas de raio `raio` (padrão: a escala inteira).
static func largura(raio: float, n := RegrasEstadoCarta.MAXIMO) -> float:
	return raio * 2.0 * n + raio * ESPACO * maxi(0, n - 1)


## A escala inteira (acesas + apagadas) com a primeira estrela começando em `esquerda` (centro vertical em y).
static func desenhar(ci: CanvasItem, esquerda: Vector2, estado: StringName, raio: float) -> void:
	var acesas := RegrasEstadoCarta.estrelas(estado)
	var c := cor(estado)
	for i in RegrasEstadoCarta.MAXIMO:
		var centro := esquerda + Vector2(raio + i * raio * (2.0 + ESPACO), 0.0)
		estrela(ci, centro, raio, c, i < acesas)


## `n` estrelas iguais (cheias ou só contorno) a partir de `esquerda`; usado no aviso de carta repetida da HUD.
static func fileira(ci: CanvasItem, esquerda: Vector2, n: int, raio: float, c: Color, cheias: bool) -> void:
	for i in n:
		estrela(ci, esquerda + Vector2(raio + i * raio * (2.0 + ESPACO), 0.0), raio, c, cheias)


## Selo do estado sobre a arte da carta (caixa escura com as 3 estrelas); devolve o retângulo ocupado.
static func selo(ci: CanvasItem, pos: Vector2, estado: StringName, raio: float) -> Rect2:
	var r := Rect2(pos, Vector2(largura(raio) + raio * 1.6, raio * 2.0 + raio * 1.2))
	var fundo: Color = FUNDOS.get(estado, FUNDOS[&"normal"])
	ci.draw_style_box(Tema.caixa(Color(fundo, 0.92), cor(estado), 2, 8), r)
	desenhar(ci, Vector2(r.position.x + raio * 0.8, r.get_center().y), estado, raio)
	return r


## Uma estrela de 5 pontas: cheia (com contorno escuro) ou só o contorno apagado.
static func estrela(ci: CanvasItem, centro: Vector2, raio: float, c: Color, cheia: bool) -> void:
	var pontos := PackedVector2Array()
	for i in 10:
		var r := raio if i % 2 == 0 else raio * MIOLO
		var ang := -PI * 0.5 + i * PI / 5.0
		pontos.append(centro + Vector2(cos(ang), sin(ang)) * r)
	var fechado := pontos.duplicate()
	fechado.append(pontos[0])
	var linha := maxf(1.0, raio * 0.14)
	if cheia:
		ci.draw_colored_polygon(pontos, c)
		ci.draw_polyline(fechado, Color(0, 0, 0, 0.75), linha, true)
	else:
		ci.draw_polyline(fechado, Color(c.lightened(CLAREAR_APAGADA), c.a * ALFA_APAGADA), linha * 1.3, true)
