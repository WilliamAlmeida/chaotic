extends GdUnitTestSuite
## A câmera lê as Opções: sensibilidade do mouse e do analógico viram multiplicador sobre o valor dos dados, e inverter
## o eixo Y vale para os dois (a mesma CameraOrbita serve a exploração e a luta).

const CAMINHO := "user://teste_preferencias_camera_opcoes.cfg"

var _camera: CameraOrbita
var _alvo: Node3D


func before_test() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(CAMINHO))
	Preferencias.caminho = CAMINHO
	Preferencias.recarregar()
	_alvo = Node3D.new()
	add_child(_alvo)
	_camera = (load("res://cenas/camera_orbita.tscn") as PackedScene).instantiate() as CameraOrbita
	add_child(_camera)
	_camera.iniciar_exploracao(_alvo, 0.0)
	_camera.travada = false
	Entrada.definir_contexto(Entrada.Contexto.EXPLORACAO)


func after_test() -> void:
	Input.action_release(&"camera_baixo")
	Entrada.definir_contexto(Entrada.Contexto.INTERFACE)
	_camera.free()
	_alvo.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(CAMINHO))
	Preferencias.caminho = ""
	Preferencias.recarregar()


func _mouse(dx: float, dy: float) -> void:
	_camera.girar_por_mouse(Vector2(dx, dy))


## Quanto a inclinação e o giro mudam com um movimento do mouse.
func _giro_mouse(dx: float, dy: float) -> Vector2:
	_camera.pitch = -0.5
	_camera.yaw = 0.0
	_mouse(dx, dy)
	return Vector2(_camera.yaw, _camera.pitch + 0.5)


## Quanto a inclinação muda em 0,1 s com o analógico direito todo para baixo.
func _giro_analogico() -> float:
	_camera.pitch = -0.5
	Input.action_press(&"camera_baixo", 1.0)
	_camera.girar_por_analogico(0.1)
	Input.action_release(&"camera_baixo")
	return _camera.pitch + 0.5


func test_mouse_sensibilidade_padrao_usa_o_valor_dos_dados() -> void:
	var g := _giro_mouse(10.0, 10.0)
	assert_float(g.x).is_equal_approx(-10.0 * _camera.ajustes.sensibilidade_mouse, 0.0001)
	assert_float(g.y).is_equal_approx(-10.0 * _camera.ajustes.sensibilidade_mouse, 0.0001)


func test_mouse_sensibilidade_dobrada_dobra_o_giro() -> void:
	var base := _giro_mouse(10.0, 10.0)
	Preferencias.definir_sensibilidade_mouse(2.0)
	var dobro := _giro_mouse(10.0, 10.0)
	assert_float(dobro.x).is_equal_approx(base.x * 2.0, 0.0001)
	assert_float(dobro.y).is_equal_approx(base.y * 2.0, 0.0001)


func test_mouse_inverter_y_vira_so_a_inclinacao() -> void:
	var base := _giro_mouse(10.0, 10.0)
	Preferencias.definir_inverter_y(true)
	var invertido := _giro_mouse(10.0, 10.0)
	assert_float(invertido.y).is_equal_approx(-base.y, 0.0001)
	assert_float(invertido.x).is_equal_approx(base.x, 0.0001)


func test_analogico_sensibilidade_dobrada_dobra_o_giro() -> void:
	var base := _giro_analogico()
	assert_float(base).is_less(0.0)
	Preferencias.definir_sensibilidade_analogico(2.0)
	assert_float(_giro_analogico()).is_equal_approx(base * 2.0, 0.0001)


func test_analogico_inverter_y_vira_a_inclinacao() -> void:
	var base := _giro_analogico()
	Preferencias.definir_inverter_y(true)
	assert_float(_giro_analogico()).is_equal_approx(-base, 0.0001)


func test_luta_destravada_gira_pelo_analogico_e_travada_nao() -> void:
	# Playtest 2026-12-19: na luta, com a câmera destravada, o analógico direito não girava (só o mouse).
	# Arrange
	_camera.modo = CameraOrbita.Modo.LUTA
	Entrada.definir_contexto(Entrada.Contexto.REDE)
	Input.action_press(&"camera_dir", 1.0)
	var giros: Array[float] = []
	# Act
	for travada: bool in [false, true]:
		_camera.travada = travada
		_camera.yaw = 0.0
		_camera._process(0.1)
		giros.append(_camera.yaw)
	Input.action_release(&"camera_dir")
	# Assert
	assert_float(absf(giros[0])).is_greater(0.01)
	assert_float(giros[1]).is_equal(0.0)
