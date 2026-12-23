extends GdUnitTestSuite
## Fumarel e Velamar no Bosque: o fogo do braseiro, a lente do lago e o que muda depois de cada virada.

var _mundo: MundoTeralume
var _posto: PostoLeitores


func after_test() -> void:
	Engine.time_scale = 1.0
	_mundo.free()
	Entrada.definir_contexto(Entrada.Contexto.INTERFACE)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Jogo.novo_jogo(0)


func _abrir(cartas: Array, vistas: Array[StringName] = [], periodo := RegrasTempo.NOITE) -> void:
	Jogo.novo_jogo(42)
	for id: StringName in cartas:
		var s := ScanDados.new()
		s.especie_id = id
		Jogo.estado.colecao.scans.append(s)
	Jogo.estado.cenas_vistas.assign(vistas)
	Jogo.estado.periodo = periodo
	_mundo = (load("res://cenas/mundo/teralume.tscn") as PackedScene).instantiate() as MundoTeralume
	add_child(_mundo)
	_mundo.configurar({})
	_posto = (_mundo.travessia as TravessiaTeralume).posto
	for i in 200:
		await get_tree().physics_frame
		if NavigationServer3D.map_get_iteration_id(_mundo.get_world_3d().navigation_map) != 0:
			break


## Deixa a história andar (rápido) até a criatura fazer a virada, com o jogador em `perto`.
func _ate_virar(h: HistoriaCriatura, perto: Vector3) -> void:
	_mundo.explorador.teleportar(Transform3D(Basis.IDENTITY, perto))
	h._t = HistoriaCriatura.ESPERA_VIRADA
	Engine.time_scale = 5.0
	for i in 1500:
		await get_tree().physics_frame
		if h.fase() == RegrasPosto.Fase.VIDA_NOVA:
			break
	Engine.time_scale = 1.0


func test_fumarel_acende_o_braseiro_a_noite_e_passa_a_guardar_a_varanda() -> void:
	await _abrir([RegrasPosto.FUMAREL])
	var h := _mundo.historia_fumarel
	assert_bool(_posto.aceso()).is_false()
	await _ate_virar(h, _posto.to_global(Vector3(14, 1, 12)))
	assert_int(h.fase()).is_equal(RegrasPosto.Fase.VIDA_NOVA)
	assert_bool(_posto.aceso()).is_true()
	assert_array(Jogo.estado.bloqueios_abertos).contains([RegrasPosto.FOGO])
	assert_vector(h.criatura.origem).is_equal_approx(_posto.guarda(), Vector3.ONE * 0.01)
	# De tempos em tempos sai para caçar, e a porta fica livre.
	h.criatura.percepcao.medidor.zerar()
	h._vigiar(HistoriaFumarel.GUARDA + 1.0)
	assert_bool(h.fora).is_true()
	assert_int(h.criatura.cerebro.pontos.size()).is_greater(1)


func test_de_dia_o_fumarel_dorme_e_nao_acende_nada() -> void:
	await _abrir([RegrasPosto.FUMAREL], [], RegrasTempo.DIA)
	var h := _mundo.historia_fumarel
	h._t = 99.0
	h._process(0.01)
	assert_int(h.passo).is_equal(HistoriaCriatura.LIVRE)
	assert_bool(h.dormindo()).is_true()


func test_fogo_do_jogador_vale_e_molhar_apaga() -> void:
	await _abrir([], [])
	var t := _mundo.travessia
	t.aplicar_habilidade_de_criatura(_mundo.historia_fumarel.criatura,
		_mundo.historia_fumarel.criatura.especie.poderes_assinatura[0], _posto.braseiro())
	assert_bool(_posto.aceso()).is_false()
	t.aplicar_efeito(&"incendiar", _posto.braseiro(), 1.0)
	assert_bool(_posto.aceso()).is_true()
	assert_bool((_posto.get_node(^"Fogo") as Node3D).visible).is_true()
	t.aplicar_efeito(&"encharcar", _posto.braseiro(), 1.0)
	assert_bool(_posto.aceso()).is_false()
	assert_array(Jogo.estado.bloqueios_abertos).not_contains([RegrasPosto.FOGO])


func test_fumarel_volta_para_acender_o_fogo_apagado() -> void:
	await _abrir([RegrasPosto.FUMAREL], [RegrasPosto.VIRADA_FUMAREL])
	var h := _mundo.historia_fumarel
	h.criatura.percepcao.medidor.zerar()
	h._vigiar(0.1)
	assert_int(h.passo).is_equal(HistoriaFumarel.Passo.INDO)
	assert_bool(h.em_virada()).is_false()


func test_velamar_mergulha_e_deixa_a_lente_que_vai_para_a_mesa() -> void:
	await _abrir([RegrasPosto.VELAMAR])
	var h := _mundo.historia_velamar
	assert_bool(_posto.lente.na_margem()).is_false()
	await _ate_virar(h, h._chao(Vector2(2, 20)) + Vector3.UP)
	assert_int(h.fase()).is_equal(RegrasPosto.Fase.VIDA_NOVA)
	assert_bool(h.criatura.modelo.visible).is_true()
	assert_bool(_posto.lente.na_margem()).is_true()
	_mundo.explorador.teleportar(Transform3D(Basis.IDENTITY, _posto.lente.global_position))
	_posto.lente._process(0.01)
	assert_int(RegrasPosto.lente(Jogo.estado.cenas_vistas)).is_equal(RegrasPosto.Lente.COM_O_LEITOR)
	assert_bool(_posto.lente.na_margem()).is_false()
	_mundo.explorador.teleportar(Transform3D(Basis.IDENTITY, _posto.to_global(Vector3(0.3, 0.05, 0.5))))
	_posto._process(0.01)
	assert_int(RegrasPosto.lente(Jogo.estado.cenas_vistas)).is_equal(RegrasPosto.Lente.NO_SUPORTE)
	assert_bool((_posto.get_node(^"Moveis/Lente") as Node3D).visible).is_true()


func test_velamar_nada_e_volta_a_ficar_de_pe_em_terra() -> void:
	await _abrir([RegrasPosto.VELAMAR], [RegrasPosto.VIRADA_VELAMAR])
	var h := _mundo.historia_velamar
	h._comecar_a_nadar()
	Engine.time_scale = 5.0
	for i in 200:
		await get_tree().physics_frame
	assert_float(h._agua).is_greater(0.9)
	h._t = HistoriaVelamar.NADO
	for i in 900:
		await get_tree().physics_frame
		if h.passo == HistoriaCriatura.LIVRE:
			break
	for i in 60:
		await get_tree().physics_frame
	assert_int(h.passo).is_equal(HistoriaCriatura.LIVRE)
	assert_float(h.criatura.modelo.rotation.x).is_equal(0.0)


func test_uma_virada_por_periodo() -> void:
	await _abrir([RegrasPosto.FUMAREL, RegrasPosto.VELAMAR])
	Jogo.estado.posto_virada_em = Jogo.estado.viradas
	for h in _mundo.historias:
		h._t = 99.0
		h._process(0.01)
		assert_bool(h.em_virada()).override_failure_message(h.name).is_false()
	Jogo.estado.viradas += 1
	var quantas := 0
	for h in _mundo.historias:
		h._t = 99.0
		h._process(0.01)
		quantas += int(h.em_virada())
	assert_int(quantas).is_equal(1)
