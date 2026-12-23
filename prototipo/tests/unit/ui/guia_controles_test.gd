extends GdUnitTestSuite
## Guia de controles (playtest de 2026-12-12): lista por cena e dispositivo, com o agachar e o banco no Salão.


func _acoes(cena: StringName, dispositivo: StringName) -> String:
	var r := ""
	for linha: Array in GuiaControles.linhas(cena, dispositivo):
		r += "%s=%s\n" % [linha[0], linha[1]]
	return r


func test_salao_mostra_agachar_e_interagir_no_teclado_e_no_controle() -> void:
	var teclado := _acoes(&"salao", Entrada.TECLADO_MOUSE)
	assert_str(teclado).contains("C=Agachar")
	assert_str(teclado).contains("E=Interagir")
	var controle := _acoes(&"salao", Entrada.CONTROLE)
	assert_str(controle).contains("B=Agachar")
	assert_str(controle).contains("X=Interagir")


func test_regiao_e_luta_tem_os_comandos_principais() -> void:
	var regiao := _acoes(&"regiao", Entrada.TECLADO_MOUSE)
	for parte: String in ["Botão direito=Mirar", "F=Segure e solte", "C=Agachar", "Esc=Pausa"]:
		assert_str(regiao).contains(parte)
	var luta := _acoes(&"luta", Entrada.CONTROLE)
	for parte: String in ["X=Ataque", "B=Esquivar", "Start=Pausa"]:
		assert_str(luta).contains(parte)


func test_toda_linha_tem_grupo_com_coluna() -> void:
	for cena: StringName in GuiaControles.LINHAS:
		for linha: Array in GuiaControles.LINHAS[cena]:
			assert_bool(GuiaControles.COLUNAS.has(linha[2])).override_failure_message("%s: %s" % [cena, linha[1]]).is_true()


func test_dispositivo_desconhecido_cai_no_teclado() -> void:
	assert_array(GuiaControles.linhas(&"salao", &"outro")).is_equal(GuiaControles.linhas(&"salao", Entrada.TECLADO_MOUSE))


func test_painel_lista_as_linhas_e_avisa_ao_fechar() -> void:
	var guia := GuiaControles.criar(&"salao")
	add_child(guia)
	await get_tree().process_frame
	assert_int(guia.teclas_mostradas().size()).is_equal(GuiaControles.linhas(&"salao", Entrada.dispositivo).size())
	assert_bool(guia.acoes_mostradas().has("Agachar e levantar")).is_true()
	var fechou := [false]
	guia.fechado.connect(func() -> void: fechou[0] = true)
	guia.fechar()
	assert_bool(fechou[0]).is_true()
	guia.queue_free()
