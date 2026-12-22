class_name ArteLocal
extends RefCounted
## Arte procedural da carta de Local: o céu e a paisagem de fundo (LocalDados.paisagem), a arena vista de
## cima em perspectiva com os perigos (lava, água, mato, névoa) e os obstáculos com a silhueta de cada um dos
## 16 estilos de Obstaculo (FormasCenario.ESTILOS_OBSTACULO), nas posições de LocalDados.resumo_arena().
## As silhuetas são dados (forma_obstaculo devolve polígonos), para o teste conferir que cada estilo é único.

## Raio (m) da arena que cabe na elipse da carta.
const RAIO_ARENA := 17.0
## Paisagens de fundo conhecidas (LocalDados.paisagem).
const PAISAGENS: PackedStringArray = ["montanhas", "floresta", "vulcao", "dunas", "farol", "torres", "pedreira", "coliseu",
	"condutores"]
const COR_LAVA := Color("#ff5a1a")
const COR_AGUA := Color("#3f8fe8")
const COR_MATO := Color("#4f8a34")
const COR_NEVOA := Color(0.93, 0.96, 1.0)
const CONTORNO := Color(0.04, 0.03, 0.06, 0.55)


## Fotos das arenas tiradas do jogo (ferramentas/gerar_miniaturas.gd). Com a foto, a carta e as miniaturas usam
## ela; o desenho em código abaixo fica só para um Local sem foto.
const PASTA_FOTOS := "res://ui/locais/"

static var _fotos: Dictionary = {}


## Caminho da foto da arena do Local `id`.
static func foto(id: String) -> String:
	return PASTA_FOTOS + id + ".webp"


## Foto da arena (null se ainda não foi gerada).
static func textura(loc: LocalDados) -> Texture2D:
	if loc == null:
		return null
	if not _fotos.has(loc.id):
		var c := foto(loc.id)
		_fotos[loc.id] = load(c) as Texture2D if ResourceLoader.exists(c) else null
	return _fotos[loc.id]


## Desenha `tex` cobrindo `r` sem deformar (corta as sobras, centrado).
static func cobrir(ci: CanvasItem, r: Rect2, tex: Texture2D) -> void:
	var t := Vector2(tex.get_size())
	var k := maxf(r.size.x / t.x, r.size.y / t.y)
	var fonte := Rect2(Vector2.ZERO, r.size / k)
	fonte.position = (t - fonte.size) * 0.5
	ci.draw_texture_rect_region(tex, r, fonte)


## Desenha a arte inteira do Local dentro de `r` (a foto, quando existe).
static func desenhar(ci: CanvasItem, r: Rect2, loc: LocalDados) -> void:
	var tex := textura(loc)
	if tex != null:
		cobrir(ci, r, tex)
		return
	var horizonte := r.position.y + r.size.y * 0.42
	_ceu(ci, r, horizonte, loc)
	paisagem(ci, r, horizonte, loc)
	var chao := loc.cor_chao
	Tema.gradiente(ci, Rect2(r.position.x, horizonte, r.size.x, r.end.y - horizonte), chao.lightened(0.12), chao.darkened(0.45))
	var centro := Vector2(r.get_center().x, horizonte + (r.end.y - horizonte) * 0.56)
	var rx := r.size.x * 0.46
	var ry := (r.end.y - horizonte) * 0.4
	elipse(ci, centro + Vector2(0, ry * 0.12), rx * 1.03, ry * 1.08, Color(0, 0, 0, 0.35))
	elipse(ci, centro, rx, ry, chao.lightened(0.28))
	elipse(ci, centro, rx * 0.72, ry * 0.72, chao.lightened(0.34))
	_elipse_contorno(ci, centro, rx, ry, Color(Tema.OURO, 0.75), 2.0)
	_elipse_contorno(ci, centro, rx * 0.72, ry * 0.72, Color(1, 1, 1, 0.18), 1.0)
	if loc.paisagem == "torres":
		_emblema_rede(ci, centro, ry * 0.42)
	var resumo := loc.resumo_arena()
	var escala := rx / RAIO_ARENA
	var perigos: Array = resumo.get("perigos", [])
	for p in perigos:
		if str(p["tipo"]) != "nevoa":
			perigo(ci, str(p["tipo"]), _projetar(p["posicao"], centro, rx, ry), float(p["raio"]) * escala, float(p["raio"]) * escala * ry / rx)
	# Obstáculos de trás para a frente.
	var obstaculos: Array = resumo.get("obstaculos", []).duplicate()
	obstaculos.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["posicao"].y < b["posicao"].y)
	for o in obstaculos:
		var base := _projetar(o["posicao"], centro, rx, ry)
		var l := maxf(float(o["raio"]) * escala * 1.25, 3.5)
		var h := maxf(float(o["altura"]) * escala * 1.35, 9.0)
		elipse(ci, base + Vector2(0, 1), l * 1.25, l * 0.4, Color(0, 0, 0, 0.35))
		desenhar_obstaculo(ci, str(o["estilo"]), base, l, h, chao)
	for p in perigos:
		if str(p["tipo"]) == "nevoa":
			perigo(ci, "nevoa", _projetar(p["posicao"], centro, rx, ry), float(p["raio"]) * escala, float(p["raio"]) * escala * ry / rx)
	if loc.vento:
		_vento(ci, r)


