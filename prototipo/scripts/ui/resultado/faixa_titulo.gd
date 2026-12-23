class_name FaixaTitulo
extends Control
## Faixa diagonal atrás dos títulos das telas cheias (TituloFaixa): entra pela borda esquerda da tela e sobe para a
## direita, com uma aba dobrada na ponta e filetes. Azul e dourada; vinho e prata na derrota. O comprimento e a
## espessura acompanham o texto. Só desenho; quem põe o texto e anima a entrada é o TituloFaixa.

const AZUL := [Color("#22365f"), Color("#101b35")]
const VINHO := [Color("#7a1c2a"), Color("#3f0c16")]
const PRATA := Color("#d9a9a4")
## Quanto a faixa inclinada sobe a cada px para a direita. O texto usa a mesma inclinação.
const INCLINACAO := 0.184
## Altura (y) da borda de cima na ponta.
const TOPO := 24.0
## A faixa segue muito além da borda esquerda, para não começar cortada nas telas ultralargas.
const INICIO := -1500.0
## Quanto a chapa clara aparece por cima e por baixo da lâmina.
const SOBRA_CHAPA := 24.0
## Espessura em que a aba foi desenhada, e os pontos dela a partir da ponta de cima.
const ESPESSURA_ABA := 172.0
const ABA: Array[Vector2] = [Vector2(-78, 38), Vector2(47, 16), Vector2(-6, 88), Vector2(34, 154), Vector2(-108, 182)]

## Até onde (x) a borda de cima vai.
var ponta := 958.0:
	set(v):
		ponta = v
		queue_redraw()
## Distância vertical entre a borda de cima e a de baixo.
var espessura := ESPESSURA_ABA:
	set(v):
		espessura = v
		queue_redraw()
## 0 = faixa reta (telas com pouco espaço no alto, como o Acervo).
var inclinacao := INCLINACAO:
	set(v):
		inclinacao = v
		queue_redraw()
var vitoria := true:
	set(v):
		vitoria = v
		queue_redraw()


## Altura (y) da borda de cima em `x`.
func borda_cima(x: float) -> float:
	return TOPO + (ponta - x) * inclinacao


## Altura (y) da borda de baixo em `x`.
func borda_baixo(x: float) -> float:
	return borda_cima(x) + espessura


func _draw() -> void:
	var cores: Array = AZUL if vitoria else VINHO
	var filete := Tema.OURO if vitoria else PRATA
	var k := espessura / ESPESSURA_ABA
	var fim := ponta - 56.0 * k
	var frente: Array[Vector2] = [_cima(INICIO), _cima(ponta), _baixo(fim), _baixo(INICIO)]
	var sobra := Vector2(0.0, SOBRA_CHAPA)
	var chapa := PackedVector2Array([_cima(INICIO) - sobra, _cima(ponta - 8.0) - sobra, _cima(ponta - 14.0) + sobra * 1.5])
	# Na inclinada, a chapa também aparece embaixo, na borda da tela; na reta, só em cima.
	if inclinacao > 0.0:
		chapa.append_array([_baixo(-80.0) + sobra, _baixo(INICIO) + sobra])
	else:
		chapa.append(_cima(INICIO) + sobra * 1.5)
	draw_colored_polygon(chapa, filete.darkened(0.35))
	draw_polyline(chapa.slice(0, 2), filete.lightened(0.25), 2.0, true)
	var aba: Array[Vector2] = []
	for p in ABA:
		aba.append(_cima(ponta) + p * Vector2(1.0, k))
	_lamina(aba, (cores[0] as Color).darkened(0.2), (cores[1] as Color).darkened(0.2), filete.darkened(0.15))
	# Sombra da lâmina da frente sobre a aba.
	draw_colored_polygon(PackedVector2Array([frente[1], frente[1] + Vector2(16, 12), frente[2] + Vector2(16, 12), frente[2]]),
			Color(0, 0, 0, 0.35))
	_lamina(frente, cores[0], cores[1], filete)
	# Filete fino por dentro, paralelo às bordas de cima e de baixo.
	draw_line(frente[0] + Vector2(0, 16), _cima(ponta - 16.0) + Vector2(0, 16), Color(filete, 0.55), 1.5, true)
	draw_line(frente[3] + Vector2(0, -16), _baixo(fim - 4.0) + Vector2(0, -16), Color(filete, 0.55), 1.5, true)


func _cima(x: float) -> Vector2:
	return Vector2(x, borda_cima(x))


func _baixo(x: float) -> Vector2:
	return Vector2(x, borda_baixo(x))


func _lamina(pontos: Array[Vector2], topo: Color, base: Color, filete: Color) -> void:
	var forma := PackedVector2Array(pontos)
	var cores := PackedColorArray()
	var metade := pontos.size() / 2.0
	for i in pontos.size():
		cores.append(topo if i < metade else base)
	draw_polygon(forma, cores)
	forma.append(forma[0])
	draw_polyline(forma, filete, 4.0, true)
