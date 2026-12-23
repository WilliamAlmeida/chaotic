extends GdUnitTestSuite
## Recaída no mundo: a criatura do Bosque perde a cor, não nota o explorador nem dorme, e ler de novo a traz de volta.

var _mundo: MundoTeralume


func after_test() -> void:
	_mundo.free()
	Jogo.novo_jogo(0)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _abrir(vencidos: Array) -> void:
	Jogo.novo_jogo(42)
	var s := ScanDados.new()
	s.especie_id = &"craguil"
	Jogo.estado.colecao.scans.append(s)
	Jogo.estado.npcs_vencidos.assign(vencidos)
	_mundo = (load("res://cenas/mundo/teralume.tscn") as PackedScene).instantiate() as MundoTeralume
	add_child(_mundo)
	_mundo.configurar({})
	await get_tree().physics_frame


func test_criatura_perdida_lembra_quando_e_lida() -> void:
	await _abrir([&"novato", &"duelista", &"andarilha"])
	var c := _mundo.recaida.criatura
	assert_str(String(c.name)).is_equal("Bosque_Craguil")
	assert_bool(c.perdida).is_true()
	c.cerebro.periodo_de_sono = true
	assert_bool(c.cerebro._pode_dormir()).is_false()
	for i in 40:
		c.percepcao.ouvir(c.global_position, 20.0)
		c.percepcao.tick(0.1)
	assert_str(String(c.estado_percepcao())).is_equal(String(RegrasPercepcao.CALMA))
	# Ler outra criatura não resolve.
	_mundo.scan.ultima_escaneada = _mundo.criaturas.get_node(^"Bosque_Velamar") as Criatura
	_mundo.scan.carta_concluida.emit(Jogo.estado.colecao.scans[0])
	assert_bool(c.perdida).is_true()
	_mundo.scan.ultima_escaneada = c
	_mundo.scan.carta_concluida.emit(Jogo.estado.colecao.scans[0])
	assert_bool(c.perdida).is_false()
	assert_bool(RegrasRecaida.pendente_estado(Jogo.estado)).is_false()


func test_fora_da_hora_ninguem_esquece() -> void:
	await _abrir([&"novato", &"duelista"])
	assert_object(_mundo.recaida).is_null()
	assert_bool((_mundo.criaturas.get_node(^"Bosque_Craguil") as Criatura).perdida).is_false()
