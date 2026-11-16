extends GdUnitTestSuite
## Câmera Explorar/Mirar e colisão (story exploracao-e-scan/001; camera-terceira-pessoa.md AC 5, 6, 13).

var _raiz: Node3D
var _alvo: Node3D
var _cam: CameraOrbita


func before_test() -> void:
	_raiz = Node3D.new()
	add_child(_raiz)
	_alvo = Node3D.new()
	_raiz.add_child(_alvo)
	_cam = (load("res://cenas/camera_orbita.tscn") as PackedScene).instantiate() as CameraOrbita
	_raiz.add_child(_cam)


func after_test() -> void:
	_raiz.free()


## Caixa estática 4×4×1 atrás do alvo (a câmera fica em +Z com yaw 0).
func _parede(fino: bool) -> MeshInstance3D:
	var corpo := StaticBody3D.new()
	corpo.position = Vector3(0, 1.6, 3.0)
	var forma := CollisionShape3D.new()
	var caixa := BoxShape3D.new()
	caixa.size = Vector3(4, 4, 1)
	forma.shape = caixa
	corpo.add_child(forma)
	var malha := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = caixa.size
	malha.mesh = bm
	corpo.add_child(malha)
	if fino:
		corpo.add_to_group(&"fino")
		corpo.collision_layer = Camadas.OBSTACULOS | Camadas.FINO
	else:
		corpo.collision_layer = Camadas.TERRENO
	_raiz.add_child(corpo)
	return malha


func _quadros(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
		await get_tree().process_frame


func test_mirar_aproxima_a_25m_com_fov_55_no_mesmo_angulo() -> void:
	_cam.iniciar_exploracao(_alvo, 0.3)
	await _quadros(2)
	var yaw := _cam.yaw
	_cam.definir_modo(CameraOrbita.Modo.MIRAR)
	await _quadros(60)
	assert_float(_cam.distancia_atual()).is_between(2.5 * 0.95, 2.5 * 1.05)
	assert_float(_cam.camera.fov).is_between(54.0, 56.0)
	assert_float(_cam.yaw).is_equal_approx(yaw, 0.0001)
	_cam.definir_modo(CameraOrbita.Modo.EXPLORAR)
	await _quadros(90)
	assert_float(_cam.distancia_atual()).is_equal_approx(5.0, 0.1)
	assert_float(_cam.camera.fov).is_equal_approx(70.0, 1.0)


func test_rocha_de_terreno_empurra_a_camera() -> void:
	var malha := _parede(false)
	_cam.iniciar_exploracao(_alvo, 0.0)
	await _quadros(5)
	assert_float(_cam.distancia_atual()).is_between(1.2, 2.8)
	assert_object(malha.material_override).is_null()


func test_pilar_fino_fica_transparente_e_camera_nao_se_move() -> void:
	var malha := _parede(true)
	_cam.iniciar_exploracao(_alvo, 0.0)
	await _quadros(5)
	assert_float(_cam.distancia_atual()).is_equal_approx(5.0, 0.01)
	var mat := malha.material_override as StandardMaterial3D
	assert_object(mat).is_not_null()
	assert_float(mat.albedo_color.a).is_less(0.5)
