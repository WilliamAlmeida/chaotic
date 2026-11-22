extends GdUnitTestSuite
## RegrasProvocacao (design/gdd/provocacao-e-estimulos.md, Formulas; AC 1, 3, 7): intensidade percebida, faixas,
## habituação e trajetória do arremesso.

const BASE_HABITO := 0.7
const LIMIAR_INVESTIGAR := 0.3
const LIMIAR_REAGIR := 0.6
const GRAVIDADE := 24.0
const ALCANCE := 15.0


func test_pedra_a_3m_com_som_04_percebe_028() -> void:
	# AC 1 do GDD (com a intensidade 0,4 do GDD; o ajuste do jogo usa 0,8).
	var i := RegrasProvocacao.intensidade_percebida(0.4, 3.0, 10.0, 0, BASE_HABITO)
	assert_float(i).is_equal_approx(0.28, 0.01)
	assert_str(String(RegrasProvocacao.faixa(i, LIMIAR_INVESTIGAR, LIMIAR_REAGIR))).is_equal("notar")


func test_terceiro_impacto_em_20s_percebe_049_e_so_investiga() -> void:
	# AC 3: 1,0 → 0,7 → 0,49.
	assert_float(RegrasProvocacao.intensidade_percebida(1.0, 0.0, 0.0, 0, BASE_HABITO)).is_equal_approx(1.0, 0.001)
	var segunda := RegrasProvocacao.intensidade_percebida(1.0, 0.0, 0.0, 1, BASE_HABITO)
	var terceira := RegrasProvocacao.intensidade_percebida(1.0, 0.0, 0.0, 2, BASE_HABITO)
	assert_float(segunda).is_equal_approx(0.7, 0.001)
	assert_float(terceira).is_equal_approx(0.49, 0.01)
	assert_str(String(RegrasProvocacao.faixa(segunda, LIMIAR_INVESTIGAR, LIMIAR_REAGIR))).is_equal("reagir")
	assert_str(String(RegrasProvocacao.faixa(terceira, LIMIAR_INVESTIGAR, LIMIAR_REAGIR))).is_equal("investigar")


func test_no_limite_do_raio_a_intensidade_e_zero_e_nao_ha_faixa() -> void:
	var i := RegrasProvocacao.intensidade_percebida(0.8, 10.0, 10.0, 0, BASE_HABITO)
	assert_float(i).is_equal(0.0)
	assert_str(String(RegrasProvocacao.faixa(i, LIMIAR_INVESTIGAR, LIMIAR_REAGIR))).is_equal("nenhuma")


func test_som_08_reage_ate_2_5m() -> void:
	assert_float(RegrasProvocacao.distancia_limite(0.8, 10.0, LIMIAR_REAGIR)).is_equal_approx(2.5, 0.001)
	assert_float(RegrasProvocacao.distancia_limite(0.4, 10.0, LIMIAR_REAGIR)).is_equal(0.0)


func test_contar_recentes_ignora_fora_da_janela() -> void:
	var tempos := PackedFloat64Array([1.0, 15.0, 29.0])
	assert_int(RegrasProvocacao.contar_recentes(tempos, 30.0, 20.0)).is_equal(2)
	assert_int(RegrasProvocacao.contar_recentes(tempos, 60.0, 20.0)).is_equal(0)


func test_velocidade_inicial_e_cerca_de_19() -> void:
	assert_float(RegrasProvocacao.velocidade_inicial(GRAVIDADE, ALCANCE)).is_equal_approx(18.97, 0.01)


func test_alvo_alem_de_15m_fica_preso_em_15m_na_direcao_da_mira() -> void:
	# AC 7.
	var origem := Vector3(0, 1.4, 0)
	var limitado := RegrasProvocacao.limitar_alvo(origem, Vector3(0, 0, -40), ALCANCE)
	assert_vector(limitado).is_equal_approx(Vector3(0, 0, -15), Vector3.ONE * 0.001)
	var perto := Vector3(3, 0, -4)
	assert_vector(RegrasProvocacao.limitar_alvo(origem, perto, ALCANCE)).is_equal(perto)


func test_trajetoria_cai_no_alvo() -> void:
	var origem := Vector3(0, 1.4, 0)
	var v0 := RegrasProvocacao.velocidade_inicial(GRAVIDADE, ALCANCE)
	for alvo: Vector3 in [Vector3(0, 0, -8), Vector3(6, 0.7, -9), Vector3(-10, 0, 2)]:
		var vel := RegrasProvocacao.velocidade_lancamento(origem, alvo, v0, GRAVIDADE)
		assert_float(vel.length()).is_equal_approx(v0, 0.01)
		var t := RegrasProvocacao.tempo_voo(origem, alvo, vel)
		var fim := RegrasProvocacao.ponto_trajetoria(origem, vel, GRAVIDADE, t)
		assert_vector(fim).is_equal_approx(alvo, Vector3.ONE * 0.02)


func test_alvo_inalcancavel_usa_45_graus() -> void:
	var v0 := RegrasProvocacao.velocidade_inicial(GRAVIDADE, ALCANCE)
	var vel := RegrasProvocacao.velocidade_lancamento(Vector3.ZERO, Vector3(0, 30, -15), v0, GRAVIDADE)
	assert_float(vel.y).is_equal_approx(v0 * sin(PI / 4.0), 0.01)
