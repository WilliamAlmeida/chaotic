class_name FormasIcone
extends RefCounted
## Formas prontas para a biblioteca de ícones (coordenadas unitárias, -1 a 1, y para baixo). Cada função devolve uma
## lista plana [x0, y0, x1, y1, ...] que as tabelas de ícones usam em operações "p" (polígono) e "l" (traço).


## Estrela de `pontas` pontas (raio externo `re`, interno `ri`), centrada em (cx, cy); `rot` em graus (-90 = ponta
## para cima).
static func estrela(pontas: int, re: float, ri: float, rot := -90.0, cx := 0.0, cy := 0.0) -> Array:
	var r: Array = []
	for i in pontas * 2:
		var a := deg_to_rad(rot) + i * PI / pontas
		var raio := re if i % 2 == 0 else ri
		r.append_array([cx + cos(a) * raio, cy + sin(a) * raio])
	return r


## Polígono regular de `lados` lados.
static func regular(lados: int, raio: float, rot := -90.0, cx := 0.0, cy := 0.0) -> Array:
	var r: Array = []
	for i in lados:
		var a := deg_to_rad(rot) + i * TAU / lados
		r.append_array([cx + cos(a) * raio, cy + sin(a) * raio])
	return r


## Engrenagem de `dentes` dentes: raio da ponta `r_ponta`, do corpo `r_corpo`.
static func engrenagem(dentes: int, r_ponta: float, r_corpo: float) -> Array:
	var r: Array = []
	var passo := TAU / dentes
	for i in dentes:
		var a := i * passo - PI * 0.5
		for par: Array in [[-0.29, r_corpo], [-0.17, r_ponta], [0.17, r_ponta], [0.29, r_corpo]]:
			var b := a + float(par[0]) * passo
			r.append_array([cos(b) * float(par[1]), sin(b) * float(par[1])])
	return r


## Retângulo `w` x `h` centrado em (cx, cy), girado `graus`.
static func retangulo(cx: float, cy: float, w: float, h: float, graus := 0.0) -> Array:
	var r: Array = []
	var a := deg_to_rad(graus)
	for p: Vector2 in [Vector2(-w, -h), Vector2(w, -h), Vector2(w, h), Vector2(-w, h)]:
		var q := (p * 0.5).rotated(a)
		r.append_array([cx + q.x, cy + q.y])
	return r


## Cabeça de seta em (x, y) apontando para (dx, dy) (unitário): `comp` de comprimento, `larg` de meia-largura.
static func ponta(x: float, y: float, dx: float, dy: float, comp: float, larg: float) -> Array:
	var d := Vector2(dx, dy).normalized()
	var n := Vector2(-d.y, d.x)
	var p := Vector2(x, y)
	var t := p + d * comp
	var a := p + n * larg
	var b := p - n * larg
	return [t.x, t.y, a.x, a.y, b.x, b.y]


## Onda senoidal em y = `y`, de `x0` a `x1`, `ciclos` ciclos de amplitude `amp`.
static func onda(y: float, amp: float, x0 := -0.9, x1 := 0.9, ciclos := 1.5, passos := 14) -> Array:
	var r: Array = []
	for i in passos + 1:
		var t := float(i) / passos
		r.append_array([lerpf(x0, x1, t), y + sin(t * TAU * ciclos) * amp])
	return r


## Lua crescente: o disco de raio `r` em (cx, cy) menos o disco de raio `r2` deslocado (dx, dy) do centro.
static func lua(cx: float, cy: float, r: float, dx: float, dy: float, r2: float, passos := 24) -> Array:
	var c := Vector2(cx, cy)
	var c2 := c + Vector2(dx, dy)
	var longe := atan2(-dy, -dx)
	var fora: Array[Vector2] = []
	for i in passos + 1:
		var p := c + Vector2.from_angle(longe - PI + TAU * i / passos) * r
		if p.distance_to(c2) > r2:
			fora.append(p)
	var dentro: Array[Vector2] = []
	var perto := atan2(-dy, -dx)
	for i in passos + 1:
		var p := c2 + Vector2.from_angle(perto - PI + TAU * i / passos) * r2
		if p.distance_to(c) < r:
			dentro.append(p)
	# O arco de dentro volta do fim do arco de fora até o começo dele.
	if not fora.is_empty() and not dentro.is_empty() \
			and dentro[0].distance_to(fora[-1]) > dentro[-1].distance_to(fora[-1]):
		dentro.reverse()
	var res: Array = []
	for p in fora + dentro:
		res.append_array([p.x, p.y])
	return res


## Ponto do arco de raio `raio` (centro cx, cy) no ângulo `graus` (0 = direita, cresce no sentido horário na tela).
static func no_arco(cx: float, cy: float, raio: float, graus: float) -> Vector2:
	var a := deg_to_rad(graus)
	return Vector2(cx + cos(a) * raio, cy + sin(a) * raio)
