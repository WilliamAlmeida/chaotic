# GdUnit generated TestSuite
extends GdUnitTestSuite
## Teste de exemplo do /test-setup: Energia e escudo (combate-na-rede.md, regra 13; R2 da revisão cruzada).


func _nova_energia(maximo: float) -> Energia:
	var energia: Energia = auto_free(Energia.new())
	energia.iniciar(maximo)
	return energia


func test_absorver_sem_escudo_retorna_dano_inteiro() -> void:
	var energia := _nova_energia(100.0)
	assert_float(energia.absorver(30.0)).is_equal(30.0)


func test_absorver_com_escudo_maior_zera_o_golpe() -> void:
	var energia := _nova_energia(100.0)
	energia.aplicar_escudo(40.0)
	assert_float(energia.absorver(30.0)).is_equal(0.0)
	assert_float(energia.escudo).is_equal(10.0)


func test_perder_ate_zero_emite_esgotou() -> void:
	var energia := _nova_energia(50.0)
	var monitor := monitor_signals(energia)
	energia.perder(80.0)
	assert_float(energia.atual).is_equal(0.0)
	await assert_signal(monitor).is_emitted("esgotou")
