extends GdUnitTestSuite
## AgendadorIA: no máximo 1 tick por criatura por quadro, ordem fixa e defasagem (ADR-0010 §5).


class CerebroFalso extends CerebroCriatura:
	var indice := 0
	var registro: Array = []

	func tick(_dt: float) -> void:
		registro.append(indice)


var _ag: AgendadorIA
var _registro: Array = []


func before_test() -> void:
	_registro = []
	_ag = auto_free(AgendadorIA.new())
	for i in 4:
		var c := CerebroFalso.new()
		c.indice = i
		c.registro = _registro
		auto_free(c)
		_ag.registrar_cerebro(c)


func test_prioridade_de_processo_e_a_da_ia() -> void:
	assert_int(_ag.process_priority).is_equal(Prioridades.IA)


func test_quadro_longo_da_no_maximo_um_tick_por_criatura_em_ordem() -> void:
	var ticks := _ag.avancar(0.35)
	assert_int(ticks).is_equal(4)
	assert_array(_registro).is_equal([0, 1, 2, 3])
	assert_float(_ag.custo_ultimo_quadro_ms()).is_greater_equal(0.0)


func test_defasagem_espalha_os_ticks_entre_quadros() -> void:
	# fases 0; 0,025; 0,05; 0,075 → com +0,03 só a criatura 3 passa de 0,1.
	_ag.avancar(0.03)
	assert_array(_registro).is_equal([3])
	_ag.avancar(0.03)
	assert_array(_registro).is_equal([3, 2])


func test_dez_hz_em_um_segundo() -> void:
	for i in 60:
		_ag.avancar(1.0 / 60.0)
	var de_zero := _registro.filter(func(x: int) -> bool: return x == 0).size()
	assert_int(de_zero).is_between(9, 10)
