extends GdUnitTestSuite
## O Posto dos Leitores e o Craguil: perdido ele morde e cospe; lido, abre a porta na virada de período ou na visita
## seguinte; depois, dorme na palha. O entulho não abre com a habilidade de uma criatura selvagem.

var _mundo: MundoTeralume
var _h: HistoriaCraguil


func after_test() -> void:
	_mundo.free()
	Entrada.definir_contexto(Entrada.Contexto.INTERFACE)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Jogo.novo_jogo(0)


func _abrir(com_carta: bool, vistas: Array[StringName] = []) -> void:
	Jogo.novo_jogo(42)
	if com_carta:
		_dar_carta()
	Jogo.estado.cenas_vistas.assign(vistas)
	_mundo = (load("res://cenas/mundo/teralume.tscn") as PackedScene).instantiate() as MundoTeralume
	add_child(_mundo)
	_mundo.configurar({})
	_h = _mundo.historia_craguil
	for i in 200:
		await get_tree().physics_frame
		if NavigationServer3D.map_get_iteration_id(_mundo.get_world_3d().navigation_map) != 0:
			break


func _dar_carta() -> void:
	var s := ScanDados.new()
	s.especie_id = &"craguil"
	Jogo.estado.colecao.scans.append(s)


## Põe o Craguil em `p` e espera a física assentar.
func _por(p: Vector3) -> void:
	_h.criatura.global_position = p
	_h.criatura.reset_physics_interpolation()


## Passa a virada inteira com ele já na porta.
func _virar() -> void:
	_por(_h.posto.frente_da_porta())
	_h._t = HistoriaCraguil.ESPERA_VIRADA
	for i in 60:
		_h._process(HistoriaCraguil.TEMPO_BOCADO)
		if _h.fase() == RegrasPosto.Fase.VIDA_NOVA:
			return


func test_perdido_ele_morde_e_a_porta_continua_fechada() -> void:
	await _abrir(false)
	assert_int(_h.fase()).is_equal(RegrasPosto.Fase.PERDIDA)
	assert_bool(_h.posto.aberto()).is_false()
	_h.criatura.cerebro._esperando = true
	_h._pausa = 0.0
	_h._process(0.01)
	assert_int(_h.passo).is_equal(HistoriaCraguil.Passo.MORDENDO)
	assert_bool(_h.criatura.conduzida).is_true()
	_h._process(HistoriaCraguil.CUSPIDA)
	assert_object(_mundo.get_node_or_null(^"PedraCuspida")).is_not_null()
	_h._process(HistoriaCraguil.MORDIDA)
	assert_int(_h.passo).is_equal(HistoriaCraguil.Passo.LIVRE)
	assert_bool(_h.criatura.conduzida).is_false()


func test_lido_antes_ele_abre_a_porta_nesta_visita() -> void:
	await _abrir(true)
	assert_int(_h.fase()).is_equal(RegrasPosto.Fase.LIDA)
	_h._t = HistoriaCraguil.ESPERA_VIRADA
	_h._process(0.01)
	assert_int(_h.passo).is_equal(HistoriaCraguil.Passo.INDO)
	_virar()
	assert_int(_h.fase()).is_equal(RegrasPosto.Fase.VIDA_NOVA)
	assert_bool(_h.posto.aberto()).is_true()
	assert_array(Jogo.estado.bloqueios_abertos).contains([RegrasPosto.PORTA])
	assert_bool(_h.criatura.conduzida).is_false()


func test_ele_chega_sozinho_a_porta_do_posto() -> void:
	await _abrir(true)
	_mundo.explorador.teleportar(Transform3D(Basis.IDENTITY, _h.posto.to_global(Vector3(6, 1, 12))))
	_h._t = HistoriaCraguil.ESPERA_VIRADA
	Engine.time_scale = 6.0
	for i in 1200:
		await get_tree().physics_frame
		if _h.passo == HistoriaCraguil.Passo.QUEBRANDO:
			break
	Engine.time_scale = 1.0
	assert_int(_h.passo).is_equal(HistoriaCraguil.Passo.QUEBRANDO)
	assert_float(_h.criatura.global_position.distance_to(_h.posto.frente_da_porta())).is_less(2.0)


