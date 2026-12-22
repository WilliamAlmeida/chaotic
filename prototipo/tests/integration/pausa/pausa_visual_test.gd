extends GdUnitTestSuite
## Pausa em lista (2026-12-22): a lente da câmera desliza ao abrir e volta exatamente ao lugar, mesmo reabrindo no meio
## da volta; o objetivo do guia aparece no canto, menos na luta e no treino.


func _pausa(tipo: StringName, treino := false) -> MenuPausa:
	var m := (load("res://cenas/ui/menu_pausa.tscn") as PackedScene).instantiate() as MenuPausa
	add_child(m)
	m.abrir(tipo, treino)
	return m


func test_camera_volta_ao_lugar_mesmo_reabrindo_no_meio() -> void:
	var camera: Camera3D = auto_free(Camera3D.new())
	add_child(camera)
	camera.h_offset = 0.25
	camera.make_current()
	for espera: float in [MenuPausa.DURACAO_ENTRADA + 0.1, 0.1]:
		var m := _pausa(&"regiao")
		await get_tree().create_timer(espera).timeout
		assert_float(camera.h_offset).is_less(0.25)
		m.free()
		await get_tree().create_timer(MenuPausa.DURACAO_VOLTA * 0.3).timeout
	await get_tree().create_timer(MenuPausa.DURACAO_VOLTA + 0.1).timeout
	assert_float(camera.h_offset).is_equal_approx(0.25, 0.001)


func test_objetivo_do_guia_aparece_fora_da_luta() -> void:
	var guia := GuiaObjetivos.criar(RegrasGuia.SALAO, null)
	add_child(guia)
	auto_free(guia)
	var m := _pausa(&"salao")
	assert_bool((m.get_node("%Objetivo") as Control).visible).is_true()
	assert_str((m.get_node("%TextoObjetivo") as Label).text).is_equal(guia.texto_objetivo())
	m.abrir(&"luta")
	assert_bool((m.get_node("%Objetivo") as Control).visible).is_false()
	m.abrir(&"salao", true)
	assert_bool((m.get_node("%Objetivo") as Control).visible).is_false()
	m.free()
