class_name IconesTravessia
extends RefCounted
## Ícones vetoriais dos efeitos de travessia (travessia-e-bloqueios.md, Visual/Audio: chama, rachadura, gota,
## pilar, redemoinho, seta de avanço, seta para cima, asa, ponte). Desenhados com as primitivas do CanvasItem, como
## os IconesTempo: sem textura, legíveis em qualquer escala.


## Desenha o ícone de `efeito` centrado em `c` com raio `r` e a cor `cor`.
static func desenhar(ci: CanvasItem, c: Vector2, r: float, efeito: StringName, cor: Color) -> void:
	var w := maxf(2.0, r * 0.18)
	match efeito:
		&"incendiar":
			var chama := PackedVector2Array([c + Vector2(0, -r), c + Vector2(r * 0.55, -r * 0.1),
					c + Vector2(r * 0.5, r * 0.5), c + Vector2(0, r * 0.8), c + Vector2(-r * 0.5, r * 0.5),
					c + Vector2(-r * 0.55, -r * 0.1), c + Vector2(-r * 0.15, -r * 0.35)])
			ci.draw_colored_polygon(chama, cor)
			ci.draw_circle(c + Vector2(0, r * 0.35), r * 0.25, Color(1, 1, 1, 0.6))
		&"quebrar":
			var raio := PackedVector2Array([c + Vector2(-r * 0.2, -r), c + Vector2(r * 0.25, -r * 0.3),
					c + Vector2(-r * 0.2, r * 0.05), c + Vector2(r * 0.3, r), ])
			ci.draw_polyline(raio, cor, w * 1.3, true)
			ci.draw_arc(c, r * 0.85, PI * 0.15, PI * 0.85, 12, cor, w, true)
			ci.draw_arc(c, r * 0.85, PI * 1.15, PI * 1.85, 12, cor, w, true)
		&"encharcar":
			var gota := PackedVector2Array([c + Vector2(0, -r)])
			for i: int in 15:
				var a := lerpf(-PI * 0.15, PI * 1.15, i / 14.0)
				gota.append(c + Vector2(cos(a) * r * 0.6, r * 0.25 + sin(a) * r * 0.6))
			ci.draw_colored_polygon(gota, cor)
		&"erguer":
			ci.draw_rect(Rect2(c + Vector2(-r * 0.35, -r * 0.2), Vector2(r * 0.7, r * 1.1)), cor)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r), c + Vector2(r * 0.45, -r * 0.4),
					c + Vector2(-r * 0.45, -r * 0.4)]), cor)
		&"soprar":
			ci.draw_arc(c, r * 0.8, -PI * 0.2, PI * 1.3, 18, cor, w, true)
			ci.draw_arc(c, r * 0.45, PI * 0.2, PI * 1.7, 14, cor, w, true)
			ci.draw_circle(c, w * 0.8, cor)
		&"investir":
			ci.draw_line(c + Vector2(-r, 0), c + Vector2(r * 0.3, 0), cor, w * 1.4, true)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(r, 0), c + Vector2(r * 0.2, -r * 0.55),
					c + Vector2(r * 0.2, r * 0.55)]), cor)
			ci.draw_line(c + Vector2(-r, -r * 0.45), c + Vector2(-r * 0.35, -r * 0.45), cor, w * 0.7, true)
			ci.draw_line(c + Vector2(-r, r * 0.45), c + Vector2(-r * 0.35, r * 0.45), cor, w * 0.7, true)
		&"saltar_alto":
			ci.draw_line(c + Vector2(0, r), c + Vector2(0, -r * 0.3), cor, w * 1.4, true)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r), c + Vector2(r * 0.55, -r * 0.2),
					c + Vector2(-r * 0.55, -r * 0.2)]), cor)
			ci.draw_line(c + Vector2(-r * 0.8, r), c + Vector2(r * 0.8, r), cor, w, true)
		&"planar":
			ci.draw_arc(c + Vector2(-r * 0.45, r * 0.3), r * 0.55, PI * 1.1, PI * 1.9, 10, cor, w * 1.2, true)
			ci.draw_arc(c + Vector2(r * 0.45, r * 0.3), r * 0.55, PI * 1.1, PI * 1.9, 10, cor, w * 1.2, true)
			ci.draw_line(c + Vector2(0, -r * 0.1), c + Vector2(0, r * 0.9), cor, w, true)
		&"ponte":
			ci.draw_arc(c + Vector2(0, r * 0.9), r, PI * 1.15, PI * 1.85, 14, cor, w * 1.3, true)
			ci.draw_line(c + Vector2(-r, r * 0.2), c + Vector2(r, r * 0.2), cor, w, true)
			for k: int in 3:
				var x := (k - 1) * r * 0.5
				ci.draw_line(c + Vector2(x, r * 0.2), c + Vector2(x, -r * 0.05), cor, w * 0.7, true)
		_:
			ci.draw_circle(c, r * 0.3, cor)
