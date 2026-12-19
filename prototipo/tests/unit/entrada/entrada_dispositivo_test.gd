extends GdUnitTestSuite
## Entrada: contexto, classificação do dispositivo por tipo de evento e Input Map (story 002 do epic jogo-e-fluxo).

const ENTRADA: GDScript = preload("res://scripts/entrada.gd")
var _entrada: Node
var _trocas: Array[StringName]


func before_test() -> void:
	_entrada = auto_free(ENTRADA.new())
	_trocas = []
	_entrada.dispositivo_mudou.connect(func(t: StringName) -> void: _trocas.append(t))


func _eixo(valor: float) -> InputEventJoypadMotion:
	var e := InputEventJoypadMotion.new()
	e.axis = JOY_AXIS_LEFT_X
	e.axis_value = valor
	return e


func test_contexto_inicial_eh_interface() -> void:
	assert_bool(_entrada.em(ENTRADA.Contexto.INTERFACE)).is_true()
	assert_bool(_entrada.em(ENTRADA.Contexto.REDE)).is_false()


func test_definir_contexto_emite_sinal_e_atualiza_em() -> void:
	var recebidos: Array[int] = []
	_entrada.contexto_mudou.connect(func(c: int) -> void: recebidos.append(c))
	_entrada.definir_contexto(ENTRADA.Contexto.REDE)
	assert_bool(_entrada.em(ENTRADA.Contexto.REDE)).is_true()
	assert_array(recebidos).is_equal([ENTRADA.Contexto.REDE])


func test_mesmo_contexto_nao_emite_sinal() -> void:
	var emitiu := [false]
	_entrada.contexto_mudou.connect(func(_c: int) -> void: emitiu[0] = true)
	_entrada.definir_contexto(ENTRADA.Contexto.INTERFACE)
	assert_bool(emitiu[0]).is_false()


func test_botao_de_controle_troca_para_controle() -> void:
	_entrada._input(InputEventJoypadButton.new())
	assert_str(String(_entrada.dispositivo)).is_equal("controle")
	assert_array(_trocas).is_equal([&"controle"])


func test_tecla_clique_e_movimento_do_mouse_voltam_para_teclado_mouse() -> void:
	_entrada._input(InputEventJoypadButton.new())
	_entrada._input(InputEventKey.new())
	assert_str(String(_entrada.dispositivo)).is_equal("teclado_mouse")
	_entrada._input(InputEventJoypadButton.new())
	_entrada._input(InputEventMouseButton.new())
	assert_str(String(_entrada.dispositivo)).is_equal("teclado_mouse")
	_entrada._input(InputEventJoypadButton.new())
	_entrada._input(InputEventMouseMotion.new())
	assert_str(String(_entrada.dispositivo)).is_equal("teclado_mouse")


func test_eixo_abaixo_da_zona_morta_nao_troca() -> void:
	_entrada._input(_eixo(0.2))
	assert_str(String(_entrada.dispositivo)).is_equal("teclado_mouse")
	assert_array(_trocas).is_empty()


func test_eixo_acima_da_zona_morta_troca() -> void:
	_entrada._input(_eixo(0.5))
	assert_str(String(_entrada.dispositivo)).is_equal("controle")


func test_dispositivo_mudou_so_emite_quando_o_tipo_muda() -> void:
	_entrada._input(InputEventJoypadButton.new())
	_entrada._input(InputEventJoypadButton.new())
	_entrada._input(_eixo(-0.9))
	assert_array(_trocas).has_size(1)
	_entrada._input(InputEventKey.new())
	_entrada._input(InputEventKey.new())
	assert_array(_trocas).is_equal([&"controle", &"teclado_mouse"])


func test_desconectar_controle_ativo_na_rede_emite_sinal() -> void:
	var emitiu := [0]
	_entrada.controle_desconectado.connect(func() -> void: emitiu[0] += 1)
	var botao := InputEventJoypadButton.new()
	botao.device = 3
	_entrada._input(botao)
	_entrada.definir_contexto(ENTRADA.Contexto.REDE)
	_entrada._on_joy_connection_changed(7, false)
	assert_int(emitiu[0]).is_equal(0)
	_entrada._on_joy_connection_changed(3, false)
	assert_int(emitiu[0]).is_equal(1)


func test_desconectar_controle_em_interface_nao_emite_sinal() -> void:
	var emitiu := [0]
	_entrada.controle_desconectado.connect(func() -> void: emitiu[0] += 1)
	var botao := InputEventJoypadButton.new()
	botao.device = 3
	_entrada._input(botao)
	_entrada._on_joy_connection_changed(3, false)
	assert_int(emitiu[0]).is_equal(0)


func test_acoes_da_adr_0006_existem_no_input_map() -> void:
	var acoes: Array[StringName] = [
		&"mover_frente", &"mover_tras", &"mover_esq", &"mover_dir",
		&"camera_esq", &"camera_dir", &"camera_cima", &"camera_baixo", &"travar_camera", &"pausa",
		&"rede_pular", &"rede_esquivar", &"rede_basico", &"rede_carta_1", &"rede_carta_2", &"rede_carta_3",
		&"rede_assinatura_1", &"rede_assinatura_2", &"rede_cantico",
		&"expl_correr", &"expl_pular", &"expl_agachar", &"expl_interagir", &"expl_provocar",
		&"expl_mirar", &"expl_escanear", &"expl_eco", &"expl_ecodex",
		&"interface_montagem_ant", &"interface_montagem_prox", &"interface_sugerir", &"interface_limpar",
	]
	for acao in acoes:
		assert_bool(InputMap.has_action(acao)).override_failure_message("falta a ação %s" % acao).is_true()


func test_acoes_antigas_foram_removidas() -> void:
	for acao: StringName in [&"ajuda", &"revanche", &"menu", &"pular", &"esquivar", &"ataque_basico",
			&"carta_1", &"carta_2", &"carta_3", &"cantico"]:
		assert_bool(InputMap.has_action(acao)).override_failure_message("sobrou %s" % acao).is_false()


func test_eventos_estao_em_todos_os_dispositivos() -> void:
	for acao in InputMap.get_actions():
		if not String(acao).begins_with(("rede_")) and not String(acao).begins_with("expl_") \
				and not String(acao).begins_with("camera_") and not String(acao).begins_with("mover_") \
				and not String(acao).begins_with("interface_") and acao != &"pausa" and acao != &"travar_camera":
			continue
		for ev in InputMap.action_get_events(acao):
			assert_int(ev.device).override_failure_message("%s com device fixo" % acao).is_equal(-1)
