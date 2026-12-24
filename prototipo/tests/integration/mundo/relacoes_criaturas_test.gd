extends GdUnitTestSuite
## Relações entre as espécies de uma região e a miragem das Dunas.

var _mundo: MundoTeralume


func after_test() -> void:
	if is_instance_valid(_mundo):
		_mundo.free()
	Entrada.definir_contexto(Entrada.Contexto.INTERFACE)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Jogo.novo_jogo(0)


func _abrir(cena: String, vistas: Array[StringName] = []) -> RelacoesCriaturas:
	Jogo.novo_jogo(42)
	Jogo.estado.cenas_vistas.assign(vistas)
	Jogo.estado.periodo = RegrasTempo.DIA
	_mundo = (load("res://cenas/mundo/%s.tscn" % cena) as PackedScene).instantiate() as MundoTeralume
	add_child(_mundo)
	_mundo.configurar({})
	for c in _mundo.lista_criaturas():
		c.percepcao.alvo = null
	for i in 20:
		await get_tree().physics_frame
	return _mundo.get_node(^"RelacoesCriaturas") as RelacoesCriaturas


func _criatura(especie: StringName, em: Vector2) -> Criatura:
	var c := (load("res://cenas/mundo/criatura.tscn") as PackedScene).instantiate() as Criatura
	c.especie = Dados.monstro(especie)
	_mundo.criaturas.add_child(c)
	_mundo._lista.append(c)
	var p := Vector3(em.x, _mundo.altura_chao(em.x, em.y) + 0.05, em.y)
	c.global_position = p
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	c.configurar(c.especie, p, PackedVector3Array([p]), _mundo.relogio, null, rng, Dados.ajustes(&"criatura") as AjustesCriatura, _mundo.agendador)
	c.ligar_percepcao(null)
	return c


func test_perseguicao_comeca_perto_do_jogador_e_devolve_os_dois() -> void:
	var r := await _abrir("dunas")
	for c in _mundo.lista_criaturas():
		c.definir_ativa(false)
	var a := _criatura(&"aerisca", Vector2(-60, -20))
	var b := _criatura(&"sirocal", Vector2(-50, -20))
	for c: Criatura in [a, b]:
		c.cerebro.periodo_de_sono = false
	_mundo.explorador.teleportar(Transform3D(Basis.IDENTITY, Vector3(90, 5, 60)))
	assert_bool(r.tentar()).is_false()
	_mundo.explorador.teleportar(Transform3D(Basis.IDENTITY, Vector3(-55, 3, -8)))
	# O agendador só acorda quem está perto do jogador; aqui ele acabou de chegar.
	for c: Criatura in [a, b]:
		c.definir_ativa(true)
	assert_bool(r.tentar()).is_true()
	assert_bool(a.conduzida and b.conduzida).is_true()
	# A presa vai para longe do caçador.
	assert_float(r._fuga().distance_to(a.global_position)).is_greater(b.global_position.distance_to(a.global_position))
	r._t = RelacoesCriaturas.DURACAO
	r._perseguir()
	assert_bool(a.conduzida or b.conduzida).is_false()
	assert_object(r.cacador).is_null()


func test_quem_dorme_nao_entra_na_perseguicao() -> void:
	var r := await _abrir("dunas")
	var b := _criatura(&"sirocal", Vector2(-50, -20))
	b.cerebro.periodo_de_sono = true
	assert_bool(r._livre(b)).is_false()


func test_craguil_segue_o_talhuno_so_depois_da_virada() -> void:
	var r := await _abrir("teralume")
	var c := _mundo.criaturas.get_node(RelacoesCriaturas.SEGUIDOR) as Criatura
	var antes := c.origem
	r.seguir_talhuno()
	assert_vector(c.origem).is_equal(antes)
	Jogo.marcar_cena_vista(&"virada_talhuno")
	r.seguir_talhuno()
	assert_float(c.origem.distance_to(_mundo.historia_regiao.criatura.global_position)).is_less(6.0)


func test_miragem_so_ao_entardecer_e_some_de_perto() -> void:
	assert_float(MiragemCaravana.quanto(RegrasTempo.DIA, 90.0)).is_equal(0.0)
	assert_float(MiragemCaravana.quanto(RegrasTempo.ENTARDECER, 90.0)).is_equal(MiragemCaravana.FORCA)
	assert_float(MiragemCaravana.quanto(RegrasTempo.ENTARDECER, 20.0)).is_equal(0.0)


