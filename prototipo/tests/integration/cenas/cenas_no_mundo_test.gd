extends GdUnitTestSuite
## Cenas de câmera no mundo de Teralume: a chegada protege o Leitor, devolve tudo no fim (vendo ou pulando) e não
## repete; o encontro com o Vigia troca de plano junto com a conversa.

var _mundo: MundoTeralume


func before_test() -> void:
	OuvinteCenas.forcar = true
	OuvinteCompanheiro.forcar = true
	Jogo.novo_jogo(7)
	_mundo = (load("res://cenas/mundo/teralume.tscn") as PackedScene).instantiate() as MundoTeralume
	add_child(_mundo)
	Entrada.definir_contexto(Entrada.Contexto.EXPLORACAO)


func after_test() -> void:
	OuvinteCenas.forcar = false
	OuvinteCompanheiro.forcar = false
	_mundo.free()


func _chegar() -> DiretorCena:
	_mundo.configurar({"no": Jogo.NO_INICIAL})
	await get_tree().process_frame
	return _mundo.cenas.diretor


func _conferir_devolvido() -> void:
	assert_bool(_mundo.explorador.protegido).is_false()
	assert_bool((_mundo.get_node(^"HUD") as CanvasLayer).visible).is_true()
	assert_bool(_mundo.camera.camera.current).is_true()
	assert_bool(_mundo.relogio.andando).is_true()
	assert_bool(_mundo.ouvinte_lume.mudo).is_false()
	for c in _mundo.lista_criaturas():
		if c.percepcao != null:
			assert_bool(c.percepcao.suspensa).is_false()


func test_chegada_protege_e_pular_devolve_tudo_e_nao_repete() -> void:
	var d := await _chegar()
	assert_object(d).is_not_null()
	assert_bool(_mundo.explorador.protegido).is_true()
	assert_bool(_mundo.explorador.receber_golpe(10.0, Vector3.ZERO)).is_false()
	assert_bool(_mundo.relogio.andando).is_false()
	assert_bool(d.camera.current).is_true()
	var contagem := {"aparece": 0, "terminou": 0}
	_mundo.cenas.leitor_aparece.connect(func() -> void: contagem["aparece"] += 1)
	_mundo.cenas.chegada_terminada.connect(func(_t: StringName) -> void: contagem["terminou"] += 1)
	d.pular()
	assert_int(contagem["aparece"]).is_equal(1)
	assert_int(contagem["terminou"]).is_equal(1)
	_conferir_devolvido()
	assert_array(Jogo.estado.cenas_vistas).contains([&"chegada_bosque"])
	assert_bool(_mundo.cenas.preparar_chegada(Jogo.NO_INICIAL)).is_false()


func test_chegada_avancando_plano_a_plano() -> void:
	var d := await _chegar()
	for i in d.cena.planos.size():
		assert_int(d.plano_atual()).is_equal(i)
		d.avancar()
	_conferir_devolvido()


func test_encontro_com_o_vigia_acompanha_a_conversa() -> void:
	var a: AcampamentoRival
	for c in _mundo.rivais.acampamentos:
		if c.npc.id == "vigia":
			a = c
	Jogo.marcar_cena_vista(&"chegada_bosque")
	_mundo.configurar({"no": Jogo.NO_INICIAL})
	var conversa := _mundo.rivais.abrir_conversa(a)
	var d := _mundo.cenas.diretor
	assert_object(d).is_not_null()
	assert_int(d.plano_atual()).is_equal(0)
	conversa.avancar()
	conversa.avancar()
	assert_int(conversa.indice).is_equal(1)
	assert_int(d.plano_atual()).is_equal(1)
	conversa.encerrar(false)
	d._process(DiretorCena.VOLTA_CONVERSA + 0.1)
	_conferir_devolvido()
	assert_array(Jogo.estado.cenas_vistas).contains([&"encontro_vigia"])


func test_entrar_na_colmeia_andando_toca_a_chegada_dela() -> void:
	Jogo.marcar_cena_vista(&"chegada_bosque")
	_mundo.configurar({"no": Jogo.NO_INICIAL})
	await get_tree().process_frame
	assert_object(_mundo.cenas.diretor).is_null()
	var p := Dados.npc(&"duelista").acampamento.posicao
	_mundo.explorador.teleportar(Transform3D(Basis(), Vector3(p.x, _mundo.altura_chao(p.x, p.y) + 0.05, p.y)))
	for i in 30:
		await get_tree().physics_frame
	var d := _mundo.cenas.diretor
	assert_object(d).is_not_null()
	assert_str(String(d.cena.id)).is_equal("chegada_rocha")
	d.pular()
	_conferir_devolvido()
	assert_array(Jogo.estado.cenas_vistas).contains([&"chegada_rocha"])


func test_a_pe_a_cena_espera_o_momento_calmo() -> void:
	Jogo.marcar_cena_vista(&"chegada_bosque")
	_mundo.configurar({"no": Jogo.NO_INICIAL})
	for i in 10:
		await get_tree().physics_frame
	assert_bool(_mundo.cenas.momento_calmo()).is_true()
	Entrada.definir_contexto(Entrada.Contexto.INTERFACE)
	assert_bool(_mundo.cenas.momento_calmo()).is_false()
	Entrada.definir_contexto(Entrada.Contexto.EXPLORACAO)
	var c := _mundo.lista_criaturas()[0]
	c.percepcao.medidor.estado = RegrasPercepcao.ALERTA
	assert_bool(_mundo.cenas.momento_calmo()).is_false()