func test_lido_agora_ele_espera_o_periodo_virar() -> void:
	await _abrir(false, [PrimeiraLeitura.VISTA])
	_dar_carta()
	_mundo.scan.ultima_escaneada = _h.criatura
	_mundo.scan.carta_concluida.emit(Jogo.estado.colecao.scans[0])
	assert_bool(_h.criatura.conduzida).is_true()
	assert_bool(_h.criatura.mansa).is_false()
	_h.criatura.conduzir(false)
	_h._t = 999.0
	_h._process(0.01)
	assert_int(_h.passo).is_not_equal(HistoriaCraguil.Passo.INDO)
	_mundo.relogio.descansar()
	_h._t = HistoriaCraguil.ESPERA_VIRADA
	_h._process(0.01)
	assert_int(_h.passo).is_equal(HistoriaCraguil.Passo.INDO)


func test_vida_nova_dorme_na_palha_e_de_dia_procura_veios() -> void:
	await _abrir(true, [RegrasPosto.VIRADA_CRAGUIL])
	assert_int(_h.criatura.cerebro.pontos.size()).is_equal(_h._pontos.size() + 2)
	_h.criatura.cerebro.periodo_de_sono = true
	_h._arrumar_rotina(true)
	assert_bool(_h.posto.dentro(_h.criatura.global_position)).is_true()
	assert_int(_h.criatura.cerebro.pontos.size()).is_equal(1)


func test_a_noite_ele_entra_pela_porta_e_de_manha_sai() -> void:
	await _abrir(true, [RegrasPosto.VIRADA_CRAGUIL])
	_h.posto.entulho.abrir(false)
	_por(_h.posto.to_global(Vector3(3, 0, 9)))
	_h.criatura.cerebro.periodo_de_sono = true
	_h._arrumar_rotina(false)
	await _ate_livre()
	assert_bool(_h.posto.dentro(_h.criatura.global_position)).is_true()
	assert_float(_h.criatura.global_position.distance_to(_h.posto.palha())).is_less(1.0)
	_h.criatura.cerebro.periodo_de_sono = false
	_h._arrumar_rotina(false)
	assert_int(_h.passo).is_equal(HistoriaCraguil.Passo.SAINDO)
	await _ate_livre()
	assert_bool(_h.posto.dentro(_h.criatura.global_position)).is_false()
	assert_int(_h.criatura.cerebro.pontos.size()).is_equal(_h._pontos.size() + 2)


## Deixa a física andar (rápido) até ele acabar o que está fazendo.
func _ate_livre() -> void:
	Engine.time_scale = 4.0
	for i in 900:
		await get_tree().physics_frame
		if _h.passo == HistoriaCraguil.Passo.LIVRE:
			break
	Engine.time_scale = 1.0
	assert_float(_h._t).is_less(HistoriaCraguil.LIMITE_IDA)


func test_quebrar_com_um_eco_abre_e_criatura_selvagem_nao() -> void:
	await _abrir(false)
	var t := _mundo.travessia
	var p := _h.posto.porta()
	t.aplicar_habilidade_de_criatura(_h.criatura, _h.criatura.especie.poderes_assinatura[1], p)
	assert_bool(_h.posto.aberto()).is_false()
	t.aplicar_efeito(&"quebrar", p, 2.0)
	assert_bool(_h.posto.aberto()).is_true()
	# Com a porta já aberta, ele ainda vem comer o que sobrou.
	_dar_carta()
	_virar()
	assert_int(_h.fase()).is_equal(RegrasPosto.Fase.VIDA_NOVA)


func test_so_se_le_o_que_esta_do_mesmo_lado_da_parede() -> void:
	await _abrir(false)
	Entrada.definir_contexto(Entrada.Contexto.EXPLORACAO)
	var posto := _h.posto
	assert_int(posto._perto_de_ler(posto.to_global(Vector3(-0.3, 0, 3.6)))).is_equal(3)
	assert_int(posto._perto_de_ler(posto.to_global(Vector3(0.2, 0, 0.0)))).is_between(0, 2)
	assert_int(posto._perto_de_ler(posto.to_global(Vector3(0, 0, 9.0)))).is_equal(-1)
	var tela := posto.ler(1)
	assert_str(tela.texto()).contains("Costa")
	assert_bool(Entrada.em(Entrada.Contexto.INTERFACE)).is_true()
	tela.fechar()
	assert_bool(Entrada.em(Entrada.Contexto.EXPLORACAO)).is_true()
