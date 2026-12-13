extends GdUnitTestSuite
## Rota Salão ↔ mundo de Teralume pelo Fluxo (fluxo-de-cenas.md; mundo-de-teralume.md, "Nós"): a Saída do Salão
## leva a `teralume` no último Nó usado, e voltar por outro Nó grava esse Nó como o último.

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
	Fluxo.limpar_moldura()
	Fluxo.fades_zero = false
	_raiz.free()
	Entrada.definir_contexto(Entrada.Contexto.INTERFACE)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Jogo.novo_jogo(0)


func _esperar_ocioso() -> void:
	for i in 900:
		await get_tree().process_frame
		if Fluxo.etapa == Fluxo.Etapa.OCIOSO:
			break
	await get_tree().process_frame


func test_rota_da_regiao_teralume_e_a_cena_do_mundo() -> void:
	var aj := Dados.ajustes(&"fluxo") as AjustesFluxo
	assert_str(aj.cena_da_regiao(&"teralume")).is_equal("res://cenas/mundo/teralume.tscn")
	assert_str(aj.cena_da_regiao(&"regiao_cinza")).is_equal(aj.cena_regiao)
	assert_str(String(Salao.REGIAO_PADRAO)).is_equal("teralume")


func test_saida_do_salao_leva_ao_ultimo_no_e_voltar_grava_o_no_usado(timeout := 120000) -> void:
	# A Rocha ainda vive na cena de Teralume (as Dunas têm cena própria desde a E4).
	Jogo.registrar_no(&"rocha")
	Fluxo.ir_para_salao()
	await _esperar_ocioso()
	var salao := Fluxo.cena() as Salao
	assert_object(salao).is_not_null()
	salao.fechar_camada()
	salao.interagir(Salao.ESTACAO_SAIDA)
	await _esperar_ocioso()
	var mundo := Fluxo.cena() as MundoTeralume
	assert_object(mundo).is_not_null()
	assert_int(Entrada.contexto).is_equal(Entrada.Contexto.EXPLORACAO)
	var chegada := (mundo.spawns.get_node(^"rocha") as Marker3D).global_position
	assert_float(mundo.explorador.global_position.distance_to(chegada)).is_less(1.0)
	assert_str(String(mundo.regiao_do_explorador())).is_equal("rocha")
	# Volta pelo Nó da Clareira: o Salão guarda a Clareira como último Nó.
	var no: NoTeralume = mundo.nos[&"central"]
	mundo.explorador.teleportar(Transform3D(Basis.IDENTITY, no.global_position + no.global_basis.z * 1.2))
	await get_tree().physics_frame
	await get_tree().physics_frame
	assert_object(mundo.no_perto).is_same(no)
	mundo.voltar_ao_salao()
	await _esperar_ocioso()
	assert_str(String(Jogo.estado.ultimo_no)).is_equal("central")
	assert_object(Fluxo.cena() as Salao).is_not_null()


func test_portal_das_cinzas_e_passagens_levam_e_trazem_entre_as_cenas(timeout := 180000) -> void:
	# Plano de regiões (E2): o Salão sai pelo Portal das Cinzas na cena própria delas; a passagem do Sul leva ao
	# desfiladeiro de Teralume e a de lá traz de volta.
	Jogo.registrar_no(&"cinzas")
	Fluxo.ir_para_salao()
	await _esperar_ocioso()
	var salao := Fluxo.cena() as Salao
	salao.fechar_camada()
	salao.interagir(Salao.ESTACAO_SAIDA)
	await _esperar_ocioso()
	var cinzas := Fluxo.cena() as MundoTeralume
	assert_str(String(cinzas.id_regiao)).is_equal("cinzas")
	var chegada := (cinzas.spawns.get_node(^"cinzas") as Marker3D).global_position
	assert_float(cinzas.explorador.global_position.distance_to(chegada)).is_less(1.0)
	# Passagem do Sul -> Teralume, no desfiladeiro.
	cinzas.passagem_por_id(&"sul_bosque").atravessar()
	await _esperar_ocioso()
	var teralume := Fluxo.cena() as MundoTeralume
	assert_str(String(teralume.id_regiao)).is_equal("teralume")
	var norte := teralume.passagem_por_id(&"norte_cinzas")
	var e := teralume.explorador.global_position
	assert_float(Vector2(e.x, e.z).distance_to(Vector2(norte.global_position.x, norte.global_position.z))).is_less(norte.distancia_chegada + 1.0)
	# E de volta pela passagem do Norte.
	norte.atravessar()
	await _esperar_ocioso()
	assert_str(String((Fluxo.cena() as MundoTeralume).id_regiao)).is_equal("cinzas")


func _sair_do_salao() -> Control:
	Fluxo.ir_para_salao()
	await _esperar_ocioso()
	var salao := Fluxo.cena() as Salao
	salao.fechar_camada()
	return salao.interagir(Salao.ESTACAO_SAIDA)


func test_so_um_destino_sai_direto_sem_mapa(timeout := 120000) -> void:
	# AC 19: jogo novo, só a região inicial liberada.
	Jogo.registrar_no(&"central")
	var mapa: Control = await _sair_do_salao()
	assert_object(mapa).is_null()
	await _esperar_ocioso()
	assert_object(Fluxo.cena() as MundoTeralume).is_not_null()


func test_mapa_abre_na_origem_e_viaja_para_a_regiao_escolhida(timeout := 120000) -> void:
	# AC 20: scan concluído nas Dunas, entrando no Salão pelas Cinzas.
	Jogo.liberar_destino(&"dunas")
	Jogo.registrar_no(&"cinzas")
	var mapa := await _sair_do_salao() as MapaDestinos
	assert_object(mapa).is_not_null()
	assert_str(String(mapa.regiao_destacada())).is_equal("cinzas")
	assert_bool(mapa.liberada(&"dunas")).is_true()
	assert_bool(mapa.liberada(&"mares")).is_false()
	# Fechada não viaja.
	mapa.destaque = MapaDestinos.ORDEM.find(&"mares")
	mapa.confirmar()
	assert_object((Fluxo.cena() as Salao).camada_aberta()).is_same(mapa)
	mapa.destaque = MapaDestinos.ORDEM.find(&"dunas")
	mapa.confirmar()
	await _esperar_ocioso()
	var mundo := Fluxo.cena() as MundoTeralume
	# O Mar de Dunas tem cena própria desde a E4: chega-se no Portal dele.
	assert_str(String(mundo.id_regiao)).is_equal("dunas")
	var chegada := (mundo.spawns.get_node(^"dunas") as Marker3D).global_position
	assert_float(mundo.explorador.global_position.distance_to(chegada)).is_less(1.0)
	assert_str(String(Jogo.estado.ultimo_no)).is_equal("dunas")


func test_b_no_mapa_fica_no_salao(timeout := 120000) -> void:
	# AC 21.
	Jogo.liberar_destino(&"mares")
	Jogo.registrar_no(&"central")
	var mapa := await _sair_do_salao() as MapaDestinos
	assert_object(mapa).is_not_null()
	mapa.cancelar()
	await get_tree().process_frame
	var salao := Fluxo.cena() as Salao
	assert_object(salao).is_not_null()
	assert_object(salao.camada_aberta()).is_null()
