extends GdUnitTestSuite
## Perfis dos NPCs da escada (ia-de-duelista.md, regras 12–13 e AC 11–12): cada NPC carrega a Formação e o perfil
## de IA; o Novato segue com a IA de antes dos perfis; Duelista e Mestre leem o aviso, e o Mestre contra-ataca.


func _ia(npc: NpcDados) -> ControleIA:
	var ia: ControleIA = auto_free(ControleIA.new())
	ia.configurar_npc(npc)
	return ia


func test_cada_npc_carrega_perfil_e_formacao() -> void:
	var mao := Dados.ajustes(&"mao") as AjustesMao
	for npc in Dados.npcs_em_ordem():
		assert_object(npc.perfil).override_failure_message(npc.id + " sem perfil").is_not_null()
		assert_object(npc.monstro.especie()).override_failure_message(npc.id + " sem espécie").is_not_null()
		assert_object(npc.equipamento).override_failure_message(npc.id + " sem equipamento").is_not_null()
		assert_object(npc.local).override_failure_message(npc.id + " sem Local").is_not_null()
		assert_int(npc.deck.size()).is_between(mao.deck_min, mao.deck_max)
		var custo := 0
		var vistos: Dictionary = {}
		for p in npc.deck:
			custo += p.custo
			assert_bool(vistos.has(p.id)).override_failure_message(npc.id + " repete " + p.id).is_false()
			vistos[p.id] = true
			assert_bool(npc.monstro.especie().poderes_assinatura.has(p)).is_false()
		assert_int(custo).override_failure_message(npc.id + " estoura o orçamento").is_less_equal(mao.orcamento_deck)
		assert_str(npc.fala_apresentacao).is_not_empty()


func test_niveis_e_posicoes_da_escada() -> void:
	var ordem := Dados.npcs_em_ordem()
	assert_array(ordem.map(func(n: NpcDados) -> String: return n.nivel)).contains_exactly(["novato", "duelista", "mestre"])
	assert_array(ordem.map(func(n: NpcDados) -> int: return n.posicao_escada)).contains_exactly([1, 2, 3])


func test_estado_da_carta_por_nivel_r9() -> void:
	# AC 11: Novato normal; Duelista normal com traço; Mestre auge.
	var novato := Dados.npc(&"novato").monstro
	var duelista := Dados.npc(&"duelista").monstro
	var mestre := Dados.npc(&"mestre").monstro
	assert_str(String(novato.estado)).is_equal("normal")
	assert_str(String(duelista.estado)).is_equal("normal")
	assert_int(duelista.tracos.size()).is_greater(0)
	assert_str(String(mestre.estado)).is_equal("auge")


func test_locais_da_escada_sao_diferentes_e_existem() -> void:
	var vistos: Dictionary = {}
	for npc in Dados.npcs_em_ordem():
		assert_bool(vistos.has(npc.local.id)).override_failure_message("Local repetido: " + npc.local.id).is_false()
		vistos[npc.local.id] = true
		assert_bool(ResourceLoader.exists(npc.local.cena_arena)).is_true()


func test_tabela_de_niveis_do_gdd_no_duelista_e_no_mestre() -> void:
	var duelista := Dados.npc(&"duelista")
	var mestre := Dados.npc(&"mestre")
	# Regra 13: pensar 0,6–1,3 (Duelista) e 0,4–0,9 (Mestre); esquiva × 1,0 e × 1,3 com teto 70%.
	assert_float(duelista.pensar_min).is_equal(0.6)
	assert_float(duelista.pensar_max).is_equal(1.3)
	assert_float(mestre.pensar_min).is_equal(0.4)
	assert_float(mestre.pensar_max).is_equal(0.9)
	assert_float(duelista.mult_esquiva).is_equal(1.0)
	assert_float(mestre.mult_esquiva).is_equal(1.3)
	assert_float(duelista.perfil.teto_esquiva).is_equal(0.7)
	assert_float(mestre.perfil.teto_esquiva).is_equal(0.7)
	# Lê o aviso: Duelista sim; Mestre sim e contra-ataca.
	assert_bool(duelista.perfil.le_aviso).is_true()
	assert_bool(duelista.perfil.contra_ataca).is_false()
	assert_bool(mestre.perfil.le_aviso).is_true()
	assert_bool(mestre.perfil.contra_ataca).is_true()
	# Terreno: 50% e 90%. Assinaturas: 1 e 2, com +2 na nota.
	assert_float(duelista.perfil.chance_terreno).is_equal(0.5)
	assert_float(mestre.perfil.chance_terreno).is_equal(0.9)
	assert_int(duelista.assinaturas_max).is_equal(1)
	assert_int(mestre.assinaturas_max).is_equal(2)
	assert_float(duelista.perfil.peso_assinatura).is_equal(2.0)
	assert_float(mestre.perfil.peso_assinatura).is_equal(2.0)
	assert_float(mestre.taxa_erro).is_equal(0.0)


func test_perfil_do_novato_e_a_ia_de_antes() -> void:
	# O Novato não pode mudar: o perfil dele tem os valores padrão (os da IA sem perfil).
	var p := Dados.npc(&"novato").perfil
	var padrao := PerfilIA.new()
	for prop in p.get_property_list():
		if prop["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE:
			assert_that(p.get(prop["name"])).override_failure_message("perfil_novato." + prop["name"]) \
				.is_equal(padrao.get(prop["name"]))


func test_configurar_npc_aplica_o_perfil() -> void:
	var mestre := Dados.npc(&"mestre")
	var ia := _ia(mestre)
	assert_object(ia.perfil).is_same(mestre.perfil)
	assert_float(ia.pensar_min).is_equal(mestre.pensar_min)
	assert_float(ia.mult_esquiva).is_equal(mestre.mult_esquiva)


func test_npc_sem_perfil_usa_o_padrao() -> void:
	var npc: NpcDados = Dados.npc(&"novato").duplicate()
	npc.perfil = null
	var ia := _ia(npc)
	assert_object(ia.perfil).is_not_null()
	assert_bool(ia.perfil.le_aviso).is_false()
	assert_float(ia.perfil.peso_condicao).is_equal(3.0)
	assert_float(ia.perfil.chance_terreno).is_equal(0.0)


func test_empurra_reconhece_investida_e_empurrao() -> void:
	assert_bool(ControleIA.empurra(Dados.poder(&"seixo_retorno"))).is_true()
	assert_bool(ControleIA.empurra(Dados.poder(&"ariete_espuma"))).is_true()
	assert_bool(ControleIA.empurra(Dados.poder(&"erupcao_contida"))).is_true()
	assert_bool(ControleIA.empurra(Dados.poder(&"lanca_vidro"))).is_false()


func test_cantico_da_formacao_so_nos_novos() -> void:
	# Regra 12: o Cântico entra na Formação; no MVP (A4) ele não vai para a luta.
	assert_object(Dados.npc(&"duelista").cantico).is_not_null()
	assert_object(Dados.npc(&"mestre").cantico).is_not_null()
	var cfg := Pasta.montar_config(_montagem(), Dados.npc(&"mestre"), Sorteio.gerador(1, &"partidas"), Dados.para_pasta())
	assert_object(cfg.inimigo.cantico).is_null()


func _montagem() -> Montagem:
	var m := Montagem.new()
	m.scan = ConfigLutador.scan_da_especie(Dados.monstro(&"fumarel"))
	m.poderes = [&"centelha_lance", &"cinza_agulha", &"pulso_carvao"]
	m.equipamento_id = &"broquel_cinza"
	m.local_id = &"central_da_rede"
	return m