static func _projetar(pos: Vector2, centro: Vector2, rx: float, ry: float) -> Vector2:
	return centro + Vector2(pos.x / RAIO_ARENA * rx, pos.y / RAIO_ARENA * ry)


# =====================================================================
# Céu e paisagem de fundo
# =====================================================================

static func _ceu(ci: CanvasItem, r: Rect2, horizonte: float, loc: LocalDados) -> void:
	Tema.gradiente(ci, Rect2(r.position, Vector2(r.size.x, horizonte - r.position.y)), loc.cor_ceu_topo, loc.cor_ceu_horizonte)
	var sol := Vector2(r.position.x + r.size.x * 0.74, horizonte - r.size.y * 0.15)
	match loc.paisagem:
		"vulcao":
			_brilho(ci, r, Vector2(r.get_center().x, horizonte), r.size.x * 0.4, Color("#ff7a2a"))
		"condutores":
			_brilho(ci, r, sol, r.size.x * 0.16, Color(loc.cor_ceu_horizonte.lightened(0.4), 0.6))
		"dunas":
			_brilho(ci, r, sol, r.size.x * 0.22, Color("#fff2c0"))
			ci.draw_circle(sol, r.size.x * 0.05, Color("#fff6d8"))
		_:
			_brilho(ci, r, sol, r.size.x * 0.2, Color(loc.cor_ceu_horizonte.lightened(0.6), 0.9))


## Brilho radial que não passa da borda da arte.
static func _brilho(ci: CanvasItem, r: Rect2, c: Vector2, raio: float, cor: Color) -> void:
	raio = minf(raio, minf(minf(c.x - r.position.x, r.end.x - c.x), minf(c.y - r.position.y, r.end.y - c.y)))
	if raio > 1.0:
		Tema.brilho_radial(ci, c, raio, cor)


