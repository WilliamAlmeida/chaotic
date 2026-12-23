extends GdUnitTestSuite
## A lembrança do Posto dos Leitores: quando toca, o que ela mostra, o que muda depois e os momentos da vida de todo dia.

const VIRADAS: Array[StringName] = [RegrasPosto.VIRADA_CRAGUIL, RegrasPosto.VIRADA_FUMAREL, RegrasPosto.VIRADA_VELAMAR]
const VISTA: StringName = &"lembranca_bosque"

var _mundo: MundoTeralume
var _posto: PostoLeitores


func after_test() -> void:
	OuvinteCenas.forcar = false
	Engine.time_scale = 1.0
	_mundo.free()
	Entrada.definir_contexto(Entrada.Contexto.INTERFACE)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Jogo.novo_jogo(0)


func _abrir(vistas: Array[StringName], periodo := RegrasTempo.NOITE) -> void:
	Jogo.novo_jogo(42)
	for id: StringName in [RegrasPosto.CRAGUIL, RegrasPosto.FUMAREL, RegrasPosto.VELAMAR]:
		var s := ScanDados.new()
		s.especie_id = id
		Jogo.estado.colecao.scans.append(s)
	Jogo.estado.cenas_vistas.assign(VIRADAS + ([&"chegada_bosque", &"primeira_leitura"] as Array[StringName]) + vistas)
	Jogo.estado.bloqueios_abertos.assign([RegrasPosto.PORTA, RegrasPosto.FOGO])
	Jogo.estado.periodo = periodo
	_mundo = (load("res://cenas/mundo/teralume.tscn") as PackedScene).instantiate() as MundoTeralume
	add_child(_mundo)
	_mundo.configurar({})
	_posto = (_mundo.travessia as TravessiaTeralume).posto
	Entrada.definir_contexto(Entrada.Contexto.EXPLORACAO)
	for i in 200:
		await get_tree().physics_frame
		if NavigationServer3D.map_get_iteration_id(_mundo.get_world_3d().navigation_map) != 0:
			break


func test_so_toca_a_noite_com_porta_fogo_e_lente() -> void:
	await _abrir([RegrasPosto.LENTE_ACHADA])
	assert_bool(_posto.pode_lembrar()).is_false()
	Jogo.marcar_cena_vista(RegrasPosto.LENTE_POSTA)
	assert_bool(_posto.pode_lembrar()).is_true()
	_posto.fogo.fechar()
	assert_bool(_posto.pode_lembrar()).is_false()
	_posto.acender()
	Jogo.relogio.descansar()
	assert_bool(_posto.pode_lembrar()).is_false()


func test_a_mesa_comeca_a_lembranca_e_pular_marca_como_vista() -> void:
	OuvinteCenas.forcar = true
	await _abrir([RegrasPosto.LENTE_POSTA])
	_mundo.explorador.teleportar(Transform3D(Basis.IDENTITY, _posto.to_global(Vector3(0.6, 0.05, 0.6))))
	for i in 240:
		await get_tree().physics_frame
		if is_instance_valid(_posto.lembranca):
			break
	assert_object(_posto.lembranca).is_not_null()
	var d := _posto.lembranca.diretor
	assert_bool(_mundo.explorador.protegido).is_true()
	d.avancar()
	assert_str(String(_posto.lembranca.tela.figuras.quadro)).is_equal("escreve")
	d.pular()
	assert_array(Jogo.estado.cenas_vistas).contains([VISTA])
	assert_bool(_mundo.explorador.protegido).is_false()
	await get_tree().process_frame
	# De novo, pela mesa, sem o espanto do Lume.
	assert_str(_posto.acao(PostoLeitores.MESA)).is_equal(PostoLeitores.REVER)
	var total := CenaDados.do_id(VISTA).planos.size()
	assert_int(_posto.lembrar().diretor.cena.planos.size()).is_equal(total - 3)
	_posto.lembranca.diretor.pular()


func test_todos_os_quadros_da_cena_tem_desenho() -> void:
	await _abrir([])
	var figuras := auto_free(FigurasBosque.new()) as FigurasBosque
	var fonte := (figuras.get_script() as GDScript).source_code
	for p in CenaDados.do_id(VISTA).planos:
		var e := String(p.evento)
		if e != "":
			assert_bool(fonte.contains('&"%s"' % e.get_slice("_", 1))).override_failure_message(e).is_true()


func test_depois_da_lembranca_o_livro_a_caneca_e_o_vigia_mudam() -> void:
	await _abrir([RegrasPosto.LENTE_POSTA])
	assert_bool(_posto.visitado()).is_false()
	assert_str(_posto.texto(PostoLeitores.LIVRO)).contains("em branco")
	var vigia := Dados.npc(&"vigia")
	assert_str(String(_mundo.rivais.cena_da_conversa(vigia))).is_equal("encontro_vigia")
	Jogo.marcar_cena_vista(VISTA)
	assert_str(_posto.texto(PostoLeitores.LIVRO)).contains("\"Leitor\"")
	# A caneca só muda sem o jogador olhando.
	assert_str(_posto.texto(PostoLeitores.MESA)).contains("virada para baixo")
	_posto._ao_virar_periodo(&"")
	assert_bool(_posto.visitado()).is_true()
	assert_str(_posto.texto(PostoLeitores.MESA)).contains("de pé")
	# Quem ainda não conhece o Vigia ouve a apresentação dele primeiro.
	assert_str(String(_mundo.rivais.cena_da_conversa(vigia))).is_equal("encontro_vigia")
	Jogo.conhecer_rival(vigia)
	assert_str(String(_mundo.rivais.cena_da_conversa(vigia))).is_equal("depois_vigia")


func test_fumarel_so_e_manso_guardando_o_posto_depois_da_lembranca() -> void:
	await _abrir([RegrasPosto.LENTE_POSTA])
	var h := _mundo.historia_fumarel
	h._process(0.01)
	assert_bool(h.criatura.percepcao.suspensa).is_false()
	Jogo.marcar_cena_vista(VISTA)
	h._process(0.01)
	assert_bool(h.criatura.percepcao.suspensa).is_true()
	h.fora = true
	h._process(0.01)
	assert_bool(h.criatura.percepcao.suspensa).is_false()


func test_momento_do_periodo_acontece_uma_vez_perto_do_jogador() -> void:
	await _abrir([RegrasPosto.LENTE_POSTA], RegrasTempo.DIA)
	var vida := _mundo.get_node(^"VidaBosque") as VidaBosque
	var h := _mundo.historia_craguil
	vida.set_process(false)
	vida.momento = RegrasMomentos.ESCORREGA
	h.criatura.percepcao.medidor.zerar()
	_mundo.explorador.teleportar(Transform3D(Basis.IDENTITY, h.criatura.global_position + Vector3(60, 0, 0)))
	assert_bool(vida.pode_encenar()).is_false()
	_mundo.explorador.teleportar(Transform3D(Basis.IDENTITY, h.criatura.global_position + Vector3(12, 0, 0)))
	assert_bool(vida.pode_encenar()).is_true()
	vida.encenar()
	assert_int(h.passo).is_equal(HistoriaCriatura.ROTEIRO)
	assert_str(String(Jogo.estado.ultimo_momento)).is_equal("escorrega")
	Engine.time_scale = 5.0
	for i in 400:
		await get_tree().physics_frame
		if h.passo == HistoriaCriatura.LIVRE:
			break
	assert_int(h.passo).is_equal(HistoriaCriatura.LIVRE)
	assert_str(String(vida.momento)).is_empty()
