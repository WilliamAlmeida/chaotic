extends GdUnitTestSuite
## As histórias das outras regiões (design/conteudo/historia-completa.md, seção 6): o lugar existe e se alcança a pé, a criatura
## vira uma vez, a lembrança só aparece depois disso e o mundo muda.

const LISTA: Array[StringName] = [&"mares", &"cinzas", &"dunas", &"rocha"]

var _mundo: MundoTeralume
var _lugar: LugarHistoria


func after_test() -> void:
	OuvinteCenas.forcar = false
	Engine.time_scale = 1.0
	if is_instance_valid(_mundo):
		_mundo.free()
	Entrada.definir_contexto(Entrada.Contexto.INTERFACE)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Jogo.novo_jogo(0)


func _abrir(regiao: StringName, lida := false, vistas: Array[StringName] = [], periodo := &"") -> void:
	Jogo.novo_jogo(42)
	if lida:
		var s := ScanDados.new()
		s.especie_id = HistoriaRegional.CRIATURAS[regiao][0]
		Jogo.estado.colecao.scans.append(s)
	Jogo.estado.cenas_vistas.assign(([&"primeira_leitura", &"chegada_bosque", StringName("chegada_%s" % regiao)] as Array[StringName]) + vistas)
	Jogo.estado.periodo = periodo if periodo != &"" else (RegrasTempo.DIA if regiao == &"rocha" else RegrasTempo.ENTARDECER)
	_mundo = (load("res://cenas/mundo/%s.tscn" % ("teralume" if regiao == &"rocha" else regiao)) as PackedScene).instantiate() as MundoTeralume
	add_child(_mundo)
	_mundo.configurar({})
	_lugar = (_mundo.travessia as TravessiaTeralume).lugar
	Entrada.definir_contexto(Entrada.Contexto.EXPLORACAO)
	for c in _mundo.lista_criaturas():
		c.percepcao.alvo = null
	for i in 200:
		await get_tree().physics_frame
		if NavigationServer3D.map_get_iteration_id(_mundo.get_world_3d().navigation_map) != 0:
			break
	for i in 30:
		await get_tree().physics_frame


## Deixa a história andar, fazendo o que ela pede ao jogador, até a virada acabar.
func _ate_virar() -> void:
	var h := _mundo.historia_regiao
	_mundo.explorador.protegido = true
	_mundo.explorador.teleportar(Transform3D(Basis.IDENTITY, _lugar.no_chao(1.5, 12.0) + Vector3.UP * 0.1))
	h._t = 99.0
	Engine.time_scale = 5.0
	for i in 2400:
		await get_tree().physics_frame
		if h.passo == HistoriaPirocanto.ESPERANDO and h is HistoriaPirocanto:
			_mundo.explorador.teleportar(Transform3D(Basis.IDENTITY, _lugar.em(2.4, 0.05, 2.6)))
		elif h is HistoriaDunamonte and (h as HistoriaDunamonte).ajoelhado():
			(h as HistoriaDunamonte).tirar_carga()
		if _lugar.virou():
			break
	Engine.time_scale = 1.0


func test_cada_lugar_se_alcanca_a_pe_desde_o_portal() -> void:
	for id in LISTA:
		await _abrir(id)
		var mapa := _mundo.get_world_3d().navigation_map
		var de := (_mundo.nos.values()[0] as Node3D).global_position + Vector3(0, 0, 3)
		var ate := _lugar.em(0, 0, 2.4)
		var rota := NavigationServer3D.map_get_path(mapa, de, ate, true)
		assert_int(rota.size()).override_failure_message(String(id)).is_greater(1)
		if rota.is_empty():
			return
		assert_float(rota[-1].distance_to(ate)).override_failure_message("%s: parou em %s" % [id, rota[-1]]).is_less(1.6)
		assert_object(_mundo.historia_regiao).override_failure_message(String(id)).is_not_null()
		assert_int(_mundo.historia_regiao.fase()).is_equal(RegrasPosto.Fase.PERDIDA)
		_mundo.free()


func test_nacarim_leva_ate_a_concha() -> void:
	await _abrir(&"mares", true)
	assert_bool((_lugar.get_node(^"Concha/Brilho") as Node3D).visible).is_false()
	await _ate_virar()
	assert_bool(_lugar.virou()).is_true()
	assert_bool((_lugar.get_node(^"Concha/Brilho") as Node3D).visible).is_true()
	# De dia, dorme no barco.
	assert_int(_mundo.historia_regiao.fase()).is_equal(RegrasPosto.Fase.VIDA_NOVA)