## Silhueta de fundo do Local, acima da linha do horizonte.
static func paisagem(ci: CanvasItem, r: Rect2, horizonte: float, loc: LocalDados) -> void:
	var x0 := r.position.x
	var w := r.size.x
	var alto := horizonte - r.position.y
	var fundo := loc.cor_ceu_horizonte.darkened(0.45)
	var perto := loc.cor_chao.darkened(0.25)
	match loc.paisagem:
		"floresta":
			_cordilheira(ci, x0, w, horizonte, alto * 0.35, fundo.lerp(Color("#2a4a30"), 0.4), 1.3)
			for i in 15:
				var x := x0 + w * (i + 0.5) / 15.0
				var hh := alto * (0.28 + 0.16 * _ruido(i, 3))
				var cor := Color("#1f4426").lerp(Color("#2c5a30"), _ruido(i, 7))
				ci.draw_colored_polygon(PackedVector2Array([Vector2(x - w * 0.045, horizonte), Vector2(x, horizonte - hh),
					Vector2(x + w * 0.045, horizonte)]), cor)
				ci.draw_circle(Vector2(x, horizonte - hh * 0.55), w * 0.035, cor)
			# Árvores altas nas laterais, mais perto.
			for lado in [0.07, 0.93]:
				var x: float = x0 + w * lado
				var dentro := w * 0.025 if lado < 0.5 else -w * 0.025
				ci.draw_rect(Rect2(x - w * 0.012, horizonte - alto * 0.55, w * 0.024, alto * 0.55), Color("#3a2618"))
				ci.draw_circle(Vector2(x, horizonte - alto * 0.62), w * 0.06, Color("#1d3f22"))
				ci.draw_circle(Vector2(x + dentro, horizonte - alto * 0.48), w * 0.045, Color("#24502a"))
		"vulcao":
			var c := Vector2(x0 + w * 0.5, horizonte)
			var cone := PackedVector2Array([c + Vector2(-w * 0.42, 0), c + Vector2(-w * 0.1, -alto * 0.72), c + Vector2(w * 0.1, -alto * 0.72),
				c + Vector2(w * 0.42, 0)])
			ci.draw_colored_polygon(cone, Color("#2a1410"))
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-w * 0.1, -alto * 0.72), c + Vector2(w * 0.1, -alto * 0.72),
				c + Vector2(w * 0.07, -alto * 0.66), c + Vector2(-w * 0.07, -alto * 0.66)]), Color("#ffb040"))
			for k in 3:
				var dx := (k - 1) * w * 0.05
				ci.draw_polyline(PackedVector2Array([c + Vector2(dx * 0.5, -alto * 0.68), c + Vector2(dx * 1.4, -alto * 0.35),
					c + Vector2(dx * 2.6, -alto * 0.05)]), Color("#ff6a1f"), maxf(1.5, w * 0.012), true)
			for k in 5:
				var raio_fumaca := w * (0.022 + 0.008 * k)
				var p := c + Vector2(w * (0.02 + 0.035 * k), -alto * (0.78 + 0.05 * k))
				p.y = maxf(p.y, r.position.y + raio_fumaca + 1.0)
				ci.draw_circle(p, raio_fumaca, Color(0.25, 0.18, 0.18, 0.55))
			_cordilheira(ci, x0, w, horizonte, alto * 0.2, Color("#3a1a12"), 2.1)
		"dunas":
			for camada in 2:
				var pts := PackedVector2Array([Vector2(x0, horizonte)])
				for i in 25:
					var t := float(i) / 24.0
					pts.append(Vector2(x0 + w * t, horizonte - alto * (0.18 + 0.12 * camada) - alto * 0.12 * sin(t * PI * (2.0 + camada) + camada)))
				pts.append(Vector2(x0 + w, horizonte))
				ci.draw_colored_polygon(pts, loc.cor_chao.lightened(0.15 - 0.12 * camada).lerp(fundo, 0.25 * (1 - camada)))
			for i in 5:
				var p := Vector2(x0 + w * (0.12 + 0.19 * i), horizonte - alto * (0.08 + 0.1 * _ruido(i, 2)))
				Icones.estrela(ci, p, w * 0.018, Color(1, 1, 1, 0.9))
		"farol":
			# Mar ao fundo e o farol sobre a rocha, com o facho de luz.
			ci.draw_rect(Rect2(x0, horizonte - alto * 0.1, w, alto * 0.1), Color("#2f7fb8"))
			for i in 4:
				var y := horizonte - alto * 0.08 + i * alto * 0.025
				ci.draw_line(Vector2(x0 + w * (0.05 + 0.2 * i), y), Vector2(x0 + w * (0.15 + 0.2 * i), y), Color(1, 1, 1, 0.45), 1.0)
			var b := Vector2(x0 + w * 0.8, horizonte - alto * 0.06)
			ci.draw_colored_polygon(PackedVector2Array([b + Vector2(-w * 0.12, alto * 0.06), b + Vector2(-w * 0.07, -alto * 0.08),
				b + Vector2(w * 0.06, -alto * 0.1), b + Vector2(w * 0.13, alto * 0.06)]), Color("#3a4a50"))
			var torre := PackedVector2Array([b + Vector2(-w * 0.03, -alto * 0.08), b + Vector2(w * 0.03, -alto * 0.08),
				b + Vector2(w * 0.02, -alto * 0.62), b + Vector2(-w * 0.02, -alto * 0.62)])
			ci.draw_colored_polygon(torre, Color("#f2efe8"))
			for k in 3:
				var y := b.y - alto * (0.18 + 0.15 * k)
				ci.draw_rect(Rect2(b.x - w * 0.028, y, w * 0.056, alto * 0.06), Color("#d9452b"))
			var luz := b + Vector2(0, -alto * 0.68)
			ci.draw_rect(Rect2(luz.x - w * 0.025, luz.y - alto * 0.02, w * 0.05, alto * 0.08), Color("#2a3238"))
			ci.draw_colored_polygon(PackedVector2Array([luz, luz + Vector2(-w * 0.55, -alto * 0.18), luz + Vector2(-w * 0.55, alto * 0.08)]),
				Color(1, 0.95, 0.7, 0.28))
			ci.draw_circle(luz, w * 0.018, Color("#fff4c0"))
		"torres":
			_cordilheira(ci, x0, w, horizonte, alto * 0.2, fundo, 0.9)
			var topos: Array[Vector2] = []
			for i in 5:
				var x := x0 + w * (0.1 + 0.2 * i)
				var hh := alto * (0.45 + 0.2 * _ruido(i, 5))
				ci.draw_colored_polygon(PackedVector2Array([Vector2(x - w * 0.022, horizonte), Vector2(x + w * 0.022, horizonte),
					Vector2(x + w * 0.008, horizonte - hh), Vector2(x - w * 0.008, horizonte - hh)]), Color("#3a4656"))
				ci.draw_circle(Vector2(x, horizonte - hh), w * 0.013, Color("#7fe6ff"))
				Tema.brilho_radial(ci, Vector2(x, horizonte - hh), w * 0.04, Color("#7fe6ff"), 5)
				topos.append(Vector2(x, horizonte - hh))
			for i in topos.size() - 1:
				var a := topos[i]
				var b := topos[i + 1]
				var meio := (a + b) / 2.0 + Vector2(0, alto * 0.08)
				ci.draw_polyline(PackedVector2Array([a, meio, b]), Color("#7fe6ff", 0.55), 1.0, true)
		"pedreira":
			# Paredão em degraus.
			var pts := PackedVector2Array([Vector2(x0, horizonte)])
			var degraus := 7
			for i in degraus:
				var xa := x0 + w * float(i) / degraus
				var xb := x0 + w * float(i + 1) / degraus
				var hh := alto * (0.25 + 0.4 * absf(sin(i * 0.9 + 0.4)))
				pts.append(Vector2(xa, horizonte - hh))
				pts.append(Vector2(xb, horizonte - hh))
			pts.append(Vector2(x0 + w, horizonte))
			ci.draw_colored_polygon(pts, loc.cor_chao.lerp(fundo, 0.35))
			for i in range(1, pts.size() - 1, 2):
				ci.draw_line(pts[i], pts[i + 1], Color(1, 1, 1, 0.3), 1.5)
			# Guindaste.
			var g := Vector2(x0 + w * 0.18, horizonte - alto * 0.3)
			ci.draw_line(g, g + Vector2(0, -alto * 0.45), Color("#d0a040"), maxf(1.5, w * 0.01))
			ci.draw_line(g + Vector2(-w * 0.04, -alto * 0.45), g + Vector2(w * 0.16, -alto * 0.45), Color("#d0a040"), maxf(1.5, w * 0.01))
			ci.draw_line(g + Vector2(w * 0.14, -alto * 0.45), g + Vector2(w * 0.14, -alto * 0.25), Color(0.1, 0.1, 0.1, 0.7), 1.0)
		"coliseu":
			# Arcadas da arena antiga ao longo do horizonte.
			var pedra := Color("#d8cbb0").lerp(fundo, 0.3)
			var topo := horizonte - alto * 0.5
			ci.draw_rect(Rect2(x0, topo, w, horizonte - topo), pedra)
			ci.draw_rect(Rect2(x0, topo - alto * 0.06, w, alto * 0.06), pedra.lightened(0.15))
			var n := 9
			for i in n:
				var cx := x0 + w * (i + 0.5) / n
				var lw := w / n * 0.32
				var arco := PackedVector2Array([Vector2(cx - lw, horizonte), Vector2(cx - lw, topo + alto * 0.18)])
				for k in 7:
					var a := PI + k * PI / 6.0
					arco.append(Vector2(cx, topo + alto * 0.18) + Vector2(cos(a) * lw, sin(a) * lw))
				arco.append(Vector2(cx + lw, horizonte))
				ci.draw_colored_polygon(arco, loc.cor_ceu_horizonte.darkened(0.2))
			# Estandartes.
			for lado in [0.2, 0.8]:
				var x: float = x0 + w * lado
				ci.draw_colored_polygon(PackedVector2Array([Vector2(x - w * 0.02, topo), Vector2(x + w * 0.02, topo),
					Vector2(x + w * 0.02, topo + alto * 0.26), Vector2(x, topo + alto * 0.2), Vector2(x - w * 0.02, topo + alto * 0.26)]),
					Color("#a8322a"))
		"condutores":
			# Nuvens de tempestade, um raio e mastros com fios.
			for i in 6:
				var p := Vector2(x0 + w * (0.1 + 0.16 * i), r.position.y + alto * (0.2 + 0.06 * _ruido(i, 4)))
				elipse(ci, p, w * (0.08 + 0.02 * _ruido(i, 9)), alto * 0.13, Color(0.18, 0.22, 0.28, 0.9))
			var raio := PackedVector2Array([Vector2(x0 + w * 0.62, r.position.y + alto * 0.25), Vector2(x0 + w * 0.58, r.position.y + alto * 0.5),
				Vector2(x0 + w * 0.63, r.position.y + alto * 0.5), Vector2(x0 + w * 0.57, horizonte - alto * 0.15)])
			ci.draw_polyline(raio, Color("#bff0ff"), maxf(2.0, w * 0.012), true)
			ci.draw_polyline(raio, Color.WHITE, maxf(1.0, w * 0.005), true)
			_cordilheira(ci, x0, w, horizonte, alto * 0.18, fundo, 1.6)
			var anterior := Vector2.ZERO
			for i in 4:
				var x := x0 + w * (0.08 + 0.28 * i)
				var t := Vector2(x, horizonte - alto * 0.4)
				ci.draw_line(Vector2(x, horizonte), t, Color("#4a5866"), maxf(1.5, w * 0.008))
				ci.draw_line(t + Vector2(-w * 0.025, 0), t + Vector2(w * 0.025, 0), Color("#4a5866"), maxf(1.5, w * 0.008))
				if i > 0:
					ci.draw_polyline(PackedVector2Array([anterior, (anterior + t) / 2.0 + Vector2(0, alto * 0.05), t]), Color("#bff0ff", 0.6), 1.0, true)
				anterior = t
		_:
			_cordilheira(ci, x0, w, horizonte, alto * 0.4, fundo, 1.9)
	# Faixa de terreno perto do horizonte, para a arena "assentar".
	ci.draw_rect(Rect2(x0, horizonte - 1, w, 2), Color(perto, 0.6))


