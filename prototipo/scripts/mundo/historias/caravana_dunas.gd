class_name CaravanaDunas
extends LugarHistoria
## A caravana das Dunas: três tendas armadas, uma fogueira apagada e um rastro de carroça que acaba no meio da areia. O vidro que cai da
## carga guarda a última noite de quem estava ali. Depois dela, com a 3ª luz acesa, a Andarilha acende o fogo.

## O rastro (x, z no mundo): sai das tendas e acaba no nada.
const RASTRO: Array[Vector2] = [Vector2(-81, -31), Vector2(-74, -27), Vector2(-66, -27), Vector2(-58, -25), Vector2(-50, -22)]
const PASSO_RASTRO := 0.75


func _fala_de_chegada() -> StringName:
	return &"caravana_chega"


func _preparar() -> void:
	leitura(Vector3(0, 0.2, 0.4), "Olhar a fogueira", "Fogueira apagada", "As almofadas ainda estão em roda. Seis lugares marcados na areia, e nenhum rastro de volta.",
		func() -> bool: return not fogo_aceso(), 2.4)
	acao_em(Vector3(2.4, 0.6, 5.2), "Tirar a carga", func() -> void: _historia().tirar_carga(),
		func() -> bool: return _historia() != null and _historia().ajoelhado(), 3.4)
	acao_em(Vector3(1.5, 0.3, 3.9), "Olhar o vidro", lembrar, virou, 2.2)
	if not has_node(^"Rastro"):
		_montar_rastro()


func _historia() -> HistoriaDunamonte:
	return mundo.historia_regiao as HistoriaDunamonte


func fogo_aceso() -> bool:
	return vista() and Jogo.estado.cenas_vistas.has(RegrasCena.luz("andarilha"))


func atualizar() -> void:
	($CargaNoChao as Node3D).visible = virou()
	($Vidro as Node3D).visible = virou()
	($Fogo as Node3D).visible = fogo_aceso()


func _montar_rastro() -> void:
	var r := Node3D.new()
	r.name = "Rastro"
	add_child(r)
	var malha := QuadMesh.new()
	malha.size = Vector2(0.2, PASSO_RASTRO * 0.82)
	malha.orientation = PlaneMesh.FACE_Y
	var curva := Curve3D.new()
	for i in RASTRO.size():
		var antes := RASTRO[maxi(i - 1, 0)]
		var depois := RASTRO[mini(i + 1, RASTRO.size() - 1)]
		var tg := (depois - antes) / 6.0
		curva.add_point(Vector3(RASTRO[i].x, 0, RASTRO[i].y), Vector3(-tg.x, 0, -tg.y), Vector3(tg.x, 0, tg.y))
	var total := curva.get_baked_length()
	var d := 0.0
	while d < total:
		var a := curva.sample_baked(d)
		var b := curva.sample_baked(minf(d + 0.3, total))
		var v := (b - a).normalized() if b.distance_to(a) > 0.01 else Vector3.FORWARD
		var some := 1.0 - smoothstep(total * 0.72, total, d)
		for lado: float in [-0.55, 0.55]:
			var p := a + Vector3(-v.z, 0, v.x) * lado
			var m := MeshInstance3D.new()
			m.mesh = malha
			m.material_override = VeioMinerio.material_liso(Color(0.42, 0.29, 0.18, 0.5 * some))
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			r.add_child(m)
			var h := mundo.altura_chao(p.x, p.z)
			var frente := Vector3(p.x + v.x, mundo.altura_chao(p.x + v.x, p.z + v.z), p.z + v.z)
			m.global_position = Vector3(p.x, h + 0.04, p.z)
			m.look_at(frente + Vector3.UP * 0.04)
		d += PASSO_RASTRO


func _figuras() -> FigurasDeLuz:
	return FigurasRegioes.new()


func _tela_de_luz() -> Array:
	return [Vector3(0, 1.95, -1.9), 3.7, Vector3(-0.8, 0, 2.6), Vector3(0.6, 1.5, 2.3)]


func _alvos() -> Dictionary:
	var v := to_global(Vector3(1.5, 0.3, 3.9))
	var rumo := atan2(-global_basis.z.x, -global_basis.z.z)
	return {&"objeto": func() -> Array: return [v, rumo]}
