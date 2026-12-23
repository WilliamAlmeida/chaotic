class_name FigurasRegioes
extends FigurasDeLuz
## Os quadros das lembranças da Costa, das Encostas, das Dunas e da Colmeia (cenas "lembranca_<região>").

const MAR := Color(0.3, 0.55, 0.75)
const ACO := Color(0.75, 0.9, 0.95)


func _quadro(id: StringName) -> void:
	match id:
		&"negam":
			_negam()
		&"horizonte":
			_horizonte()
		&"mesa":
			_mesa_posta()
		&"conta":
			_conta()
		&"acusa":
			_acusa()
		&"levanta":
			_levanta()
		&"sozinho":
			_sozinho()
		&"partem":
			_partem()
		&"fica":
			_fica()
		&"grava":
			_grava()
		&"nomes":
			_nomes()


# --- Costa ---

func _mar(y: float) -> void:
	for k in 3:
		var p: Array = []
		for i in 25:
			p.append(Vector2(60 + i * 45.7, y + k * 26 + 6.0 * onda(1.8, i * 0.8 + k)))
		traco(p, 5.0 - k, MAR * (1.0 - 0.22 * k))


## De mãos abertas, vazias.
func _negam() -> void:
	_mar(520)
	draw_rect(Rect2(200, 500, 800, 12), MEDIO)
	var ab := passo(0.2, 1.2)
	for k: Array in [[420.0, 330.0, 1.0], [760.0, 290.0, -1.0]]:
		var pe := Vector2(k[0], 500)
		pessoa(pe, k[1], k[2], 0.0, pe + Vector2(105.0 * k[2] * ab + 20, -190))
		traco([pe + Vector2(-20 * k[2], -k[1] * 0.68), pe + Vector2(-92 * k[2] * ab, -200)], 21.0, CLARO.lerp(Color.WHITE, 0.25))


## Chama para o mar, com a concha na mão.
func _horizonte() -> void:
	_mar(500)
	draw_rect(Rect2(80, 480, 430, 12), MEDIO)
	draw_circle(Vector2(980, 480), 60, FUNDO)
	draw_rect(Rect2(900, 482, 200, 80), Color.BLACK)
	_mar(500)
	var mao := Vector2(420, 250 + 4 * onda(2.0))
	pessoa(Vector2(330, 480), 320, 1.0, 10.0, mao)
	elipse(mao + Vector2(16, -4), Vector2(24, 30), Color.WHITE)
	for i in 4:
		var r := 60.0 + fposmod(t * 90.0 + i * 85.0, 340.0)
		draw_arc(mao, r, -0.6, 0.45, 20, Color(AZUL * (1.0 - r / 420.0), 1.0), 5.0, true)


## A mesa posta: seis lugares, e uma pessoa só.
func _mesa_posta() -> void:
	chao()
	mesa(260, 1040, 420)
	for i in 6:
		var x := 340.0 + i * 118.0
		elipse(Vector2(x, 414), Vector2(34, 9), CLARO)
		draw_rect(Rect2(x - 26, CHAO - 36, 52, 36), FUNDO)
	pessoa(Vector2(190, CHAO), 300 - 10 * passo(1.0, 3.5), 1.0, 16.0 + 26.0 * passo(1.0, 3.5), Vector2(300, 408))
	chama(Vector2(690, 412), 56.0 - 26.0 * passo(1.5, 4.5))


# --- Encostas ---

func _lamina(topo: Vector2, comp: float, cor := ACO, acesa := 0.0) -> void:
	traco([topo, topo + Vector2(0, 40)], 7.0, MEDIO)
	traco([topo + Vector2(-20, 42), topo + Vector2(20, 42)], 7.0, CLARO)
	forma([topo + Vector2(-11, 46), topo + Vector2(11, 46), topo + Vector2(11, comp), topo + Vector2(0, comp + 22), topo + Vector2(-11, comp)],
		cor.lerp(Color.WHITE, acesa))


## Conta as lâminas com o dedo e chega a um gancho que parece vazio.
func _conta() -> void:
	chao()
	traco([Vector2(330, 150), Vector2(1080, 150)], 10.0, MEDIO)
	var qual := int(clampf(t / 0.55, 0.0, 6.0))
	for i in 7:
		var x := 390.0 + i * 105.0
		if i < 6:
			_lamina(Vector2(x, 156), 190 + 22 * (i % 3), ACO, 0.7 if i == qual else 0.0)
		else:
			draw_arc(Vector2(x, 172), 14, 0, PI, 14, CLARO, 5.0, true)
	pessoa(Vector2(300 + 95 * minf(qual, 6), CHAO), 300, 1.0, 14.0, Vector2(382 + 105 * minf(qual, 6), 330 + 8 * onda(6.0)))


## Aponta para longe, para o mar.
func _acusa() -> void:
	chao()
	braseiro(Vector2(210, CHAO))
	pessoa(Vector2(470, CHAO), 360, 1.0, 20.0, Vector2(680, 300 + 3 * onda(9.0)))
	pessoa(Vector2(350, CHAO), 300, 1.0, 0.0, null, MEDIO)
	for k in 2:
		var p: Array = []
		for i in 9:
			p.append(Vector2(860 + i * 32.0, 400 + k * 20 + 5.0 * onda(1.6, i * 0.9 + k)))
		traco(p, 4.0, MAR)
	for x: float in [930.0, 1020.0]:
		forma([Vector2(x - 34, 372), Vector2(x, 340), Vector2(x + 34, 372)], FUNDO)


