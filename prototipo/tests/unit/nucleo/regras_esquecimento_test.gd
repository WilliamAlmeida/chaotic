extends GdUnitTestSuite
## A Costa das Marés perde letras entre a luz do Mestre e a sexta luz.

const COSTA := "Costa das Marés"


func _nome(id: StringName, vistas: Array[StringName]) -> String:
	return RegrasEsquecimento.nome(id, COSTA, vistas)


func test_so_perde_letras_entre_a_luz_do_mestre_e_a_da_campea() -> void:
	assert_str(_nome(&"mares", [])).is_equal(COSTA)
	assert_str(_nome(&"mares", [&"luz_vigia"])).is_equal(COSTA)
	assert_str(_nome(&"mares", [&"luz_mestre"])).is_equal("Costa das Mar__")
	assert_str(_nome(&"mares", [&"luz_mestre", &"luz_campeao"])).is_equal(COSTA)


func test_as_outras_regioes_nao_mudam() -> void:
	assert_str(_nome(&"cinzas", [&"luz_mestre"])).is_equal(COSTA)


func test_apagado_nunca_muda_o_tamanho() -> void:
	for n in [0, 1, 2, 50]:
		assert_int(RegrasEsquecimento.apagado(COSTA, n).length()).is_equal(COSTA.length())
	assert_str(RegrasEsquecimento.apagado(COSTA, 0)).is_equal(COSTA)


func test_luzes_so_tremem_da_terceira_a_quinta() -> void:
	var n := auto_free((load("res://cenas/salao/nucleo_rede.tscn") as PackedScene).instantiate()) as NucleoRede
	add_child(n)
	for quantas in range(0, NucleoRede.LUZES + 1):
		var luzes: Array[bool] = []
		for i in quantas:
			luzes.append(true)
		n.definir(true, luzes)
		assert_bool(n.tremendo()).override_failure_message(str(quantas)).is_equal(quantas in [3, 4, 5])


func test_nome_do_mundo_so_aparece_no_nucleo_completo() -> void:
	var n := auto_free((load("res://cenas/salao/nucleo_rede.tscn") as PackedScene).instantiate()) as NucleoRede
	add_child(n)
	var seis: Array[bool] = [true, true, true, true, true, true]
	n.definir(true, seis)
	assert_float((n.get_node(^"Anel") as AnelAetheris).revelado).is_equal(0.0)
	assert_bool((n.get_node(^"Setima") as Node3D).visible).is_false()
	n.definir(true, seis, true)
	assert_float((n.get_node(^"Anel") as AnelAetheris).revelado).is_equal(1.0)
	assert_bool((n.get_node(^"Setima") as Node3D).visible).is_true()


func test_tremor_fica_entre_o_cheio_e_a_forca() -> void:
	for passo in 200:
		assert_float(NucleoRede.tremor(passo % 6, passo * 0.13, 0.46)).is_between(0.54, 1.0)
