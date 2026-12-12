extends GdUnitTestSuite
## MedidorAlerta (percepcao-e-furtividade.md, regras 1, 6, 7, 10; AC 1, 3, 4, 6, 7, 9, 15). Simulado a 60 Hz, sem
## cena: o teste calcula os ganhos com as RegrasPercepcao, como a PercepcaoCriatura faz.

const DT := 1.0 / 60.0
const EXPL := Vector3(0, 0, -10)

var _aj: AjustesPercepcao
var _m: MedidorAlerta


func before_test() -> void:
	_aj = AjustesPercepcao.new()
	_m = MedidorAlerta.new(_aj)


## Avança até o estado `alvo` (ou `limite` s); devolve o tempo em que chegou (-1 se não chegou).
func _ate(alvo: StringName, ganho_visao: float, limite: float) -> float:
	var t := 0.0
	while t < limite:
		_m.passo(DT, true, ganho_visao, false, 0.0, EXPL, 10.0)
		t += DT
		if _m.estado == alvo:
			return t
	return -1.0


func test_em_pe_a_10m_fica_desconfiada_em_1_3s_e_alerta_em_3_3s() -> void:
	# Arrange (AC 1: visão base 20, dia limpo)
	var ganho := RegrasPercepcao.ganho_visao(10.0, 20.0, false, false, false, _aj)
	# Act
	var t_desconfiada := _ate(RegrasPercepcao.DESCONFIADA, ganho, 5.0)
	var t_alerta := _ate(RegrasPercepcao.ALERTA, ganho, 5.0) + t_desconfiada
	# Assert
	assert_float(t_desconfiada).is_between(1.2, 1.4)
	assert_float(t_alerta).is_between(3.2, 3.4)


func test_agachado_no_capim_a_5m_parado_nao_enche() -> void:
	# Arrange (AC 3): escondido além de 3 m não é visível; parado e escondido não é sentido; sem passos.
	var viu := RegrasPercepcao.visivel(5.0, 20.0, true, _aj)
	var sentiu := RegrasPercepcao.sente_proximidade(5.0, true, true, _aj)
	# Act
	for i in 300:
		_m.passo(DT, viu, 0.0, sentiu, 0.0, EXPL, 5.0)
	# Assert
	assert_float(_m.medidor).is_equal(0.0)


func test_correndo_a_5m_de_costas_fica_desconfiada_em_2s_pelo_ruido() -> void:
	# Arrange (AC 4): ~3 passos/s de raio 16 m, ouvidos a 5 m.
	var ganho := RegrasPercepcao.ganho_ruido(5.0, 16.0, _aj)
	var ate_passo := 0.0
	# Act
	for i in 120:
		ate_passo -= DT
		if ate_passo <= 0.0:
			ate_passo += 1.0 / 3.0
			_m.ouvir(ganho, EXPL)
		_m.passo(DT, false, 0.0, false, 0.0, EXPL, 5.0)
	# Assert
	assert_float(_m.medidor).is_greater(40.0)
	assert_str(_m.estado).is_equal(RegrasPercepcao.DESCONFIADA)


func test_sem_perceber_espera_1s_e_cai_10_por_segundo() -> void:
	_m.definir(70.0, EXPL)
	for i in 60:
		_m.passo(DT, false, 0.0, false, 0.0, EXPL, 10.0)
	assert_float(_m.medidor).is_equal_approx(70.0, 0.2)
	for i in 60:
		_m.passo(DT, false, 0.0, false, 0.0, EXPL, 10.0)
	assert_float(_m.medidor).is_equal_approx(60.0, 0.5)


