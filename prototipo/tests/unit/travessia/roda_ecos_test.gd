extends GdUnitTestSuite
## Roda de ecos (playtest de 2026-12-12): apontar escolhe a opção, soltar equipa, cancelar não troca, e a câmera
## lenta volta ao normal ao fechar.

var _raiz: Node3D
var _ecos: Ecos


func before_test() -> void:
	Jogo.novo_jogo(7)
	_raiz = auto_free(Node3D.new())
	add_child(_raiz)
	_ecos = Ecos.new()
	_ecos.usar_entrada = false
	_raiz.add_child(_ecos)
	for id: StringName in [&"garra_cinzenta", &"abalo_de_placas", &"rasante", &"pilar_erguido"]:
		Jogo.estado.colecao.poderes_registrados.append(id)
	Jogo.definir_ecos([&"garra_cinzenta", &"abalo_de_placas", &"rasante"] as Array[StringName])
	var sem: Array[Criatura] = []
	_ecos.configurar(null, null, null, sem, AjustesTravessia.new(), _raiz)


func after_test() -> void:
	Engine.time_scale = 1.0
	Jogo.novo_jogo(0)


func _roda() -> RodaEcos:
	var r := RodaEcos.criar(_ecos, &"")
	r.usar_entrada = false
	add_child(r)
	return auto_free(r)


func test_direcao_escolhe_a_opcao_a_partir_do_topo_no_sentido_horario() -> void:
	assert_int(RodaEcos.indice_na_direcao(Vector2.UP, 4)).is_equal(0)
	assert_int(RodaEcos.indice_na_direcao(Vector2.RIGHT, 4)).is_equal(1)
	assert_int(RodaEcos.indice_na_direcao(Vector2.DOWN, 4)).is_equal(2)
	assert_int(RodaEcos.indice_na_direcao(Vector2.LEFT, 4)).is_equal(3)
	assert_int(RodaEcos.indice_na_direcao(Vector2.ZERO, 4)).is_equal(-1)


func test_roda_oferece_todos_os_registrados_e_comeca_no_ativo() -> void:
	var r := _roda()
	assert_int(r.opcoes.size()).is_equal(4)
	assert_str(String(r.id_destacado())).is_equal("garra_cinzenta")


func test_escolher_um_fora_troca_o_ativo_e_volta_o_tempo() -> void:
	# Arrange
	_ecos.trocar_para(1)
	var r := _roda()
	assert_float(Engine.time_scale).is_less(1.0)
	var escolhido: Array = []
	r.fechada.connect(func(id: StringName) -> void: escolhido.append(id))
	# Act: aponta para o pilar (4ª opção, à esquerda) e confirma.
	r.apontar(Vector2.LEFT)
	assert_str(r.texto_efeito()).contains("Entra no lugar de")
	r.confirmar()
	_ecos.escolher(escolhido[0])
	# Assert
	assert_float(Engine.time_scale).is_equal(1.0)
	assert_array(Jogo.estado.colecao.ecos).contains_exactly(
			[&"garra_cinzenta", &"pilar_erguido", &"rasante"] as Array[StringName])
	assert_str(_ecos.poder_ativo().id).is_equal("pilar_erguido")


func test_cancelar_nao_troca() -> void:
	var r := _roda()
	var escolhido: Array = []
	r.fechada.connect(func(id: StringName) -> void: escolhido.append(id))
	r.apontar(Vector2.LEFT)
	r.cancelar()
	assert_array(escolhido).contains_exactly([&""])
	assert_array(Jogo.estado.colecao.ecos).contains_exactly(
			[&"garra_cinzenta", &"abalo_de_placas", &"rasante"] as Array[StringName])
