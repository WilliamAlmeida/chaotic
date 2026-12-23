extends GdUnitTestSuite
## Telescópio do Observatório (TelaTelescopio, PalcoTelescopio): a estação abre a luneta, o direcional a move dentro dos
## limites, cada ilha pode ser centralizada (painel "???") e fechar devolve a câmera e o Explorador.

var _raiz: Node


func before_test() -> void:
	Jogo.novo_jogo(42)
	_raiz = Node.new()
	var cena_atual := Node.new()
	var interface := CanvasLayer.new()
	var pausa := CanvasLayer.new()
	pausa.process_mode = Node.PROCESS_MODE_WHEN_PAUSED
	var transicao := CanvasLayer.new()
	transicao.process_mode = Node.PROCESS_MODE_ALWAYS
	for n: Node in [cena_atual, interface, pausa, transicao]:
		_raiz.add_child(n)
	add_child(_raiz)
	Fluxo.registrar_moldura(cena_atual, interface, pausa, transicao)
	Fluxo.fades_zero = true


func after_test() -> void:
	for a: StringName in [&"mover_dir", &"camera_esq", &"mover_frente"]:
		Input.action_release(a)
	Fluxo.limpar_moldura()
	Fluxo.fades_zero = false
	_raiz.free()
	Entrada.definir_contexto(Entrada.Contexto.INTERFACE)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Jogo.novo_jogo(0)


## Salão com o Explorador junto do telescópio.
func _no_telescopio() -> Salao:
	Fluxo.ir_para_salao()
	for i in 600:
		await get_tree().process_frame
		if Fluxo.etapa == Fluxo.Etapa.OCIOSO:
			break
	await get_tree().process_frame
	var salao := Fluxo.cena() as Salao
	salao.fechar_camada()
	(salao.get_node(^"Explorador/Controle") as Node).set_physics_process(false)
	var est := salao.estacao(Salao.ESTACAO_TELESCOPIO)
	salao.explorador.teleportar(Transform3D(Basis.IDENTITY, est.global_position - est.global_basis.z * 1.6))
	for i in 8:
		await get_tree().physics_frame
	return salao


## Tela sozinha, já aberta e sem a transição.
func _tela() -> TelaTelescopio:
	var tela := (load(Salao.CENA_TELESCOPIO) as PackedScene).instantiate() as TelaTelescopio
	_raiz.add_child(tela)
	tela.abrir()
	tela.set_process(false)
	return tela


func test_estacao_abre_a_luneta_e_b_devolve_a_camera_e_o_explorador() -> void:
	# Sem nenhuma carta: o telescópio funciona desde o começo.
	var salao := await _no_telescopio()
	assert_str(String(salao.estacao_proxima)).is_equal("telescopio")
	var camera := salao.get_viewport().get_camera_3d()
	var tela := salao.interagir(Salao.ESTACAO_TELESCOPIO) as TelaTelescopio
	assert_object(tela).is_not_null()
	assert_int(Entrada.contexto).is_equal(Entrada.Contexto.INTERFACE)
	assert_bool(salao.explorador.visible).is_false()
	assert_bool(tela.olhando).is_false()
	# A câmera chega à ocular e a luneta cobre o Salão.
	tela._tween.custom_step(5.0)
	assert_bool(tela.olhando).is_true()
	assert_bool(get_viewport().disable_3d).is_true()
	var b := InputEventAction.new()
	b.action = &"ui_cancel"
	b.pressed = true
	tela._unhandled_input(b)
	tela._tween.custom_step(5.0)
	for i in 3:
		await get_tree().process_frame
	assert_object(salao.camada_aberta()).is_null()
	assert_bool(get_viewport().disable_3d).is_false()
	assert_object(salao.get_viewport().get_camera_3d()).is_same(camera)
	assert_bool(salao.explorador.visible).is_true()
	assert_int(Entrada.contexto).is_equal(Entrada.Contexto.EXPLORACAO)


func test_os_dois_analogicos_e_o_teclado_movem_a_luneta() -> void:
	var tela := _tela()
	Input.action_press(&"mover_dir")
	assert_vector(tela._comando()).is_equal(Vector2(1, 0))
	Input.action_release(&"mover_dir")
	Input.action_press(&"camera_esq")
	assert_vector(tela._comando()).is_equal(Vector2(-1, 0))
	Input.action_release(&"camera_esq")
	Input.action_press(&"mover_frente")
	var antes := tela.palco().mira
	for i in 30:
		tela._process(0.02)
	assert_float(tela.palco().mira.y).is_greater(antes.y + 3.0)


func test_luneta_para_nos_limites() -> void:
	var palco := _tela().palco()
	for lado: float in [1.0, -1.0]:
		for i in 400:
			palco.mover(Vector2(lado, lado), 0.05)
		assert_float(palco.mira.x).is_equal_approx(palco.limite_lado * lado, 0.01)
	assert_float(palco.mira.y).is_equal_approx(palco.limite_baixo, 0.01)


