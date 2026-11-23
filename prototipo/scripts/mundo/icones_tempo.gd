class_name IconesTempo
extends RefCounted
## Ícones vetoriais de período e de clima para o HUD de exploração (sem arquivo de imagem): desenhados com as
## primitivas do CanvasItem num círculo de raio `r` em volta de `c`.

const OURO := Color(1.0, 0.82, 0.36)
const LARANJA := Color(1.0, 0.6, 0.32)
const LUA := Color(0.82, 0.88, 1.0)
const NUVEM := Color(0.86, 0.9, 0.96)
const GOTA := Color(0.5, 0.78, 1.0)
const BRASA := Color(1.0, 0.5, 0.22)


## Período: sol (dia), sol pela metade no horizonte (amanhecer, entardecer) ou lua crescente (noite).
static func periodo(ci: CanvasItem, c: Vector2, r: float, p: StringName) -> void:
	match p:
		&"noite":
			ci.draw_circle(c, r * 0.8, LUA)
			ci.draw_circle(c + Vector2(r * 0.4, -r * 0.25), r * 0.68, Color(0.08, 0.1, 0.16))
		&"amanhecer", &"entardecer":
			var cor := OURO if p == &"amanhecer" else LARANJA
			var base := c + Vector2(0, r * 0.35)
			var pontos := PackedVector2Array()
			for i: int in 13:
				var a := PI + PI * i / 12.0
				pontos.append(base + Vector2(cos(a), sin(a)) * r * 0.62)
			ci.draw_colored_polygon(pontos, cor)
			for i: int in 5:
				var a := PI + PI * (i + 0.5) / 5.0
				ci.draw_line(base + Vector2(cos(a), sin(a)) * r * 0.8, base + Vector2(cos(a), sin(a)) * r * 1.05, cor, 2.0, true)
			ci.draw_line(base + Vector2(-r, 0), base + Vector2(r, 0), cor, 2.0, true)
		_:
			ci.draw_circle(c, r * 0.5, OURO)
			for i: int in 8:
				var a := TAU * i / 8.0
				ci.draw_line(c + Vector2(cos(a), sin(a)) * r * 0.68, c + Vector2(cos(a), sin(a)) * r, OURO, 2.0, true)


## Clima: brilho (limpo), nuvem com gotas (chuva), faixas (névoa), linhas curvas (vento) ou ondas subindo (calor).
static func clima(ci: CanvasItem, c: Vector2, r: float, k: StringName) -> void:
	match k:
		&"chuva":
			_nuvem(ci, c + Vector2(0, -r * 0.25), r)
			for i: int in 3:
				var x := (i - 1) * r * 0.45
				ci.draw_line(c + Vector2(x, r * 0.3), c + Vector2(x - r * 0.15, r * 0.85), GOTA, 2.0, true)
		&"nevoa":
			for i: int in 3:
				var y := (i - 1) * r * 0.5
				var pts := PackedVector2Array()
				for j: int in 9:
					var x := -r + 2.0 * r * j / 8.0
					pts.append(c + Vector2(x, y + sin(j * 1.2 + i) * r * 0.08))
				ci.draw_polyline(pts, NUVEM, 2.0, true)
		&"vento":
			for i: int in 3:
				var y := (i - 1) * r * 0.45
				var pts := PackedVector2Array()
				for j: int in 8:
					var t := j / 7.0
					pts.append(c + Vector2(-r + 1.7 * r * t, y + sin(t * PI) * -r * 0.18))
				ci.draw_polyline(pts, NUVEM, 2.0, true)
				ci.draw_arc(pts[pts.size() - 1] + Vector2(0, -r * 0.16), r * 0.16, PI * 0.5, PI * 2.0, 8, NUVEM, 2.0, true)
		&"calor":
			for i: int in 3:
				var x := (i - 1) * r * 0.5
				var pts := PackedVector2Array()
				for j: int in 9:
					var t := j / 8.0
					pts.append(c + Vector2(x + sin(t * TAU) * r * 0.14, r - 2.0 * r * t))
				ci.draw_polyline(pts, BRASA, 2.0, true)
		_:
			var pts := PackedVector2Array()
			for i: int in 8:
				var a := TAU * i / 8.0 - PI * 0.5
				var rr := r if i % 2 == 0 else r * 0.36
				pts.append(c + Vector2(cos(a), sin(a)) * rr)
			ci.draw_colored_polygon(pts, OURO)


static func _nuvem(ci: CanvasItem, c: Vector2, r: float) -> void:
	ci.draw_circle(c + Vector2(-r * 0.4, r * 0.1), r * 0.38, NUVEM)
	ci.draw_circle(c + Vector2(r * 0.1, -r * 0.12), r * 0.5, NUVEM)
	ci.draw_circle(c + Vector2(r * 0.55, r * 0.12), r * 0.34, NUVEM)
