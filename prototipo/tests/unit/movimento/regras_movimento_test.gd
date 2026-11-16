extends GdUnitTestSuite
## RegrasMovimento (story exploracao-e-scan/001; movimento-do-explorador.md AC 1, 3, 10; entrada-e-controle.md AC 1, 2).

const DELTA := 1.0 / 60.0
const ZONA_MORTA := 0.35
const LIMIAR_CORRER := 0.9
var _aj: AjustesExploracao


func before_test() -> void:
	_aj = AjustesExploracao.new()


## Simula a velocidade horizontal a 60 Hz e devolve [velocidade final, tempo até chegar perto do alvo].
func _simular(inicio: Vector2, alvo: Vector2, quadros: int) -> Array:
	var v := inicio
	var tempo_chegada := -1.0
	for i in quadros:
		v = RegrasMovimento.acelerar(v, alvo, DELTA, _aj.aceleracao, _aj.desaceleracao)
		if tempo_chegada < 0.0 and absf(v.length() - alvo.length()) <= 0.1:
			tempo_chegada = (i + 1) * DELTA
	return [v, tempo_chegada]


func test_analogico_no_fim_corre_a_6_e_estabiliza_em_ate_015s() -> void:
	var dir := RegrasMovimento.direcao_entrada(Vector2(0, -1), ZONA_MORTA)
	var correr := RegrasMovimento.quer_correr(dir.length(), false, true, LIMIAR_CORRER)
	var r := RegrasMovimento.ritmo(dir.length(), correr, false)
	var v := RegrasMovimento.velocidade_alvo(r, dir.length(), false, _aj)
	assert_int(r).is_equal(RegrasMovimento.Ritmo.CORRER)
	assert_float(v).is_equal_approx(6.0, 0.1)
	var resultado := _simular(Vector2.ZERO, Vector2(0, -v), 30)
	assert_float((resultado[0] as Vector2).length()).is_equal_approx(6.0, 0.1)
	assert_float(resultado[1]).is_between(0.0, 0.15)


func test_analogico_a_50_por_cento_anda_a_175() -> void:
	var dir := RegrasMovimento.direcao_entrada(Vector2(0.5, 0), ZONA_MORTA)
	var correr := RegrasMovimento.quer_correr(dir.length(), false, true, LIMIAR_CORRER)
	var r := RegrasMovimento.ritmo(dir.length(), correr, false)
	assert_float(RegrasMovimento.velocidade_alvo(r, dir.length(), false, _aj)).is_equal_approx(1.75, 0.001)


func test_soltar_para_em_ate_01s_sem_deslizar() -> void:
	var resultado := _simular(Vector2(0, -6.0), Vector2.ZERO, 6)
	assert_float((resultado[0] as Vector2).length()).is_equal(0.0)


func test_w_mais_d_tem_comprimento_1() -> void:
	var dir := RegrasMovimento.direcao_entrada(Vector2(1, -1), ZONA_MORTA)
	assert_float(dir.length()).is_equal_approx(1.0, 0.0001)


func test_abaixo_da_zona_morta_direcao_zero() -> void:
	assert_vector(RegrasMovimento.direcao_entrada(Vector2(0.3, 0), ZONA_MORTA)).is_equal(Vector2.ZERO)
	assert_vector(RegrasMovimento.direcao_entrada(Vector2(0.2, 0.2), ZONA_MORTA)).is_equal(Vector2.ZERO)


func test_teclado_so_corre_com_shift() -> void:
	assert_bool(RegrasMovimento.quer_correr(1.0, false, false, LIMIAR_CORRER)).is_false()
	assert_bool(RegrasMovimento.quer_correr(1.0, true, false, LIMIAR_CORRER)).is_true()
	assert_bool(RegrasMovimento.quer_correr(0.0, true, false, LIMIAR_CORRER)).is_false()


func test_mirando_correndo_anda_a_60_por_cento() -> void:
	var r := RegrasMovimento.ritmo(1.0, true, true)
	assert_int(r).is_equal(RegrasMovimento.Ritmo.ANDAR)
	assert_float(RegrasMovimento.velocidade_alvo(r, 1.0, true, _aj)).is_equal_approx(2.1, 0.001)


func test_direcao_mundo_relativa_a_camera() -> void:
	var frente := RegrasMovimento.direcao_mundo(Vector2(0, -1), 0.0)
	assert_vector(frente).is_equal_approx(Vector3(0, 0, -1), Vector3.ONE * 0.0001)
	var girada := RegrasMovimento.direcao_mundo(Vector2(0, -1), PI / 2.0)
	assert_vector(girada).is_equal_approx(Vector3(-1, 0, 0), Vector3.ONE * 0.0001)


func test_pulo_alcanca_12m() -> void:
	var v0 := RegrasMovimento.velocidade_pulo(_aj.altura_pulo, _aj.gravidade)
	var altura := v0 * v0 / (2.0 * _aj.gravidade)
	assert_float(altura).is_equal_approx(1.2, 0.0001)


func test_ajustes_exploracao_vem_do_dados() -> void:
	assert_object(Dados.ajustes(&"exploracao")).is_instanceof(AjustesExploracao)