func test_pirocanto_espera_o_jogador_na_roda_e_abre_a_fenda() -> void:
	await _abrir(&"cinzas", true)
	var h := _mundo.historia_regiao as HistoriaPirocanto
	assert_bool(h.fenda().aberto).is_false()
	await _ate_virar()
	assert_bool(_lugar.virou()).is_true()
	assert_bool(h.fenda().aberto).is_true()
	h.fenda().passo(500.0)
	assert_bool(h.fenda().aberto).is_true()
	# Acabou o entardecer: a fumaça volta.
	Jogo.relogio.descansar()
	await get_tree().process_frame
	await get_tree().process_frame
	h._soltar()
	h._arrumar_rotina(false)
	assert_bool(h.fenda().aberto).is_false()


func test_dunamonte_so_larga_a_carga_com_o_jogador() -> void:
	await _abrir(&"dunas", true)
	var h := _mundo.historia_regiao as HistoriaDunamonte
	assert_object(h.carga).is_not_null()
	h.tirar_carga()
	assert_int(h.passo).is_equal(HistoriaCriatura.LIVRE)
	await _ate_virar()
	assert_bool(_lugar.virou()).is_true()
	assert_bool((_lugar.get_node(^"CargaNoChao") as Node3D).visible).is_true()
	assert_float(h.criatura.modelo.rotation.x).is_equal_approx(0.0, 0.01)


func test_talhuno_sai_da_frente_da_parede() -> void:
	await _abrir(&"rocha", true)
	var h := _mundo.historia_regiao
	assert_float(h.criatura.global_position.distance_to(_lugar.no_chao(0, 2.1))).is_less(1.0)
	await _ate_virar()
	assert_bool(_lugar.virou()).is_true()
	assert_float(h.criatura.global_position.distance_to(_lugar.no_chao(0, 2.1))).is_greater(4.0)
	# A história da Colmeia não gasta a vez das do Bosque.
	assert_int(Jogo.estado.posto_virada_em).is_equal(-1)


func test_lembranca_so_depois_da_virada_e_toca_ate_o_fim() -> void:
	OuvinteCenas.forcar = true
	for id in LISTA:
		await _abrir(id)
		var i := _lugar.leituras.size() - 1
		assert_bool((_lugar.leituras[i]["quando"] as Callable).call()).override_failure_message(String(id)).is_false()
		Jogo.marcar_cena_vista(HistoriaRegional.marca_da(id))
		assert_bool((_lugar.leituras[i]["quando"] as Callable).call()).is_true()
		_lugar.usar(i)
		assert_object(_lugar.lembranca).override_failure_message(String(id)).is_not_null()
		var d := _lugar.lembranca.diretor
		var figuras := _lugar.lembranca.tela.figuras
		var fonte := (figuras.get_script() as GDScript).source_code
		for k in d.cena.planos.size() - 1:
			d.avancar()
			if d.cena.planos[k + 1].evento != &"":
				assert_bool(fonte.contains('&"%s"' % figuras.quadro)).is_true()
		d.avancar()
		assert_bool(_lugar.vista()).override_failure_message(String(id)).is_true()
		_mundo.free()


func test_farol_fogo_e_nomes_acendem_depois() -> void:
	await _abrir(&"mares", true, [&"virada_nacarim", &"lembranca_mares"])
	assert_bool((_lugar.get_node(^"Facho") as Node3D).visible).is_true()
	_mundo.free()
	await _abrir(&"dunas", true, [&"virada_dunamonte", &"lembranca_dunas"])
	assert_bool((_lugar.get_node(^"Fogo") as Node3D).visible).is_false()
	Jogo.marcar_cena_vista(RegrasCena.luz("andarilha"))
	_lugar.atualizar()
	assert_bool((_lugar.get_node(^"Fogo") as Node3D).visible).is_true()
	_mundo.free()
	await _abrir(&"rocha", true, [&"virada_talhuno", &"lembranca_rocha"])
	assert_bool((_lugar.get_node(^"NomesLuz") as Node3D).visible).is_true()


func test_vida_nova_em_todos_os_periodos() -> void:
	for id in LISTA:
		for periodo in RegrasTempo.PERIODOS:
			await _abrir(id, true, [HistoriaRegional.marca_da(id)], periodo)
			var h := _mundo.historia_regiao
			var p := h.criatura.global_position
			assert_bool(is_finite(p.x) and is_finite(p.y)).is_true()
			assert_float(p.y - _mundo.altura_chao(p.x, p.z)).override_failure_message("%s de %s" % [id, periodo]).is_between(-0.7, 2.0)
			h._viver()
			_mundo.free()


func test_guardioes_contam_depois_da_lembranca_e_da_luz() -> void:
	await _abrir(&"dunas", true, [&"lembranca_dunas"])
	var npc := Dados.npc(&"andarilha")
	Jogo.conhecer_rival(npc)
	assert_str(String(_mundo.rivais.cena_da_conversa(npc))).is_equal("encontro_andarilha")
	Jogo.marcar_cena_vista(RegrasCena.luz("andarilha"))
	assert_str(String(_mundo.rivais.cena_da_conversa(npc))).is_equal("depois_andarilha")