func test_toda_ilha_pode_ser_centralizada_e_mostra_o_painel() -> void:
	var tela := _tela()
	var palco := tela.palco()
	assert_int(palco.quantas()).is_equal(5)
	for i in palco.quantas():
		# Quase no meio e sem comando: o ímã termina de centralizar.
		palco.mira = palco.direcao(i) + Vector2(4.0, 0.0)
		tela._process(0.001)
		assert_bool(tela.painel_visivel()).is_false()
		for k in 80:
			tela._process(0.05)
		assert_int(palco.centralizada()).is_equal(i)
		assert_float(palco.desvio(i).length()).is_less(0.5)
		assert_bool(tela.painel_visivel()).is_true()


func test_depois_do_final_da_para_responder_ao_sinal_de_novo() -> void:
	assert_bool(_tela().pode_responder()).is_false()
	Jogo.marcar_cena_vista(RegrasCena.QUARTO_FINAL)
	var tela := _tela()
	var partida := tela.palco().ilha(4)
	assert_bool(partida.acesa).is_true()
	tela.palco().mira = tela.palco().direcao(0)
	tela._process(0.01)
	assert_bool(tela.pode_responder()).is_false()
	tela.palco().mira = tela.palco().direcao(4)
	tela._process(0.01)
	assert_bool(tela.pode_responder()).is_true()
	var a := InputEventAction.new()
	a.action = &"ui_accept"
	a.pressed = true
	for i in RespostaSinal.VEZES:
		tela._unhandled_input(a)
		# Apertar de novo com a lente ainda coberta não conta.
		tela._unhandled_input(a)
		await get_tree().create_timer(0.55).timeout
		assert_int(tela._resposta.feitas).is_equal(i + 1)
	assert_int(partida._modo).is_equal(IlhaTelescopio.Sinal.FESTA)
	assert_bool(tela.pode_responder()).is_false()


func test_ilhas_comecam_apagadas_e_paradas_e_podem_acender() -> void:
	var palco := _tela().palco()
	for i in palco.quantas():
		var ilha := palco.ilha(i)
		assert_bool(ilha.acesa).is_false()
		assert_bool((ilha.get_node(^"Vivo") as Node3D).visible).is_false()
		var enfeites := ilha.find_children("*", "", true, false).filter(func(n: Node) -> bool: return n is EnfeiteAnimado)
		assert_bool(enfeites.any(func(n: Node) -> bool: return n.is_processing())).is_false()
		var malha := ilha.find_children("*", "MultiMeshInstance3D", true, false)[0] as GeometryInstance3D
		var apagado := malha.material_override
		ilha.definir_acesa(true)
		assert_object(malha.material_override).is_not_same(apagado)
		assert_bool((ilha.get_node(^"Vivo") as Node3D).visible).is_true()
		ilha.definir_acesa(false)
		assert_object(malha.material_override).is_same(apagado)


func test_so_a_ilha_partida_pisca_tres_vezes_e_espera() -> void:
	var palco := _tela().palco()
	for i in palco.quantas() - 1:
		assert_object(palco.ilha(i).get_node_or_null(^"Sinal")).is_null()
	var partida := palco.ilha(palco.quantas() - 1)
	partida.set_process(false)
	partida._t = -IlhaTelescopio.ESPERA_INICIAL
	var vezes := 0
	var antes := false
	var tempo := 0.0
	while tempo < IlhaTelescopio.ESPERA_INICIAL + IlhaTelescopio.ESPERA:
		partida._process(0.05)
		tempo += 0.05
		if partida.piscando() and not antes:
			vezes += 1
		antes = partida.piscando()
	assert_int(vezes).is_equal(IlhaTelescopio.PISCADAS)


func test_lume_estranha_a_primeira_ilha_uma_vez_por_save() -> void:
	var tela := _tela()
	tela.palco().mira = tela.palco().direcao(2)
	tela._process(0.001)
	assert_str(tela.fala()).is_equal(TelaTelescopio.FALA_INICIO.texto)
	assert_array(Jogo.estado.cenas_vistas).contains([TelaTelescopio.VISTA_INICIO])
	var outra := _tela()
	outra.palco().mira = outra.palco().direcao(2)
	outra._process(0.001)
	assert_str(outra.fala()).is_empty()


func test_fios_de_luz_so_depois_da_virada() -> void:
	assert_bool(_tela().palco().fios().visible).is_false()
	Jogo.marcar_cena_vista(RegrasCena.VIRADA)
	assert_bool(_tela().palco().fios().visible).is_true()


func test_setas_apontam_para_a_ilha_mais_proxima_de_cada_lado() -> void:
	var tela := _tela()
	var palco := tela.palco()
	await get_tree().process_frame
	palco.mira = palco.direcao(2)
	palco.girar(Vector2.ZERO)
	assert_int(tela.marcas().ilha_da_seta(-1)).is_equal(1)
	assert_int(tela.marcas().ilha_da_seta(1)).is_equal(3)
	palco.mira = palco.direcao(0)
	palco.girar(Vector2.ZERO)
	assert_int(tela.marcas().ilha_da_seta(-1)).is_equal(-1)
