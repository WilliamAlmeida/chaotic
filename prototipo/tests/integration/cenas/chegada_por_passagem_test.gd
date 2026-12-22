extends GdUnitTestSuite
## Quem atravessa uma passagem aparece em cima do chão e fica perto dela (antes nascia enterrado, caía pelo cenário e
## era devolvido a um Portal), e a primeira chegada a uma região por ela toca a cena da região.

const PASSAGENS := {&"sul_bosque": "cinzas", &"oeste_bosque": "dunas", &"norte_bosque": "mares",
	&"norte_cinzas": "teralume", &"sul_mares": "teralume", &"leste_dunas": "teralume"}


func after_test() -> void:
	OuvinteCenas.forcar = false


func _mundo(cena: String, no: StringName) -> MundoTeralume:
	Jogo.novo_jogo(7)
	var m := (load("res://cenas/mundo/%s.tscn" % cena) as PackedScene).instantiate() as MundoTeralume
	add_child(m)
	m.configurar({"no": no})
	return m


func test_quem_atravessa_fica_em_cima_do_chao_perto_da_passagem() -> void:
	for no: StringName in PASSAGENS:
		var m := _mundo(PASSAGENS[no], no)
		for i in 60:
			await get_tree().physics_frame
		var p := m.explorador.global_position
		assert_float(p.y).override_failure_message(String(no)).is_greater(m.altura_chao(p.x, p.z) - 0.2)
		assert_float(p.distance_to(m.passagem_por_id(no).global_position)).override_failure_message(String(no)).is_less(9.0)
		m.free()


func test_primeira_chegada_pela_passagem_toca_a_cena_da_regiao() -> void:
	OuvinteCenas.forcar = true
	for no: StringName in [&"sul_bosque", &"oeste_bosque", &"norte_bosque"]:
		var m := _mundo(PASSAGENS[no], no)
		await get_tree().process_frame
		assert_object(m.cenas.diretor).override_failure_message(String(no)).is_not_null()
		assert_str(String(m.cenas.diretor.cena.id)).is_equal("chegada_%s" % PASSAGENS[no])
		m.free()
