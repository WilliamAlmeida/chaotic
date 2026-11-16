extends GdUnitTestSuite
## Pasta.montar_config: ConfigPartida com Local sorteado entre dois candidatos (fluxo-de-cenas AC 13, 14).

var _cat: CatalogoPasta


func before_test() -> void:
	_cat = Dados.para_pasta()


func _montagem(local_id: StringName) -> Montagem:
	var m := Montagem.new()
	var s := ScanDados.new()
	s.especie_id = &"fumarel"
	s.agilidade = 60
	m.scan = s
	m.equipamento_id = &"broquel_cinza"
	m.local_id = local_id
	m.poderes = [&"centelha_lance", &"cinza_agulha", &"pulso_carvao"]
	return m


func test_config_tem_monstro_copiado_equipamento_deck_npc_e_cantico_nulo() -> void:
	var m := _montagem(&"central_da_rede")
	var npc := Dados.npc(&"novato")
	var cfg := Pasta.montar_config(m, npc, Sorteio.gerador(1, &"partidas"), _cat)
	assert_object(cfg).is_not_null()
	assert_object(cfg.jogador.scan).is_not_same(m.scan)
	assert_int(cfg.jogador.scan.agilidade).is_equal(60)
	assert_object(cfg.jogador.equipamento).is_not_null()
	assert_int(cfg.jogador.deck.size()).is_equal(3)
	assert_object(cfg.jogador.cantico).is_null()
	assert_object(cfg.inimigo.scan).is_not_same(npc.monstro)
	assert_int(cfg.inimigo.deck.size()).is_equal(npc.deck.size())
	assert_bool(cfg.local_sorteado).is_true()


func test_local_sorteado_so_entre_os_dois_candidatos_em_200_chamadas() -> void:
	var m := _montagem(&"pedreira_viva")
	var npc := Dados.npc(&"novato") # Local do NPC: Caldeira Rubra
	var rng := Sorteio.gerador(42, &"partidas")
	var contagem: Dictionary = {}
	for i in 200:
		var cfg := Pasta.montar_config(m, npc, rng, _cat)
		var id := cfg.local.id
		contagem[id] = int(contagem.get(id, 0)) + 1
	assert_int(contagem.size()).is_equal(2)
	assert_bool(contagem.has("pedreira_viva")).is_true()
	assert_bool(contagem.has(npc.local.id)).is_true()
	for id in contagem:
		assert_int(contagem[id]).is_between(80, 120)


func test_npc_sem_local_usa_a_central_da_rede() -> void:
	var m := _montagem(&"pedreira_viva")
	var npc: NpcDados = Dados.npc(&"novato").duplicate()
	npc.local = null
	var rng := Sorteio.gerador(7, &"partidas")
	var vistos: Dictionary = {}
	for i in 200:
		vistos[Pasta.montar_config(m, npc, rng, _cat).local.id] = true
	assert_array(vistos.keys()).contains_exactly_in_any_order(["pedreira_viva", "central_da_rede"])


func test_mesma_semente_gera_mesma_config() -> void:
	var m := _montagem(&"pedreira_viva")
	var npc := Dados.npc(&"novato")
	var a := Pasta.montar_config(m, npc, Sorteio.gerador(5, &"partidas"), _cat)
	var b := Pasta.montar_config(m, npc, Sorteio.gerador(5, &"partidas"), _cat)
	assert_str(a.local.id).is_equal(b.local.id)
	assert_int(a.semente).is_equal(b.semente)


func test_montagem_sem_scan_nao_gera_config() -> void:
	var cfg := Pasta.montar_config(Montagem.new(), Dados.npc(&"novato"), Sorteio.gerador(1, &"partidas"), _cat)
	assert_object(cfg).is_null()