func test_cacador_longe_surge_perto_da_presa_sem_o_jogador_ver() -> void:
	var r := await _abrir("cinzas")
	for c in _mundo.lista_criaturas():
		c.definir_ativa(false)
		c.cerebro.periodo_de_sono = true
	# Os lugares em que os dois nascem de verdade ficam a mais de 60 m um do outro.
	var a := _criatura(&"fumarel", Vector2(-60, -40))
	var b := _criatura(&"cindravil", Vector2(25, 20))
	for c: Criatura in [a, b]:
		c.cerebro.periodo_de_sono = false
	_mundo.explorador.teleportar(Transform3D(Basis.IDENTITY, Vector3(25, 12, 40)))
	b.definir_ativa(true)
	a.definir_ativa(false)
	_mundo.camera.camera.look_at_from_position(Vector3(25, 12, 45), Vector3(25, 5, 100))
	assert_bool(r.tentar()).is_true()
	assert_float(a.global_position.distance_to(b.global_position)).is_less(RelacoesCriaturas.SURGE * 1.7)


func test_cinzalar_fica_no_alto_com_medo_e_pousa_sozinho() -> void:
	var r := await _abrir("cinzas")
	for c in _mundo.lista_criaturas():
		c.cerebro.periodo_de_sono = true
	var c := _criatura(&"cinzalar", Vector2(-60, -40))
	c.cerebro.periodo_de_sono = false
	assert_bool(r.com_medo(c)).is_false()
	c.cerebro._esperando = true
	assert_float(r.altura_do_cinzalar(c)).is_equal(RelacoesCriaturas.POUSADO)
	var f := _criatura(&"fumarel", Vector2(-50, -30))
	f.cerebro.periodo_de_sono = false
	assert_float(r.altura_do_cinzalar(c)).is_equal(RelacoesCriaturas.NO_ALTO)
	# Acabou a perseguição ali perto: ele vai até o lugar e pousa.
	f.cerebro.periodo_de_sono = true
	c.definir_ativa(true)
	r._descer_cinzalar(c.global_position + Vector3(4, 0, 0))
	Engine.time_scale = 4.0
	var menor := 0.0
	for i in 500:
		await get_tree().physics_frame
		menor = minf(menor, c.altura_extra)
		if not c.conduzida:
			break
	Engine.time_scale = 1.0
	assert_float(menor).is_less(-1.0)
	assert_bool(c.conduzida).is_false()


func test_quem_dorme_na_costa_dorme_perto_da_ancia() -> void:
	# De dia o Velamar e o Nacarim dormem.
	var r := await _abrir("mares")
	assert_int(r.dormem.size()).is_between(1, RelacoesCriaturas.PERTO_DA_ANCIA.size())
	for c in r.dormem:
		assert_float(Vector2(c.global_position.x, c.global_position.z).distance_to(GeografiaMares.ILHOTA)).is_less(28.0)
		assert_float(c.global_position.y - _mundo.altura_chao(c.global_position.x, c.global_position.z)).is_between(-0.3, 2.2)
		assert_bool(c.cerebro.periodo_de_sono).is_true()


func test_prismolito_muda_de_lugar_com_o_sol() -> void:
	await _abrir("teralume")
	var sol := _mundo.get_node(^"Sol_Rocha_Prismolito1") as SolPrismolito
	assert_bool(sol.no_sol()).is_true()
	var de_dia := sol.global_position
	Jogo.relogio.descansar()
	await get_tree().process_frame
	await get_tree().process_frame
	assert_float(sol.global_position.distance_to(de_dia)).is_greater(5.0)
	assert_bool(sol.no_sol()).is_false()
	# À noite não há sol.
	Jogo.relogio.descansar()
	await get_tree().process_frame
	await get_tree().process_frame
	assert_bool(sol._facho.visible).is_false()


func test_craguil_come_o_que_o_talhuno_quebra() -> void:
	var r := await _abrir("teralume", [&"virada_talhuno"])
	var c := _mundo.criaturas.get_node(RelacoesCriaturas.SEGUIDOR) as Criatura
	c.definir_ativa(true)
	var p := c.global_position + Vector3(5, 0, 0)
	p.y = _mundo.altura_chao(p.x, p.z)
	r.quebrou(p)
	assert_int(r._comida.size()).is_equal(3)
	assert_bool(c.conduzida).is_true()
	Engine.time_scale = 4.0
	for i in 700:
		await get_tree().physics_frame
		if not c.conduzida:
			break
	Engine.time_scale = 1.0
	assert_int(r._comida.size()).is_equal(0)
	assert_bool(c.conduzida).is_false()


func test_criatura_da_historia_nao_ataca_quem_chega_perto() -> void:
	await _abrir("dunas")
	var h := _mundo.historia_regiao
	h._process(0.01)
	assert_bool(h.criatura.percepcao.suspensa).is_true()
	_mundo.free()
	# O Nacarim perdido continua fugindo de todo mundo.
	await _abrir("mares")
	_mundo.historia_regiao._process(0.01)
	assert_bool(_mundo.historia_regiao.criatura.percepcao.suspensa).is_false()
