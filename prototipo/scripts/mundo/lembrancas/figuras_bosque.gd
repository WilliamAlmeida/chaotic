class_name FigurasBosque
extends FigurasDeLuz
## A última noite do Posto dos Leitores (cena "lembranca_bosque"): os seis quadros que a lente desenha na parede.

## Quando (s) a mão cobre a lente, no quadro das piscadas, e por quanto tempo.
const COBRE: Array[float] = [1.4, 2.15, 2.9]
const COBERTA := 0.4


func _quadro(id: StringName) -> void:
	match id:
		&"escreve":
			_escreve()
		&"porta":
			_porta()
		&"ergue":
			_ergue()
		&"ajoelha":
			_ajoelha()
		&"pisca":
			_pisca()
		&"encosta":
			_encosta()


func _escreve() -> void:
	chao()
	braseiro(Vector2(980, CHAO))
	mesa(330, 850, 408)
	# Cinco lugares vazios em volta da mesa.
	for x: float in [560.0, 640.0, 720.0, 800.0]:
		draw_rect(Rect2(x - 13, 384, 26, 24), FUNDO)
	var mao := Vector2(498 + 14 * onda(5.0) + 22 * fposmod(t, 3.0) / 3.0, 392 + 3 * onda(11.0))
	pessoa(Vector2(380, CHAO), 330, 1.0, 38.0, mao)
	forma([Vector2(450, 408), Vector2(462, 398), Vector2(560, 398), Vector2(572, 408)], Color.WHITE)
	traco([mao, mao + Vector2(18, -34)], 4.0, Color.WHITE)


func _porta() -> void:
	chao()
	# O vão da porta, com a noite clara atrás, e a placa ao lado.
	draw_rect(Rect2(760, 150, 250, CHAO - 150), FUNDO)
	draw_rect(Rect2(776, 166, 218, CHAO - 166), Color.BLACK)
	draw_rect(Rect2(1030, 190, 120, 62), MEDIO)
	for i in 3:
		traco([Vector2(1044, 206 + i * 15), Vector2(1100 - i * 12, 206 + i * 15)], 3.5, Color.WHITE)
	# O Vigia, de capa larga e cajado, aponta para os riscos.
	var x := 880.0 + 18.0 * passo(0.0, 1.5)
	traco([Vector2(x - 74, CHAO), Vector2(x - 70, 210)], 8.0, MEDIO)
	pessoa(Vector2(x, CHAO), 350, 1.0, 6.0, Vector2(1034, 234 + 6 * onda(2.2)), MEDIO)
	# Quem mora ali olha, sentado à mesa.
	mesa(150, 470, 420)
	pessoa(Vector2(300, CHAO), 300, 1.0, 10.0, Vector2(420, 408))


func _ergue() -> void:
	chao()
	braseiro(Vector2(210, CHAO))
	var alto := 250.0 - 60.0 * passo(0.2, 1.8)
	var l := Vector2(700, alto)
	# A luz do fogo entra na lente e sai em leque.
	forma([Vector2(228, 402), l + Vector2(0, -34), l + Vector2(0, 34)], FUNDO * 0.8)
	for i in 5:
		var a := -0.34 + 0.17 * i + 0.02 * onda(3.0, i)
		traco([l, l + Vector2(cos(a), sin(a)) * 430.0 * passo(1.0, 2.6)], 5.0, AZUL * 0.75)
	pessoa(Vector2(590, CHAO), 360, 1.0, 14.0, l + Vector2(-8, 46))
	lente(l, 42.0)


func _ajoelha() -> void:
	chao()
	var pe := Vector2(760, CHAO)
	bicho(pe, 190, -1.0, Vector2(0, 5 * onda(1.6)))
	var baixa := passo(0.0, 1.4)
	pessoa(Vector2(500, CHAO + 4), 330 - 70 * baixa, 1.0, 20.0 + 50.0 * baixa, Vector2(690, 390 + 8 * onda(1.8)))


## A lente está coberta neste instante?
func coberta() -> bool:
	return quadro == &"pisca" and COBRE.any(func(q: float) -> bool: return t >= q and t < q + COBERTA)


func _pisca() -> void:
	chao()
	var l := Vector2(640, 250)
	var c := coberta()
	if not c:
		for i in 12:
			var a := TAU * i / 12.0 + t * 0.1
			traco([l + Vector2(cos(a), sin(a)) * 74, l + Vector2(cos(a), sin(a)) * (128 + 10 * onda(4.0, i))], 6.0, AZUL * 0.8)
	lente(l, 54.0, 0.18 if c else 1.0)
	var mao := l + (Vector2(4, 0) if c else Vector2(-92, 34))
	pessoa(Vector2(430, CHAO), 350, 1.0, 24.0, mao)
	if c:
		elipse(mao, Vector2(46, 52), CLARO)
	bicho(Vector2(900, CHAO), 170, -1.0, Vector2(0, -6 if c else 0))


func _encosta() -> void:
	chao()
	var u := passo(0.3, 2.0)
	var mao := Vector2(664, 420)
	bicho(Vector2(790 - 46 * u, CHAO), 190, -1.0, Vector2(-14 * u, 14 * u))
	pessoa(Vector2(500, CHAO + 4), 260, 1.0, 70.0, mao)
