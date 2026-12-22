class_name FaixaTitulo
extends Control
## Faixa diagonal atrás do título do Resultado: entra pela borda esquerda da tela e sobe para a direita, com uma aba
## dobrada na ponta e filetes. Azul e dourada na vitória, vinho e prata na derrota. Só desenho; quem anima a entrada
## é a TelaResultado.

const AZUL := [Color("#22365f"), Color("#101b35")]
const VINHO := [Color("#7a1c2a"), Color("#3f0c16")]
const PRATA := Color("#d9a9a4")

## Pontos no espaço da faixa (base 1010 x 470): lâmina da frente, aba de trás e chapa clara de cima. As duas maiores
## seguem muito além da borda esquerda, para a faixa não começar cortada nas telas ultralargas.
const FRENTE: Array[Vector2] = [Vector2(-1500, 476), Vector2(958, 24), Vector2(902, 196), Vector2(-1500, 626)]
const ABA: Array[Vector2] = [Vector2(880, 62), Vector2(1005, 40), Vector2(952, 112), Vector2(992, 178), Vector2(850, 206)]
const CHAPA: Array[Vector2] = [Vector2(-1500, 461), Vector2(-80, 200), Vector2(950, 0), Vector2(944, 60),
		Vector2(-80, 398), Vector2(-1500, 652)]

var vitoria := true:
	set(v):
		vitoria = v
		queue_redraw()


func _draw() -> void:
	var cores: Array = AZUL if vitoria else VINHO
	var filete := Tema.OURO if vitoria else PRATA
	draw_colored_polygon(PackedVector2Array(CHAPA), filete.darkened(0.35))
	draw_polyline(PackedVector2Array([CHAPA[0], CHAPA[1], CHAPA[2]]), filete.lightened(0.25), 2.0, true)
	_lamina(ABA, (cores[0] as Color).darkened(0.2), (cores[1] as Color).darkened(0.2), filete.darkened(0.15))
	# Sombra da lâmina da frente sobre a aba.
	draw_colored_polygon(PackedVector2Array([FRENTE[1], FRENTE[1] + Vector2(16, 12), FRENTE[2] + Vector2(16, 12), FRENTE[2]]),
			Color(0, 0, 0, 0.35))
	_lamina(FRENTE, cores[0], cores[1], filete)
	# Filete fino por dentro, paralelo às bordas de cima e de baixo.
	draw_line(FRENTE[0] + Vector2(0, 16), FRENTE[1] + Vector2(-14, 18), Color(filete, 0.55), 1.5, true)
	draw_line(FRENTE[3] + Vector2(0, -16), FRENTE[2] + Vector2(-4, -15), Color(filete, 0.55), 1.5, true)


func _lamina(pontos: Array[Vector2], topo: Color, base: Color, filete: Color) -> void:
	var forma := PackedVector2Array(pontos)
	var cores := PackedColorArray()
	var metade := pontos.size() / 2.0
	for i in pontos.size():
		cores.append(topo if i < metade else base)
	draw_polygon(forma, cores)
	forma.append(forma[0])
	draw_polyline(forma, filete, 4.0, true)
