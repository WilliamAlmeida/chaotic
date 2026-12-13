extends GdUnitTestSuite
## RolagemAnalogico (melhorias P4, 2026-12-13): o analógico direito rola os painéis de texto nas telas de menu, e não
## na exploração (lá ele é a câmera).


func after_test() -> void:
	Input.action_release(&"camera_baixo")
	Entrada.definir_contexto(Entrada.Contexto.INTERFACE)


func test_analogico_para_baixo_rola_nos_menus() -> void:
	Entrada.definir_contexto(Entrada.Contexto.INTERFACE)
	Input.action_press(&"camera_baixo", 1.0)
	assert_float(RolagemAnalogico.passo(0.1)).is_greater(0.0)


func test_na_exploracao_nao_rola() -> void:
	Entrada.definir_contexto(Entrada.Contexto.EXPLORACAO)
	Input.action_press(&"camera_baixo", 1.0)
	assert_float(RolagemAnalogico.passo(0.1)).is_equal(0.0)


func test_parado_nao_rola() -> void:
	Entrada.definir_contexto(Entrada.Contexto.INTERFACE)
	assert_float(RolagemAnalogico.passo(0.1)).is_equal(0.0)
