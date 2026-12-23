extends GdUnitTestSuite
## Peças das telas cheias sobre o jogo (2026-12-22): a lente que vai para o lado (DeslocaLente) e o HUD que some
## (EscondeHud), inclusive com uma tela aberta por cima de outra (o Guia de controles dentro da Pausa).


func _camera() -> Camera3D:
	var camera: Camera3D = auto_free(Camera3D.new())
	add_child(camera)
	camera.make_current()
	return camera


func _hud() -> CanvasLayer:
	var hud: CanvasLayer = auto_free(CanvasLayer.new())
	hud.add_to_group(EscondeHud.GRUPO)
	for visivel: bool in [true, false]:
		var item := Control.new()
		item.visible = visivel
		hud.add_child(item)
	add_child(hud)
	return hud


func _pausa() -> MenuPausa:
	var m := (load("res://cenas/ui/menu_pausa.tscn") as PackedScene).instantiate() as MenuPausa
	add_child(m)
	m.abrir(&"regiao")
	return m


func test_pausa_no_salao_esconde_o_objetivo_e_a_dica() -> void:
	var salao := (load("res://cenas/salao.tscn") as PackedScene).instantiate() as Salao
	add_child(salao)
	await get_tree().process_frame
	var hud := salao.get_node(^"HUD")
	var a_vista := func() -> Array[String]:
		var nomes: Array[String] = []
		for no in hud.get_children():
			if no is CanvasItem and (no as CanvasItem).visible:
				nomes.append(String(no.name))
		return nomes
	var antes: Array[String] = a_vista.call()
	assert_array(antes).is_not_empty()
	var pausa := _pausa()
	assert_array(a_vista.call()).is_empty()
	pausa.free()
	assert_array(a_vista.call()).is_equal(antes)
	salao.free()


func test_guia_dentro_da_pausa_nao_devolve_a_lente_nem_o_hud_ao_fechar() -> void:
	var camera := _camera()
	var hud := _hud()
	var aceso := hud.get_child(0) as Control
	var apagado := hud.get_child(1) as Control
	var pausa := _pausa()
	await get_tree().create_timer(DeslocaLente.DURACAO_ENTRADA + 0.1).timeout
	assert_float(camera.h_offset).is_equal_approx(-DeslocaLente.DESLOCAMENTO, 0.001)
	assert_bool(aceso.visible).is_false()
	# Act: abre e fecha o guia por cima.
	pausa.abrir_guia().fechar()
	await get_tree().create_timer(DeslocaLente.DURACAO_VOLTA + 0.1).timeout
	# Assert: a Pausa continua aberta, com a lente de lado e sem HUD.
	assert_float(camera.h_offset).is_equal_approx(-DeslocaLente.DESLOCAMENTO, 0.001)
	assert_bool(aceso.visible).is_false()
	# Fechando a Pausa, tudo volta; o que já estava escondido continua.
	pausa.free()
	await get_tree().create_timer(DeslocaLente.DURACAO_VOLTA + 0.1).timeout
	assert_float(camera.h_offset).is_equal_approx(0.0, 0.001)
	assert_bool(aceso.visible).is_true()
	assert_bool(apagado.visible).is_false()


func test_tela_dentro_do_proprio_hud_continua_a_vista() -> void:
	# O guia da primeira luta é filho do HUD da luta.
	var hud := _hud()
	var guia := GuiaControles.criar(&"luta")
	hud.add_child(guia)
	assert_bool(guia.is_visible_in_tree()).is_true()
	assert_bool((hud.get_child(0) as Control).visible).is_false()
	guia.free()
	assert_bool((hud.get_child(0) as Control).visible).is_true()
