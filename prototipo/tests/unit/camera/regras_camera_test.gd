extends GdUnitTestSuite
## RegrasCamera (story exploracao-e-scan/001; camera-terceira-pessoa.md AC 6, 7, 12; entrada-e-controle.md AC 3, 5).

const DELTA := 1.0 / 60.0
var _aj: AjustesExploracao


func before_test() -> void:
	_aj = AjustesExploracao.new()


func test_mirar_chega_a_25m_e_fov_55_em_025s() -> void:
	var dist := _aj.distancia_explorar
	var fov := _aj.fov_explorar
	for i in 15:
		dist = RegrasCamera.suavizar(dist, _aj.distancia_mirar, _aj.k_modo, DELTA)
		fov = RegrasCamera.suavizar(fov, _aj.fov_mirar, _aj.k_modo, DELTA)
	assert_float(dist).is_between(2.5 * 0.95, 2.5 * 1.05)
	assert_float(fov).is_between(54.0, 56.0)


func test_volta_da_parede_a_5m_em_075s_sem_salto() -> void:
	var dist := 2.75
	var maior_passo := 0.0
	for i in 45:
		var nova := RegrasCamera.suavizar(dist, 5.0, _aj.k_retorno, DELTA)
		maior_passo = maxf(maior_passo, nova - dist)
		dist = nova
	assert_float(dist).is_between(5.0 - 2.25 * 0.06, 5.0)
	assert_float(maior_passo).is_less(0.2)


func test_distancia_efetiva_encurta_e_respeita_minimo() -> void:
	assert_float(RegrasCamera.distancia_efetiva(3.0, 0.25, 1.2, 5.0)).is_equal_approx(2.75, 0.0001)
	assert_float(RegrasCamera.distancia_efetiva(0.0, 0.25, 1.2, 5.0)).is_equal_approx(1.2, 0.0001)
	assert_float(RegrasCamera.distancia_efetiva(99.0, 0.25, 1.2, 5.0)).is_equal_approx(5.0, 0.0001)


func test_visor_em_1920x1080_eh_960_432() -> void:
	assert_vector(RegrasCamera.ponto_visor(Vector2(1920, 1080), _aj.visor_y)).is_equal(Vector2(960, 432))


func test_inclinacao_nunca_passa_dos_limites() -> void:
	assert_float(RegrasCamera.limitar_inclinacao(-3.0, _aj.inclinacao_min, _aj.inclinacao_max)).is_equal(-1.1)
	assert_float(RegrasCamera.limitar_inclinacao(2.0, _aj.inclinacao_min, _aj.inclinacao_max)).is_equal(0.25)


func test_analogico_direito_50_e_100_por_cento() -> void:
	assert_float(RegrasCamera.giro_analogico(0.5, _aj.giro_analogico_max, 0.35)).is_equal_approx(0.75, 0.0375)
	assert_float(RegrasCamera.giro_analogico(1.0, _aj.giro_analogico_max, 0.35)).is_equal_approx(3.0, 0.15)
	assert_float(RegrasCamera.giro_analogico(0.3, _aj.giro_analogico_max, 0.35)).is_equal(0.0)
