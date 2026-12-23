extends Node
## Acha chão plano para os lugares da história das regiões: para cada cena, os discos com menor desnível.
## Rodar: godot --headless --path prototipo res://ferramentas/sondar_lugares.tscn
func _ready() -> void:
	var casos := [["mares", GeografiaMares.new(), Rect2(-70, -60, 150, 85), 7.0], ["cinzas", GeografiaCinzas.new(), Rect2(-90, -50, 130, 110), 8.0],
		["dunas", GeografiaDunas.new(), Rect2(-90, -70, 170, 150), 8.0], ["rocha", GeografiaTeralume.new(), Rect2(-135, -45, 75, 90), 5.5]]
	for c in casos:
		var g = c[1]; var r: Rect2 = c[2]; var l := []
		var x := r.position.x
		while x < r.end.x:
			var z := r.position.y
			while z < r.end.y:
				var mn := INF; var mx := -INF; var ok := true
				for k in 13:
					var a := TAU * k / 12.0; var d: float = 0.0 if k == 12 else c[3]
					var px := x + cos(a) * d; var pz := z + sin(a) * d
					var h: float = g.altura(px, pz); mn = minf(mn, h); mx = maxf(mx, h)
					if g.em_liquido(px, pz, 0.5) and c[0] != "mares": ok = false
				if ok and not g.ocupado(x, z, c[3]): l.append([snappedf(mx - mn, 0.01), Vector2(x, z), snappedf(mn, 0.1)])
				z += 6.0
			x += 6.0
		l.sort_custom(func(a, b): return a[0] < b[0])
		print(c[0], " ", l.slice(0, 26))
	for p in [Vector2(-104, -9), Vector2(-110, -11), Vector2(-116, -9), Vector2(-97, -8), Vector2(-122, -5)]:
		var g := GeografiaTeralume.new()
		print(p, " eixo ", MapaTeralume.eixo_canion(p.x), " ", range(-6, 14, 2).map(func(k: int) -> float: return snappedf(g.altura(p.x, p.y + k), 0.1)))
	get_tree().quit()