func test_alerta_fora_de_vista_por_4s_cai_para_60_com_a_ultima_posicao() -> void:
	# Arrange (AC 6)
	var perdeu: Array = []
	_m.perdeu_rastro.connect(func(p: Vector3) -> void: perdeu.append(p))
	_m.definir(100.0, EXPL)
	_m.passo(DT, true, 30.0, false, 0.0, EXPL, 10.0)
	assert_str(_m.estado).is_equal(RegrasPercepcao.ALERTA)
	# Act: 3,9 s fora de vista ainda é Alerta; aos 4 s solta.
	for i in 234:
		_m.passo(DT, false, 0.0, false, 0.0, Vector3(50, 0, 0), 10.0)
	assert_str(_m.estado).is_equal(RegrasPercepcao.ALERTA)
	for i in 8:
		_m.passo(DT, false, 0.0, false, 0.0, Vector3(50, 0, 0), 10.0)
	# Assert
	assert_float(_m.medidor).is_equal(60.0)
	assert_str(_m.estado).is_equal(RegrasPercepcao.PROCURANDO)
	assert_array(perdeu).is_equal([EXPL])


func test_alerta_solta_na_hora_alem_de_30m() -> void:
	# AC 7
	_m.definir(100.0, EXPL)
	_m.passo(DT, false, 0.0, false, 0.0, EXPL, 30.5)
	assert_float(_m.medidor).is_equal(60.0)
	assert_str(_m.estado).is_equal(RegrasPercepcao.PROCURANDO)


func test_alerta_se_mantem_em_100_enquanto_ve() -> void:
	_m.definir(100.0, EXPL)
	for i in 600:
		_m.passo(DT, true, 1.0, false, 0.0, EXPL, 19.0)
	assert_float(_m.medidor).is_equal(100.0)
	assert_str(_m.estado).is_equal(RegrasPercepcao.ALERTA)


func test_procurando_volta_a_calma_ao_esvaziar() -> void:
	_m.definir(100.0, EXPL)
	_m.passo(DT, false, 0.0, false, 0.0, EXPL, 31.0)
	for i in 300:
		_m.passo(DT, false, 0.0, false, 0.0, EXPL, 31.0)
	assert_str(_m.estado).is_equal(RegrasPercepcao.CALMA)


func test_chamado_de_alerta_soma_40() -> void:
	# AC 9
	_m.receber_chamado(_aj.bonus_chamado, EXPL)
	assert_float(_m.medidor).is_equal(40.0)
	assert_str(_m.estado).is_equal(RegrasPercepcao.DESCONFIADA)


func test_impacto_direto_dormindo_poe_em_60() -> void:
	# AC 15 (o valor vem do ajuste; o cérebro chama definir)
	_m.definir(_aj.medidor_impacto_dormindo, EXPL)
	assert_float(_m.medidor).is_equal(60.0)
	assert_str(_m.estado).is_equal(RegrasPercepcao.DESCONFIADA)


func test_entrar_em_alerta_avisa_uma_vez() -> void:
	var n: Array = [0]
	_m.entrou_alerta.connect(func() -> void: n[0] += 1)
	for i in 400:
		_m.passo(DT, true, 60.0, false, 0.0, EXPL, 2.0)
	assert_int(n[0]).is_equal(1)


func test_zerar_volta_a_calma() -> void:
	_m.definir(100.0, EXPL)
	_m.zerar()
	assert_float(_m.medidor).is_equal(0.0)
	assert_str(_m.estado).is_equal(RegrasPercepcao.CALMA)


func test_desistir_zera_e_a_calma_ignora_o_que_ve_ate_acabar() -> void:
	_m.definir(100.0, Vector3.ZERO)
	_m.desistir()
	assert_str(_m.estado).is_equal(RegrasPercepcao.CALMA)
	assert_float(_m.calma).is_equal(_aj.calma_apos_desistir)
	_m.passo(1.0, true, 60.0, true, 30.0, Vector3.ZERO, 2.0)
	assert_float(_m.medidor).is_equal(0.0)
	_m.passo(_aj.calma_apos_desistir, false, 0.0, false, 0.0, Vector3.ZERO, 2.0)
	_m.passo(1.0, true, 60.0, false, 0.0, Vector3.ZERO, 2.0)
	assert_float(_m.medidor).is_greater(0.0)
