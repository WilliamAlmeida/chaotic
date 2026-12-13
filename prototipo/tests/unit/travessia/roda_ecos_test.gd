extends GdUnitTestSuite
## Roda de ecos por uso (playtest de 2026-12-13): 9 fatias fixas, apontar escolhe o uso, passar anda entre os ecos
## do uso, soltar equipa, cancelar não troca, e a câmera lenta volta ao normal ao fechar.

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
	# Act: aponta para o uso Erguer, anda até o pilar e confirma.
	r.apontar(RodaEcos.direcao_do_uso(&"erguer"))
	for _i: int in r.opcoes.size():
		if r.id_destacado() == &"pilar_erguido":
			break
		r.passar(1)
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
	r.apontar(RodaEcos.direcao_do_uso(&"erguer"))
	r.cancelar()
	assert_array(escolhido).contains_exactly([&""])
	assert_array(Jogo.estado.colecao.ecos).contains_exactly(
			[&"garra_cinzenta", &"abalo_de_placas", &"rasante"] as Array[StringName])


func test_fatias_sao_fixas_e_cada_uso_lista_so_quem_faz_aquilo() -> void:
	var r := _roda()
	assert_int(RodaEcos.USOS.size()).is_equal(9)
	for i: int in RodaEcos.USOS.size():
		# A direção do meio de cada fatia aponta para ela mesma.
		assert_int(RodaEcos.indice_na_direcao(RodaEcos.direcao_do_uso(RodaEcos.USOS[i]), 9)).is_equal(i)
		for k: int in r.ecos_do_uso(i):
			assert_bool(RegrasTravessia.efeitos_do_poder(r.opcoes[k]).has(RodaEcos.USOS[i])).is_true()


func test_passar_da_a_volta_dentro_do_uso() -> void:
	var r := _roda()
	var achou := false
	for i: int in RodaEcos.USOS.size():
		var lista := r.ecos_do_uso(i)
		if lista.size() < 2:
			continue
		achou = true
		r.apontar(RodaEcos.direcao_do_uso(RodaEcos.USOS[i]))
		var primeiro := r.destaque
		for _j: int in lista.size():
			r.passar(1)
			assert_bool(lista.has(r.destaque)).is_true()
		assert_int(r.destaque).is_equal(primeiro)
		break
	if not achou:
		# Nenhum uso com 2 ecos: passar não sai do lugar.
		var antes := r.destaque
		r.passar(1)
		assert_int(r.destaque).is_equal(antes)


func test_uso_sem_eco_nao_equipa_nada() -> void:
	var r := _roda()
	for i: int in RodaEcos.USOS.size():
		if r.ecos_do_uso(i).is_empty():
			r.apontar(RodaEcos.direcao_do_uso(RodaEcos.USOS[i]))
			assert_str(String(r.id_destacado())).is_equal("")
			assert_str(r.texto_efeito()).is_equal("Nenhum eco faz isso ainda")
			return


func _bloqueio(principal: StringName, alternativo: StringName = &"") -> Bloqueio:
	var b: Bloqueio = auto_free(Bloqueio.new())
	b.dados = BloqueioDados.new()
	b.dados.efeito_principal = principal
	b.dados.efeito_alternativo = alternativo
	return b


func test_mirando_um_bloqueio_a_roda_abre_no_uso_principal() -> void:
	# Melhorias P1: segurar Eco mirando no bloqueio já aponta o uso de que ele precisa.
	var r := _roda()
	r.sugerir_para(_bloqueio(&"erguer"))
	assert_int(r.uso).is_equal(RodaEcos.USOS.find(&"erguer"))
	assert_str(String(r.id_destacado())).is_equal("pilar_erguido")
	assert_array(r.usos_que_servem).contains([RodaEcos.USOS.find(&"erguer")])


func test_sem_eco_do_principal_abre_no_alternativo() -> void:
	var r := _roda()
	var vazio: StringName = &""
	for i: int in RodaEcos.USOS.size():
		if r.ecos_do_uso(i).is_empty():
			vazio = RodaEcos.USOS[i]
			break
	if vazio == &"":
		return
	r.sugerir_para(_bloqueio(vazio, &"erguer"))
	assert_int(r.uso).is_equal(RodaEcos.USOS.find(&"erguer"))
	assert_array(r.usos_que_servem).contains([RodaEcos.USOS.find(vazio), RodaEcos.USOS.find(&"erguer")])