## Levanta-se da roda; os outros lugares ficam vazios.
func _levanta() -> void:
	chao()
	chama(Vector2(608, CHAO), 110.0 - 60.0 * passo(1.0, 4.0))
	for x: float in [380.0, 480.0, 740.0, 840.0]:
		elipse(Vector2(x, CHAO - 12), Vector2(38, 14), MEDIO)
	var u := passo(0.4, 3.2)
	pessoa(Vector2(930 + 130 * u, CHAO), 230 + 90 * u, 1.0, 10.0)


# --- Dunas ---

func _dunas(cor := FUNDO) -> void:
	for k in 2:
		var p := PackedVector2Array()
		for i in 25:
			var x := 40 + i * 47.5
			p.append(Vector2(x, 470 + k * 50 - 46 * sin(x * 0.006 + k * 1.9)))
		p.append(Vector2(1180, 620))
		p.append(Vector2(40, 620))
		draw_colored_polygon(p, cor * (0.55 + 0.35 * k))


func _altura(x: float) -> float:
	return 520 - 46 * sin(x * 0.006 + 1.9)


## Uma figura pequena some na crista, com uma lente na mão.
func _sozinho() -> void:
	_dunas()
	var u := passo(0.0, 5.0)
	var x := 640.0 + 300.0 * u
	var alto := 130.0 - 60.0 * u
	var pe := Vector2(x, _altura(x) - 30 * u)
	for i in 14:
		var px := 300.0 + i * 26.0
		if px < x - 20:
			elipse(Vector2(px, _altura(px) - 3), Vector2(7, 3), CLARO * 0.8)
	pessoa(pe, alto, 1.0, 4.0, pe + Vector2(alto * 0.32, -alto * 0.62))
	lente(pe + Vector2(alto * 0.36, -alto * 0.72), 9.0)
	pessoa(Vector2(210, _altura(210)), 260, 1.0, 6.0, null, MEDIO)


## A caravana parte: três pessoas e um bicho carregado.
func _partem() -> void:
	_dunas()
	var d := 60.0 * passo(0.0, 6.0)
	for k: Array in [[420.0, 200.0], [540.0, 180.0], [980.0, 210.0]]:
		var x: float = k[0] + d
		pessoa(Vector2(x, _altura(x) + 4 * onda(5.0, x)), k[1], 1.0, 8.0)
	var c := Vector2(760 + d, _altura(760 + d) - 66 + 3 * onda(4.0))
	elipse(c, Vector2(96, 52), MEDIO)
	elipse(c + Vector2(112, -34), Vector2(34, 26), MEDIO)
	for x: float in [-60.0, -22.0, 28.0, 62.0]:
		traco([c + Vector2(x, 30), c + Vector2(x + 8 * onda(5.0, x), 74)], 18.0, MEDIO)
	for x: float in [-34.0, 26.0]:
		elipse(c + Vector2(x, -58), Vector2(38, 20), CLARO)


## Uma menina fica, junto do fogo; a mão de alguém no ombro dela, e depois ninguém.
func _fica() -> void:
	_dunas()
	var u := passo(2.4, 4.6)
	chama(Vector2(700, 540), 130.0)
	for g: float in [-1.0, 1.0]:
		traco([Vector2(700 - 46 * g, 552), Vector2(700 + 40 * g, 540)], 13.0, FUNDO)
	pessoa(Vector2(560, 556), 190, 1.0, 6.0, Vector2(640, 470))
	if u < 1.0:
		pessoa(Vector2(430 - 190 * u, 552), 300, 1.0 if u < 0.05 else -1.0, 14.0, Vector2(540, 420) if u < 0.05 else null, Color(MEDIO * (1.0 - u), 1.0))


# --- Colmeia ---

func _grava() -> void:
	draw_rect(Rect2(560, 90, 520, 480), FUNDO * 0.7)
	chao()
	var n := int(t / 0.35)
	for i in 22:
		var lin := i / 4
		if i <= n:
			draw_rect(Rect2(610 + (i % 4) * 112, 140 + lin * 62, 66 + 22 * (i % 3), 13), CLARO)
	var col := mini(n, 21)
	var mao := Vector2(610 + (col % 4) * 112 + 40, 160 + (col / 4) * 62 + 5 * onda(16.0))
	pessoa(Vector2(500 + (col % 4) * 70, CHAO), 340, 1.0, 26.0, mao)
	traco([mao, mao + Vector2(16, -22)], 7.0, Color.WHITE)


## Os nomes se acendem um a um, sem ninguém na frente.
func _nomes() -> void:
	for i in 32:
		var lin := i / 4
		var u := passo(0.12 * i, 0.12 * i + 0.8)
		var x := 230.0 + (i % 4) * 200.0
		draw_rect(Rect2(x, 90 + lin * 60, 96 + 34 * ((i * 7) % 3), 16), Color(FUNDO.lerp(Color(0.9, 0.78, 1.0), u), 1.0))
