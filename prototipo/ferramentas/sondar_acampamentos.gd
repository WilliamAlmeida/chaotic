extends Node
## Sonda de lugares para os acampamentos dos rivais (plano de finalização v1, H1): abre cada cena de região e procura,
## num anel em volta de um ponto de referência, chão livre e seguro (fora de líquido, de estrutura, de colisão do
## cenário, sem ladeira forte e longe das criaturas e dos Nós). Imprime os melhores candidatos de cada rival.
## Rodar: godot --headless --path prototipo res://ferramentas/sondar_acampamentos.tscn

## [cena, rival, centro de referência (x, z), raio mínimo, raio máximo]
const BUSCAS := [
	[&"teralume", "duelista", Vector2(-90, 21), 12.0, 40.0],
	[&"teralume", "vigia", Vector2(0, 9), 14.0, 48.0],
	[&"dunas", "andarilha", Vector2(-88, 16), 14.0, 45.0],
	[&"mares", "mestre", Vector2(16, -88), 14.0, 50.0],
	[&"cinzas", "campeao", Vector2(16, 86), 18.0, 60.0],
]


func _ready() -> void:
	var aj := load("res://dados/ajustes/fluxo.tres") as AjustesFluxo
	for busca: Array in BUSCAS:
		var caminho: String = aj.cena_da_regiao(busca[0]) if aj != null else "res://cenas/mundo/%s.tscn" % busca[0]
		var cena := (load(caminho) as PackedScene).instantiate() as MundoTeralume
		add_child(cena)
		for i in 4:
			await get_tree().physics_frame
		_sondar(cena, busca)
		cena.queue_free()
		await get_tree().process_frame
	get_tree().quit()


func _sondar(cena: MundoTeralume, busca: Array) -> void:
	var geo := cena.terreno.geografia
	var centro: Vector2 = busca[2]
	var r_min: float = busca[3]
	var r_max: float = busca[4]
	var espaco := cena.get_world_3d().direct_space_state
	var terreno_rid := (cena.get_node(^"Cenario/Terreno") as CollisionObject3D).get_rid()
	var esfera := SphereShape3D.new()
	esfera.radius = 2.4
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = esfera
	q.collision_mask = Camadas.TERRENO | Camadas.OBSTACULOS
	q.exclude = [terreno_rid]
	var evitar: Array[Vector2] = []
	for c: Node in cena.criaturas.get_children():
		evitar.append(Vector2((c as Node3D).global_position.x, (c as Node3D).global_position.z))
	for m: Node in cena.find_children("*", "Marker3D", true, false):
		if cena.spawns.is_ancestor_of(m):
			continue
		evitar.append(Vector2((m as Node3D).global_position.x, (m as Node3D).global_position.z))
	var nos: Array[Vector2] = []
	for id: StringName in cena.nos:
		var n: Node3D = cena.nos[id]
		nos.append(Vector2(n.global_position.x, n.global_position.z))
	var bons: Array = []
	var passo := 3.0
	var x := centro.x - r_max
	while x <= centro.x + r_max:
		var z := centro.y - r_max
		while z <= centro.y + r_max:
			var p := Vector2(x, z)
			var d := p.distance_to(centro)
			z += passo
			if d < r_min or d > r_max:
				continue
			if geo.em_liquido(p.x, p.y, 4.0) or geo.ocupado(p.x, p.y, 5.0) or not geo.tem_colisao(p.x, p.y):
				continue
			var h := cena.altura_chao(p.x, p.y)
			var ladeira := 0.0
			for o: Vector2 in [Vector2(3, 0), Vector2(-3, 0), Vector2(0, 3), Vector2(0, -3)]:
				ladeira = maxf(ladeira, absf(cena.altura_chao(p.x + o.x, p.y + o.y) - h))
			if ladeira > 0.6:
				continue
			var reg: Dictionary = geo.regiao_em(p.x, p.y)
			q.transform = Transform3D(Basis(), Vector3(p.x, h + 1.4, p.y))
			var batidas := espaco.intersect_shape(q, 4).size()
			if batidas > 0:
				continue
			var longe := INF
			for e: Vector2 in evitar:
				longe = minf(longe, p.distance_to(e))
			var no_perto := INF
			for n: Vector2 in nos:
				no_perto = minf(no_perto, p.distance_to(n))
			if longe < 12.0 or no_perto < 9.0:
				continue
			bons.append([p, h, ladeira, StringName(reg["id"]), float(reg["peso"]), longe, no_perto])
		x += passo
	bons.sort_custom(func(a: Array, b: Array) -> bool: return a[2] < b[2])
	print("== %s (%s): %d candidatos" % [busca[1], busca[0], bons.size()])
	for b: Array in bons.slice(0, 14):
		print("  (%.0f, %.0f) h=%.2f ladeira=%.2f regiao=%s peso=%.2f criatura=%.0f no=%.0f" % [b[0].x, b[0].y, b[1],
			b[2], b[3], b[4], b[5], b[6]])
