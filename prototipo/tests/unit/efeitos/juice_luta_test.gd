extends GdUnitTestSuite
## Juice da luta (etapa 2): tremor direcional (RegrasTremor) e squash & stretch (ModeloMonstro).


func test_direcao_na_tela_golpe_para_a_direita_vira_x_positivo() -> void:
	var d := RegrasTremor.direcao_na_tela(Vector3(3, 0, 0), Basis.IDENTITY)
	assert_vector(d).is_equal_approx(Vector2(1, 0), Vector2(0.001, 0.001))


func test_direcao_na_tela_sem_direcao_e_zero() -> void:
	assert_vector(RegrasTremor.direcao_na_tela(Vector3.ZERO, Basis.IDENTITY)).is_equal(Vector2.ZERO)


func test_direcao_na_tela_golpe_de_frente_para_a_lente_e_zero() -> void:
	assert_vector(RegrasTremor.direcao_na_tela(Vector3(0, 0, -5), Basis.IDENTITY)).is_equal(Vector2.ZERO)


func test_tremor_todo_direcional_fica_na_linha_do_golpe() -> void:
	for i: int in 30:
		var o := RegrasTremor.deslocamento(i * 0.037, 0.2, Vector2(1, 0), 1.0)
		assert_float(o.y).is_equal_approx(0.0, 0.0001)
		assert_float(absf(o.x)).is_less_equal(0.2001)


func test_tremor_sem_direcao_nao_passa_da_intensidade_em_cada_eixo() -> void:
	for i: int in 30:
		var o := RegrasTremor.deslocamento(i * 0.037, 0.1, Vector2.ZERO, 0.7)
		assert_float(absf(o.x)).is_less_equal(0.1001)
		assert_float(absf(o.y)).is_less_equal(0.1001)


func test_esticar_mantem_o_volume() -> void:
	for a: float in [-0.2, -0.1, 0.0, 0.12, 0.3]:
		var e := ModeloMonstro.esticar(a)
		assert_float(e.x * e.y * e.z).is_equal_approx(1.0, 0.0001)


func test_golpe_estica_na_preparacao_e_achata_depois() -> void:
	var aj := AjustesJuice.new()
	var preparando := ModeloMonstro.fator_golpe(0.2, 0.3, aj)
	var soltando := ModeloMonstro.fator_golpe(0.31, 0.3, aj)
	assert_float(preparando.y).is_greater(1.0)
	assert_float(soltando.y).is_less(1.0)


func test_golpe_volta_ao_normal_depois_do_achatamento() -> void:
	var aj := AjustesJuice.new()
	var f := ModeloMonstro.fator_golpe(0.3 + aj.achatar_golpe_duracao + 0.01, 0.3, aj)
	assert_vector(f).is_equal(Vector3.ONE)


func test_golpe_sem_preparo_usa_o_preparo_minimo() -> void:
	var aj := AjustesJuice.new()
	assert_float(ModeloMonstro.fator_golpe(aj.preparo_minimo * 0.5, 0.0, aj).y).is_greater(1.0)


func test_pouso_achata_no_inicio_e_volta_ao_fim() -> void:
	var aj := AjustesJuice.new()
	assert_float(ModeloMonstro.fator_pouso(1.0, 1.0, aj).y).is_equal_approx(1.0 - aj.achatar_pouso, 0.001)
	assert_vector(ModeloMonstro.fator_pouso(0.0, 1.0, aj)).is_equal_approx(Vector3.ONE, Vector3(0.001, 0.001, 0.001))


func test_pouso_sem_forca_nao_deforma() -> void:
	var aj := AjustesJuice.new()
	assert_vector(ModeloMonstro.fator_pouso(0.6, 0.0, aj)).is_equal_approx(Vector3.ONE, Vector3(0.001, 0.001, 0.001))


func test_coracao_acelera_conforme_a_energia_cai() -> void:
	var aj := AjustesJuice.new()
	assert_float(JuiceLuta.intervalo_coracao(aj.coracao_limiar, aj)).is_equal_approx(aj.coracao_intervalo_max, 0.001)
	assert_float(JuiceLuta.intervalo_coracao(0.0, aj)).is_equal_approx(aj.coracao_intervalo_min, 0.001)
	assert_float(JuiceLuta.intervalo_coracao(0.1, aj)).is_less(JuiceLuta.intervalo_coracao(0.2, aj))


func test_batida_tem_tum_forte_e_dub_mais_fraco() -> void:
	assert_float(JuiceLuta.intensidade_batida(0.0)).is_equal_approx(1.0, 0.001)
	var dub := JuiceLuta.intensidade_batida(JuiceLuta.ATRASO_DUB)
	assert_float(dub).is_equal_approx(0.7, 0.001)
	assert_float(JuiceLuta.intensidade_batida(0.1)).is_less(dub)
	assert_float(JuiceLuta.intensidade_batida(0.8)).is_less(0.01)


func test_som_do_coracao_tem_duracao_e_nao_e_silencio() -> void:
	var w := JuiceLuta.criar_som_coracao()
	assert_float(w.get_length()).is_greater(0.3)
	var maior := 0
	for i: int in range(0, w.data.size(), 2):
		maior = maxi(maior, absi(w.data.decode_s16(i)))
	assert_int(maior).is_greater(5000)


func test_relogio_real_mede_o_intervalo_entre_chamadas() -> void:
	var r := RelogioReal.new()
	assert_float(r.passo_em(1_000_000)).is_equal(0.0)
	assert_float(r.passo_em(1_016_000)).is_equal_approx(0.016, 0.0001)


func test_relogio_real_limita_saltos_grandes() -> void:
	var r := RelogioReal.new()
	r.passo_em(0)
	assert_float(r.passo_em(5_000_000)).is_equal(RelogioReal.PASSO_MAXIMO)
