extends GdUnitTestSuite
## Escada com cara (plano de finalização v1, G1): cada linha mostra o retrato do rival (silhueta no ainda não
## encontrado na região, H1; rosto com cadeado no conhecido que espera um degrau; selo no vencido), o painel ao lado acompanha o foco (figura 3D, criatura, estilo, fala ou requisito) e nada muda de
## tamanho nem de lugar ao trocar o foco.

var _tela: EscadaRede


func after_test() -> void:
	if is_instance_valid(_tela):
		_tela.free()


## `conhecidos`: rivais já encontrados nas regiões (H1).
func _abrir(vencidos: Array[StringName], conhecidos: Array[StringName] = [&"andarilha", &"vigia"]) -> EscadaRede:
	_tela = (load("res://cenas/ui/escada_rede.tscn") as PackedScene).instantiate() as EscadaRede
	add_child(_tela)
	var ordem := Dados.npcs_em_ordem()
	_tela.mostrar(ordem, vencidos, EscadaNpcs.proximo(ordem, vencidos), conhecidos)
	return _tela


func test_cada_linha_tem_o_retrato_do_rival_no_estado_dele() -> void:
	var tela := _abrir([&"novato", &"duelista"] as Array[StringName])
	var ordem := Dados.npcs_em_ordem()
	for npc in ordem:
		var mini := tela.miniatura(npc)
		assert_object(mini).is_not_null()
		assert_bool(mini.tem_retrato()).override_failure_message("sem retrato: " + npc.id).is_true()
		assert_object(mini.npc).is_same(npc)
		assert_float(mini.custom_minimum_size.x).is_greater_equal(64.0)
	assert_int(tela.miniatura(Dados.npc(&"novato")).estado).is_equal(MiniaturaRival.Estado.VENCIDO)
	assert_int(tela.miniatura(Dados.npc(&"andarilha")).estado).is_equal(MiniaturaRival.Estado.DISPONIVEL)
	# Conhecido esperando um degrau: rosto com moldura neutra; desconhecido: silhueta com cadeado.
	assert_int(tela.miniatura(Dados.npc(&"vigia")).estado).is_equal(MiniaturaRival.Estado.NEUTRO)
	assert_int(tela.miniatura(Dados.npc(&"campeao")).estado).is_equal(MiniaturaRival.Estado.BLOQUEADO)
	assert_str(tela.texto_linha(Dados.npc(&"campeao"))).contains("Desconhecido").contains("Procure nas Encostas de Cinza")


func test_painel_acompanha_o_foco() -> void:
	var tela := _abrir([&"novato", &"duelista"] as Array[StringName])
	await get_tree().process_frame
	assert_object(tela.painel.npc).is_same(Dados.npc(&"andarilha"))
	assert_str(tela.painel.texto_fala()).contains(Dados.npc(&"andarilha").fala_apresentacao)
	var vigia := Dados.npc(&"vigia")
	tela.botao(vigia).grab_focus()
	await get_tree().process_frame
	assert_object(tela.painel.npc).is_same(vigia)
	assert_int(tela.painel.situacao).is_equal(EscadaNpcs.Situacao.BLOQUEADO)
	# Bloqueado (já conhecido): a figura aparece e, no lugar da fala, o que falta.
	assert_bool(tela.painel.vista.silhueta).is_false()
	assert_str(tela.painel.texto_fala()).contains("Vença a Andarilha das Dunas")
	# Desconhecido: silhueta, criatura escondida e a pista de onde procurar.
	var mestre := Dados.npc(&"mestre")
	tela.botao(mestre).grab_focus()
	await get_tree().process_frame
	assert_int(tela.painel.situacao).is_equal(EscadaNpcs.Situacao.DESCONHECIDO)
	assert_bool(tela.painel.vista.silhueta).is_true()
	assert_str(tela.painel.texto_fala()).contains("Procure na Costa das Marés")


func test_layout_estavel_ao_trocar_o_foco() -> void:
	var tela := _abrir([&"novato", &"duelista"] as Array[StringName])
	for i in 3:
		await get_tree().process_frame
	var ordem := Dados.npcs_em_ordem()
	var antes := {}
	for npc in ordem:
		antes[npc.id] = tela.botao(npc).get_global_rect()
	var painel_antes := tela.painel.get_global_rect()
	for npc in ordem:
		tela.botao(npc).grab_focus()
		await get_tree().process_frame
		await get_tree().process_frame
		assert_bool(tela.painel.get_global_rect().is_equal_approx(painel_antes)) \
			.override_failure_message("painel mudou com o foco em " + npc.id).is_true()
		for outro in ordem:
			assert_bool(tela.botao(outro).get_global_rect().is_equal_approx(antes[outro.id])) \
				.override_failure_message("linha de %s mudou com o foco em %s" % [outro.id, npc.id]).is_true()


func test_textos_da_escada_tem_ao_menos_18_px() -> void:
	var tela := _abrir([&"novato"] as Array[StringName])
	await get_tree().process_frame
	for l in tela.find_children("*", "Label", true, false):
		var rotulo := l as Label
		if rotulo.text == "":
			continue
		var tamanho := rotulo.get_theme_font_size(&"font_size")
		assert_int(tamanho).override_failure_message("'%s' com %d px" % [rotulo.text, tamanho]).is_greater_equal(18)


func test_painel_e_lista_cabem_na_tela() -> void:
	var tela := _abrir([&"novato", &"duelista"] as Array[StringName])
	for i in 3:
		await get_tree().process_frame
	var visivel := tela.get_viewport_rect()
	assert_bool(visivel.encloses(tela.painel.get_global_rect())).is_true()
