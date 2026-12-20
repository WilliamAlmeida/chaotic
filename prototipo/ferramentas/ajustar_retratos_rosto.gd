extends Node
## Calcula o enquadramento do retrato de rosto de cada espécie (frente H5): acha o osso da cabeça, junta os vértices
## perto dele (a "cabeça", com chifres e coroa) e procura rosto_distancia / rosto_altura / rosto_lateral de
## MonstroDados para que essa caixa fique centrada e ocupe cerca de ALVO do quadrado. Só imprime os valores
## (quem grava é a pessoa, em dados/monstros/<id>.tres), depois de olhar a folha (folha_retratos_rosto).
##   godot --path prototipo res://ferramentas/ajustar_retratos_rosto.tscn [-- --ids=a,b] [--alvo=0.62]

const CENA_RETRATO := preload("res://cenas/ui/retrato_monstro.tscn")
const LADO := 384
const ITERACOES := 30
## Raio da "cabeça" em fração da altura do modelo; espécies com cabeça grande ou pequena têm o seu.
const RAIO_PADRAO := 0.2
const RAIOS := {&"cindravil": 0.28, &"sirocal": 0.24, &"aerisca": 0.22, &"cinzalar": 0.22, &"craguil": 0.3,
	&"fumarel": 0.22, &"velamar": 0.19, &"abissarca": 0.24, &"braseonte": 0.2, &"pirocanto": 0.2, &"miralume": 0.18,
	&"nacarim": 0.17, &"prismolito": 0.18, &"talhuno": 0.17, &"dunamonte": 0.17}
## Quanto do quadrado a caixa da cabeça ocupa (maior lado).
var _alvo := 0.56
var _ids: PackedStringArray = []


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--ids="):
			_ids = arg.get_slice("=", 1).split(",")
		elif arg.begins_with("--alvo="):
			_alvo = float(arg.get_slice("=", 1))
	for m: MonstroDados in Dados.catalogo.monstros:
		if not _ids.is_empty() and not _ids.has(String(m.id)):
			continue
		await _ajustar(m)
	get_tree().quit()


func _novo(m: MonstroDados) -> RetratoMonstro:
	var r: RetratoMonstro = CENA_RETRATO.instantiate()
	r.forcar_modelo = true
	r.balancar = false
	r.enquadramento = "rosto"
	r.size = Vector2i(LADO, LADO)
	add_child(r)
	r.definir(m)
	return r


func _ajustar(m: MonstroDados) -> void:
	m.rosto_distancia = 1.0
	m.rosto_altura = 1.0
	m.rosto_lateral = 0.0
	var r := _novo(m)
	await get_tree().process_frame
	await get_tree().process_frame
	var pontos := _pontos_da_cabeca(r, m)
	if pontos.is_empty():
		print("%s: sem osso da cabeça" % m.id)
		r.queue_free()
		return
	var cam := r.get_node("Camera") as Camera3D
	for i in ITERACOES:
		var caixa := _caixa(cam, pontos)
		var centro := caixa.get_center()
		var lado := maxf(caixa.size.x, caixa.size.y)
		# Distância da câmera ao foco, para converter pixels em unidades do mundo.
		var por_pixel := 2.0 * cam.position.distance_to(_foco(cam, r)) * tan(deg_to_rad(cam.fov) * 0.5) / LADO
		m.rosto_distancia = clampf(m.rosto_distancia * lado / (LADO * _alvo), 0.3, 3.0)
		m.rosto_lateral += (centro.x - LADO * 0.5) * por_pixel / maxf(m.escala, 0.01) * 0.8
		var base_y := 1.55 * m.escala
		m.rosto_altura = clampf(m.rosto_altura - (centro.y - LADO * 0.5) * por_pixel / base_y * 0.8, 0.2, 3.0)
		r.monstro = null
		r.definir(m)
		await get_tree().process_frame
		cam = r.get_node("Camera") as Camera3D
	var final := _caixa(cam, pontos)
	print("%s: rosto_distancia = %.3f  rosto_altura = %.3f  rosto_lateral = %.3f   (caixa %s)" % [m.id, m.rosto_distancia,
		m.rosto_altura, m.rosto_lateral, final])
	r.queue_free()
	await get_tree().process_frame


## Ponto que a câmera olha (a câmera mira o foco; basta a frente dela a essa distância).
func _foco(cam: Camera3D, _r: RetratoMonstro) -> Vector3:
	return cam.position + (-cam.global_transform.basis.z) * cam.position.length()


## Vértices (no mundo do retrato) a menos de um raio do osso da cabeça.
func _pontos_da_cabeca(r: RetratoMonstro, m: MonstroDados) -> PackedVector3Array:
	var modelo := r.get_node("Pivo").get_child(0) as Node3D
	var osso := Vector3.ZERO
	var achou := false
	for sk in modelo.find_children("*", "Skeleton3D", true, false):
		var s := sk as Skeleton3D
		var i := s.find_bone("Head")
		if i >= 0:
			osso = s.global_transform * s.get_bone_global_pose(i).origin
			achou = true
			break
	if not achou:
		return PackedVector3Array()
	var altura := 0.0
	var minimo := 1e9
	var maximo := -1e9
	var todos: Array[MeshInstance3D] = []
	for mi in modelo.find_children("*", "MeshInstance3D", true, false):
		todos.append(mi as MeshInstance3D)
	for mi in todos:
		var caixa := mi.global_transform * mi.get_aabb()
		minimo = minf(minimo, caixa.position.y)
		maximo = maxf(maximo, caixa.end.y)
	altura = maximo - minimo
	var raio := altura * float(RAIOS.get(m.id, RAIO_PADRAO))
	var saida := PackedVector3Array()
	for mi in todos:
		if mi.mesh == null:
			continue
		for s in mi.mesh.get_surface_count():
			var arrays := mi.mesh.surface_get_arrays(s)
			var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			for v in verts:
				var w := mi.global_transform * v
				if w.distance_to(osso) <= raio:
					saida.append(w)
	return saida


func _caixa(cam: Camera3D, pontos: PackedVector3Array) -> Rect2:
	var minimo := Vector2(1e9, 1e9)
	var maximo := Vector2(-1e9, -1e9)
	for p in pontos:
		var q := cam.unproject_position(p)
		minimo = minimo.min(q)
		maximo = maximo.max(q)
	return Rect2(minimo, maximo - minimo)
