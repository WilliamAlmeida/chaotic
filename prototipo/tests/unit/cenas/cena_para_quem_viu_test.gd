extends GdUnitTestSuite
## Falas a mais para quem viu a lembrança do Bosque (CenaDados.para) e o que as lembranças mudam no Salão e no Posto.


func test_planos_a_mais_so_para_quem_viu() -> void:
	for par: Array in [[&"ultima_luta", 2], [&"guardioes", 1], [&"sinal", 1]]:
		var c := CenaDados.do_id(par[0])
		assert_object(c.para([])).is_same(c)
		var com := c.para([&"lembranca_bosque"])
		assert_int(com.planos.size()).is_equal(c.planos.size() + int(par[1]))
		assert_str(String(com.id)).is_equal(String(c.id))
		assert_object(com.planos[c.extra_em]).is_same(c.extra_planos[0])
		# A última fala continua a última.
		assert_object(com.planos[-1]).is_same(c.planos[-1])
		for p in c.extra_planos:
			assert_str(RegrasCena.caminho_voz(p.fala.voz, "pt")).is_not_empty()


func test_mestre_e_campea_conversam_com_as_duas_metades() -> void:
	assert_bool(RegrasCena.fizeram_as_pazes([&"lembranca_mares"])).is_false()
	assert_bool(RegrasCena.fizeram_as_pazes([&"lembranca_mares", &"lembranca_cinzas"])).is_true()


func test_lembranca_acorda_a_ilha_dela_na_luneta() -> void:
	Jogo.novo_jogo(1)
	Jogo.marcar_cena_vista(&"lembranca_rocha")
	var palco := (load("res://cenas/salao/telescopio/palco_telescopio.tscn") as PackedScene).instantiate() as PalcoTelescopio
	add_child(palco)
	for i in palco.quantas():
		assert_bool(palco.ilha(i).acesa).override_failure_message(str(i)).is_equal(i == PalcoTelescopio.LEMBRANCAS.find(&"rocha"))
	palco.free()
	Jogo.novo_jogo(0)
