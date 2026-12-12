extends GdUnitTestSuite
## Fôlego e agachar (movimento-do-explorador.md, regras 1, 5, 9 e 10; AC 2, 6, 8, 12) e as regras de ataque da IA
## (ia-de-criatura.md, regras 10–12; AC 6).

const DT := 1.0 / 60.0

var _aj: AjustesExploracao
var _f: Folego


func before_test() -> void:
	_aj = AjustesExploracao.new()
	_f = Folego.new(_aj)


func _passar(segundos: float) -> void:
	for i in int(roundf(segundos / DT)):
		_f.passo(DT)


func test_regenera_de_40_a_100_em_4s_de_espera_mais_3s() -> void:
	# Arrange (AC 6)
	_f.dano_continuo(60.0)
	# Act
	_passar(4.0)
	assert_float(_f.valor).is_equal_approx(40.0, 0.5)
	_passar(3.0)
	# Assert
	assert_float(_f.valor).is_equal_approx(100.0, 0.01)


func test_dano_durante_a_espera_recomeca_a_contagem() -> void:
	_f.dano_continuo(60.0)
	_passar(2.0)
	_f.dano_continuo(0.0001)
	_passar(3.9)
	assert_float(_f.valor).is_less(40.5)
	_passar(0.2)
	assert_float(_f.valor).is_greater(40.5)


func test_dois_golpes_medios_em_0_4s_tiram_so_30_e_o_terceiro_apos_1s_conta() -> void:
	# AC 12 (A5)
	assert_bool(_f.golpe(30.0)).is_true()
	_passar(0.4)
	assert_bool(_f.golpe(30.0)).is_false()
	assert_float(_f.valor).is_equal(70.0)
	_passar(0.6)
	assert_bool(_f.golpe(30.0)).is_true()
	assert_float(_f.valor).is_equal(40.0)


func test_golpe_que_zera_o_folego_derrota() -> void:
	# AC 8
	var derrotas: Array = [0]
	_f.esgotado.connect(func() -> void: derrotas[0] += 1)
	_f.dano_continuo(90.0)
	_passar(1.0)
	_f.golpe(15.0)
	assert_float(_f.valor).is_equal(0.0)
	assert_bool(_f.esgotou()).is_true()
	assert_int(derrotas[0]).is_equal(1)


func test_agachado_tem_prioridade_sobre_correr_e_anda_a_1_8() -> void:
	# AC 2
	var r := RegrasMovimento.ritmo(1.0, true, false, true)
	assert_int(r).is_equal(RegrasMovimento.Ritmo.AGACHADO)
	assert_float(RegrasMovimento.velocidade_alvo(r, 1.0, false, _aj)).is_equal_approx(1.8, 0.001)


func test_raio_do_ruido_por_ritmo() -> void:
	assert_float(RegrasMovimento.raio_ruido(RegrasMovimento.Ritmo.AGACHADO, _aj)).is_equal_approx(2.4, 0.001)
	assert_float(RegrasMovimento.raio_ruido(RegrasMovimento.Ritmo.ANDAR, _aj)).is_equal_approx(7.2, 0.001)
	assert_float(RegrasMovimento.raio_ruido(RegrasMovimento.Ritmo.CORRER, _aj)).is_equal_approx(16.0, 0.001)
	assert_float(RegrasMovimento.raio_ruido(RegrasMovimento.Ritmo.PARADO, _aj)).is_equal(0.0)
	assert_float(RegrasMovimento.intervalo_passo(RegrasMovimento.Ritmo.CORRER, _aj)).is_equal_approx(1.0 / 3.0, 0.001)


func test_territorial_no_auge_com_habilidade_de_custo_4_tira_60() -> void:
	# IA AC 6
	var aj := AjustesCriatura.new()
	var dano := RegrasCriatura.dano_ataque(RegrasCriatura.dano_habilidade(4, aj), true, aj)
	assert_float(dano).is_equal_approx(60.0, 0.001)
	assert_float(RegrasCriatura.dano_habilidade(2, aj)).is_equal(30.0)


func test_ferida_age_como_arisca() -> void:
	assert_str(RegrasCriatura.temperamento_efetivo(RegrasCriatura.TERRITORIAL, true)).is_equal(RegrasCriatura.ARISCA)
	assert_str(RegrasCriatura.temperamento_efetivo(RegrasCriatura.CURIOSA, false)).is_equal(RegrasCriatura.CURIOSA)


func test_curiosa_mantem_8_a_10m() -> void:
	var aj := AjustesCriatura.new()
	var p := RegrasCriatura.ponto_curiosa(Vector3(6, 0, 0), Vector3.ZERO, aj)
	assert_float(p.length()).is_equal_approx(9.0, 0.001)
	assert_vector(RegrasCriatura.ponto_curiosa(Vector3(9, 0, 0), Vector3.ZERO, aj)).is_equal(Vector3(9, 0, 0))
