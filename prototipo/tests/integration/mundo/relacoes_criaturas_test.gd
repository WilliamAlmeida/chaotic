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
