extends GdUnitTestSuite
## Região cinza, Explorador e câmera (story exploracao-e-scan/001).

const CENA := "res://cenas/regiao_cinza.tscn"
var _regiao: Regiao
var _contexto_antes: Entrada.Contexto


func before_test() -> void:
	_contexto_antes = Entrada.contexto
	Entrada.definir_contexto(Entrada.Contexto.INTERFACE)
	_regiao = (load(CENA) as PackedScene).instantiate() as Regiao
	add_child(_regiao)


func after_test() -> void:
	_regiao.free()
	Entrada.definir_contexto(_contexto_antes)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _quadros_fisica(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func test_regiao_tem_contrato_e_conteudo_minimo() -> void:
	assert_bool(_regiao.has_method(&"configurar")).is_true()
	assert_bool(_regiao.has_method(&"ao_sair")).is_true()
	assert_int(_regiao.pontos_interesse.get_child_count()).is_greater_equal(2)
	var nav := _regiao.get_node(^"Navegacao") as NavigationRegion3D
	assert_int(nav.navigation_mesh.get_polygon_count()).is_greater(0)
	assert_int(_regiao.cenario.get_child_count()).is_greater_equal(4)


func test_camadas_rocha_e_terreno_pilar_e_fino() -> void:
	var rocha := _regiao.get_node(^"Cenario/Rocha1") as StaticBody3D
	var pilar := _regiao.get_node(^"Cenario/Pilar") as StaticBody3D
	assert_int(rocha.collision_layer).is_equal(Camadas.TERRENO)
	assert_bool(pilar.is_in_group(&"fino")).is_true()
	assert_int(pilar.collision_layer & Camadas.TERRENO).is_equal(0)
	assert_int(pilar.collision_layer & Camadas.FINO).is_equal(Camadas.FINO)
	assert_int(_regiao.explorador.collision_layer).is_equal(Camadas.ATORES)


func test_configurar_com_no_reaparece_no_ponto_do_no() -> void:
	_regiao.configurar({"id": &"regiao_cinza", "no": &"central"})
	var m := _regiao.get_node(^"Spawns/central") as Marker3D
	assert_vector(_regiao.explorador.global_position).is_equal_approx(m.global_position, Vector3.ONE * 0.001)
	_regiao.configurar({"id": &"regiao_cinza", "no": &"nao_existe"})
	var inicio := _regiao.get_node(^"Spawns/Inicio") as Marker3D
	assert_vector(_regiao.explorador.global_position).is_equal_approx(inicio.global_position, Vector3.ONE * 0.001)


func test_explorador_corre_a_6_e_para_sem_deslizar() -> void:
	await _quadros_fisica(10)
	_regiao.explorador.direcao = Vector2(0, -1)
	_regiao.explorador.correr = true
	await _quadros_fisica(20)
	assert_float(_regiao.explorador.velocidade_plana()).is_equal_approx(6.0, 0.1)
	_regiao.explorador.zerar_comando()
	await _quadros_fisica(7)
	assert_float(_regiao.explorador.velocidade_plana()).is_equal(0.0)


func test_explorador_pula_e_volta_ao_chao() -> void:
	await _quadros_fisica(10)
	_regiao.explorador.pulo_pedido = true
	await _quadros_fisica(15)
	assert_float(_regiao.explorador.global_position.y).is_greater(0.8)
	await _quadros_fisica(60)
	assert_bool(_regiao.explorador.is_on_floor()).is_true()


func test_raio_visor_passa_pelo_ponto_do_visor_e_do_reticulo() -> void:
	await get_tree().process_frame
	var cam := _regiao.camera
	var raio := cam.raio_visor()
	var ponto := cam.camera.unproject_position((raio["origem"] as Vector3) + (raio["direcao"] as Vector3) * 10.0)
	assert_float(ponto.distance_to(cam.ponto_visor())).is_less(1.0)
	var ret := _regiao.get_node(^"HUD/Reticulo") as Reticulo
	assert_vector(ret.ponto()).is_equal(cam.ponto_visor())


func test_navmesh_tem_caminho() -> void:
	await _quadros_fisica(5)
	var nav := _regiao.get_node(^"Navegacao") as NavigationRegion3D
	var caminho := NavigationServer3D.map_get_path(nav.get_navigation_map(), Vector3(-10, 0, -10),
			Vector3(10, 0, 10), true)
	assert_int(caminho.size()).is_greater(0)