static func _cordilheira(ci: CanvasItem, x0: float, w: float, base: float, alto: float, cor: Color, fase: float) -> void:
	var pts := PackedVector2Array([Vector2(x0, base)])
	for i in 11:
		var x := x0 + w * i / 10.0
		pts.append(Vector2(x, base - alto * (0.45 + 0.55 * absf(sin(i * 1.7 + fase)))))
	pts.append(Vector2(x0 + w, base))
	ci.draw_colored_polygon(pts, cor)


static func _vento(ci: CanvasItem, r: Rect2) -> void:
	for i in 3:
		var pts := PackedVector2Array()
		for k in 14:
			var x := r.position.x + r.size.x * (0.06 + 0.05 * i) + k * r.size.x * 0.045
			pts.append(Vector2(x, r.position.y + r.size.y * (0.1 + 0.08 * i) + sin(k * 0.8 + i) * r.size.y * 0.015))
		ci.draw_polyline(pts, Color(1, 1, 1, 0.6), maxf(1.5, r.size.x * 0.007), true)


static func _emblema_rede(ci: CanvasItem, c: Vector2, r: float) -> void:
	var pts := PackedVector2Array()
	for i in 6:
		var a := PI / 6.0 + i * TAU / 6.0
		pts.append(c + Vector2(cos(a) * r * 1.6, sin(a) * r * 0.7))
	ci.draw_polyline(Icones.fechar(pts), Color("#7fe6ff", 0.7), 1.5, true)
	ci.draw_circle(c, r * 0.25, Color("#7fe6ff", 0.8))


## Pseudoaleatório estável (sem randf): 0..1 a partir de dois inteiros.
static func _ruido(i: int, semente: int) -> float:
	return fposmod(sin(float(i) * 12.9898 + float(semente) * 78.233) * 43758.5453, 1.0)


# =====================================================================
# Perigos
# =====================================================================

## Perigo no chão: lava (crosta e brasa), água (reflexo e ondas), mato (tufos de capim) ou névoa (nuvem baixa).
static func perigo(ci: CanvasItem, tipo: String, c: Vector2, rx: float, ry: float) -> void:
	rx = maxf(rx, 4.0)
	ry = maxf(ry, 2.0)
	match tipo:
		"lava":
			Tema.brilho_radial(ci, c, rx * 1.6, Color("#ff7a2a", 0.8), 6)
			elipse(ci, c, rx * 1.08, ry * 1.1, Color("#3a140a"))
			elipse(ci, c, rx, ry, COR_LAVA)
			elipse(ci, c + Vector2(0, -ry * 0.1), rx * 0.6, ry * 0.55, Color("#ffc04a"))
			for k in 3:
				ci.draw_circle(c + Vector2((k - 1) * rx * 0.45, (k % 2) * ry * 0.3 - ry * 0.1), maxf(1.0, rx * 0.08), Color("#fff0a0"))
		"agua":
			elipse(ci, c, rx * 1.05, ry * 1.08, Color("#1d4f8a"))
			elipse(ci, c, rx, ry, COR_AGUA)
			elipse(ci, c + Vector2(-rx * 0.2, -ry * 0.2), rx * 0.45, ry * 0.35, Color("#8fd0ff", 0.7))
			for k in 2:
				_elipse_contorno(ci, c + Vector2(rx * 0.15, ry * 0.1), rx * (0.4 + 0.25 * k), ry * (0.4 + 0.25 * k), Color(1, 1, 1, 0.45), 1.0)
		"mato":
			elipse(ci, c, rx, ry, Color("#2f5a22", 0.9))
			var n := clampi(int(rx / 3.0), 4, 12)
			for k in n:
				var t := float(k) / n
				var p := c + Vector2((t * 2.0 - 1.0) * rx * 0.8, (_ruido(k, 11) * 2.0 - 1.0) * ry * 0.6)
				var hh := maxf(4.0, ry * 0.9) * (0.7 + 0.5 * _ruido(k, 13))
				var lw := maxf(1.5, rx * 0.06)
				ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-lw, 0), p + Vector2(-lw * 0.3, -hh), p + Vector2(lw * 0.2, -hh * 0.4),
					p + Vector2(lw * 0.9, -hh * 0.9), p + Vector2(lw, 0)]), COR_MATO.lightened(0.2 * _ruido(k, 17)))
		"nevoa":
			for k in 5:
				var p := c + Vector2((k - 2) * rx * 0.4, -ry * (0.3 + 0.25 * _ruido(k, 19)))
				Tema.brilho_radial(ci, p, rx * 0.75, Color(COR_NEVOA, 0.55), 6)
			elipse(ci, c + Vector2(0, -ry * 0.2), rx * 0.95, ry * 0.9, Color(COR_NEVOA, 0.42))


# =====================================================================
# Obstáculos
# =====================================================================

## O estilo tem silhueta própria (os 16 de Obstaculo); os outros caem na rocha.
static func estilo_conhecido(estilo: String) -> bool:
	return FormasCenario.ESTILOS_OBSTACULO.has(estilo)


## Desenha a silhueta do obstáculo com a base em `base`, meia largura `l` e altura `h` (px).
static func desenhar_obstaculo(ci: CanvasItem, estilo: String, base: Vector2, l: float, h: float, chao: Color) -> void:
	for parte in forma_obstaculo(estilo, base, l, h, chao):
		var pts: PackedVector2Array = parte["pontos"]
		ci.draw_colored_polygon(pts, parte["cor"])
		if parte.get("contorno", true):
			ci.draw_polyline(Icones.fechar(pts), CONTORNO, 1.0, true)


## Polígonos da silhueta de um estilo de obstáculo: [{pontos: PackedVector2Array, cor: Color, contorno: bool}].
## Coordenadas da tela; `base` é o pé do obstáculo, `l` a meia largura e `h` a altura (px).
static func forma_obstaculo(estilo: String, base: Vector2, l: float, h: float, chao: Color) -> Array[Dictionary]:
	var f: Array[Dictionary] = []
	var pedra := Color("#6e6458").lerp(chao, 0.25)
	match estilo:
		"pilar":
			var cor := Color("#e6e2d6")
			f.append(_p(base, l, h, [[-0.95, 0], [0.95, 0], [0.95, 0.1], [-0.95, 0.1]], cor.darkened(0.1)))
			f.append(_p(base, l, h, [[-0.55, 0.1], [0.55, 0.1], [0.5, 0.86], [-0.5, 0.86]], cor))
			f.append(_p(base, l, h, [[-0.18, 0.14], [-0.08, 0.14], [-0.08, 0.82], [-0.18, 0.82]], cor.darkened(0.15), false))
			f.append(_p(base, l, h, [[0.12, 0.14], [0.22, 0.14], [0.22, 0.82], [0.12, 0.82]], cor.darkened(0.15), false))
			f.append(_p(base, l, h, [[-0.95, 0.86], [0.95, 0.86], [0.95, 1.0], [-0.95, 1.0]], cor.lightened(0.3)))
		"coluna_quebrada":
			var cor := Color("#d2ccba")
			f.append(_p(base, l, h, [[-0.95, 0], [0.95, 0], [0.95, 0.1], [-0.95, 0.1]], cor.darkened(0.12)))
			f.append(_p(base, l, h, [[-0.55, 0.1], [0.55, 0.1], [0.55, 0.52], [0.3, 0.66], [0.1, 0.48], [-0.15, 0.7], [-0.55, 0.58]], cor))
			f.append(_p(base, l, h, [[0.95, 0], [1.9, 0], [1.85, 0.16], [1.0, 0.2]], cor.darkened(0.08)))
		"arvore":
			f.append(_p(base, l, h, [[-0.28, 0], [0.28, 0], [0.2, 0.5], [-0.2, 0.5]], Color("#6b4426")))
			var rc := maxf(l * 1.45, h * 0.24)
			f.append(_circulo(base + Vector2(-rc * 0.6, -h * 0.55), rc * 0.75, Color("#2a6430")))
			f.append(_circulo(base + Vector2(rc * 0.6, -h * 0.58), rc * 0.75, Color("#2a6430")))
			f.append(_circulo(base + Vector2(0, -h * 0.72), rc, Color("#337a3a")))
			f.append(_circulo(base + Vector2(-rc * 0.3, -h * 0.8), rc * 0.45, Color("#56a454"), false))
		"tronco":
			var cor := Color("#5c3f2a")
			f.append(_p(base, l, h, [[-0.75, 0], [0.75, 0], [0.5, 0.6], [0.38, 0.85], [0.45, 1.0], [0.05, 0.9], [-0.3, 1.0], [-0.45, 0.8]], cor))
			f.append(_p(base, l, h, [[0.4, 0.5], [1.25, 0.74], [1.2, 0.82], [0.38, 0.62]], cor.lightened(0.1)))
			f.append(_elipse_pts(base + Vector2(0, -h * 0.35), l * 0.25, h * 0.1, Color("#1e140c"), false))
			f.append(_circulo(base + Vector2(-l * 0.55, -h * 0.08), l * 0.38, Color("#4f8a3a")))
			f.append(_circulo(base + Vector2(l * 0.5, -h * 0.05), l * 0.3, Color("#5f9a44")))
		"cristal":
			var cor := Color("#8de6f2")
			f.append(_p(base, l, h, [[-0.95, 0], [-0.35, 0], [-0.45, 0.45], [-0.75, 0.62], [-0.98, 0.35]], cor.darkened(0.2)))
			f.append(_p(base, l, h, [[0.35, 0], [0.98, 0], [0.92, 0.38], [0.7, 0.55], [0.45, 0.4]], cor.darkened(0.12)))
			f.append(_p(base, l, h, [[-0.38, 0], [0.38, 0], [0.42, 0.72], [0, 1.0], [-0.42, 0.72]], cor))
			f.append(_p(base, l, h, [[0, 1.0], [0.42, 0.72], [0.14, 0.2], [0, 0.3]], Color(1, 1, 1, 0.55), false))
		"coral":
			var cor := Color("#f0707e")
			f.append(_elipse_pts(base, l * 1.1, maxf(2.0, h * 0.1), pedra.darkened(0.1)))
			for ramo: Array in [[-0.85, 0.72], [0.1, 1.0], [0.85, 0.66], [-0.35, 0.92]]:
				var topo := base + Vector2(float(ramo[0]) * l, -float(ramo[1]) * h)
				var pe := base + Vector2(float(ramo[0]) * l * 0.25, -h * 0.08)
				var n := (topo - pe).orthogonal().normalized() * maxf(1.2, l * 0.16)
				f.append({"pontos": PackedVector2Array([pe - n * 1.3, pe + n * 1.3, topo + n, topo - n]), "cor": cor, "contorno": true})
				f.append(_circulo(topo, maxf(1.5, l * 0.22), cor.lightened(0.35)))
		"bobina":
			var metal := Color("#4a5260")
			var cobre := Color("#c07a40")
			f.append(_p(base, l, h, [[-0.9, 0], [0.9, 0], [0.8, 0.1], [-0.8, 0.1]], metal))
			f.append(_p(base, l, h, [[-0.3, 0.1], [0.3, 0.1], [0.28, 0.84], [-0.28, 0.84]], cobre.darkened(0.25)))
			for k in 4:
				var y := 0.22 + 0.16 * k
				f.append(_p(base, l, h, [[-0.75, y], [0.75, y], [0.75, y + 0.06], [-0.75, y + 0.06]], cobre.lightened(0.15)))
			f.append(_circulo(base + Vector2(0, -h * 0.92), maxf(2.0, l * 0.5), Color("#7fe6ff")))
			f.append(_p(base, l, h, [[0.7, 1.2], [0.78, 1.1], [0.98, 1.08], [0.78, 1.06], [0.7, 0.96], [0.62, 1.06], [0.42, 1.08],
				[0.62, 1.1]], Color("#e8fbff"), false))
		"bloco":
			var cor := Color("#d8c49a")
			f.append(_p(base, l, h, [[-1.0, 0], [0.75, 0], [0.75, 0.55], [-1.0, 0.55]], cor))
			f.append(_p(base, l, h, [[0.75, 0], [1.0, 0.1], [1.0, 0.65], [0.75, 0.55]], cor.darkened(0.25)))
			f.append(_p(base, l, h, [[-1.0, 0.55], [0.75, 0.55], [1.0, 0.65], [-0.75, 0.65]], cor.lightened(0.2)))
			f.append(_p(base, l, h, [[-0.6, 0.65], [0.35, 0.65], [0.35, 0.92], [-0.6, 0.92]], cor.darkened(0.05)))
			f.append(_p(base, l, h, [[-0.6, 0.92], [0.35, 0.92], [0.55, 1.0], [-0.4, 1.0]], cor.lightened(0.25)))
		"basalto":
			var cor := Color("#3a3433").lerp(chao, 0.2)
			for coluna: Array in [[-0.62, 0.62], [0.62, 0.5], [0.0, 1.0]]:
				var cx: float = coluna[0]
				var hh: float = coluna[1]
				var w := 0.4
				f.append(_p(base, l, h, [[cx - w, 0], [cx + w, 0], [cx + w, hh], [cx, hh - 0.05], [cx - w, hh]], cor))
				f.append(_p(base, l, h, [[cx - w, hh], [cx, hh - 0.05], [cx + w, hh], [cx, hh + 0.07]], cor.lightened(0.3)))
			f.append(_p(base, l, h, [[-0.05, 0.1], [0.06, 0.1], [0.02, 0.55], [-0.04, 0.55]], Color("#ff7a2a"), false))
		"pilone":
			var metal := Color("#5c6878")
			var luz := Color("#66e6ff")
			f.append(_p(base, l, h, [[-1.0, 0], [1.0, 0], [0.85, 0.12], [-0.85, 0.12]], metal.darkened(0.3)))
			f.append(_p(base, l, h, [[-0.6, 0.12], [0.6, 0.12], [0.42, 0.9], [-0.42, 0.9]], metal))
			for k in 3:
				var y := 0.3 + 0.2 * k
				var lw := 0.6 - 0.18 * (y - 0.12) / 0.78 * 1.0
				f.append(_p(base, l, h, [[-lw, y], [lw, y], [lw, y + 0.05], [-lw, y + 0.05]], luz, false))
			f.append(_p(base, l, h, [[-0.7, 0.9], [0.7, 0.9], [0.5, 0.97], [-0.5, 0.97]], metal.lightened(0.15)))
			f.append(_p(base, l, h, [[-0.3, 0.97], [0.3, 0.97], [0.15, 1.08], [-0.15, 1.08]], luz.lightened(0.3)))
		"coluna_coral":
			var cor := Color("#c7b89a")
			f.append(_p(base, l, h, [[-0.95, 0], [0.95, 0], [0.95, 0.1], [-0.95, 0.1]], cor.darkened(0.2)))
			f.append(_p(base, l, h, [[-0.6, 0.1], [0.6, 0.1], [0.55, 0.82], [-0.55, 0.82]], cor))
			f.append(_p(base, l, h, [[-0.55, 0.82], [0.55, 0.82], [0.9, 0.9], [0.9, 1.0], [-0.9, 1.0], [-0.9, 0.9]], cor.lightened(0.15)))
			for bolha: Array in [[-0.55, 0.3, "#f07a6a"], [0.6, 0.5, "#ffb070"], [-0.5, 0.68, "#ff8fa0"], [0.4, 0.2, "#f07a6a"]]:
				f.append(_circulo(base + Vector2(float(bolha[0]) * l, -float(bolha[1]) * h), maxf(1.5, l * 0.3), Color(str(bolha[2]))))
		"cogumelo":
			var chapeu := Color("#2a9ea8")
			f.append(_p(base, l, h, [[-0.5, 0], [0.5, 0], [0.36, 0.62], [-0.36, 0.62]], Color("#e6dbbd")))
			f.append(_p(base, l, h, [[-1.0, 0.56], [1.0, 0.56], [0.95, 0.74], [0.55, 0.94], [0, 1.0], [-0.55, 0.94], [-0.95, 0.74]], chapeu))
			for pinta: Array in [[-0.5, 0.76], [0.08, 0.88], [0.55, 0.72]]:
				f.append(_circulo(base + Vector2(float(pinta[0]) * l, -float(pinta[1]) * h), maxf(1.0, l * 0.14), Color("#fff6e0"), false))
		"toco":
			var cor := Color("#6b4426")
			f.append(_p(base, l, h, [[-1.0, 0], [1.0, 0], [0.78, 0.45], [0.74, 0.9], [-0.74, 0.9], [-0.78, 0.45]], cor))
			f.append(_elipse_pts(base + Vector2(0, -h * 0.9), l * 0.74, h * 0.1, Color("#dbb075")))
			f.append(_circulo(base + Vector2(-l * 0.6, -h * 0.25), l * 0.26, Color("#4f8a3a")))
		"pilar_rachado":
			var cor := Color("#b8ad98").lerp(chao, 0.2)
			f.append(_p(base, l, h, [[-0.95, 0], [0.95, 0], [0.95, 0.1], [-0.95, 0.1]], cor.darkened(0.2)))
			for k in 3:
				var y := 0.1 + 0.26 * k
				var fora := 0.07 if k % 2 == 0 else -0.07
				f.append(_p(base, l, h, [[fora - 0.6, y], [fora + 0.6, y], [fora + 0.6, y + 0.21], [fora - 0.6, y + 0.21]], cor))
				f.append(_p(base, l, h, [[-0.5, y + 0.21], [0.5, y + 0.21], [0.5, y + 0.26], [-0.5, y + 0.26]], Color("#ffc23c"), false))
			f.append(_p(base, l, h, [[-0.9, 0.88], [0.9, 0.88], [0.9, 1.0], [-0.9, 1.0]], cor.lightened(0.15)))
		"torre_choque":
			var roxo := Color("#4a3672")
			f.append(_p(base, l, h, [[-1.0, 0], [1.0, 0], [0.9, 0.12], [-0.9, 0.12]], roxo.darkened(0.3)))
			f.append(_p(base, l, h, [[-0.75, 0.12], [0.75, 0.12], [0.45, 0.86], [-0.45, 0.86]], roxo))
			f.append(_p(base, l, h, [[-0.69, 0.27], [0.69, 0.27], [0.63, 0.42], [-0.63, 0.42]], Color("#ffd83a"), false))
			f.append(_p(base, l, h, [[-0.57, 0.57], [0.57, 0.57], [0.51, 0.72], [-0.51, 0.72]], Color("#ffd83a"), false))
			f.append(_circulo(base + Vector2(0, -h * 0.98), maxf(2.0, l * 0.6), Color("#fff0a0")))
		_:
			f.append(_p(base, l, h, [[-1.0, 0], [-0.95, 0.4], [-0.5, 0.85], [0.15, 1.0], [0.75, 0.65], [1.0, 0]], pedra))
			f.append(_p(base, l, h, [[-0.5, 0.85], [0.15, 1.0], [0.1, 0.55], [-0.45, 0.45]], pedra.lightened(0.25), false))
	return f


## Polígono em unidades (x em meias larguras, y em alturas, para cima).
static func _p(base: Vector2, l: float, h: float, unidades: Array, cor: Color, contorno := true) -> Dictionary:
	var pts := PackedVector2Array()
	for u: Array in unidades:
		pts.append(base + Vector2(float(u[0]) * l, -float(u[1]) * h))
	return {"pontos": pts, "cor": cor, "contorno": contorno}


static func _circulo(c: Vector2, r: float, cor: Color, contorno := true) -> Dictionary:
	return _elipse_pts(c, r, r, cor, contorno)


static func _elipse_pts(c: Vector2, rx: float, ry: float, cor: Color, contorno := true) -> Dictionary:
	var pts := PackedVector2Array()
	for i in 16:
		var a := i * TAU / 16.0
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	return {"pontos": pts, "cor": cor, "contorno": contorno}


static func elipse(ci: CanvasItem, c: Vector2, rx: float, ry: float, cor: Color) -> void:
	var pts := PackedVector2Array()
	for i in 32:
		var a := i * TAU / 32.0
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	ci.draw_colored_polygon(pts, cor)


static func _elipse_contorno(ci: CanvasItem, c: Vector2, rx: float, ry: float, cor: Color, largura: float) -> void:
	var pts := PackedVector2Array()
	for i in 33:
		var a := i * TAU / 32.0
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	ci.draw_polyline(pts, cor, largura, true)
